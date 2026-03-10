#include "DapModuleSrvDex.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QRegularExpression>

#include "handlers/Factory/DapTaskRunner.h"
#include "TransactionQueue/DapQueueTransactionChooser.h"
#include "TransactionQueue/DapTransactionQueueController.h"
#include "Helpers/CommandKeys.h"
#include "DapWalletPathDefines.h"

namespace
{
    // Convert technical error messages to user-friendly messages
    QString humanizeErrorMessage(int code, const QString &technicalMessage)
    {
        // Map known error codes to user-friendly messages
        switch (code)
        {
            case -3:
                if (technicalMessage.contains("wallet open failed", Qt::CaseInsensitive))
                {
                    return QObject::tr("Wallet open failed");
                }
                break;
            case -1:
                if (technicalMessage.contains("not enough", Qt::CaseInsensitive) || 
                    technicalMessage.contains("insufficient", Qt::CaseInsensitive))
                {
                    return QObject::tr("Insufficient funds for this operation.");
                }
                break;
            case -2:
                if (technicalMessage.contains("order not found", Qt::CaseInsensitive))
                {
                    return QObject::tr("Order not found. It may have been cancelled or already filled.");
                }
                break;
            case 5:
                // DEX_CREATE_ERROR_RATE_IS_ZERO
                return QObject::tr("Price cannot be zero. Please set a valid price for your order.");
            case 7:
                // DEX_PURCHASE_AUTO_ERROR_NO_MATCHES
                return QObject::tr("No matching orders available for this trading pair. Try placing a limit order instead.");
            case 8:
                // Error when trying to purchase own order
                return QObject::tr("Cannot purchase your own order. You can only cancel it.");
            case 10:
                // Insufficient funds error
                return QObject::tr("Insufficient funds for this operation.");
        }
        
        // Map known message patterns (fallback for unknown codes)
        if (technicalMessage.contains("wallet open failed", Qt::CaseInsensitive))
        {
            return QObject::tr("Wallet is locked. Please unlock your wallet with password first.");
        }
        if (technicalMessage.contains("not enough", Qt::CaseInsensitive) ||
            technicalMessage.contains("insufficient", Qt::CaseInsensitive))
        {
            return QObject::tr("Insufficient funds for this operation.");
        }
        if (technicalMessage.contains("order not found", Qt::CaseInsensitive))
        {
            return QObject::tr("Order not found. It may have been cancelled or already filled.");
        }
        if (technicalMessage.contains("rate is zero", Qt::CaseInsensitive))
        {
            return QObject::tr("Price cannot be zero. Please set a valid price for your order.");
        }
        if (technicalMessage.contains("no matching orders", Qt::CaseInsensitive))
        {
            return QObject::tr("No matching orders available for this trading pair. Try placing a limit order instead.");
        }
        if (technicalMessage.contains("network", Qt::CaseInsensitive) && 
            technicalMessage.contains("not found", Qt::CaseInsensitive))
        {
            return QObject::tr("Network not available. Please check your connection.");
        }
        if (technicalMessage.contains("timeout", Qt::CaseInsensitive))
        {
            return QObject::tr("Operation timed out. Please try again.");
        }
        
        // Return original message if no mapping found
        return technicalMessage;
    }

    // Check for errors in response JSON (supports multiple error formats)
    // Returns error message if found, empty string otherwise
    QString checkResponseErrors(const QJsonObject &rootObj)
    {
        // Format 1: { "error": "message" } or { "error": { "message": "..." } }
        if (rootObj.contains("error") && !rootObj.value("error").isNull())
        {
            QJsonValue errorValue = rootObj.value("error");
            QString rawError;
            int errorCode = 0;

            if (errorValue.isString())
            {
                rawError = errorValue.toString();
            }
            else if (errorValue.isObject())
            {
                QJsonObject errorObj = errorValue.toObject();
                rawError = errorObj.value("message").toString();
                errorCode = errorObj.value("code").toInt(0);
            }

            if (!rawError.isEmpty())
            {
                // Try to extract error code from message if not available (format: "error N: ...")
                if (errorCode == 0)
                {
                    static QRegularExpression codeRe(R"(error\s+(\d+)\s*:)",
                                                     QRegularExpression::CaseInsensitiveOption);
                    auto match = codeRe.match(rawError);
                    if (match.hasMatch())
                    {
                        errorCode = match.captured(1).toInt();
                    }
                }
                return humanizeErrorMessage(errorCode, rawError);
            }
        }

        // Format 2: { "result": [ { "errors": [ { "message": "..." } ] } ] }
        QJsonValue resultValue = rootObj.value("result");
        if (resultValue.isArray())
        {
            QJsonArray resultArray = resultValue.toArray();
            if (!resultArray.isEmpty())
            {
                QJsonObject firstResult = resultArray.at(0).toObject();
                if (firstResult.contains("errors"))
                {
                    QJsonArray errorsArray = firstResult.value("errors").toArray();
                    if (!errorsArray.isEmpty())
                    {
                        QJsonObject firstError = errorsArray.at(0).toObject();
                        QString message = firstError.value("message").toString();
                        int code = firstError.value("code").toInt();
                        if (!message.isEmpty())
                        {
                            return humanizeErrorMessage(code, message);
                        }
                    }
                }
            }
        }

        return QString();
    }
}

DapModuleSrvDex::DapModuleSrvDex(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_pairsWorker(nullptr)
    , m_orderBookWorker(nullptr)
    , m_ordersWorker(nullptr)
    , m_chartWorker(nullptr)
    , m_dexNetworkModel(nullptr)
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
    // Note: We only connect currentPairChanged, NOT pairsUpdated
    // pairsUpdated fires on every 60-second refresh even if pair didn't change
    // We only want to notify QML when the actual current pair changes
    connect(m_pairsWorker, &SrvDexPairsWorker::currentPairChanged,
            this, &DapModuleSrvDex::onCurrentPairChanged);
    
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
    
    // Connect to transaction queue for pending orders tracking
    DapTransactionQueueController *queueController = 
        DapTransactionQueueController::getTransactionController();
    if (queueController)
    {
        connect(queueController, &DapTransactionQueueController::queueUpdated,
                this, &DapModuleSrvDex::onQueueUpdated);
    }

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

    // Create filtered network model for DEX
    m_dexNetworkModel = new DapDexNetworkProxyModel(this);

    if (context)
    {
        context->setContextProperty("srvDexModule", this);
        context->setContextProperty("srvDexSlippageModel", m_slippageModel);

        // Register filtered model for DEX (sourceModel will be set later)
        context->setContextProperty("dexNetworkModel", m_dexNetworkModel);
    }
}

void DapModuleSrvDex::initTimers()
{
    m_pairsUpdateTimer = new QTimer(this);
    m_pairsUpdateTimer->setInterval(PAIRS_UPDATE_INTERVAL);
    connect(m_pairsUpdateTimer, &QTimer::timeout, this, &DapModuleSrvDex::requestPairs);

    m_orderBookUpdateTimer = new QTimer(this);
    m_orderBookUpdateTimer->setInterval(ORDERBOOK_UPDATE_INTERVAL);
    connect(m_orderBookUpdateTimer, &QTimer::timeout, this, [this]()
    {
        requestOrderBook();
        requestAllOrders();
        refreshTradeHistory();  // Safe now - won't request details for already loaded orders
    });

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
    // Get new pair from pairs worker
    QString newBase = m_pairsWorker->baseToken();
    QString newQuote = m_pairsWorker->quoteToken();
    QString newNet = m_pairsWorker->network();

    // Check if pair actually changed by comparing with orders worker current pair
    // (orders worker already has the "old" pair before updateWorkersCurrentPair)
    QString oldBase = m_ordersWorker->currentBaseToken();
    QString oldQuote = m_ordersWorker->currentQuoteToken();
    QString oldNet = m_ordersWorker->currentNetwork();
    
    bool pairChanged = (oldBase != newBase || oldQuote != newQuote || oldNet != newNet);

    updateWorkersCurrentPair();

    // Request fresh data for new pair
    requestOrderBook();
    requestAllOrders();
    requestTrades();
    requestSpread();

    // Clear trade history ONLY if pair actually changed (different pair = different trades)
    if (pairChanged && m_ordersWorker && !m_currentTradeHistoryAddress.isEmpty())
    {
        m_ordersWorker->clearTradeHistory();
        refreshTradeHistory();
    }

    // Only emit signal if pair actually changed
    if (pairChanged)
    {
    emit currentPairChanged();
    }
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
    request[Dap::KeysParam::DEPTH] = 30;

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

    // Track current address to validate responses
    m_currentMyOrdersAddress = seller;

    // Re-sync pending orders filtered by new wallet address
    syncPendingOrdersToWorker();

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::PAIR] = m_pairsWorker->displayText();
    request[Dap::KeysParam::SELLER] = seller;

    DapTaskRunner::run("DapGetSrvDexOrdersCommand", request,
                       this, &DapModuleSrvDex::onMyOrdersResponse);
}

