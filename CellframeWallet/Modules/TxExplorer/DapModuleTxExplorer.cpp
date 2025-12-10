#include "DapModuleTxExplorer.h"
#include "DapCoin.h"
#include "DataManager/DapDataManager.h"
#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlContext>
#include <QTimer>

#include <QDebug>
#include "handlers/Factory/DapTaskRunner.h"

DapModuleTxExplorer::DapModuleTxExplorer(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_timerHistoryUpdate(new QTimer(this))
    , m_alarmHistoryRequest(new QTimer(this))
    , m_historyProxyModel(new DapHistoryProxyModel())
    , m_historyModel(new DapGenericModel<HistoryItem>())
    , m_walletRetryTimer(new QTimer(this))
{
    m_historyProxyModel->setSourceModel(m_historyModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty( "modelHistory", m_historyProxyModel);

    initOptimizedComponents();
    
    m_walletRetryTimer->setSingleShot(true);
    connect(m_walletRetryTimer, &QTimer::timeout, this, [this]() {
        if (m_pendingWalletName.isEmpty())
        {
            return;
        }
        onWalletChanged(m_pendingWalletName);
    });

    connect(m_modulesCtrl, &DapModulesController::initDone, this, [this]() {
        qDebug() << "[DapModuleTxExplorer] initDone";
        initConnect();
        
        m_useOptimizedLoading = true;
        m_isModuleInitialized = true;
        loadInitialHistory(false);
    });

    auto walletManager = getWalletManager();
    
    connect(walletManager, &DapWalletsManager::currentWalletChanged, this, [this]() {
        QString newWalletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
        onWalletChanged(newWalletName);
    });
    
    connect(m_historyProxyModel, &DapHistoryProxyModel::sigUpdatedFiltrNetwork, this, &DapModuleTxExplorer::slotFiltrNetworkAccept);

    connect(m_modulesCtrl, &DapModulesController::sigNodeModeChagned, this, [this] ()
    {
        // When node mode changes, clear ALL data (including cache)
        m_listsWallets.clear();
        if (m_cache)
        {
            m_cache->clearAll();
        }
        cleareData();
    });
}

void DapModuleTxExplorer::initConnect()
{
    auto *networkManager = s_serviceCtrl->getDataManager()->getNetworkManager();
    connect(networkManager, &DapNetworksManagerBase::deleteNetworksSignal, this,
            &DapModuleTxExplorer::deleteNetworksSlot);

    connect(m_modulesCtrl, &DapModulesController::nodeWorkingChanged, this,
            [this]() {
                if (!m_modulesCtrl->isNodeWorking()) {
                    this->cleareData();
                }
            });
    connect(m_timerHistoryUpdate, &QTimer::timeout, this, &DapModuleTxExplorer::slotHistoryUpdate, Qt::QueuedConnection);
    connect(m_alarmHistoryRequest, &QTimer::timeout, this, [this]{
        qWarning() << "[DapModuleTxExplorer] ALARM TIMEOUT";
        m_timerHistoryUpdate->start(TIME_OUT_HISTORY_UPDATE);
        m_alarmHistoryRequest->stop();
        
        if (m_useOptimizedLoading && m_requestQueue)
        {
            qDebug() << "[TxOpt] ALARM TIMEOUT -> refreshHistory (optimized)";
            refreshHistory();
        }
        else
        {
            updateHistory();
        }
    });
    auto walletManager = getWalletManager();
    connect(walletManager, &DapWalletsManager::walletInfoChanged, this, &DapModuleTxExplorer::walletInfoChangedSlot);

    connect(walletManager, &DapWalletsManager::walletStatusChanged, this, [this] (const QString& walletName)
            {
                auto walletManager = getWalletManager();
                QString currentWallet = walletManager->getCurrentWallet().second;
                if(walletName != currentWallet)
                {
                    return;
                }
                QString status = walletManager->getCurrentWalletInfo().status;
                if(status == Dap::WalletStatus::NON_ACTIVE_KEY || status == Dap::WalletStatus::INVALID_KEY)
                {
                    m_historyModel->clear();
                }
                else
                {
                    updateModelBySaves();
                }
            });

    DapTransactionQueueController *controller = DapTransactionQueueController::getTransactionController();
    connect(controller, &DapTransactionQueueController::queueUpdated, this,
            [this] (const QString& addr)
            {
                DapTransactionQueueController *controller =
                    DapTransactionQueueController::getTransactionController();
                if(!controller)
                {
                    return;
                }

                auto* walletManager = s_serviceCtrl->getDataManager()->getWalletManager();
                if(!walletManager)
                {
                    return;
                }

                isSendReqeust = false;
                QString walletUpdated = walletManager->getWalletNameByAddr(addr);
                if(walletUpdated.isEmpty())
                {
                    return;
                }
                QString currentWallet = walletManager->getCurrentWallet().second;
                if(currentWallet.isEmpty())
                {
                    return;
                }
                if(currentWallet != walletUpdated)
                {
                    return;
                }
                updateModel(currentWallet);
                // updateHistory();
            });
}

void DapModuleTxExplorer::slotUpdateData()
{
    m_historyModel->clear();
    m_listsWallets.clear();
    setStatusInit(false);
    isSendReqeust = false;
    updateHistory();
}

void DapModuleTxExplorer::setHistoryModel(const QVariant &rcvData)
{
    m_alarmHistoryRequest->stop();
    isSendReqeust = false;
    auto historyByte = rcvData.toByteArray();

    QJsonDocument doc = QJsonDocument::fromJson(historyByte);

    if (!doc.isObject())
        return;

    QJsonObject historyObject = doc.object();
    QString walletName = historyObject.value("walletName").toString();
    QString networkName = historyObject.value("networkName").toString();

    if (s_serviceCtrl->getDataManager()->getCurrentWallet().second != walletName)
    {
        return;
    }
    setDataIsLoad(true);

    auto &walletData = m_listsWallets[walletName];
    auto &networkByteArray = walletData.testCash[networkName];
    if (networkByteArray == historyByte)
    {
        if(!statusInit())
            setStatusInit(true);
        return;
    }
    networkByteArray = historyByte;

    QJsonArray historyArray = historyObject.value("history").toArray();

    HistoryList resultList;

    int historySize = historyArray.size();
    for (auto i = 0; i < historySize; i++)
    {
        if (i >= historyArray.size())
        {
            break;
        }
        resultList.append(std::move(getItemFromValue(historyArray.at(i).toObject())));
    }

    walletData.history[networkName] = std::move(resultList);
    updateModel(walletName);

    setStatusInit(true);

    emit updateHistoryModel();
    updateHistory();
}

void DapModuleTxExplorer::deleteNetworksSlot(const QStringList &list) 
{
    for (auto &item : m_listsWallets)
    {
        for (const auto &net : list)
        {
            item.history.remove(net);
            item.testCash.remove(net);
        }
    }
    updateModelBySaves();
}

void DapModuleTxExplorer::updateModel(const QString walletName) 
{
    DapModuleTxExplorer::HistoryList txList = getFullList(walletName);
    updateHistoryByQueue(txList, walletName);
    std::sort((txList).begin(), (txList).end(),
              [](const HistoryItem &a, const HistoryItem &b) {
                  return a.date_to_secs > b.date_to_secs;
              });
    m_historyModel->updateModel(txList);

    QString currentNet = s_serviceCtrl->getDataManager()->getCurrentNetwork();


    if (!m_listsWallets.value(walletName).history.value(currentNet).isEmpty() ||
        m_historyProxyModel->getNetworkFiltr() == "All") {
        setDataIsLoad(true);
    }
}

bool DapModuleTxExplorer::updateModelBySaves() 
{
    QString wallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (!wallet.isEmpty()) {
        if (m_listsWallets.value(wallet).history.isEmpty()) {
            return false;
        }

        auto walletInfo = s_serviceCtrl->getDataManager()->getWalletManager()->getCurrentWalletInfo();
        if(walletInfo.status == Dap::WalletStatus::NON_ACTIVE_KEY)
        {
            return true;
        }

        updateModel(wallet);

        return true;
    }
    return false;
}

void DapModuleTxExplorer::updateHistoryByQueue(HistoryList &txList, const QString &walletName)
{
    auto* walletManager = s_serviceCtrl->getDataManager()->getWalletManager();
    if(!walletManager)
    {
        return;
    }
    if(!walletManager->getWalletsInfo().contains(walletName))
    {
        return;
    }
    const auto& walletInfo = s_serviceCtrl->getDataManager()->getWalletManager()->getWalletInfo(walletName);
    QStringList addresses;
    for(const auto& netInfo: walletInfo.walletInfo)
    {
        if(!netInfo.address.isEmpty())
        {
            addresses.append(netInfo.address);
        }

    }
    if(addresses.isEmpty())
    {
        return;
    }
    DapTransactionQueueController *controller = DapTransactionQueueController::getTransactionController();
    if(!controller)
    {
        return;
    }
    for(const QString& addr: addresses)
    {
        QJsonArray queueArray = controller->getHistoryInfo(addr);
        for(const auto& itemValue: queueArray)
        {
            QJsonObject item = itemValue.toObject();
            txList.append(getItemFromValue(item));
        }
    }
}

HistoryItem DapModuleTxExplorer::getItemFromValue(const QJsonObject &value)
{
    HistoryItem itemHistory;
    itemHistory.value = value.value("value").toString();
    itemHistory.m_value = value.value("m_value").toString();
    itemHistory.m_token = value.value("m_token").toString();
    itemHistory.m_direction = value.value("m_direction").toString();
    itemHistory.x_value = value.value("x_value").toString();
    itemHistory.x_token = value.value("x_token").toString();
    itemHistory.x_direction = value.value("x_direction").toString();
    itemHistory.direction = value.value("direction").toString();
    itemHistory.token = value.value("token").toString();
    itemHistory.status = value.value("status").toString();
    itemHistory.address = value.value("address").toString();
    itemHistory.date_to_secs = value.value("date_to_secs").toString().toLongLong();
    itemHistory.date = value.value("date").toString();
    itemHistory.wallet_name = value.value("wallet_name").toString();
    itemHistory.network = value.value("network").toString();
    itemHistory.atom = value.value("atom").toString();
    itemHistory.tx_hash = value.value("tx_hash").toString();
    itemHistory.tx_status = value.value("tx_status").toString();
    itemHistory.queue_hash = value.value(Dap::KeysParam::HASH_QUEUE_KEY).toString();

    itemHistory.fee_token = value.value("fee_token").toString();
    itemHistory.fee_net = value.value("fee_net").toString();
    itemHistory.fee_validator = value.value("fee").toString();
    itemHistory.wallet_addr =
        value.value(Dap::JsonKeys::WALLET_ADDRESS).toString();

    Dap::Coin validatorFee(itemHistory.fee_validator);
    Dap::Coin networkFee(itemHistory.fee_net);
    Dap::Coin sumFee = validatorFee + networkFee;

    itemHistory.fee = sumFee.toCoinsString();

    QDateTime time = QDateTime::fromSecsSinceEpoch(itemHistory.date_to_secs);
    itemHistory.time = time.toString("hh:mm:ss");
    return itemHistory;
}

DapModuleTxExplorer::HistoryList DapModuleTxExplorer::getFullList(const QString &walletName)
{
    HistoryList resultList;
    const auto &walletData = m_listsWallets.value(walletName);
    for (auto &netItem : walletData.history)
    {
        for (const auto &item : netItem)
        {
            resultList.append(item);
        }
    }

    return std::move(resultList);
}

void DapModuleTxExplorer::cleareData()
{
    slotDataIsLoadReset();
    m_lastWalletName.clear();
    m_lastNetworkName.clear();
    isSendReqeust = false;
    updateHistory();
    m_historyModel->clear();
    // m_historyProxyModel
    if (!updateModelBySaves()) {       
        setStatusInit(false);
    }
}

void DapModuleTxExplorer::slotDataIsLoadReset()
{
    const auto &walletInfo = getWalletManager()->getCurrentWalletInfo();
    bool isLoad = walletInfo.status == Dap::WalletStatus::NON_ACTIVE_KEY;
    setDataIsLoad(isLoad);
}

void DapModuleTxExplorer::slotFiltrNetworkAccept()
{
    const QString currentNet = s_serviceCtrl->getDataManager()->getCurrentNetwork();
    const QString currentWallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (!currentNet.isEmpty() && currentNet != "" &&
        !m_listsWallets.value(currentWallet).history.value(currentNet).isEmpty()) {
        setDataIsLoad(true);
    }
}

void DapModuleTxExplorer::slotHistoryUpdate()
{
    if (m_useOptimizedLoading && m_requestQueue)
    {
        qDebug() << "[TxOpt] slotHistoryUpdate -> refreshHistory (optimized)";
        refreshHistory();
        return;
    }
    
    // Legacy fallback
    updateHistory();
}

void DapModuleTxExplorer::updateHistory()
{
    if (m_useOptimizedLoading && m_requestQueue)
    {
        qDebug() << "[DapModuleTxExplorer] updateHistory() skipped - using optimized loading";
        if (!m_requestQueue->isRunning())
        {
            refreshHistory();
        }
        return;
    }
    
    if (isSendReqeust)
    {
        return;
    }
    QString currantWalletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (m_lastWalletName != currantWalletName)
    {
        m_lastWalletName = currantWalletName;
    }
    if (m_lastWalletName.isEmpty())
    {
        return;
    }
    const auto &walletInfo = getWalletManager()->getWalletsInfo().value(m_lastWalletName);
    if (walletInfo.status == Dap::WalletStatus::NON_ACTIVE_KEY || walletInfo.walletInfo.isEmpty())
    {
        return;
    }
    QString network = getNewLastNetwork();
    if (network.isEmpty())
    {
        m_timerHistoryUpdate->start(TIME_OUT_HISTORY_UPDATE);
        qDebug() << QString("[DapModuleTxExplorer] The history survey for wallet %1 is completed").arg(m_lastWalletName);
        m_lastWalletName.clear();
        return;
    }

    QString walletAddr = walletInfo.walletInfo.value(network).address;
    if (walletAddr.isEmpty())
    {
        m_timerHistoryUpdate->start(TIME_OUT_HISTORY_UPDATE);
        qWarning() << QString("[DapModuleTxExplorer] Wallet address not found. wallet: %1 network: %2")
                          .arg(m_lastWalletName, network);
        return;
    }

    QString nodeMade = DapNodeMode::getNodeMode() == DapNodeMode::LOCAL
                           ? Dap::NodeMode::LOCAL_MODE
                           : Dap::NodeMode::REMOTE_MODE;

    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, network},
                           {Dap::KeysParam::WALLET_ADDRESS, walletAddr},
                           {Dap::KeysParam::WALLET_NAME, m_lastWalletName},
                           {Dap::KeysParam::NODE_MODE_KEY, nodeMade},
                           {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};


    DapTaskRunner::run("DapGetWalletHistoryCommand", request, this, &DapModuleTxExplorer::setHistoryModel);
    m_timerHistoryUpdate->stop();
    m_alarmHistoryRequest->start(TIME_OUT_ALARM_HISTORY);
    isSendReqeust = true;
}

void DapModuleTxExplorer::tryRemoveTransactions(const QVariant &transaction)
{
    QVariantMap request = transaction.toMap();
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    DapTaskRunner::run(
        "DapRemoveTransactionsQueueCommand", request,
        [this](const QVariant &rcvData) { emit transactionRemoved(rcvData); });
}

void DapModuleTxExplorer::walletInfoChangedSlot(const QString &walletName, const QString &networkName)
{
    auto walletManager = getWalletManager();
    if (walletManager->getCurrentWallet().second == walletName && !isSendReqeust)
    {
        updateHistory();
    }
}

QString DapModuleTxExplorer::getNewLastNetwork()
{
    const auto &walletInfo = getWalletManager()->getWalletsInfo().value(m_lastWalletName);
    auto netList = walletInfo.walletInfo.keys();
    if (m_lastNetworkName.isEmpty())
    {
        m_lastNetworkName.append(netList.first());
    }
    else
    {
        for (int i = 0; i < netList.size(); i++)
        {
            if (!m_lastNetworkName.contains(netList[i]) && !walletInfo.walletInfo[netList[i]].address.isEmpty())
            {
                m_lastNetworkName.append(netList[i]);
                break;
            }
            else if (i == netList.size() - 1)
            {
                m_lastNetworkName.clear();
            }
        }
    }
    return m_lastNetworkName.isEmpty() ? QString() : m_lastNetworkName.last();
}

DapWalletsManager *DapModuleTxExplorer::getWalletManager() const
{
    Q_ASSERT_X(s_serviceCtrl, "DapModuleWallet", "ModuleController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager(), "DapModuleWallet",
               "ManagerController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager()->getWalletManager(),
               "DapModuleWallet", "WalletManager not found");
    return s_serviceCtrl->getDataManager()->getWalletManager();
}

void DapModuleTxExplorer::initOptimizedComponents()
{
    // Initialize configuration
    m_config = new TxHistoryConfig(this);
    
    // Initialize transaction cache
    m_cache = new TransactionHistoryCache(this);
    connect(m_cache, &TransactionHistoryCache::cacheUpdated, this, [this](const QString &wallet, const QString &network) {
        qDebug() << QString("[DapModuleTxExplorer] Cache updated for %1/%2").arg(wallet, network);
    });
    
    // Initialize request queue
    m_requestQueue = new TransactionRequestQueue(this);
    connect(m_requestQueue, &TransactionRequestQueue::requestCompleted, 
            this, &DapModuleTxExplorer::onRequestCompleted);
    connect(m_requestQueue, &TransactionRequestQueue::requestFailed, 
            this, &DapModuleTxExplorer::onRequestFailed);
    connect(m_requestQueue, &TransactionRequestQueue::allRequestsCompleted, 
            this, &DapModuleTxExplorer::onAllRequestsCompleted);
    connect(m_requestQueue, &TransactionRequestQueue::progressChanged, 
            this, &DapModuleTxExplorer::historyLoadingProgress);
    
    qDebug() << "[DapModuleTxExplorer] Optimized components initialized";
}

void DapModuleTxExplorer::onWalletChanged(const QString &newWalletName)
{
    qDebug() << "[TxOpt] onWalletChanged called:" << newWalletName;
    
    if (!m_isModuleInitialized)
    {
        qDebug() << "[TxOpt] onWalletChanged skipped - module not initialized yet";
        return;
    }
    
    QString oldWalletName = m_lastWalletName;
    m_lastWalletName = newWalletName;
    m_lastNetworkName.clear();
    isSendReqeust = false;
    
    // Cancel all pending requests for old wallet
    // to avoid race condition during fast wallet switching
    if (m_requestQueue && !oldWalletName.isEmpty() && oldWalletName != newWalletName)
    {
        qDebug() << "[TxOpt] Cancelling pending requests for old wallet:" << oldWalletName;
        m_requestQueue->clearForWallet(oldWalletName);
    }
    
    // Check network availability - they may not be loaded yet
    QStringList networks = getActiveNetworks();
    
    // If wallet changed - reset retry state and stop pending timer
    if (m_pendingWalletName != newWalletName)
    {
        m_walletRetryCount = 0;
        m_pendingWalletName = newWalletName;
        if (m_walletRetryTimer->isActive())
        {
            m_walletRetryTimer->stop();
        }
    }
    
    if (networks.isEmpty())
    {
        // Protection from infinite recursion
        if (m_walletRetryCount >= MAX_WALLET_RETRIES)
        {
            qWarning() << "[TxOpt] Networks still not available after" << MAX_WALLET_RETRIES << "retries, giving up";
            m_walletRetryCount = 0;
            m_pendingWalletName.clear();
            return;
        }
        
        // Networks not loaded yet - defer loading
        m_walletRetryCount++;
        qDebug() << "[TxOpt] Networks not ready yet, retry" << m_walletRetryCount << "/" << MAX_WALLET_RETRIES;
        
        // Use member timer - automatically cancelled on object deletion
        // and when switching to another wallet
        m_walletRetryTimer->start(WALLET_RETRY_INTERVAL_MS);
        return;
    }
    
    // Networks loaded - reset retry state
    m_walletRetryCount = 0;
    m_pendingWalletName.clear();
    if (m_walletRetryTimer->isActive())
    {
        m_walletRetryTimer->stop();
    }
    
    qDebug() << "[TxOpt] Networks available:" << networks;
    
    // If cached data exists - show it and request only new transactions
    if (m_cache && m_cache->hasData(newWalletName))
    {
        qDebug() << "[TxOpt] Using cached data for wallet:" << newWalletName;
        updateModelFromCache(newWalletName);
        setStatusInit(true);
        
        // Refresh only new transactions
        refreshHistory();
    }
    else
    {
        // No cache - need FULL load, not refresh!
        qDebug() << "[TxOpt] No cache for wallet, doing initial load:" << newWalletName;
        m_historyModel->clear();
        setStatusInit(false);
        
        // Load initial set of transactions (not 5-15 via refresh)
        loadInitialHistory(false);
    }
}

void DapModuleTxExplorer::loadInitialHistory(bool isTxExplorer)
{
    if (!m_config || !m_cache || !m_requestQueue)
    {
        qWarning() << "[DapModuleTxExplorer] Optimized components not initialized";
        return;
    }
    
    // Enable optimized loading
    m_useOptimizedLoading = true;
    
    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (walletName.isEmpty())
    {
        qDebug() << "[TxOpt] loadInitialHistory skipped - no wallet selected";
        return;
    }
    
    QStringList networks = getActiveNetworks();
    
    // Protection: Don't load if networks not ready yet
    if (networks.isEmpty())
    {
        qDebug() << "[TxOpt] loadInitialHistory skipped - no networks available yet for wallet:" << walletName;
        return;
    }
    
    // Protection: Don't add duplicate requests
    if (m_requestQueue->hasRequestsForWallet(walletName))
    {
        qDebug() << "[TxOpt] loadInitialHistory skipped - requests already pending for wallet:" << walletName;
        return;
    }
    
    emit historyLoadingStarted();
    
    int limit = m_config->getLimitForContext(isVerticalMode(), isTxExplorer);
    
    qDebug() << "[TxOpt] loadInitialHistory called for wallet:" << walletName;
    qDebug() << "[TxOpt] loadInitialHistory limit:" << limit << "networks:" << networks;
    
    // Get wallet address
    const auto &walletInfo = getWalletManager()->getWalletsInfo().value(walletName);
    
    // Add requests for each network (SEQUENTIALLY)
    for (const QString &network : networks)
    {
        QString walletAddr = walletInfo.walletInfo.value(network).address;
        if (walletAddr.isEmpty())
        {
            continue;
        }
        
        TransactionRequestQueue::RequestParams params;
        params.walletName = walletName;
        params.walletAddress = walletAddr;
        params.networkName = network;
        params.limit = limit;
        params.offset = 0;
        params.isRefresh = false;
        
        m_requestQueue->enqueue(params, TransactionRequestQueue::Priority::Normal);
    }
    
    m_isInitialLoadDone = true;
}

void DapModuleTxExplorer::loadMoreHistory()
{
    qDebug() << "[TxOpt] loadMoreHistory() called";
    
    if (!m_config || !m_cache || !m_requestQueue)
    {
        qWarning() << "[TxOpt] loadMoreHistory: components not initialized";
        return;
    }
    
    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (walletName.isEmpty())
    {
        qWarning() << "[TxOpt] loadMoreHistory: no wallet selected";
        return;
    }
    
    int batchSize = m_config->txExplorerBatchSize();
    QStringList networks = getActiveNetworks();
    const auto &walletInfo = getWalletManager()->getWalletsInfo().value(walletName);
    
    qDebug() << QString("[TxOpt] loadMoreHistory: wallet=%1, batchSize=%2, networks=%3")
                    .arg(walletName)
                    .arg(batchSize)
                    .arg(networks.join(", "));
    
    emit historyLoadingStarted();
    
    int requestsAdded = 0;
    for (const QString &network : networks)
    {
        int currentOffset = m_cache->loadedCount(walletName, network);
        bool hasMore = m_cache->hasMoreData(walletName, network);
        
        qDebug() << QString("[TxOpt] loadMoreHistory: network=%1, currentOffset=%2, hasMore=%3")
                        .arg(network)
                        .arg(currentOffset)
                        .arg(hasMore);
        
        if (!hasMore)
        {
            qDebug() << "[TxOpt] loadMoreHistory: no more data for" << network;
            continue;
        }
        
        QString walletAddr = walletInfo.walletInfo.value(network).address;
        if (walletAddr.isEmpty())
        {
            qWarning() << "[TxOpt] loadMoreHistory: no address for" << network;
            continue;
        }
        
        TransactionRequestQueue::RequestParams params;
        params.walletName = walletName;
        params.walletAddress = walletAddr;
        params.networkName = network;
        params.limit = batchSize;
        params.offset = currentOffset;
        params.isRefresh = false;
        
        qDebug() << QString("[TxOpt] loadMoreHistory: enqueueing request for %1 with offset=%2, limit=%3")
                        .arg(network)
                        .arg(currentOffset)
                        .arg(batchSize);
        
        m_requestQueue->enqueue(params, TransactionRequestQueue::Priority::Low);
        requestsAdded++;
    }
    
    qDebug() << "[TxOpt] loadMoreHistory: added" << requestsAdded << "requests to queue";
}

void DapModuleTxExplorer::refreshHistory()
{
    if (!m_config || !m_cache || !m_requestQueue)
    {
        // Fallback to old method only if components not initialized
        qWarning() << "[DapModuleTxExplorer] Optimized components not initialized, using legacy updateHistory()";
        updateHistory();
        return;
    }
    
    // Enable optimized loading
    m_useOptimizedLoading = true;
    
    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (walletName.isEmpty())
    {
        return;
    }
    
    QStringList networks = getActiveNetworks();
    
    // Protection: Don't add requests if networks not loaded yet
    if (networks.isEmpty())
    {
        qDebug() << "[TxOpt] refreshHistory skipped - no networks available yet";
        return;
    }
    
    // Protection: Don't add duplicate requests if already pending for this wallet
    if (m_requestQueue->hasRequestsForWallet(walletName))
    {
        qDebug() << "[TxOpt] refreshHistory skipped - requests already pending for wallet:" << walletName;
        return;
    }
    
    int refreshLimit = m_config->refreshLimit();
    const auto &walletInfo = getWalletManager()->getWalletsInfo().value(walletName);
    
    qDebug() << "[TxOpt] refreshHistory called for wallet:" << walletName;
    qDebug() << "[TxOpt] refreshHistory limit:" << refreshLimit << "networks:" << networks;
    
    for (const QString &network : networks)
    {
        QString walletAddr = walletInfo.walletInfo.value(network).address;
        if (walletAddr.isEmpty())
        {
            continue;
        }
        
        TransactionRequestQueue::RequestParams params;
        params.walletName = walletName;
        params.walletAddress = walletAddr;
        params.networkName = network;
        params.limit = refreshLimit;
        params.offset = 0;
        params.isRefresh = true;
        
        m_requestQueue->enqueue(params, TransactionRequestQueue::Priority::High);
    }
}

void DapModuleTxExplorer::onRequestCompleted(const TransactionRequestQueue::RequestParams &params,
                                              const QVariant &data)
{
    qDebug() << "[TxOpt] onRequestCompleted for" << params.walletName << "/" << params.networkName;
    
    QString currentWallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (params.walletName != currentWallet && params.walletName != m_lastWalletName)
    {
        qDebug() << "[TxOpt] onRequestCompleted IGNORED - wallet changed during request."
                 << "Request wallet:" << params.walletName 
                 << "Current wallet:" << currentWallet;
        // Still save to cache for future use, but don't update UI
        // Continue execution only for caching
    }
    
    QByteArray historyByte = data.toByteArray();
    QJsonDocument doc = QJsonDocument::fromJson(historyByte);
    
    if (!doc.isObject())
    {
        qWarning() << "[TxOpt] Invalid JSON response for" << params.networkName;
        qWarning() << "[TxOpt] Full response:" << historyByte;
        return;
    }
    
    QJsonObject historyObject = doc.object();
    
    // Validation: Check that response matches request
    QString responseWallet = historyObject.value("walletName").toString();
    QString responseNetwork = historyObject.value("networkName").toString();
    
    if (!responseWallet.isEmpty() && responseWallet != params.walletName)
    {
        qWarning() << "[TxOpt] Response wallet mismatch! Expected:" << params.walletName 
                   << "Got:" << responseWallet << "- IGNORING";
        return;
    }
    
    if (!responseNetwork.isEmpty() && responseNetwork != params.networkName)
    {
        qWarning() << "[TxOpt] Response network mismatch! Expected:" << params.networkName 
                   << "Got:" << responseNetwork << "- IGNORING";
        return;
    }
    
    QJsonArray historyArray = historyObject.value("history").toArray();
    
    HistoryList resultList;
    for (int i = 0; i < historyArray.size(); ++i)
    {
        QJsonObject itemObj = historyArray.at(i).toObject();
        HistoryItem parsedItem = getItemFromValue(itemObj);
        resultList.append(parsedItem);
    }
    
    qDebug() << QString("[TxOpt] Received %1 transactions for %2/%3 (offset=%4, isRefresh=%5)")
                    .arg(resultList.size())
                    .arg(params.walletName, params.networkName)
                    .arg(params.offset)
                    .arg(params.isRefresh);
    
    // Update cache with correct merge mode
    if (m_cache)
    {
        TransactionHistoryCache::MergeMode mode;
        
        if (params.offset > 0)
        {
            // Pagination - append to end (older transactions)
            mode = TransactionHistoryCache::MergeMode::Append;
        }
        else if (params.isRefresh)
        {
            // Refresh - prepend to beginning (new transactions)
            mode = TransactionHistoryCache::MergeMode::Prepend;
        }
        else
        {
            // Initial load - replace
            mode = TransactionHistoryCache::MergeMode::Replace;
        }
        
        m_cache->setTransactions(params.walletName, params.networkName, resultList, mode);
        
        // If received less than requested - reached end (only for pagination)
        if (!params.isRefresh && resultList.size() < params.limit)
        {
            m_cache->setEndReached(params.walletName, params.networkName, true);
        }
        
        // Update hash for change detection
        m_cache->setRawDataHash(params.walletName, params.networkName, historyByte);
    }
    
    // Also update legacy cache for backward compatibility
    auto &walletData = m_listsWallets[params.walletName];
    walletData.testCash[params.networkName] = historyByte;
    
    // For legacy cache: merge on refresh, otherwise replace
    if (params.isRefresh && !walletData.history[params.networkName].isEmpty())
    {
        // Add new transactions to beginning of legacy list
        QSet<QString> existingHashes;
        for (const auto &tx : walletData.history[params.networkName])
        {
            existingHashes.insert(tx.tx_hash);
        }
        
        HistoryList mergedList;
        for (const auto &tx : resultList)
        {
            if (!existingHashes.contains(tx.tx_hash))
            {
                mergedList.append(tx);
            }
        }
        mergedList.append(walletData.history[params.networkName]);
        walletData.history[params.networkName] = mergedList;
    }
    else
    {
        walletData.history[params.networkName] = resultList;
    }
    
    // Update model if this is current wallet
    // (use currentWallet declared at function start)
    if (params.walletName == currentWallet)
    {
        updateModelFromCache(params.walletName);
    }
}

void DapModuleTxExplorer::onRequestFailed(const TransactionRequestQueue::RequestParams &params,
                                           const QString &error)
{
    qWarning() << QString("[DapModuleTxExplorer] Request failed for %1/%2: %3")
                      .arg(params.walletName, params.networkName, error);
}

void DapModuleTxExplorer::onAllRequestsCompleted()
{
    qDebug() << "[DapModuleTxExplorer] All history requests completed";
    
    setStatusInit(true);
    setDataIsLoad(true);
    emit historyLoadingFinished();
    emit updateHistoryModel();
    
    // Start update timer
    m_timerHistoryUpdate->start(TIME_OUT_HISTORY_UPDATE);
}

void DapModuleTxExplorer::updateModelFromCache(const QString &walletName)
{
    qDebug() << "[TxOpt] updateModelFromCache called for wallet:" << walletName;
    
    if (!m_cache)
    {
        qWarning() << "[TxOpt] updateModelFromCache: cache is null!";
        return;
    }
    
    HistoryList allTransactions = m_cache->getAllTransactionsForWallet(walletName);
    
    qDebug() << "[TxOpt] updateModelFromCache: got" << allTransactions.size() << "transactions from cache";
    
    // Log first 3 transactions from cache
    for (int i = 0; i < qMin(3, allTransactions.size()); ++i)
    {
        qDebug() << "[TxOpt] Cache item" << i << "value:" << allTransactions[i].value
                 << "token:" << allTransactions[i].token
                 << "tx_hash:" << allTransactions[i].tx_hash;
    }
    
    // Sort by date (newest first)
    std::sort(allTransactions.begin(), allTransactions.end(),
              [](const HistoryItem &a, const HistoryItem &b) {
                  return a.date_to_secs > b.date_to_secs;
              });
    
    // Update transaction queue
    updateHistoryByQueue(allTransactions, walletName);
    
    m_historyModel->updateModel(allTransactions);
    setDataIsLoad(true);
    
    qDebug() << "[TxOpt] updateModelFromCache finished";
}

QStringList DapModuleTxExplorer::getActiveNetworks() const
{
    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (walletName.isEmpty())
    {
        return {};
    }
    
    const auto &walletInfo = getWalletManager()->getWalletsInfo().value(walletName);
    return walletInfo.walletInfo.keys();
}

bool DapModuleTxExplorer::isVerticalMode() const
{
    // TODO: Get from QML or application settings
    // For now return false (horizontal mode)
    return false;
}
