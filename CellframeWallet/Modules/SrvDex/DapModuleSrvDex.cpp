#include "DapModuleSrvDex.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QRegularExpression>

#include "handlers/Factory/DapTaskRunner.h"
#include "Helpers/CommandKeys.h"

DapModuleSrvDex::DapModuleSrvDex(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_pairsWorker(nullptr)
    , m_orderBookWorker(nullptr)
    , m_ordersWorker(nullptr)
    , m_chartWorker(nullptr)
    , m_slippageModel(nullptr)
    , m_pairsUpdateTimer(nullptr)
    , m_orderBookUpdateTimer(nullptr)
    , m_isLoading(false)
    , m_hasData(false)
{
    setName("DapModuleSrvDex");
    
    initWorkers();
    initTimers();
    
    // Connect pairs worker signals
    connect(m_pairsWorker, &SrvDexPairsWorker::currentPairChanged,
            this, &DapModuleSrvDex::onCurrentPairChanged);
    connect(m_pairsWorker, &SrvDexPairsWorker::pairsUpdated,
            this, &DapModuleSrvDex::currentPairChanged);
    
    // Connect chart worker signals
    connect(m_chartWorker, &SrvDexChartWorker::statsUpdated,
            this, &DapModuleSrvDex::marketDataUpdated);
    connect(m_chartWorker, &SrvDexChartWorker::historyUpdated,
            this, &DapModuleSrvDex::historyUpdated);
    
    // Connect orderbook worker signals
    connect(m_orderBookWorker, &SrvDexOrderBookWorker::orderBookUpdated,
            this, &DapModuleSrvDex::orderBookUpdated);
    
    // Connect orders worker signals
    connect(m_ordersWorker, &SrvDexOrdersWorker::allOrdersUpdated,
            this, &DapModuleSrvDex::ordersUpdated);

    qDebug() << "[DapModuleSrvDex] Module initialized";
}

DapModuleSrvDex::~DapModuleSrvDex()
{
    if (m_pairsUpdateTimer)
    {
        m_pairsUpdateTimer->stop();
    }
    if (m_orderBookUpdateTimer)
    {
        m_orderBookUpdateTimer->stop();
    }
    if (m_chartUpdateTimer)
    {
        m_chartUpdateTimer->stop();
    }
}

void DapModuleSrvDex::initWorkers()
{
    QQmlContext *context = nullptr;
    if (m_modulesCtrl)
    {
        context = m_modulesCtrl->getQmlContext();
    }

    m_pairsWorker = new SrvDexPairsWorker(context, this);
    m_orderBookWorker = new SrvDexOrderBookWorker(context, this);
    m_ordersWorker = new SrvDexOrdersWorker(context, this);
    m_chartWorker = new SrvDexChartWorker(context, this);
    m_slippageModel = new SrvDexSlippageModel(this);

    if (context)
    {
        context->setContextProperty("srvDexModule", this);
        context->setContextProperty("srvDexSlippageModel", m_slippageModel);
    }
}

void DapModuleSrvDex::initTimers()
{
    m_pairsUpdateTimer = new QTimer(this);
    m_pairsUpdateTimer->setInterval(PAIRS_UPDATE_INTERVAL);
    connect(m_pairsUpdateTimer, &QTimer::timeout, this, &DapModuleSrvDex::requestPairs);

    m_orderBookUpdateTimer = new QTimer(this);
    m_orderBookUpdateTimer->setInterval(ORDERBOOK_UPDATE_INTERVAL);
    connect(m_orderBookUpdateTimer, &QTimer::timeout, this, &DapModuleSrvDex::requestOrderBook);

    // Stats calculated from raw trades, no separate market_rate timer needed
    
    m_chartUpdateTimer = new QTimer(this);
    m_chartUpdateTimer->setInterval(CHART_UPDATE_INTERVAL);
    connect(m_chartUpdateTimer, &QTimer::timeout, this, [this]() {
        requestTrades();
    });
}

void DapModuleSrvDex::slotUpdateData()
{
    refreshAllData();
}

void DapModuleSrvDex::onCurrentPairChanged()
{
    updateWorkersCurrentPair();

    // Request fresh data for new pair
    requestOrderBook();
    requestAllOrders();
    requestTrades();
    requestSpread();

    emit currentPairChanged();
}

void DapModuleSrvDex::updateWorkersCurrentPair()
{
    QString base = m_pairsWorker->baseToken();
    QString quote = m_pairsWorker->quoteToken();
    QString net = m_pairsWorker->network();

    m_orderBookWorker->setCurrentPair(base, quote, net);
    m_ordersWorker->setCurrentPair(base, quote, net);
    m_chartWorker->setCurrentPair(base, quote, net);
}

void DapModuleSrvDex::requestPairs()
{
    setLoading(true);

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    if (!m_networkFilter.isEmpty())
    {
        request[Dap::KeysParam::NETWORK_NAME] = m_networkFilter;
    }

    DapTaskRunner::run("DapGetSrvDexPairsCommand", request, 
                       this, &DapModuleSrvDex::onPairsResponse);
}

void DapModuleSrvDex::requestOrderBook()
{
    if (m_pairsWorker->baseToken().isEmpty())
    {
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::PAIR] = m_pairsWorker->displayText();

    DapTaskRunner::run("DapGetSrvDexOrderBookCommand", request,
                       this, &DapModuleSrvDex::onOrderBookResponse);
}

void DapModuleSrvDex::requestAllOrders()
{
    if (m_pairsWorker->baseToken().isEmpty())
    {
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::PAIR] = m_pairsWorker->displayText();

    DapTaskRunner::run("DapGetSrvDexOrdersCommand", request,
                       this, &DapModuleSrvDex::onAllOrdersResponse);
}

void DapModuleSrvDex::requestMyOrders(const QString &seller)
{
    if (m_pairsWorker->baseToken().isEmpty() || seller.isEmpty())
    {
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::PAIR] = m_pairsWorker->displayText();
    request[Dap::KeysParam::SELLER] = seller;

    DapTaskRunner::run("DapGetSrvDexOrdersCommand", request,
                       this, &DapModuleSrvDex::onMyOrdersResponse);
}

void DapModuleSrvDex::requestOrderHistory(const QString &seller)
{
    if (m_pairsWorker->baseToken().isEmpty())
    {
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::PAIR] = m_pairsWorker->displayText();
    
    if (!seller.isEmpty())
    {
        request[Dap::KeysParam::SELLER] = seller;
    }

    // TODO: Use history command when available
    // For now, return empty
    m_ordersWorker->updateHistory(QByteArray());
}

void DapModuleSrvDex::requestTrades()
{
    if (m_pairsWorker->baseToken().isEmpty())
    {
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::PAIR] = m_pairsWorker->displayText();
    request[Dap::KeysParam::MODE] = "trades";

    DapTaskRunner::run("DapGetSrvDexHistoryCommand", request,
                       this, &DapModuleSrvDex::onTradesResponse);
}

void DapModuleSrvDex::requestChartHistory(const QString &timeframe)
{
    // Save current timeframe for periodic refresh
    m_currentChartTimeframe = timeframe;

    // Update chart worker's timeframe (this rebuilds candles from existing trades)
    m_chartWorker->setTimeframe(timeframe);

    // Request raw trades - candles will be built from them
    requestTrades();
}

void DapModuleSrvDex::requestMoreChartHistory(qint64 beforeTs)
{
    Q_UNUSED(beforeTs)
    // TODO: implement pagination for trades API
    // For now, just refresh all trades
    requestTrades();
}

void DapModuleSrvDex::requestSlippage(const QString &pair, const QString &value,
                                       const QString &side, const QString &unit)
{
    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::PAIR] = pair;
    request[Dap::KeysParam::VALUE] = value;
    request[Dap::KeysParam::SIDE] = side;
    request[Dap::KeysParam::UNIT] = unit;

    DapTaskRunner::run("DapGetSrvDexSlippageCommand", request,
                       this, &DapModuleSrvDex::onSlippageResponse);
}