void DapModuleSrvDex::requestOrderHistory(const QString &address)
{
    if (m_pairsWorker->baseToken().isEmpty())
    {
        return;
    }

    // Empty address - just return, don't clear (nothing to show anyway)
    if (address.isEmpty())
    {
        return;
    }

    // Same address - only refresh without clearing (smooth update)
    if (address == m_currentTradeHistoryAddress)
    {
        refreshTradeHistory();
        return;
    }

    // Address changed - reset context and refresh
    resetTradeHistoryContext(address);
    refreshTradeHistory();
}

void DapModuleSrvDex::requestMigrationOrders(const QString &ownerAddr)
{
    if (m_pairsWorker->network().isEmpty() || ownerAddr.isEmpty())
    {
        return;
    }

    m_currentMigrationAddress = ownerAddr;

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::WALLET_ADDRESS] = ownerAddr;
    // Note: new CLI format returns only open orders by default when filtering by address

    DapTaskRunner::run("DapGetXchangeOrdersList", request,
                       this, &DapModuleSrvDex::onMigrationOrdersResponse);
}

void DapModuleSrvDex::requestTrades()
{
    if (m_pairsWorker->baseToken().isEmpty())
    {
        // FIX: Clear pair tracking when pair is empty, so next valid pair request does full reload
        m_currentTradesPair.clear();
        m_newestTradeTimestamp = 0;
        return;
    }

    QString currentPair = m_pairsWorker->displayText();
    
    // Reset timestamp if pair changed (need full reload)
    if (m_currentTradesPair != currentPair)
    {
        m_newestTradeTimestamp = 0;
        m_currentTradesPair = currentPair;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::PAIR] = currentPair;
    request[Dap::KeysParam::VIEW] = "events";
    request[Dap::KeysParam::TYPE] = "market";
    
    // Incremental update: request only trades newer than last known timestamp
    if (m_newestTradeTimestamp > 0)
    {
        // Add 1 second to avoid duplicates (API uses >= comparison)
        request[Dap::KeysParam::FROM] = QString::number(m_newestTradeTimestamp + 1);
    }

    DapTaskRunner::run("DapGetSrvDexHistoryCommand", request,
                       this, &DapModuleSrvDex::onTradesResponse);
}

void DapModuleSrvDex::resetTradeHistoryContext(const QString &address)
{
    m_currentTradeHistoryAddress = address;
    if (m_ordersWorker)
    {
        m_ordersWorker->clearTradeHistory();
    }
}

void DapModuleSrvDex::resetWalletData()
{
    // Called from QML on wallet change to force full reset
    m_currentTradeHistoryAddress.clear();
    m_currentMyOrdersAddress.clear();  // Clear to reject pending responses
    if (m_ordersWorker)
    {
        // Clear all wallet-specific data (my orders + trade history)
        m_ordersWorker->clearWalletData();
    }
}

