#include "NodeGlobals.h"
#include "DapModuleDexLightPanel.h"
#include "DataManager/DapDataManager.h"
#include <QJsonValue>

DapModuleDexLightPanel::DapModuleDexLightPanel(DapModulesController *parent)
    : DapModuleDex(parent)
    , m_tokensModel(new DapTokensModel())
    , m_tokenProxyModel(new TokensProxyModel())
    , m_regTokenPairsModel(new DapTokenPairModel())
{
    m_tokenProxyModel->setSourceModel(m_tokensModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("modelTokensList", m_tokenProxyModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("modelTokenPairRegular", m_regTokenPairsModel);
    m_proxyModel->setIsRegularType(isRegularTypePanel());

    // Connect init chain signal
    connect(this, &DapModuleDex::initRequestCompleted, this, &DapModuleDexLightPanel::processNextInitStage);
}

DapModuleDexLightPanel::~DapModuleDexLightPanel()
{
    delete m_tokensModel;
    delete m_tokenProxyModel;
    delete m_regTokenPairsModel;
}

void DapModuleDexLightPanel::updateTokenModels()
{
    DapModuleDex::updateTokenModels();
    updateRegularModels();
}

void DapModuleDexLightPanel::updateRegularModels()
{
    QList<DEX::InfoTokenPairLight> modelData;
    QString buyTokenName = m_currentPair.token2;
    QString sellTokenName = m_currentPair.token1;
    QString network = m_currentPair.network;
    QMap<QString, QString> tmpDataSell, tmpDataBuy;
    for(const auto& item: std::as_const(m_tokensPair))
    {
        if(item.network != network) continue;

        if(sellTokenName == item.token1)
        {
            tmpDataSell.insert(item.token2, item.rate);
        }
        else if(sellTokenName == item.token2)
        {
            tmpDataSell.insert(item.token1, invertValue(item.rate));
        }

        if(buyTokenName == item.token1)
        {
            tmpDataBuy.insert(item.token2, item.rate);
        }
        else if(buyTokenName == item.token2)
        {
            tmpDataBuy.insert(item.token1, invertValue(item.rate));
        }
    }
    tmpDataSell.insert(sellTokenName, "1.0");
    tmpDataBuy.insert(buyTokenName, "1.0");
    for(const auto& token: tmpDataSell.keys())
    {
        DEX::InfoTokenPairLight buyToken;
        buyToken.token = sellTokenName;
        buyToken.rate = tmpDataBuy[token];
        buyToken.displayText = token;
        buyToken.type = "buy";
        modelData.append(buyToken);
    }
    for(const auto& token: tmpDataBuy.keys())
    {
        DEX::InfoTokenPairLight sellToken;
        sellToken.token = buyTokenName;
        sellToken.rate = tmpDataSell[token];
        sellToken.displayText = token;
        sellToken.type = "sell";
        modelData.append(sellToken);
    }

    m_tokensModel->updateModel(std::move(modelData));

    DEX::InfoTokenPair firstPair;
    firstPair.token1  = m_currentPair.token1;
    firstPair.token2  = m_currentPair.token2;
    firstPair.rate    = m_currentPair.rate;
    firstPair.network = m_currentPair.network;
    firstPair.change  = m_currentPair.change;
    firstPair.displayText = firstPair.token1 + "/" + firstPair.token2;

    DEX::InfoTokenPair secondPair;
    secondPair.token1  = m_currentPair.token2;
    secondPair.token2  = m_currentPair.token1;
    secondPair.rate    = invertValue(m_currentPair.rate);
    secondPair.network = m_currentPair.network;
    secondPair.change  = m_currentPair.change;
    secondPair.displayText = secondPair.token1 + "/" + secondPair.token2;

    QList<DEX::InfoTokenPair> m_regularTokensPair;
    m_regularTokensPair.append(std::move(firstPair));
    m_regularTokensPair.append(std::move(secondPair));
    m_regTokenPairsModel->updateModel(m_regularTokensPair);
}

void DapModuleDexLightPanel::workersUpdate()
{
    DapModuleDex::workersUpdate();
    m_currentPair.displayText = m_currentPair.token1 + "/" + m_currentPair.token2;
    
    m_proxyModel->setCurrentTokenPair(m_currentPair.token1, m_currentPair.token2);
    updateRegularModels();
}

void DapModuleDexLightPanel::setCurrentTokenSell(const QString& token)
{
    if(m_currentPair.token1 == token)
    {
        return;
    }
    else if(m_currentPair.token2 == token)
    {
        m_currentPair.token2 = m_currentPair.token1;
        m_currentPair.token1 = token;
    }
    else
    {
        m_currentPair.token1 = token;
        setCurrentRateFromModel();
    }
    workersUpdate();
    emit currentTokenPairChanged();
}

void DapModuleDexLightPanel::setCurrentTokenBuy(const QString& token)
{
    if(m_currentPair.token2 == token)
    {
        return;
    }
    else if(m_currentPair.token1 == token)
    {
        m_currentPair.token1 = m_currentPair.token2;
        m_currentPair.token2 = token;
        m_currentPair.rate = invertValue(m_currentPair.rate);
    }
    else
    {
        m_currentPair.token2 = token;
        setCurrentRateFromModel();
    }
    workersUpdate();
    emit currentTokenPairChanged();
}

void DapModuleDexLightPanel::setTypeListToken(const QString& type)
{
    m_typeListToken = type;
    m_tokenProxyModel->setParmsModel(m_typeListToken);
}

void DapModuleDexLightPanel::setTypePanel(const QString& type)
{
    m_typePanel = type;

    if(!isRegularTypePanel())
    {
        for(const auto& item: std::as_const(m_tokensPair))
        {
            if(item.network == m_currentPair.network)
            {
                if(item.token1 == m_currentPair.token2 && item.token2 == m_currentPair.token1)
                {
                    setCurrentTokenPair(item.displayText, m_currentPair.network);
                    break;
                }
            }
        }
        // Switched to Advanced mode - start timer if DEX is active
        if(statusProcessing() && !m_ordersHistoryUpdateTimer->isActive())
        {
            m_ordersHistoryUpdateTimer->start(ORDERS_HISTORY_UPDATE_TIMEOUT);
        }
    }
    else
    {
        // Switched to Regular mode - stop timer if no subscribers
        if(m_ordersHistoryTimerRefCount == 0)
        {
            m_ordersHistoryUpdateTimer->stop();
        }
    }

    m_proxyModel->setIsRegularType(isRegularTypePanel());
    emit typePanelChanged();
}

bool DapModuleDexLightPanel::isRegularTypePanel()
{
    return m_typePanel == "regular";
}

void DapModuleDexLightPanel::setOrderType(const QString &type)
{
    m_orderType = type;
    emit orderTypeChanged();
}

void DapModuleDexLightPanel::setSellValueField(const QString& value)
{
    m_sellValueField = value;
    emit sellValueFieldChanged();
}

void DapModuleDexLightPanel::setIsSwapTokens(bool value)
{
    m_isSwapTokens = value;
    emit isSwapTokensChanged();
}

void DapModuleDexLightPanel::swapTokens()
{
    setIsSwapTokens(true);
    QString tmpToken = m_currentPair.token1;
    m_currentPair.token1 = m_currentPair.token2;
    m_currentPair.token2 = tmpToken;
    m_currentPair.rate = invertValue(m_currentPair.rate);
    workersUpdate();
    emit currentTokenPairChanged();
}

void DapModuleDexLightPanel::setNetworkFilterText(const QString &network)
{
    if(network == m_currentPair.network)
    {
        return;
    }

    if(isRegularTypePanel())
    {
        if(network.isEmpty())
        {
            return;
        }
        for(const auto& item: std::as_const(m_tokensPair))
        {
            if(item.network == network)
            {
                setCurrentTokenPair(item.displayText, network);
                break;
            }
        }
    }
    else
    {
        DapModuleDex::setNetworkFilterText(network);
    }
}

bool DapModuleDexLightPanel::setCurrentTokenPairVariable(const QString& namePair, const QString &network)
{
    if(!isRegularTypePanel()) return DapModuleDex::setCurrentTokenPairVariable(namePair, network);

    if(namePair.isEmpty() || network.isEmpty())
    {
        m_currentPair = DEX::InfoTokenPair();
    }
    else
    {
        if(m_currentPair.displayText.isEmpty()
            || m_currentPair.displayText  == "/") return DapModuleDex::setCurrentTokenPairVariable(namePair, network);

        if(m_currentPair.network != network)
        {
            return DapModuleDex::setCurrentTokenPairVariable(namePair, network);
        }
        auto listPair = namePair.split("/");
        if(m_currentPair.token1 == listPair[1] && m_currentPair.token2 == listPair[0])
        {
            QString tmpToken = m_currentPair.token1;
            m_currentPair.token1 = m_currentPair.token2;
            m_currentPair.token2 = tmpToken;
            m_currentPair.rate = invertValue(m_currentPair.rate);
            m_currentPair.network = network;
        }
        else
        {
            return DapModuleDex::setCurrentTokenPairVariable(namePair, network);
        }
    }
    return true;
}

QString DapModuleDexLightPanel::tryCreateOrderRegular(const QString& price, const QString& amount, const QString& fee)
{
    auto checkValue = [](const QString& str) -> QString
    {
        if(str.isEmpty())
        {
            return str;
        }
        QString result = str;
        if(!str.contains('.'))
        {
            result.append(".0");
        }
        return result;
    };

    if(m_ordersModel)
    {
        QString tokenSell = m_currentPair.token1;
        QString tokenBuy = m_currentPair.token2;
        QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
        QString amountOrder = checkValue(amount);
        QString feeOrder = checkValue(fee);
        QString priceOrder = checkValue(price);

        auto& model = m_ordersModel->getListModel();


        auto suitableOrder = std::find_if(model.begin(), model.end(), [&](const DapOrderHistoryModel::Item& item){
            if(item.status == "CLOSED")
            {
                return false;
            }
            if(item.tokenSellOrigin != tokenBuy || item.tokenBuyOrigin != tokenSell || item.network != m_currentPair.network)
            {
                return false;
            }
            if(item.rateOrigin != priceOrder)
            {
                return false;
            }

            Dap::Coin itemDatoshi(item.amount.toStdString());
            Dap::Coin currantDatoshi(amountOrder.toStdString());
            if(itemDatoshi >= currantDatoshi)
            {
                qInfo() << "HASH: " << item.hash;
                return true;
            }

            return false;
        });

        Dap::Coin amount256(amountOrder.toStdString());
        QString amountDatoshi = QString::fromStdString(amount256.toDatoshiString());
        Dap::Coin feeInt(feeOrder.toStdString());
        QString feeDatoshi = QString::fromStdString(feeInt.toDatoshiString());

        if(suitableOrder == model.end())
        {
            auto& wallets = getWalletManager()->getWalletsInfo();
            QString path = wallets.value(walletName).path;
            QString nodeMode = DapNodeMode::getNodeModeString();
            QString url = QString::fromStdString(DapNodeMode::getRPCAddress());
            QVariantMap request = {
                {Dap::KeysParam::NETWORK_NAME, m_currentPair.network}
                ,{Dap::KeysParam::WALLET_NAME, walletName}
                ,{Dap::KeysParam::TOKEN_SELL, tokenSell}
                ,{Dap::KeysParam::TOKEN_BUY, tokenBuy}
                ,{Dap::KeysParam::AMOUNT, amountDatoshi}
                ,{Dap::KeysParam::FEE, feeDatoshi}
                ,{Dap::KeysParam::RATE, priceOrder}
                ,{Dap::KeysParam::NODE_MODE_KEY, nodeMode}
                // ,{Dap::KeysParam::NODE_URL, url}
                ,{Dap::KeysParam::WALLET_PATH, path}
                ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
            };
            requestOrderCreate(request);
        }
        else
        {
            QVariantMap request = {
                {Dap::KeysParam::TX_HASH, suitableOrder->hash}
                ,{Dap::KeysParam::NETWORK_NAME, m_currentPair.network}
                ,{Dap::KeysParam::WALLET_NAME, walletName}
                ,{Dap::KeysParam::AMOUNT, amountDatoshi}
                ,{Dap::KeysParam::FEE, feeDatoshi}
                ,{Dap::KeysParam::TOKEN_NAME, tokenSell}
                ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
            };
            requestOrderPurchase(request);
        }

    }
    return "OK";
}

QString DapModuleDexLightPanel::getDeltaRatePercent(const QString& rateValue)
{
    auto testRateList = rateValue.split('.');
    if(testRateList.size() != 2) return "0.0";
    if(testRateList[0].isEmpty()) return "0.0";
    if(testRateList[1].isEmpty()) return "0.0";
    if(m_currentPair.rate.isEmpty() || m_currentPair.rate == "0.0")
        return "0.0";

    Dap::Coin currentRate(m_currentPair.rate.isEmpty() ? "0.0" : m_currentPair.rate.toStdString());
    Dap::Coin rate(rateValue.toStdString());
    Dap::Coin hundred("100.0");
    Dap::Coin twenty("20.0");
    QString percent = "+0.0";

    auto getRealPercent = [](const std::string& value) ->QString
    {
        auto list = QString::fromStdString(value).split('.');
        return QString("%1").arg(list[0]);
    };

    if(rate > currentRate)
    {
        Dap::Coin delta = rate - currentRate;

        Dap::Coin percentCoin = currentRate.toCoinsString() == "0.0" ? hundred : (delta / currentRate) * hundred;
        auto str = percentCoin.toCoinsString();
        if(percentCoin > twenty)
        {
            percent = "-" + getRealPercent(percentCoin.toCoinsString());
        }
    }
    else
    {
        Dap::Coin delta = currentRate - rate;
        Dap::Coin percentCoin = delta / currentRate;
        percentCoin = percentCoin * hundred;
        auto str = percentCoin.toCoinsString();
        if(percentCoin > twenty)
        {
            percent = "+" + getRealPercent(percentCoin.toCoinsString());
        }
    }
    return percent;
}

void DapModuleDexLightPanel::setStatusProcessing(bool status)
{
    DapAbstractModule::setStatusProcessing(status);
    if(status)
    {
        // Start chain of requests - first request only
        m_initStage = InitStage::HistoryTokenPairs;
        requestHistoryTokenPairs();
    }
    else
    {
        // Stop chain and all timers
        m_initStage = InitStage::None;
        m_allTakenPairsUpdateTimer->stop();
        m_curentTokenPairUpdateTimer->stop();
        m_ordersHistoryUpdateTimer->stop();
        m_txListUpdateTimer->stop();
        m_txListTimerRefCount = 0;
        m_ordersHistoryTimerRefCount = 0;

        setDataIsLoad(false);
        resetOrderBookFlags();
    }
}

void DapModuleDexLightPanel::startOrdersHistoryTimer()
{
    ++m_ordersHistoryTimerRefCount;
    if(m_ordersHistoryTimerRefCount == 1 && isRegularTypePanel())
    {
        // First subscriber in Regular mode - request data and start timer
        requestHistoryOrders();
        m_ordersHistoryUpdateTimer->start(ORDERS_HISTORY_UPDATE_TIMEOUT);
    }
}

void DapModuleDexLightPanel::stopOrdersHistoryTimer()
{
    if(m_ordersHistoryTimerRefCount > 0)
    {
        --m_ordersHistoryTimerRefCount;
    }
    if(m_ordersHistoryTimerRefCount == 0 && isRegularTypePanel())
    {
        // No more subscribers in Regular mode - stop timer
        m_ordersHistoryUpdateTimer->stop();
    }
}

void DapModuleDexLightPanel::processNextInitStage()
{
    // Check if DEX is still active before proceeding
    if(!statusProcessing())
    {
        m_initStage = InitStage::None;
        return;
    }

    switch(m_initStage)
    {
    case InitStage::HistoryTokenPairs:
        m_initStage = InitStage::TokenPairs;
        requestTokenPairs();
        break;
    case InitStage::TokenPairs:
        m_initStage = InitStage::CurrentTokenPairs;
        requestCurrentTokenPairs();
        break;
    case InitStage::CurrentTokenPairs:
        m_initStage = InitStage::HistoryOrders;
        requestHistoryOrders();
        break;
    case InitStage::HistoryOrders:
        m_initStage = InitStage::Completed;
        // Start timers after all requests completed
        m_allTakenPairsUpdateTimer->start(ALL_TOKEN_UPDATE_TIMEOUT);
        m_curentTokenPairUpdateTimer->start(CURRENT_TOKEN_UPDATE_TIMEOUT);
        // Start orders history timer only in Advanced mode
        if(!isRegularTypePanel())
        {
            m_ordersHistoryUpdateTimer->start(ORDERS_HISTORY_UPDATE_TIMEOUT);
        }
        break;
    // Manual refresh stages
    case InitStage::ManualHistoryTokenPairs:
        m_initStage = InitStage::ManualTokenPairs;
        requestTokenPairs();
        break;
    case InitStage::ManualTokenPairs:
        m_initStage = InitStage::ManualCurrentTokenPairs;
        requestCurrentTokenPairs();
        break;
    case InitStage::ManualCurrentTokenPairs:
        m_initStage = InitStage::ManualHistoryOrders;
        requestHistoryOrders();
        break;
    case InitStage::ManualHistoryOrders:
        m_initStage = InitStage::Completed;
        // Manual refresh completed, no need to restart timers
        break;
    default:
        break;
    }
}

void DapModuleDexLightPanel::manualRefreshMain()
{
    // Start sequential chain of requests for manual refresh
    m_initStage = InitStage::ManualHistoryTokenPairs;
    requestHistoryTokenPairs();
}