void DapModuleSrvDex::requestTvl(const QString &token)
{
    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_networkFilter;
    if (!token.isEmpty())
    {
        request[Dap::KeysParam::TOKEN] = token;
    }

    DapTaskRunner::run("DapGetSrvDexTvlCommand", request,
                       this, &DapModuleSrvDex::onTvlResponse);
}

void DapModuleSrvDex::requestSpread()
{
    if (m_pairsWorker->baseToken().isEmpty())
    {
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::PAIR] = m_pairsWorker->displayText();

    DapTaskRunner::run("DapGetSrvDexSpreadCommand", request,
                       this, &DapModuleSrvDex::onSpreadResponse);
}

void DapModuleSrvDex::requestVolume()
{
    if (m_pairsWorker->baseToken().isEmpty())
    {
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::PAIR] = m_pairsWorker->displayText();

    DapTaskRunner::run("DapGetSrvDexVolumeCommand", request,
                       this, &DapModuleSrvDex::onVolumeResponse);
}

void DapModuleSrvDex::requestStatus()
{
    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_networkFilter;

    DapTaskRunner::run("DapGetSrvDexStatusCommand", request,
                       this, &DapModuleSrvDex::onStatusResponse);
}

void DapModuleSrvDex::setCurrentPair(const QString &baseToken,
                                      const QString &quoteToken,
                                      const QString &network)
{
    m_pairsWorker->setCurrentPair(baseToken, quoteToken, network);
}