void DapModuleSrvDex::refreshTradeHistory()
{
    if (m_pairsWorker->baseToken().isEmpty())
    {
        return;
    }
    if (m_currentTradeHistoryAddress.isEmpty())
    {
        return;
    }

    // Order history: -view summary -seller (price/amount will be added in node later)
    QVariantMap requestSeller;
    requestSeller[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    requestSeller[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    requestSeller[Dap::KeysParam::PAIR] = m_pairsWorker->displayText();
    requestSeller[Dap::KeysParam::VIEW] = "summary";
    requestSeller[Dap::KeysParam::SELLER] = m_currentTradeHistoryAddress;
    requestSeller[Dap::KeysParam::LIMIT] = "1000";

    DapTaskRunner::run("DapGetSrvDexHistoryCommand", requestSeller,
                       this, &DapModuleSrvDex::onOrderSummaryAsSellerResponse);

    // Trade history: -view events -buyer (trades where user was buyer)
    QVariantMap requestTrades;
    requestTrades[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    requestTrades[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    requestTrades[Dap::KeysParam::PAIR] = m_pairsWorker->displayText();
    requestTrades[Dap::KeysParam::VIEW] = "events";
    requestTrades[Dap::KeysParam::BUYER] = m_currentTradeHistoryAddress;
    requestTrades[Dap::KeysParam::LIMIT] = "1000";

    DapTaskRunner::run("DapGetSrvDexHistoryCommand", requestTrades,
                       this, &DapModuleSrvDex::onTradeHistoryResponse);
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

void DapModuleSrvDex::requestOrderDetails(const QString &orderHash)
{
    if (orderHash.isEmpty())
    {
        qWarning() << "[DapModuleSrvDex] requestOrderDetails: empty orderHash";
        return;
    }
    if (m_pairsWorker->network().isEmpty())
    {
        qWarning() << "[DapModuleSrvDex] requestOrderDetails: no network selected";
        return;
    }

    m_pendingOrderDetailsHash = orderHash;

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::ORDER_HASH] = orderHash;
    request[Dap::KeysParam::VIEW] = "events";

    DapTaskRunner::run("DapGetSrvDexHistoryCommand", request,
                       this, &DapModuleSrvDex::onOrderDetailsResponse);
}

// ========== Transaction methods (using DapTxSrvDex* commands with -unsigned CLI) ==========

void DapModuleSrvDex::createOrder(const QString &wallet, const QString &tokenSell,
                                   const QString &tokenBuy, const QString &value,
                                   const QString &rate, const QString &fee,
                                   const QString &side,
                                   const QString &fillPolicy,
                                   const QString &minFillValue)
{
    if (wallet.isEmpty() || tokenSell.isEmpty() || tokenBuy.isEmpty() ||
        value.isEmpty() || rate.isEmpty() || fee.isEmpty())
    {
        emit transactionError("createOrder", "Missing required parameters");
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::WALLET_NAME] = wallet;
    request[Dap::KeysParam::TOKEN_SELL] = tokenSell;
    request[Dap::KeysParam::TOKEN_BUY] = tokenBuy;
    request[Dap::KeysParam::VALUE] = value;
    request[Dap::KeysParam::RATE] = rate;
    request[Dap::KeysParam::FEE] = fee;
    if (!side.isEmpty())
    {
        request[Dap::KeysParam::SIDE] = side;
    }
    
    // Advanced settings (fill policy)
    if (!fillPolicy.isEmpty() && fillPolicy != "any")
    {
        request[Dap::KeysParam::FILL_POLICY] = fillPolicy;
        if (!minFillValue.isEmpty())
        {
            request[Dap::KeysParam::MIN_FILL_VALUE] = minFillValue;
        }
    }

    request[Dap::KeysParam::DATA_PATH] = Dap::WalletDefines::WalletStorage::DATA_PATH;

    qDebug() << "[DapModuleSrvDex] createOrder:" << request;

    auto walletInfo = getWalletInfo(wallet);
    DapQueueTransactionChooser::sendTx("DapTxSrvDexOrderCreate", request, walletInfo,
                                        this, &DapModuleSrvDex::onCreateOrderResponse);
    updatePendingOrdersFromQueue();
}

void DapModuleSrvDex::removeOrder(const QString &wallet, const QString &orderHash,
                                   const QString &fee,
                                   const QString &tokenSell,
                                   const QString &tokenBuy,
                                   const QString &rate,
                                   const QString &side)
{
    if (wallet.isEmpty() || orderHash.isEmpty() || fee.isEmpty())
    {
        emit transactionError("removeOrder", "Missing required parameters");
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::WALLET_NAME] = wallet;
    request[Dap::KeysParam::ORDER_HASH] = orderHash;
    request[Dap::KeysParam::FEE] = fee;
    // Informational params for pending order display
    if (!tokenSell.isEmpty())
        request[Dap::KeysParam::TOKEN_SELL] = tokenSell;
    if (!tokenBuy.isEmpty())
        request[Dap::KeysParam::TOKEN_BUY] = tokenBuy;
    if (!rate.isEmpty())
        request[Dap::KeysParam::RATE] = rate;
    if (!side.isEmpty())
        request[Dap::KeysParam::SIDE] = side;

    request[Dap::KeysParam::DATA_PATH] = Dap::WalletDefines::WalletStorage::DATA_PATH;

    qDebug() << "[DapModuleSrvDex] removeOrder:" << request;

    auto walletInfo = getWalletInfo(wallet);
    DapQueueTransactionChooser::sendTx("DapTxSrvDexOrderRemove", request, walletInfo,
                                        this, &DapModuleSrvDex::onRemoveOrderResponse);
    updatePendingOrdersFromQueue();
}

void DapModuleSrvDex::updateOrder(const QString &wallet, const QString &orderHash,
                                   const QString &value, const QString &fee)
{
    if (wallet.isEmpty() || orderHash.isEmpty() || value.isEmpty() || fee.isEmpty())
    {
        emit transactionError("updateOrder", "Missing required parameters");
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::WALLET_NAME] = wallet;
    request[Dap::KeysParam::ORDER_HASH] = orderHash;
    request[Dap::KeysParam::VALUE] = value;
    request[Dap::KeysParam::FEE] = fee;

    request[Dap::KeysParam::DATA_PATH] = Dap::WalletDefines::WalletStorage::DATA_PATH;

    qDebug() << "[DapModuleSrvDex] updateOrder:" << request;

    auto walletInfo = getWalletInfo(wallet);
    DapQueueTransactionChooser::sendTx("DapTxSrvDexOrderUpdate", request, walletInfo,
                                        this, &DapModuleSrvDex::onUpdateOrderResponse);
    updatePendingOrdersFromQueue();
}

void DapModuleSrvDex::purchaseOrder(const QString &wallet, const QString &orderHash,
                                     const QString &value, const QString &fee,
                                     const QString &tokenSell,
                                     const QString &tokenBuy,
                                     const QString &rate,
                                     const QString &side,
                                     const QString &unit,
                                     bool leftoverEnabled,
                                     const QString &leftoverRate)
{
    if (wallet.isEmpty() || orderHash.isEmpty() || value.isEmpty() || fee.isEmpty())
    {
        emit transactionError("purchaseOrder", "Missing required parameters");
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::WALLET_NAME] = wallet;
    request[Dap::KeysParam::ORDER_HASH] = orderHash;
    request[Dap::KeysParam::VALUE] = value;
    request[Dap::KeysParam::FEE] = fee;
    // Informational params for pending order display
    if (!tokenSell.isEmpty())
    {
        request[Dap::KeysParam::TOKEN_SELL] = tokenSell;
    }
    if (!tokenBuy.isEmpty())
    {
        request[Dap::KeysParam::TOKEN_BUY] = tokenBuy;
    }
    if (!rate.isEmpty())
    {
        request[Dap::KeysParam::RATE] = rate;
    }
    if (!side.isEmpty())
    {
        request[Dap::KeysParam::SIDE] = side;
    }
    if (!unit.isEmpty())
    {
        request[Dap::KeysParam::UNIT] = unit;
    }
    if (leftoverEnabled)
    {
        request[Dap::KeysParam::LEFTOVER_ENABLED] = true;
        if (!leftoverRate.isEmpty())
        {
            request[Dap::KeysParam::LEFTOVER_RATE] = leftoverRate;
        }
    }

    request[Dap::KeysParam::DATA_PATH] = Dap::WalletDefines::WalletStorage::DATA_PATH;

    qDebug() << "[DapModuleSrvDex] purchaseOrder:" << request;

    auto walletInfo = getWalletInfo(wallet);
    DapQueueTransactionChooser::sendTx("DapTxSrvDexPurchase", request, walletInfo,
                                        this, &DapModuleSrvDex::onPurchaseResponse);
    updatePendingOrdersFromQueue();
}

void DapModuleSrvDex::purchaseMulti(const QString &wallet, const QString &orderHashes,
                                     const QString &value, const QString &fee,
                                     const QString &unit,
                                     bool leftoverEnabled,
                                     const QString &leftoverRate)
{
    if (wallet.isEmpty() || orderHashes.isEmpty() || value.isEmpty() || fee.isEmpty())
    {
        emit transactionError("purchaseMulti", "Missing required parameters");
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::WALLET_NAME] = wallet;
    request[Dap::KeysParam::ORDERS] = orderHashes;
    request[Dap::KeysParam::VALUE] = value;
    request[Dap::KeysParam::FEE] = fee;
    if (!unit.isEmpty())
    {
        request[Dap::KeysParam::UNIT] = unit;
    }
    if (leftoverEnabled)
    {
        request[Dap::KeysParam::LEFTOVER_ENABLED] = true;
        if (!leftoverRate.isEmpty())
        {
            request[Dap::KeysParam::LEFTOVER_RATE] = leftoverRate;
        }
    }

    request[Dap::KeysParam::DATA_PATH] = Dap::WalletDefines::WalletStorage::DATA_PATH;

    qDebug() << "[DapModuleSrvDex] purchaseMulti:" << request;

    auto walletInfo = getWalletInfo(wallet);
    DapQueueTransactionChooser::sendTx("DapTxSrvDexPurchaseMulti", request, walletInfo,
                                        this, &DapModuleSrvDex::onPurchaseMultiResponse);
    updatePendingOrdersFromQueue();
}

void DapModuleSrvDex::purchaseAuto(const QString &wallet, const QString &tokenSell,
                                    const QString &tokenBuy, const QString &value,
                                    const QString &fee, const QString &side,
                                    const QString &rate,
                                    const QString &unit,
                                    const QString &minRate,
                                    bool leftoverEnabled,
                                    const QString &leftoverRate)
{
    if (wallet.isEmpty() || tokenSell.isEmpty() || tokenBuy.isEmpty() || value.isEmpty())
    {
        emit transactionError("purchaseAuto", "Missing required parameters");
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::WALLET_NAME] = wallet;
    request[Dap::KeysParam::TOKEN_SELL] = tokenSell;
    request[Dap::KeysParam::TOKEN_BUY] = tokenBuy;
    request[Dap::KeysParam::VALUE] = value;
    // Informational params for pending order display
    if (!side.isEmpty())
    {
        request[Dap::KeysParam::SIDE] = side;
    }
    if (!rate.isEmpty())
    {
        request[Dap::KeysParam::RATE] = rate;
    }
    if (!fee.isEmpty())
    {
        request[Dap::KeysParam::FEE] = fee;
    }
    if (!unit.isEmpty())
    {
        request[Dap::KeysParam::UNIT] = unit;
    }
    if (!minRate.isEmpty())
    {
        request[Dap::KeysParam::MIN_RATE] = minRate;
    }
    if (leftoverEnabled)
    {
        request[Dap::KeysParam::LEFTOVER_ENABLED] = true;
        if (!leftoverRate.isEmpty())
        {
            request[Dap::KeysParam::LEFTOVER_RATE] = leftoverRate;
        }
    }

    request[Dap::KeysParam::DATA_PATH] = Dap::WalletDefines::WalletStorage::DATA_PATH;

    qDebug() << "[DapModuleSrvDex] purchaseAuto:" << request;

    auto walletInfo = getWalletInfo(wallet);
    DapQueueTransactionChooser::sendTx("DapTxSrvDexPurchaseAuto", request, walletInfo,
                                        this, &DapModuleSrvDex::onPurchaseAutoResponse);
    updatePendingOrdersFromQueue();
}

void DapModuleSrvDex::cancelAllBySeller(const QString &wallet, const QString &seller,
                                         const QString &pair, const QString &fee,
                                         const QString &side, int limit)
{
    if (wallet.isEmpty() || seller.isEmpty() || pair.isEmpty() || fee.isEmpty() || side.isEmpty())
    {
        emit transactionError("cancelAllBySeller", "Missing required parameters");
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::WALLET_NAME] = wallet;
    request[Dap::KeysParam::SELLER] = seller;
    request[Dap::KeysParam::PAIR] = pair;
    request[Dap::KeysParam::FEE] = fee;
    request[Dap::KeysParam::SIDE] = side;
    if (limit > 0)
    {
        request[Dap::KeysParam::LIMIT] = QString::number(limit);
    }

    request[Dap::KeysParam::DATA_PATH] = Dap::WalletDefines::WalletStorage::DATA_PATH;

    qDebug() << "[DapModuleSrvDex] cancelAllBySeller: side=" << side << request;

    auto walletInfo = getWalletInfo(wallet);
    DapQueueTransactionChooser::sendTx("DapTxSrvDexCancelAll", request, walletInfo,
                                        this, &DapModuleSrvDex::onCancelAllResponse);

    // Force immediate pending orders scan — queueUpdated signal is not emitted
    // when queue was empty (isReady=true), so we must trigger it manually
    updatePendingOrdersFromQueue();
}

void DapModuleSrvDex::migrateOrder(const QString &wallet, const QString &orderHash,
                                    const QString &rate, const QString &fee,
                                    const QString &tokenSell,
                                    const QString &tokenBuy,
                                    const QString &side)
{
    if (wallet.isEmpty() || orderHash.isEmpty() || rate.isEmpty() || fee.isEmpty())
    {
        emit transactionError("migrateOrder", "Missing required parameters");
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::WALLET_NAME] = wallet;
    request[Dap::KeysParam::FROM] = orderHash;
    request[Dap::KeysParam::RATE] = rate;
    request[Dap::KeysParam::FEE] = fee;
    // Informational params for pending order display
    if (!tokenSell.isEmpty())
        request[Dap::KeysParam::TOKEN_SELL] = tokenSell;
    if (!tokenBuy.isEmpty())
        request[Dap::KeysParam::TOKEN_BUY] = tokenBuy;
    if (!side.isEmpty())
        request[Dap::KeysParam::SIDE] = side;

    request[Dap::KeysParam::DATA_PATH] = Dap::WalletDefines::WalletStorage::DATA_PATH;

    qDebug() << "[DapModuleSrvDex] migrateOrder:" << request;

    auto walletInfo = getWalletInfo(wallet);
    DapQueueTransactionChooser::sendTx("DapTxSrvDexMigrate", request, walletInfo,
                                        this, &DapModuleSrvDex::onMigrateOrderResponse);
    updatePendingOrdersFromQueue();
}

void DapModuleSrvDex::cancelXchangeOrder(const QString &wallet, const QString &orderHash,
                                          const QString &fee,
                                          const QString &tokenSell,
                                          const QString &tokenBuy,
                                          const QString &rate,
                                          const QString &side)
{
    if (wallet.isEmpty() || orderHash.isEmpty() || fee.isEmpty())
    {
        emit transactionError("cancelXchangeOrder", "Missing required parameters");
        return;
    }

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::WALLET_NAME] = wallet;
    request[Dap::KeysParam::TX_HASH] = orderHash;
    request[Dap::KeysParam::FEE] = fee;
    // Informational params for pending order display
    if (!tokenSell.isEmpty())
        request[Dap::KeysParam::TOKEN_SELL] = tokenSell;
    if (!tokenBuy.isEmpty())
        request[Dap::KeysParam::TOKEN_BUY] = tokenBuy;
    if (!rate.isEmpty())
        request[Dap::KeysParam::RATE] = rate;
    if (!side.isEmpty())
        request[Dap::KeysParam::SIDE] = side;

    request[Dap::KeysParam::DATA_PATH] = Dap::WalletDefines::WalletStorage::DATA_PATH;

    qDebug() << "[DapModuleSrvDex] cancelXchangeOrder:" << request;

    // Use the xchange order remove request directly
    auto walletInfo = getWalletInfo(wallet);
    DapQueueTransactionChooser::sendTx("DapXchangeOrderRemoveTempCommand", request, walletInfo,
                                        this, &DapModuleSrvDex::onCancelXchangeOrderResponse);
    updatePendingOrdersFromQueue();
}

void DapModuleSrvDex::findMatches(const QString &orderHash, const QString &walletAddress)
{
    if (orderHash.isEmpty() || walletAddress.isEmpty())
    {
        emit findMatchesCompleted(orderHash, QVariantList());
        return;
    }

    m_pendingFindMatchesHash = orderHash;

    QVariantMap request;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
    request[Dap::KeysParam::NETWORK_NAME] = m_pairsWorker->network();
    request[Dap::KeysParam::ORDER_HASH] = orderHash;
    request[Dap::KeysParam::WALLET_ADDRESS] = walletAddress;

    qDebug() << "[DapModuleSrvDex] findMatches:" << request;

    DapTaskRunner::run("DapGetSrvDexFindMatchesCommand", request,
                       this, &DapModuleSrvDex::onFindMatchesResponse);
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
        // Clear old data first when switching networks
        if (!m_networkFilter.isEmpty())
        {
            clearAllData();
        }
        
        m_networkFilter = network;
        emit networkFilterChanged();
        
        // When network changes, reload ALL data for the new network
        if (!network.isEmpty())
        {
            refreshAllData();
        }
    }
}

void DapModuleSrvDex::refreshAllData()
{
    // Don't request data without a network filter set
    if (m_networkFilter.isEmpty())
    {
        qDebug() << "[DapModuleSrvDex] refreshAllData skipped - no network filter set";
        return;
    }

    requestPairs();
    requestOrderBook();
    requestAllOrders();
    requestTrades();
    requestSpread();
    requestTvl();
    requestStatus();
}

void DapModuleSrvDex::clearAllData()
{
    qDebug() << "[DapModuleSrvDex] Clearing all data";
    
    // Clear current pair selection (but keep pairs list)
    if (m_pairsWorker)
    {
        m_pairsWorker->clearCurrentPair();
    }
    
    // Clear chart data
    if (m_chartWorker)
    {
        m_chartWorker->clear();
    }
    
    // Reset incremental trades loading state
    m_newestTradeTimestamp = 0;
    m_currentTradesPair.clear();
    
    // Clear order book data
    if (m_orderBookWorker)
    {
        m_orderBookWorker->clear();
    }
    
    // Clear orders data
    if (m_ordersWorker)
    {
        m_ordersWorker->clear();
    }
    
    // Reset market data
    m_high24h = "";
    m_low24h = "";
    m_tvl = "";
    
    emit marketDataUpdated();
    emit orderBookUpdated();
    emit ordersUpdated();
    emit spreadUpdated();
    emit allDataCleared();
}

void DapModuleSrvDex::pauseUpdates()
{
    qDebug() << "[DapModuleSrvDex] Pausing auto-updates";
    
    if (m_pairsUpdateTimer)
        m_pairsUpdateTimer->stop();
    if (m_orderBookUpdateTimer)
        m_orderBookUpdateTimer->stop();
    if (m_chartUpdateTimer)
        m_chartUpdateTimer->stop();
}

void DapModuleSrvDex::resumeUpdates()
{
    qDebug() << "[DapModuleSrvDex] Resuming auto-updates";
    
    if (m_pairsUpdateTimer && !m_pairsUpdateTimer->isActive())
        m_pairsUpdateTimer->start();
    if (m_orderBookUpdateTimer && !m_orderBookUpdateTimer->isActive())
        m_orderBookUpdateTimer->start();
    if (m_chartUpdateTimer && !m_chartUpdateTimer->isActive())
        m_chartUpdateTimer->start();
}

void DapModuleSrvDex::setStatusProcessing(bool status)
{
    DapAbstractModule::setStatusProcessing(status);

    if (status)
    {
        // Module activated - start timers and request data
        qDebug() << "[DapModuleSrvDex] Activated - starting data updates";

        // Lazy-init: bind networkModel as sourceModel for dexNetworkModel
        // (networkModel is created by DapModuleNetworks which initializes after SrvDex)
        if (m_dexNetworkModel && !m_dexNetworkModel->sourceModel())
        {
            QQmlContext *context = m_modulesCtrl ? m_modulesCtrl->getQmlContext() : nullptr;
            if (context)
            {
                QVariant networkModelVar = context->contextProperty("networkModel");
                QObject *networkModelObj = networkModelVar.value<QObject*>();
                if (networkModelObj)
                {
                    QAbstractItemModel *networkModel = qobject_cast<QAbstractItemModel*>(networkModelObj);
                    if (networkModel)
                    {
                        m_dexNetworkModel->setSourceModel(networkModel);
                        qDebug() << "[DapModuleSrvDex] Bound networkModel to dexNetworkModel";
                    }
                }
            }
        }

        // Detect node mode change since last activation — stale filter/data must be cleared
        // so that QML TopRow.onCompleted can set the correct network filter for the new mode
        QString currentMode = DapNodeMode::getNodeModeString();
        if (!m_lastNodeMode.isEmpty() && m_lastNodeMode != currentMode)
        {
            qDebug() << "[DapModuleSrvDex] Node mode changed from" << m_lastNodeMode
                     << "to" << currentMode << "— clearing stale data";
            clearAllData();
            m_networkFilter.clear();
            emit networkFilterChanged();
        }
        m_lastNodeMode = currentMode;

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
    // Ignore stale responses if wallet was deactivated or changed
    if (m_currentMyOrdersAddress.isEmpty())
    {
        return;
    }

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        return;
    }

    m_ordersWorker->updateMyOrders(json);

    // Rescan transaction queue for pending orders (needed on app restart
    // when queue already has entries but queueUpdated was never emitted)
    updatePendingOrdersFromQueue();

    // Clean up "removing_done" pending entries whose orders are no longer in fresh data
    cleanupConfirmedPendingOrders();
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

void DapModuleSrvDex::onOrderSummaryAsSellerResponse(const QVariant &rcvData)
{
    // Ignore stale responses if wallet was deactivated
    if (m_currentTradeHistoryAddress.isEmpty())
    {
        return;
    }

    QByteArray json = extractResultJson(rcvData);
    if (m_ordersWorker)
    {
        m_ordersWorker->updateSellerSummary(json);
    }
}

void DapModuleSrvDex::onTradeHistoryResponse(const QVariant &rcvData)
{
    // Ignore stale responses if wallet was deactivated
    if (m_currentTradeHistoryAddress.isEmpty())
    {
        return;
    }

    QByteArray json = extractResultJson(rcvData);
    if (m_ordersWorker)
    {
        m_ordersWorker->updateTradeHistory(json);
    }
}

void DapModuleSrvDex::onMigrationOrdersResponse(const QVariant &rcvData)
{
    // The DapGetXchangeOrdersList returns data in a different format
    // Extract the JSON from the response
    QByteArray json;
    
    if (rcvData.canConvert<QByteArray>())
    {
        json = rcvData.toByteArray();
    }
    else if (rcvData.canConvert<QString>())
    {
        json = rcvData.toString().toUtf8();
    }

    if (json.isEmpty())
    {
        qWarning() << "[DapModuleSrvDex] Empty migration orders response";
        return;
    }

    // Parse to extract orders for current network
    QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isNull())
    {
        qWarning() << "[DapModuleSrvDex] Invalid migration orders JSON";
        return;
    }

    QJsonObject rootObj = doc.object();
    QJsonObject resultObj = rootObj.value("result").toObject();
    
    // Get orders for current network
    QString currentNetwork = m_pairsWorker->network();
    QJsonArray ordersArray = resultObj.value(currentNetwork).toArray();
    
    // Re-pack into expected format for the worker
    QJsonObject wrappedResult;
    wrappedResult["ORDERS"] = ordersArray;
    
    QJsonDocument wrappedDoc(wrappedResult);
    
    if (m_ordersWorker)
    {
        m_ordersWorker->updateMigrationOrders(wrappedDoc.toJson());
    }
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
    
    // Update newest timestamp for incremental loading
    qint64 newNewest = m_chartWorker->newestTradeTimestamp();
    if (newNewest > m_newestTradeTimestamp)
    {
        m_newestTradeTimestamp = newNewest;
    }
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

void DapModuleSrvDex::onOrderDetailsResponse(const QVariant &rcvData)
{
    QString orderHash = m_pendingOrderDetailsHash;
    m_pendingOrderDetailsHash.clear();

    if (orderHash.isEmpty())
    {
        qWarning() << "[DapModuleSrvDex] onOrderDetailsResponse: no pending orderHash";
        return;
    }

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        qWarning() << "[DapModuleSrvDex] onOrderDetailsResponse: empty response";
        emit orderDetailsReceived(orderHash, QVariantList());
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    
    // Response can be:
    // 1. Full JSON: {"result": [{history: [...]}]}
    // 2. Array: [{history: [...]}]
    // 3. Object: {history: [...]}
    QJsonObject rootObj;
    if (doc.isObject())
    {
        QJsonObject obj = doc.object();
        // Check if this is full response with "result" wrapper
        if (obj.contains("result"))
        {
            QJsonValue resultVal = obj.value("result");
            if (resultVal.isArray() && !resultVal.toArray().isEmpty())
            {
                rootObj = resultVal.toArray().at(0).toObject();
            }
            else if (resultVal.isObject())
            {
                rootObj = resultVal.toObject();
            }
        }
        else
        {
            rootObj = obj;
        }
    }
    else if (doc.isArray() && !doc.array().isEmpty())
    {
        rootObj = doc.array().at(0).toObject();
    }

    // Get events array from response
    // Note: -order flag returns "history" key, -pair flag returns "events" key
    QJsonArray eventsArray;
    if (rootObj.contains("history"))
    {
        eventsArray = rootObj.value("history").toArray();
    }
    else if (rootObj.contains("events"))
    {
        eventsArray = rootObj.value("events").toArray();
    }

    QVariantList events;
    for (const QJsonValue &val : eventsArray)
    {
        events.append(val.toObject().toVariantMap());
    }

    emit orderDetailsReceived(orderHash, events);
}

// ========== Transaction response handlers ==========

void DapModuleSrvDex::onCreateOrderResponse(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSrvDex] onCreateOrderResponse:" << rcvData;

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        emit transactionError("createOrder", "Empty response from node");
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject rootObj = doc.object();

    QString errorMsg = checkResponseErrors(rootObj);
    if (!errorMsg.isEmpty())
    {
        emit transactionError("createOrder", errorMsg);
        return;
    }

    // Result structure: { "result": [ { "tx_hash": "...", ... } ] }
    QVariantMap result;
    QJsonValue resultValue = rootObj.value("result");
    if (resultValue.isArray())
    {
        QJsonArray resultArray = resultValue.toArray();
        if (!resultArray.isEmpty())
        {
            result = resultArray.at(0).toObject().toVariantMap();
        }
    }
    else if (resultValue.isObject())
    {
        result = resultValue.toObject().toVariantMap();
    }
    emit orderCreated(result);

    // Refresh orders list
    requestAllOrders();
    refreshTradeHistory();
}

void DapModuleSrvDex::onRemoveOrderResponse(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSrvDex] onRemoveOrderResponse:" << rcvData;

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        emit transactionError("removeOrder", "Empty response from node");
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject rootObj = doc.object();

    QString errorMsg = checkResponseErrors(rootObj);
    if (!errorMsg.isEmpty())
    {
        emit transactionError("removeOrder", errorMsg);
        return;
    }

    // Result structure: { "result": [ { "command": "order", "tx_hash": "..." } ] }
    QVariantMap result;
    QJsonValue resultValue = rootObj.value("result");
    if (resultValue.isArray() && !resultValue.toArray().isEmpty())
    {
        result = resultValue.toArray().at(0).toObject().toVariantMap();
    }
    else if (resultValue.isObject())
    {
        result = resultValue.toObject().toVariantMap();
    }
    emit orderRemoved(result);

    // Refresh orders list
    requestAllOrders();
    refreshTradeHistory();
}

void DapModuleSrvDex::onUpdateOrderResponse(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSrvDex] onUpdateOrderResponse:" << rcvData;

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        emit transactionError("updateOrder", "Empty response from node");
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject rootObj = doc.object();

    QString errorMsg = checkResponseErrors(rootObj);
    if (!errorMsg.isEmpty())
    {
        emit transactionError("updateOrder", errorMsg);
        return;
    }

    // Result structure: { "result": { ... } } or { "result": { "toQueue": true, ... } }
    QJsonObject resultObj = rootObj.value("result").toObject();
    QVariantMap result = resultObj.toVariantMap();
    emit orderUpdated(result);

    // Refresh orders list
    requestAllOrders();
    refreshTradeHistory();
}

void DapModuleSrvDex::onPurchaseResponse(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSrvDex] onPurchaseResponse:" << rcvData;

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        emit transactionError("purchase", "Empty response from node");
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject rootObj = doc.object();

    QString errorMsg = checkResponseErrors(rootObj);
    if (!errorMsg.isEmpty())
    {
        emit transactionError("purchase", errorMsg);
        return;
    }

    // Result structure: { "result": [ { "command": "purchase", "tx_hash": "..." } ] }
    QVariantMap result;
    QJsonValue resultValue = rootObj.value("result");
    if (resultValue.isArray() && !resultValue.toArray().isEmpty())
    {
        result = resultValue.toArray().at(0).toObject().toVariantMap();
    }
    else if (resultValue.isObject())
    {
        result = resultValue.toObject().toVariantMap();
    }
    emit purchaseCompleted(result);

    // Refresh data
    requestAllOrders();
    requestOrderBook();
    refreshTradeHistory();
}

void DapModuleSrvDex::onPurchaseMultiResponse(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSrvDex] onPurchaseMultiResponse:" << rcvData;

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        emit transactionError("purchaseMulti", "Empty response from node");
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject rootObj = doc.object();

    QString errorMsg = checkResponseErrors(rootObj);
    if (!errorMsg.isEmpty())
    {
        emit transactionError("purchaseMulti", errorMsg);
        return;
    }

    // Result structure: { "result": { ... } } or { "result": { "toQueue": true, ... } }
    QJsonObject resultObj = rootObj.value("result").toObject();
    QVariantMap result = resultObj.toVariantMap();
    emit purchaseCompleted(result);

    // Refresh data
    requestAllOrders();
    requestOrderBook();
    refreshTradeHistory();
}