void DapModuleSrvDex::setCurrentPairByIndex(int index)
{
    m_pairsWorker->setCurrentPairIndex(index);
}

void DapModuleSrvDex::setNetworkFilter(const QString &network)
{
    if (m_networkFilter != network)
    {
        m_networkFilter = network;
        emit networkFilterChanged();
        requestPairs();
    }
}

void DapModuleSrvDex::refreshAllData()
{
    requestPairs();
    requestOrderBook();
    requestAllOrders();
    requestTrades();
    requestSpread();
    requestTvl();
    requestStatus();
}

void DapModuleSrvDex::setStatusProcessing(bool status)
{
    DapAbstractModule::setStatusProcessing(status);

    if (status)
    {
        // Module activated - start timers and request data
        qDebug() << "[DapModuleSrvDex] Activated - starting data updates";

        refreshAllData();

        m_pairsUpdateTimer->start(PAIRS_UPDATE_INTERVAL);
        m_orderBookUpdateTimer->start(ORDERBOOK_UPDATE_INTERVAL);
        m_chartUpdateTimer->start(CHART_UPDATE_INTERVAL);
    }
    else
    {
        // Module deactivated - stop all timers
        qDebug() << "[DapModuleSrvDex] Deactivated - stopping data updates";

        m_pairsUpdateTimer->stop();
        m_orderBookUpdateTimer->stop();
        m_chartUpdateTimer->stop();
    }
}

// Response handlers

void DapModuleSrvDex::onPairsResponse(const QVariant &rcvData)
{
    setLoading(false);
    
    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        emit errorOccurred("Failed to get pairs data");
        return;
    }

    m_pairsWorker->updateFromJson(json);
    setHasData(m_pairsWorker->pairsCount() > 0);
}

void DapModuleSrvDex::onOrderBookResponse(const QVariant &rcvData)
{
    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        return;
    }

    m_orderBookWorker->updateFromJson(json);
}

void DapModuleSrvDex::onAllOrdersResponse(const QVariant &rcvData)
{
    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        return;
    }

    m_ordersWorker->updateAllOrders(json);
}

void DapModuleSrvDex::onMyOrdersResponse(const QVariant &rcvData)
{
    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        return;
    }

    m_ordersWorker->updateMyOrders(json);
}

void DapModuleSrvDex::onOrderHistoryResponse(const QVariant &rcvData)
{
    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        return;
    }

    m_ordersWorker->updateHistory(json);
}

void DapModuleSrvDex::onTradesResponse(const QVariant &rcvData)
{
    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        return;
    }

    // Ensure chart worker has correct timeframe before processing trades
    // This handles cases when requestTrades() is called directly (timer, pair change)
    // without going through requestChartHistory()
    if (!m_currentChartTimeframe.isEmpty())
    {
        m_chartWorker->setTimeframe(m_currentChartTimeframe);
    }

    // Update raw trades - candles and stats will be built from them
    m_chartWorker->updateTrades(json);
}

void DapModuleSrvDex::onSlippageResponse(const QVariant &rcvData)
{
    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        emit slippageCalculated(QVariantMap());
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject resultObj = doc.object().value("result").toObject();

    // Update slippage model
    SrvDexSlippageResult result;
    result.effectivePrice = resultObj.value("effective_price").toString();
    result.bestPrice = resultObj.value("best_ask").toString();
    if (result.bestPrice.isEmpty())
    {
        result.bestPrice = resultObj.value("best_bid").toString();
    }
    result.slippage = resultObj.value("slippage").toString();
    result.slippagePct = resultObj.value("slippage_pct").toString();
    result.priceImpact = resultObj.value("price_impact_pct").toString();
    result.receive = resultObj.value("filled_base").toString();
    result.spend = resultObj.value("spent_quote").toString();
    result.levelsUsed = resultObj.value("levels_used").toInt();
    result.totallyFilled = resultObj.value("totally_filled").toBool();
    result.hasLiquidity = resultObj.value("has_liquidity").toBool();

    m_slippageModel->updateModel(QList<SrvDexSlippageResult>() << result);

    // Emit as QVariantMap for QML
    QVariantMap resultMap;
    resultMap["effectivePrice"] = result.effectivePrice;
    resultMap["bestPrice"] = result.bestPrice;
    resultMap["slippage"] = result.slippage;
    resultMap["slippagePct"] = result.slippagePct;
    resultMap["priceImpact"] = result.priceImpact;
    resultMap["receive"] = result.receive;
    resultMap["spend"] = result.spend;
    resultMap["levelsUsed"] = result.levelsUsed;
    resultMap["totallyFilled"] = result.totallyFilled;
    resultMap["hasLiquidity"] = result.hasLiquidity;

    emit slippageCalculated(resultMap);
}

void DapModuleSrvDex::onTvlResponse(const QVariant &rcvData)
{
    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject resultObj = doc.object().value("result").toObject();
    
    m_tvl = resultObj.value("tvl").toString();
    emit tvlUpdated(m_tvl);
    emit marketDataUpdated();
}

void DapModuleSrvDex::onSpreadResponse(const QVariant &rcvData)
{
    // Spread data is integrated into orderbook worker
    QByteArray json = extractResultJson(rcvData);
    if (!json.isEmpty())
    {
        // Can update additional spread data here if needed
        emit spreadUpdated();
    }
}

void DapModuleSrvDex::onVolumeResponse(const QVariant &rcvData)
{
    // Volume data is integrated into chart worker
    emit volumeUpdated();
}

void DapModuleSrvDex::onStatusResponse(const QVariant &rcvData)
{
    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject resultObj = doc.object().value("result").toObject();

    QVariantMap status;
    status["asks"] = resultObj.value("asks").toInt();
    status["bids"] = resultObj.value("bids").toInt();
    status["count"] = resultObj.value("count").toInt();

    emit statusUpdated(status);
}

// Property getters

QString DapModuleSrvDex::baseToken() const
{
    return m_pairsWorker ? m_pairsWorker->baseToken() : QString();
}

QString DapModuleSrvDex::quoteToken() const
{
    return m_pairsWorker ? m_pairsWorker->quoteToken() : QString();
}

QString DapModuleSrvDex::network() const
{
    return m_pairsWorker ? m_pairsWorker->network() : QString();
}

QString DapModuleSrvDex::displayText() const
{
    return m_pairsWorker ? m_pairsWorker->displayText() : QString();
}

QString DapModuleSrvDex::currentPrice() const
{
    return m_chartWorker ? m_chartWorker->currentPrice() : QString();
}

QString DapModuleSrvDex::priceChange() const
{
    return m_chartWorker ? m_chartWorker->priceChange() : QString();
}

QString DapModuleSrvDex::high24h() const
{
    return m_chartWorker ? m_chartWorker->high24h() : QString();
}

QString DapModuleSrvDex::low24h() const
{
    return m_chartWorker ? m_chartWorker->low24h() : QString();
}

QString DapModuleSrvDex::spread() const
{
    return m_orderBookWorker ? m_orderBookWorker->spread() : QString();
}

QString DapModuleSrvDex::tvl() const
{
    return m_tvl;
}

QString DapModuleSrvDex::volumeBase() const
{
    return m_chartWorker ? m_chartWorker->volumeBase() : QString();
}

QString DapModuleSrvDex::bestAsk() const
{
    return m_orderBookWorker ? m_orderBookWorker->bestAsk() : QString();
}

QString DapModuleSrvDex::bestBid() const
{
    return m_orderBookWorker ? m_orderBookWorker->bestBid() : QString();
}

// Utility methods

QString DapModuleSrvDex::invertPrice(const QString &price)
{
    bool ok;
    double value = price.toDouble(&ok);
    if (!ok || value == 0.0)
    {
        return "0";
    }
    return QString::number(1.0 / value, 'f', 8);
}

QString DapModuleSrvDex::calculateTotal(const QString &price, const QString &amount)
{
    bool ok1, ok2;
    double p = price.toDouble(&ok1);
    double a = amount.toDouble(&ok2);
    if (!ok1 || !ok2)
    {
        return "0";
    }
    return QString::number(p * a, 'f', 8);
}

QString DapModuleSrvDex::calculateAmount(const QString &total, const QString &price)
{
    bool ok1, ok2;
    double t = total.toDouble(&ok1);
    double p = price.toDouble(&ok2);
    if (!ok1 || !ok2 || p == 0.0)
    {
        return "0";
    }
    return QString::number(t / p, 'f', 8);
}

bool DapModuleSrvDex::isValidNumber(const QString &value)
{
    static QRegularExpression regex(R"((?=.*[0-9])(?:\d+|\d*\.\d+)$)");
    return regex.match(value).hasMatch();
}

// Private helpers

void DapModuleSrvDex::setLoading(bool loading)
{
    if (m_isLoading != loading)
    {
        m_isLoading = loading;
        emit loadingStateChanged();
    }
}

void DapModuleSrvDex::setHasData(bool hasData)
{
    if (m_hasData != hasData)
    {
        m_hasData = hasData;
        emit dataStateChanged();
    }
}

QByteArray DapModuleSrvDex::extractResultJson(const QVariant &data)
{
    if (data.isNull())
    {
        return QByteArray();
    }

    QByteArray json = data.toByteArray();
    if (json.isEmpty())
    {
        json = convertJsonResult(data.toByteArray());
    }
    
    return json;
}