void DapModuleSrvDex::onPurchaseAutoResponse(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSrvDex] onPurchaseAutoResponse:" << rcvData;

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        emit transactionError("purchaseAuto", "Empty response from node");
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject rootObj = doc.object();

    QString errorMsg = checkResponseErrors(rootObj);
    if (!errorMsg.isEmpty())
    {
        emit transactionError("purchaseAuto", errorMsg);
        return;
    }

    // Result structure: { "result": [ { "tx_hash": "...", ... } ] } or { "result": { "toQueue": true, ... } }
    QVariantMap result;
    QJsonValue resultValue = rootObj.value("result");
    if (resultValue.isArray())
    {
        QJsonArray resultArray = resultValue.toArray();
        if (!resultArray.isEmpty())
        {
            result = resultArray.at(0).toObject().toVariantMap();
        }
    }
    else if (resultValue.isObject())
    {
        result = resultValue.toObject().toVariantMap();
    }
    emit purchaseCompleted(result);

    // Refresh data
    requestAllOrders();
    requestOrderBook();
    refreshTradeHistory();
}

void DapModuleSrvDex::onCancelAllResponse(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSrvDex] onCancelAllResponse:" << rcvData;

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        emit transactionError("cancelAll", "Empty response from node");
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject rootObj = doc.object();

    QString errorMsg = checkResponseErrors(rootObj);
    if (!errorMsg.isEmpty())
    {
        emit transactionError("cancelAll", errorMsg);
        return;
    }

    // SDK format: { "result": { "success": true, "tx_hash": "0x..." } }
    // Legacy format: { "result": [ { "command": "...", "count": N, "result": [ { "tx": "..." } ] } ] }
    QVariantMap result;
    QJsonValue resultValue = rootObj.value("result");
    if (resultValue.isArray())
    {
        QJsonArray resultArray = resultValue.toArray();
        if (!resultArray.isEmpty())
        {
            QJsonObject cmdResult = resultArray.first().toObject();
            result["count"] = cmdResult.value("count").toInt();
            result["command"] = cmdResult.value("command").toString();

            // Get first tx hash from result array
            QJsonArray txArray = cmdResult.value("result").toArray();
            if (!txArray.isEmpty())
            {
                QJsonObject txObj = txArray.first().toObject();
                result["tx_hash"] = txObj.value("tx").toString();
            }
        }
    }
    else if (resultValue.isObject())
    {
        result = resultValue.toObject().toVariantMap();
    }
    emit cancelAllCompleted(result);

    // Refresh orders list
    requestAllOrders();
    refreshTradeHistory();
}

void DapModuleSrvDex::onMigrateOrderResponse(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSrvDex] onMigrateOrderResponse:" << rcvData;

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        QString error = "Empty response from node";
        emit transactionError("migrateOrder", error);
        emit migrateOrderError(error);
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject rootObj = doc.object();

    QString errorMsg = checkResponseErrors(rootObj);
    if (!errorMsg.isEmpty())
    {
        emit transactionError("migrateOrder", errorMsg);
        emit migrateOrderError(errorMsg);
        return;
    }

    // Parse result - check different formats
    QVariantMap result;
    if (rootObj.contains("result"))
    {
        QJsonValue resultVal = rootObj.value("result");
        if (resultVal.isArray())
        {
            QJsonArray arr = resultVal.toArray();
            if (!arr.isEmpty())
                result = arr.first().toObject().toVariantMap();
        }
        else if (resultVal.isObject())
        {
            QJsonObject resultObj = resultVal.toObject();
            if (resultObj.contains("value"))
                result = resultObj.value("value").toObject().toVariantMap();
            else
                result = resultObj.toVariantMap();
        }
    }
    
    emit orderMigrated(result);
    emit migrateOrderCompleted(result);

    // Refresh orders lists
    requestAllOrders();
    requestMigrationOrders(m_currentMigrationAddress);
    refreshTradeHistory();
}

void DapModuleSrvDex::onCancelXchangeOrderResponse(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSrvDex] onCancelXchangeOrderResponse:" << rcvData;

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        QString error = "Empty response from node";
        emit transactionError("cancelXchangeOrder", error);
        emit cancelXchangeOrderError(error);
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject rootObj = doc.object();

    QString errorMsg = checkResponseErrors(rootObj);
    if (!errorMsg.isEmpty())
    {
        emit transactionError("cancelXchangeOrder", errorMsg);
        emit cancelXchangeOrderError(errorMsg);
        return;
    }

    // Parse result - check different formats
    QVariantMap result;
    if (rootObj.contains("result"))
    {
        QJsonValue resultVal = rootObj.value("result");
        if (resultVal.isArray())
        {
            QJsonArray arr = resultVal.toArray();
            if (!arr.isEmpty())
                result = arr.first().toObject().toVariantMap();
        }
        else if (resultVal.isObject())
        {
            QJsonObject resultObj = resultVal.toObject();
            if (resultObj.contains("value"))
                result = resultObj.value("value").toObject().toVariantMap();
            else
                result = resultObj.toVariantMap();
        }
    }
    
    emit xchangeOrderCancelled(result);
    emit cancelXchangeOrderCompleted(result);

    // Refresh migration orders list
    requestMigrationOrders(m_currentMigrationAddress);
}

void DapModuleSrvDex::onFindMatchesResponse(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSrvDex] onFindMatchesResponse:" << rcvData;

    QString orderHash = m_pendingFindMatchesHash;
    m_pendingFindMatchesHash.clear();

    QByteArray json = extractResultJson(rcvData);
    if (json.isEmpty())
    {
        qWarning() << "[DapModuleSrvDex] Empty find_matches response";
        emit findMatchesCompleted(orderHash, QVariantList());
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    QJsonObject rootObj = doc.object();

    // Parse result - format is: { "result": [ { "matches": [...], ... } ] }
    QVariantList matches;
    if (rootObj.contains("result"))
    {
        QJsonValue resultVal = rootObj.value("result");
        if (resultVal.isArray())
        {
            QJsonArray resultArray = resultVal.toArray();
            if (!resultArray.isEmpty())
            {
                QJsonObject firstResult = resultArray.first().toObject();
                if (firstResult.contains("matches"))
                {
                    matches = firstResult.value("matches").toArray().toVariantList();
                }
            }
        }
        else if (resultVal.isObject())
        {
            QJsonObject resultObj = resultVal.toObject();
            if (resultObj.contains("matches"))
            {
                matches = resultObj.value("matches").toArray().toVariantList();
            }
        }
    }

    qDebug() << "[DapModuleSrvDex] findMatches completed, matches count:" << matches.count();
    emit findMatchesCompleted(orderHash, matches);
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

QString DapModuleSrvDex::stringDivideBy100(const QString &value)
{
    if (value.isEmpty() || value == "0" || value == "0.0")
        return QStringLiteral("0.0");

    QString str = value;
    bool negative = str.startsWith('-');
    if (negative)
        str = str.mid(1);

    // Ensure decimal point exists
    int dotIdx = str.indexOf('.');
    if (dotIdx == -1)
    {
        str += QStringLiteral(".0");
        dotIdx = str.indexOf('.');
    }

    // Combine into single string of digits (remove dot)
    QString intPart = str.left(dotIdx);
    QString decPart = str.mid(dotIdx + 1);
    QString allDigits = intPart + decPart;
    int decimalPos = intPart.length();

    // New decimal position is 2 places to the left
    int newDecimalPos = decimalPos - 2;

    // Pad with leading zeros if needed
    while (newDecimalPos < 1)
    {
        allDigits.prepend('0');
        newDecimalPos++;
    }

    // Insert decimal point
    QString result = allDigits.left(newDecimalPos)
                   + QStringLiteral(".")
                   + allDigits.mid(newDecimalPos);

    // Remove leading zeros except one before decimal
    static QRegularExpression leadingZeros(QStringLiteral("^0+(\\d)"));
    result.replace(leadingZeros, QStringLiteral("\\1"));
    if (result.startsWith('.'))
        result.prepend('0');

    // Remove trailing zeros after decimal, keep at least one
    while (result.endsWith('0') && !result.endsWith(".0"))
        result.chop(1);

    return (negative ? QStringLiteral("-") : QString()) + result;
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

CommonWallet::WalletInfo DapModuleSrvDex::getWalletInfo(const QString &walletName)
{
    if (!s_serviceCtrl || !s_serviceCtrl->getDataManager())
    {
        qWarning() << "[DapModuleSrvDex] getWalletInfo: service controller or data manager not available";
        return CommonWallet::WalletInfo();
    }
    
    auto walletManager = s_serviceCtrl->getDataManager()->getWalletManager();
    if (!walletManager)
    {
        qWarning() << "[DapModuleSrvDex] getWalletInfo: wallet manager not available";
        return CommonWallet::WalletInfo();
    }
    
    return walletManager->getWalletInfo(walletName);
}

// ==================== Pending Orders Management ====================

void DapModuleSrvDex::onQueueUpdated(const QString &walletAddr)
{
    Q_UNUSED(walletAddr)
    updatePendingOrdersFromQueue();
}

void DapModuleSrvDex::updatePendingOrdersFromQueue()
{
    DapTransactionQueueController *controller = 
        DapTransactionQueueController::getTransactionController();
    if (!controller)
    {
        return;
    }
    
    const auto &queue = controller->getQueue();
    QSet<QString> currentQueueHashes;

    // Scan all wallets in queue for SrvDex commands
    for (auto it = queue.begin(); it != queue.end(); ++it)
    {
        const auto &transactions = it.value();
        for (int i = 0; i < transactions.size(); ++i)
        {
            const auto &tx = transactions[i];
            
            // Check if this is a SrvDex command
            QString cmd = tx.nameCommand;
            if (cmd.contains("SrvDex", Qt::CaseInsensitive) ||
                cmd.contains("Xchange", Qt::CaseInsensitive))
            {
                currentQueueHashes.insert(tx.queueHash);
                
                // Determine base operation type and target tab
                QString operationType = "creating";
                QString targetTab = "active";  // Default: show in Active tab
                
                bool isXchangeCmd = cmd.contains("Xchange", Qt::CaseInsensitive);
                
                if (cmd.contains("Remove", Qt::CaseInsensitive) ||
                    cmd.contains("Cancel", Qt::CaseInsensitive))
                {
                    operationType = "removing";
                    // Xchange cancel/remove -> only Migration tab
                    // SrvDex cancel/remove -> only Active tab
                    targetTab = isXchangeCmd ? "migration" : "active";
                }
                else if (cmd.contains("Migrate", Qt::CaseInsensitive))
                {
                    operationType = "migrating";
                    // Migrate shows in both tabs: Migration (migrating) + Active (creating)
                    targetTab = "both";
                }
                else
                {
                    // Creating/Purchase -> Active tab only
                    targetTab = "active";
                }
                
                // Determine if in mempool (first in queue) or still waiting
                // Position 0 means it's being processed (in mempool)
                bool isInMempool = (i == 0);
                
                // CancelAll: expand single queue entry into per-order pending entries
                if (cmd.contains("CancelAll", Qt::CaseInsensitive) && m_ordersWorker)
                {
                    QString cancelPair = tx.paramCommand.value(Dap::KeysParam::PAIR).toString();
                    QString cancelSide = tx.paramCommand.value(Dap::KeysParam::SIDE).toString();
                    const auto &myOrders = m_ordersWorker->myOrdersRaw();

                    for (const auto &order : myOrders)
                    {
                        if (order.pair.compare(cancelPair, Qt::CaseInsensitive) != 0)
                            continue;
                        if (!cancelSide.isEmpty() &&
                            order.side.compare(cancelSide, Qt::CaseInsensitive) != 0)
                            continue;

                        // Synthetic key: base queueHash + order hash
                        QString syntheticKey = tx.queueHash + "_" + order.hash;
                        currentQueueHashes.insert(syntheticKey);

                        if (!m_pendingOrders.contains(syntheticKey))
                        {
                            PendingOrderInfo info;
                            info.queueHash = syntheticKey;
                            info.walletAddress = it.key();
                            info.orderHash = order.hash;
                            info.status = isInMempool ? operationType : (operationType + "_queued");
                            info.side = order.side;
                            info.targetTab = targetTab;
                            info.timestamp = tx.time;

                            m_pendingOrders.insert(syntheticKey, info);
                            qDebug() << "[DapModuleSrvDex] Added cancel_all pending:"
                                     << "key:" << syntheticKey
                                     << "orderHash:" << order.hash
                                     << "side:" << cancelSide
                                     << "inMempool:" << isInMempool;
                        }
                        else
                        {
                            QString newStatus = isInMempool ? operationType : (operationType + "_queued");
                            if (m_pendingOrders[syntheticKey].status != newStatus)
                            {
                                m_pendingOrders[syntheticKey].status = newStatus;
                            }
                        }
                    }
                    // Skip normal single-entry handling for CancelAll
                    continue;
                }
                
                // Add or update pending order
                if (!m_pendingOrders.contains(tx.queueHash))
                {
                    PendingOrderInfo info;
                    info.queueHash = tx.queueHash;
                    info.txHash = tx.hash;  // Real mempool TX hash (may be empty if not yet sent)
                    info.walletAddress = it.key();  // Queue key is wallet address
                    info.orderHash = tx.paramCommand.value(Dap::KeysParam::ORDER_HASH).toString();
                    if (info.orderHash.isEmpty())
                    {
                        info.orderHash = tx.paramCommand.value(Dap::KeysParam::TX_HASH).toString();
                    }
                    info.status = isInMempool ? operationType : (operationType + "_queued");
                    info.tokenSell = tx.paramCommand.value(Dap::KeysParam::TOKEN_SELL).toString();
                    info.tokenBuy = tx.paramCommand.value(Dap::KeysParam::TOKEN_BUY).toString();
                    info.amount = tx.paramCommand.value(Dap::KeysParam::VALUE).toString();
                    info.rate = tx.paramCommand.value(Dap::KeysParam::RATE).toString();
                    info.side = tx.paramCommand.value(Dap::KeysParam::SIDE).toString();
                    info.unit = tx.paramCommand.value(Dap::KeysParam::UNIT).toString();
                    info.timestamp = tx.time;
                    info.targetTab = targetTab;
                    // Detect mempool-discovered entries: explicit flag OR "mempool_" prefix in queueHash
                    info.isFromMempool = tx.paramCommand.value("FROM_MEMPOOL").toBool()
                                        || tx.queueHash.startsWith("mempool_");
                    
                    m_pendingOrders.insert(tx.queueHash, info);
                    qDebug() << "[DapModuleSrvDex] Added pending order:" 
                             << "queueHash:" << tx.queueHash
                             << "txHash:" << tx.hash
                             << "wallet:" << info.walletAddress
                             << "status:" << info.status
                             << "orderHash:" << info.orderHash
                             << "targetTab:" << targetTab
                             << "inMempool:" << isInMempool
                             << "isFromMempool:" << info.isFromMempool;
                }
                else
                {
                    // Update status and txHash if changed (e.g., moved from queue to mempool)
                    QString newStatus = isInMempool ? operationType : (operationType + "_queued");
                    if (m_pendingOrders[tx.queueHash].status != newStatus)
                    {
                        qDebug() << "[DapModuleSrvDex] Updated pending order status:"
                                 << tx.queueHash << "from" << m_pendingOrders[tx.queueHash].status
                                 << "to" << newStatus;
                        m_pendingOrders[tx.queueHash].status = newStatus;
                    }
                    // Always update txHash — it may arrive after initial creation
                    if (!tx.hash.isEmpty() && m_pendingOrders[tx.queueHash].txHash != tx.hash)
                    {
                        m_pendingOrders[tx.queueHash].txHash = tx.hash;
                    }
                }
            }
        }
    }
    
    // Process orders that are no longer in queue
    QStringList toRemove;
    bool needRefreshActiveOrders = false;
    bool needRefreshMigrationOrders = false;
    bool pendingChanged = false;
    
    for (auto it = m_pendingOrders.begin(); it != m_pendingOrders.end(); ++it)
    {
        if (!currentQueueHashes.contains(it.key()))
        {
            QString status = it.value().status;
            QString targetTab = it.value().targetTab;
            
            // For "removing" entries: keep them alive until fresh order data confirms
            // the order is actually gone from the chain. This prevents the brief
            // flash of "active" state when local node responds instantly.
            if (status.startsWith("removing"))
            {
                // Mark as completed but keep in pending list
                if (!status.endsWith("_done"))
                {
                    it.value().status = "removing_done";
                    it.value().timestamp = QDateTime::currentSecsSinceEpoch();
                    pendingChanged = true;
                    qDebug() << "[DapModuleSrvDex] Pending order completed, keeping until confirmed:"
                             << it.key() << "orderHash:" << it.value().orderHash;
                }
                
                if (targetTab == "active" || targetTab == "both")
                {
                    needRefreshActiveOrders = true;
                }
                if (targetTab == "migration" || targetTab == "both")
                {
                    needRefreshMigrationOrders = true;
                }
                continue;  // Don't remove — will be cleaned up by cleanupConfirmedPendingOrders
            }
            
            // For creating/migrating: refresh and remove as before
            if (status.startsWith("migrating") || status.startsWith("creating"))
            {
                if (targetTab == "active" || targetTab == "both")
                {
                    needRefreshActiveOrders = true;
                }
                if (targetTab == "migration" || targetTab == "both")
                {
                    needRefreshMigrationOrders = true;
                }
            }
            
            toRemove.append(it.key());
        }
    }
    
    for (const QString &hash : toRemove)
    {
        qDebug() << "[DapModuleSrvDex] Removed pending order:" << hash;
        m_pendingOrders.remove(hash);
    }
    
    if (!toRemove.isEmpty() || !currentQueueHashes.isEmpty() || pendingChanged)
    {
        syncPendingOrdersToWorker();
        emit pendingOrdersChanged();
    }
    
    // Refresh data from node after transactions completed
    if (needRefreshActiveOrders && !m_currentMyOrdersAddress.isEmpty())
    {
        qDebug() << "[DapModuleSrvDex] Refreshing active orders after queue update";
        requestMyOrders(m_currentMyOrdersAddress);
    }
    
    if (needRefreshMigrationOrders && !m_currentMyOrdersAddress.isEmpty())
    {
        qDebug() << "[DapModuleSrvDex] Refreshing migration orders after queue update";
        requestMigrationOrders(m_currentMyOrdersAddress);
    }
}

void DapModuleSrvDex::addPendingOrder(const QString &queueHash, const QString &status,
                                       const QString &orderHash,
                                       const QString &tokenSell, const QString &tokenBuy,
                                       const QString &amount, const QString &rate,
                                       const QString &side)
{
    PendingOrderInfo info;
    info.queueHash = queueHash;
    info.orderHash = orderHash;
    info.status = status;
    info.tokenSell = tokenSell;
    info.tokenBuy = tokenBuy;
    info.amount = amount;
    info.rate = rate;
    info.side = side;
    info.timestamp = QDateTime::currentSecsSinceEpoch();
    
    m_pendingOrders.insert(queueHash, info);
    syncPendingOrdersToWorker();
    emit pendingOrdersChanged();
}

void DapModuleSrvDex::removePendingOrder(const QString &queueHash)
{
    if (m_pendingOrders.remove(queueHash) > 0)
    {
        syncPendingOrdersToWorker();
        emit pendingOrdersChanged();
    }
}

void DapModuleSrvDex::cleanupConfirmedPendingOrders()
{
    if (!m_ordersWorker)
    {
        return;
    }

    // Build set of current order hashes from fresh data
    const auto &freshOrders = m_ordersWorker->myOrdersRaw();
    QSet<QString> currentOrderHashes;
    for (const auto &order : freshOrders)
    {
        currentOrderHashes.insert(order.hash);
    }

    // Remove "removing_done" entries whose orders are no longer in the order list
    // or that have been stuck for too long (safety timeout)
    const qint64 now = QDateTime::currentSecsSinceEpoch();
    constexpr qint64 SAFETY_TIMEOUT_SEC = 120;

    QStringList toRemove;
    for (auto it = m_pendingOrders.begin(); it != m_pendingOrders.end(); ++it)
    {
        if (it.value().status != "removing_done")
        {
            continue;
        }

        bool orderGone = !it.value().orderHash.isEmpty() &&
                         !currentOrderHashes.contains(it.value().orderHash);
        bool timedOut  = (now - it.value().timestamp) > SAFETY_TIMEOUT_SEC;

        if (orderGone || timedOut)
        {
            qDebug() << "[DapModuleSrvDex] Cleaning up pending:"
                     << it.key() << "orderHash:" << it.value().orderHash
                     << (orderGone ? "confirmed_removed" : "timed_out");
            toRemove.append(it.key());
        }
    }

    if (!toRemove.isEmpty())
    {
        for (const QString &key : toRemove)
        {
            m_pendingOrders.remove(key);
        }
        syncPendingOrdersToWorker();
        emit pendingOrdersChanged();
    }
}

void DapModuleSrvDex::syncPendingOrdersToWorker()
{
    if (!m_ordersWorker)
    {
        return;
    }
    
    // Filter pending orders by current wallet address
    QList<PendingOrderInfo> pendingList;
    if (!m_currentMyOrdersAddress.isEmpty())
    {
        for (const auto &info : m_pendingOrders)
        {
            if (info.walletAddress == m_currentMyOrdersAddress)
            {
                pendingList.append(info);
            }
        }
    }

    m_ordersWorker->updatePendingOrders(pendingList);
}

QVariantList DapModuleSrvDex::getPendingOrders() const
{
    QVariantList result;
    for (auto it = m_pendingOrders.begin(); it != m_pendingOrders.end(); ++it)
    {
        QVariantMap order;
        order["queueHash"] = it->queueHash;
        order["orderHash"] = it->orderHash;
        order["status"] = it->status;
        order["tokenSell"] = it->tokenSell;
        order["tokenBuy"] = it->tokenBuy;
        order["amount"] = it->amount;
        order["rate"] = it->rate;
        order["side"] = it->side;
        order["timestamp"] = it->timestamp;
        result.append(order);
    }
    return result;
}

QString DapModuleSrvDex::getPendingStatus(const QString &orderHash) const
{
    for (auto it = m_pendingOrders.begin(); it != m_pendingOrders.end(); ++it)
    {
        if (it->orderHash == orderHash)
        {
            return it->status;
        }
    }
    return QString();
}

bool DapModuleSrvDex::hasPendingOrders() const
{
    return !m_pendingOrders.isEmpty();
}










