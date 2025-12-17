#include "DapModuleTxExplorer.h"
#include "DapCoin.h"
#include "DataManager/DapDataManager.h"
#include "ConfigData/ConfigDataManger.h"
#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlContext>
#include <QTimer>
#include <QPointer>
#include <QDebug>
#include "handlers/Factory/DapTaskRunner.h"
#include "Helpers/CommandKeys.h"
#include "node_globals/NodeGlobals.h"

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
        
        m_isModuleInitialized = true;
        
        QTimer::singleShot(100, this, [this]() {
            QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
            if (!walletName.isEmpty())
            {
                bool isTxExplorer = m_historyProxyModel ? !m_historyProxyModel->isLastActions() : false;
                qDebug() << "[TxOpt] initDone -> deferred loadInitialHistory, context:" << (isTxExplorer ? "TxExplorer" : "LastActions");
                loadInitialHistory(isTxExplorer);
            }
        });
    });

    auto walletManager = getWalletManager();
    
    connect(walletManager, &DapWalletsManager::currentWalletChanged, this, [this]() {
        QString newWalletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
        onWalletChanged(newWalletName);
    });
    
    connect(m_historyProxyModel, &DapHistoryProxyModel::sigUpdatedFiltrNetwork, this, &DapModuleTxExplorer::slotFiltrNetworkAccept);

    connect(m_modulesCtrl, &DapModulesController::sigNodeModeChagned, this, [this] ()
    {
        m_listsWallets.clear();
        if (m_cache)
        {
            m_cache->cancelRequests();
            m_cache->clearAll();
        }
        m_loadingWalletName.clear();
        m_isInitialLoadDone = false;
        m_isBackgroundPagination = false;
        m_autoPaginationCount = 0;
        m_lastLoadedCount = 0;
        cleareData();
    });
}

DapModuleTxExplorer::~DapModuleTxExplorer()
{
    qDebug() << "[DapModuleTxExplorer] Destructor called - preparing shutdown";
    
    // Prevent callbacks from being delivered during destruction.
    if (m_cache)
    {
        m_cache->prepareForShutdown();
        disconnect(m_cache, nullptr, this, nullptr);
        qDebug() << "[DapModuleTxExplorer] Cache shutdown prepared";
    }
    
    if (m_timerHistoryUpdate)
    {
        m_timerHistoryUpdate->stop();
    }
    if (m_alarmHistoryRequest)
    {
        m_alarmHistoryRequest->stop();
    }
    if (m_walletRetryTimer)
    {
        m_walletRetryTimer->stop();
    }
    
    qDebug() << "[DapModuleTxExplorer] Destructor completed";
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
        
        if (m_cache)
        {
            if (!m_isInitialLoadDone)
            {
                bool isTxExplorer = m_historyProxyModel ? !m_historyProxyModel->isLastActions() : false;
                qDebug() << "[TxOpt] ALARM TIMEOUT -> loadInitialHistory (initial not done), context:" << (isTxExplorer ? "TxExplorer" : "LastActions");
                loadInitialHistory(isTxExplorer);
            }
            else
            {
                qDebug() << "[TxOpt] ALARM TIMEOUT -> refreshHistory";
                refreshHistory();
            }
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
    
    updateModelIncremental(txList);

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
    
    // Build set of existing tx hashes to prevent duplicates
    QSet<QString> existingHashes;
    for (const auto &tx : txList)
    {
        if (!tx.tx_hash.isEmpty())
        {
            existingHashes.insert(tx.tx_hash);
        }
    }
    
    for(const QString& addr: addresses)
    {
        QJsonArray queueArray = controller->getHistoryInfo(addr);
        for(const auto& itemValue: queueArray)
        {
            QJsonObject item = itemValue.toObject();
            QString txHash = item.value("tx_hash").toString();
            
            // Skip if transaction already exists in cache (was confirmed)
            if (!txHash.isEmpty() && existingHashes.contains(txHash))
            {
                qDebug() << "[TxOpt] Skipping duplicate pending tx:" << txHash;
                continue;
            }
            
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
    // All loading now goes through cache via updateHistory()
    updateHistory();
}

void DapModuleTxExplorer::updateHistory()
{
    // All history loading now goes through cache API
    if (!m_cache)
    {
        qWarning() << "[DapModuleTxExplorer] updateHistory() called but cache not initialized";
        return;
    }
    
    qDebug() << "[DapModuleTxExplorer] updateHistory() using cache API";
    
    if (m_cache->isLoading())
    {
        qDebug() << "[DapModuleTxExplorer] updateHistory() skipped - loading in progress";
        return;
    }
    
    // Check if initial load was done - if not, do full load instead of refresh
    if (!m_isInitialLoadDone)
    {
        bool isTxExplorer = m_historyProxyModel ? !m_historyProxyModel->isLastActions() : false;
        qDebug() << "[TxOpt] Initial load not done yet, context:" << (isTxExplorer ? "TxExplorer" : "LastActions");
        loadInitialHistory(isTxExplorer);
    }
    else
    {
        refreshHistory();
    }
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
    m_config = new TxHistoryConfig(this);
    
    m_cache = new TransactionHistoryCache(this);
    
    // Configure cache request executor (DI - generic task runner)
    m_cache->setRequestExecutor([this](const QString &taskName,
                                       const QVariantMap &request,
                                       std::function<void(const QVariant &)> callback) {
        QVariantMap fullRequest = request;
        fullRequest[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
        
        QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::LOCAL
                               ? Dap::NodeMode::LOCAL_MODE
                               : Dap::NodeMode::REMOTE_MODE;
        fullRequest[Dap::KeysParam::NODE_MODE_KEY] = nodeMode;
        
        if (request.contains("networkName")) {
            fullRequest[Dap::KeysParam::NETWORK_NAME] = request["networkName"];
            fullRequest.remove("networkName");
        }
        if (request.contains("walletAddress")) {
            fullRequest[Dap::KeysParam::WALLET_ADDRESS] = request["walletAddress"];
            fullRequest.remove("walletAddress");
        }
        if (request.contains("walletName")) {
            fullRequest[Dap::KeysParam::WALLET_NAME] = request["walletName"];
            fullRequest.remove("walletName");
        }
        if (request.contains("limit")) {
            fullRequest[Dap::KeysParam::LIMIT] = request["limit"];
            fullRequest.remove("limit");
        }
        if (request.contains("offset")) {
            fullRequest[Dap::KeysParam::OFFSET] = request["offset"];
            fullRequest.remove("offset");
        }
        
        DapTaskRunner::run(taskName, fullRequest, callback);
    });
    
    // Connect cache signals
    connectCacheSignals();
    
    qDebug() << "[DapModuleTxExplorer] Optimized components initialized (cache API only)";
}

void DapModuleTxExplorer::connectCacheSignals()
{
    if (!m_cache)
    {
        return;
    }
    
    connect(m_cache, &TransactionHistoryCache::historyUpdated,
            this, &DapModuleTxExplorer::onCacheHistoryUpdated);
    connect(m_cache, &TransactionHistoryCache::networkRequestFinished,
            this, &DapModuleTxExplorer::onCacheNetworkRequestFinished);
    connect(m_cache, &TransactionHistoryCache::allRequestsCompleted,
            this, &DapModuleTxExplorer::onCacheAllRequestsCompleted);
    connect(m_cache, &TransactionHistoryCache::loadingChanged,
            this, &DapModuleTxExplorer::onCacheLoadingChanged);
    connect(m_cache, &TransactionHistoryCache::totalCountChanged,
            this, &DapModuleTxExplorer::onCacheTotalCountChanged);
    connect(m_cache, &TransactionHistoryCache::errorOccurred,
            this, &DapModuleTxExplorer::onCacheErrorOccurred);
    connect(m_cache, &TransactionHistoryCache::autoRefreshEnabledChanged,
            this, &DapModuleTxExplorer::autoRefreshEnabledChanged);
    
    qDebug() << "[DapModuleTxExplorer] Cache signals connected";
}

void DapModuleTxExplorer::setupCacheContext(const QString &walletName)
{
    if (!m_cache || walletName.isEmpty())
    {
        return;
    }
    
    QStringList networks = getActiveNetworks();
    const auto &walletInfo = getWalletManager()->getWalletsInfo().value(walletName);
    
    QList<TransactionHistoryCache::NetworkAddress> networkAddresses;
    for (const QString &network : networks)
    {
        QString addr = walletInfo.walletInfo.value(network).address;
        if (!addr.isEmpty())
        {
            TransactionHistoryCache::NetworkAddress na;
            na.networkName = network;
            na.walletAddress = addr;
            networkAddresses.append(na);
        }
    }
    
    m_cache->setActiveContext(walletName, networkAddresses);
    qDebug() << "[DapModuleTxExplorer] Cache context set:"
             << "wallet=" << walletName
             << "networks=" << networkAddresses.size();
}

// ==================== Cache Signal Handlers ====================

void DapModuleTxExplorer::onCacheHistoryUpdated(const QString &walletName)
{
    if (walletName != m_lastWalletName)
    {
        qDebug() << "[TxOpt] onCacheHistoryUpdated ignored - wrong wallet:" 
                 << walletName << "current:" << m_lastWalletName;
        return;
    }
    
    qDebug() << "[TxOpt] onCacheHistoryUpdated:" << walletName;
    updateModelFromCache(walletName);
    
    if (m_historyModel && m_historyModel->size() > 0)
    {
        scheduleFinishHistoryLoadingForWalletIfReady(walletName, false, "cacheHistoryUpdated");
    }
}

void DapModuleTxExplorer::onCacheNetworkRequestFinished(const QString &networkName, bool success)
{
    qDebug() << "[TxOpt] onCacheNetworkRequestFinished:" 
             << networkName << "success=" << success;
}

void DapModuleTxExplorer::onCacheAllRequestsCompleted()
{
    qDebug() << "[TxOpt] onCacheAllRequestsCompleted";
    
    if (!m_isInitialLoadDone)
    {
        setStatusInit(true);
        m_isInitialLoadDone = true;
    }
    
    emit historyLoadingFinished();
    
    QString activeWalletName = m_lastWalletName;
    if (!activeWalletName.isEmpty() && m_historyLoading)
    {
        bool cacheEmpty = !m_cache || !m_cache->hasData(activeWalletName);
        bool modelEmpty = !m_historyModel || m_historyModel->size() == 0;
        
        if (cacheEmpty && modelEmpty)
        {
            setHistoryEmptyConfirmedInternal(true, activeWalletName, "cacheAllRequestsCompleted.emptyConfirmed");
        }
        scheduleFinishHistoryLoadingForWalletIfReady(m_historyLoadingWalletName, true, "cacheAllRequestsCompleted");
    }
}

void DapModuleTxExplorer::onCacheLoadingChanged(bool loading)
{
    qDebug() << "[TxOpt] onCacheLoadingChanged:" << loading;
    
    if (loading)
    {
        emit historyLoadingStarted();
    }
}

void DapModuleTxExplorer::onCacheTotalCountChanged(int count)
{
    qDebug() << "[TxOpt] onCacheTotalCountChanged:" << count;
    emit historyTotalCountChanged(count);
}

void DapModuleTxExplorer::onCacheErrorOccurred(const QString &walletName, 
                                               const QString &networkName, 
                                               const QString &error)
{
    qWarning() << "[TxOpt] Cache error:" << walletName << "/" << networkName << ":" << error;
}

// ==================== New API Property Getters ====================

int DapModuleTxExplorer::historyTotalCount() const
{
    return m_cache ? m_cache->totalCount() : 0;
}

bool DapModuleTxExplorer::isAutoRefreshEnabled() const
{
    return m_cache ? m_cache->isAutoRefreshEnabled() : true;
}

void DapModuleTxExplorer::setAutoRefreshEnabled(bool enabled)
{
    if (m_cache)
    {
        m_cache->setAutoRefreshEnabled(enabled);
    }
}

void DapModuleTxExplorer::onWalletChanged(const QString &newWalletName)
{
    qDebug() << "[TxOpt] onWalletChanged called:" << newWalletName
             << "moduleInit:" << m_isModuleInitialized;

    if (newWalletName.isEmpty())
    {
        qWarning() << "[TxOpt] onWalletChanged ignored - empty wallet name";
        return;
    }
    beginHistoryLoadingForWallet(newWalletName);
    
    QString oldWalletName = m_lastWalletName;
    m_lastWalletName = newWalletName;
    m_lastNetworkName.clear();
    isSendReqeust = false;

    const QString dmWalletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    qDebug() << "[TxOpt] WalletChanged ctx:"
             << "old=" << oldWalletName
             << "new=" << newWalletName
             << "dataManager=" << dmWalletName
             << "cacheLoading=" << (m_cache ? m_cache->isLoading() : false);
    
    if (oldWalletName != newWalletName)
    {
        m_isInitialLoadDone = false;
        m_isBackgroundPagination = false;
        m_autoPaginationCount = 0;
        m_lastLoadedCount = 0;
        
        // Cancel pending requests for old wallet
        if (m_cache && !oldWalletName.isEmpty())
        {
            qDebug() << "[TxOpt] Cancelling pending requests for old wallet:" << oldWalletName;
            m_cache->cancelRequests();
            m_loadingWalletName.clear();
            m_walletChangeReloadCount = 0;
        }
        
        // Clear the model on wallet switch to force a full proxy remap for the new data set.
        if (m_historyModel && m_historyModel->size() > 0)
        {
            qDebug() << "[TxOpt] Clearing model for wallet switch, old size:" << m_historyModel->size();
            m_historyModel->clear();
            
            if (m_historyProxyModel)
            {
                m_historyProxyModel->resetAndInvalidate();
            }
        }
    }
    
    QStringList networks = getActiveNetworks();
    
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
        if (m_walletRetryCount >= MAX_WALLET_RETRIES)
        {
            qWarning() << "[TxOpt] Networks still not available after" << MAX_WALLET_RETRIES << "retries, giving up";
            m_walletRetryCount = 0;
            m_pendingWalletName.clear();
            return;
        }
        
        m_walletRetryCount++;
        qDebug() << "[TxOpt] Networks not ready yet, retry" << m_walletRetryCount << "/" << MAX_WALLET_RETRIES;
        
        m_walletRetryTimer->start(WALLET_RETRY_INTERVAL_MS);
        return;
    }
    
    m_walletRetryCount = 0;
    m_pendingWalletName.clear();
    if (m_walletRetryTimer->isActive())
    {
        m_walletRetryTimer->stop();
    }
    
    qDebug() << "[TxOpt] Networks available:" << networks;
    
    // Screen context is driven by QML (active tab), not by proxy filter state.
    const bool isTxExplorer = m_txExplorerActive;
    qDebug() << "[TxOpt] onWalletChanged screenCtx:"
             << "txExplorerActive=" << m_txExplorerActive
             << "chosen=" << (isTxExplorer ? "TX Explorer" : "Last Actions")
             << "proxyIsLastActions=" << (m_historyProxyModel ? m_historyProxyModel->isLastActions() : false);

    if (m_historyProxyModel)
    {
        const bool shouldBeLastActions = !isTxExplorer;
        if (m_historyProxyModel->isLastActions() != shouldBeLastActions)
        {
            qDebug() << "[TxOpt] onWalletChanged: aligning proxy mode to"
                     << (shouldBeLastActions ? "LastActions" : "TxExplorer");
            m_historyProxyModel->setLastActions(shouldBeLastActions);
            m_historyProxyModel->resetAndInvalidate();
            qDebug() << "[TxOpt] onWalletChanged: proxyIsLastActions(after)=" << m_historyProxyModel->isLastActions();
        }
    }
    
    if (m_cache && m_cache->hasData(newWalletName))
    {
        qDebug() << "[TxOpt] Using cached data for wallet:" << newWalletName;
        updateModelFromCache(newWalletName);
        setStatusInit(true);

        if (m_historyModel && m_historyModel->size() > 0)
        {
            scheduleFinishHistoryLoadingForWalletIfReady(newWalletName, false, "walletChanged.cacheApplied");
        }
        
        refreshHistoryForWallet(newWalletName);
    }
    else
    {
        qDebug() << "[TxOpt] No cache for wallet, doing initial load:" << newWalletName;
        m_historyModel->clear();
        setStatusInit(false);
        
        loadInitialHistoryForWallet(newWalletName, isTxExplorer);
    }
}

void DapModuleTxExplorer::beginHistoryLoadingForWallet(const QString &walletName)
{
    if (walletName.isEmpty())
    {
        return;
    }
    m_historyLoadingWalletName = walletName;
    setHistoryEmptyConfirmedInternal(false, walletName, "beginHistoryLoadingForWallet");
    setHistoryLoadingInternal(true, walletName);
}

void DapModuleTxExplorer::finishHistoryLoadingForWalletIfCurrent(const QString &walletName)
{
    if (walletName.isEmpty())
    {
        return;
    }
    if (m_historyLoadingWalletName != walletName)
    {
        return;
    }
    setHistoryLoadingInternal(false, walletName);
}

void DapModuleTxExplorer::scheduleFinishHistoryLoadingForWalletIfReady(const QString &walletName, bool allowEmpty, const char *reason)
{
    if (walletName.isEmpty())
    {
        return;
    }

    // Defer to the next event loop tick so QML can process model signals before hiding the overlay.
    QPointer<DapModuleTxExplorer> guard(this);
    QMetaObject::invokeMethod(this, [guard, walletName, allowEmpty, reason]() {
        if (!guard)
        {
            return;
        }

        const int proxyRows = guard->m_historyProxyModel ? guard->m_historyProxyModel->rowCount() : 0;
        const bool statusInitNow = guard->statusInit();

        if (proxyRows > 0 || allowEmpty)
        {
            guard->finishHistoryLoadingForWalletIfCurrent(walletName);
        }
    }, Qt::QueuedConnection);
}

void DapModuleTxExplorer::setHistoryLoadingInternal(bool loading, const QString &walletName)
{
    if (m_historyLoading == loading)
    {
        return;
    }
    m_historyLoading = loading;
    qDebug() << "[TxOpt] historyLoading changed:" << m_historyLoading << "wallet=" << walletName;
    emit historyLoadingChanged();
}

void DapModuleTxExplorer::setHistoryEmptyConfirmedInternal(bool confirmed, const QString &walletName, const char *reason)
{
    if (m_historyEmptyConfirmed == confirmed)
    {
        return;
    }
    m_historyEmptyConfirmed = confirmed;
    qDebug() << "[TxOpt] historyEmptyConfirmed changed:" << m_historyEmptyConfirmed
             << "wallet=" << walletName
             << "reason=" << (reason ? reason : "<none>");
    emit historyEmptyConfirmedChanged();
}

void DapModuleTxExplorer::setTxExplorerActive(bool active)
{
    if (m_txExplorerActive == active)
    {
        return;
    }
    m_txExplorerActive = active;
    qDebug() << "[TxOpt] txExplorerActive changed:" << m_txExplorerActive;
    emit txExplorerActiveChanged();
}

void DapModuleTxExplorer::loadInitialHistoryForWallet(const QString &walletName, bool isTxExplorer)
{
    qDebug() << "[TxOpt] loadInitialHistoryForWallet called:"
             << "walletName=" << walletName
             << "isTxExplorer=" << isTxExplorer
             << "moduleInit=" << m_isModuleInitialized
             << "dataManager=" << s_serviceCtrl->getDataManager()->getCurrentWallet().second;

    if (!m_config || !m_cache)
    {
        qWarning() << "[DapModuleTxExplorer] Optimized components not initialized";
        return;
    }

    if (walletName.isEmpty())
    {
        qDebug() << "[TxOpt] loadInitialHistoryForWallet skipped - empty walletName";
        return;
    }

    beginHistoryLoadingForWallet(walletName);

    QStringList networks = getActiveNetworks();
    qDebug() << "[TxOpt] loadInitialHistoryForWallet networks:" << networks;

    if (networks.isEmpty())
    {
        if (m_networkRetryCount >= MAX_NETWORK_RETRIES)
        {
            qWarning() << "[TxOpt] loadInitialHistoryForWallet gave up waiting for networks after"
                       << MAX_NETWORK_RETRIES << "retries";
            m_networkRetryCount = 0;
            return;
        }

        m_networkRetryCount++;
        qDebug() << "[TxOpt] loadInitialHistoryForWallet - networks not ready, retry"
                 << m_networkRetryCount << "/" << MAX_NETWORK_RETRIES;

        QPointer<DapModuleTxExplorer> guard(this);
        QTimer::singleShot(NETWORK_RETRY_INTERVAL_MS, this, [guard, walletName, isTxExplorer]() {
            if (guard)
            {
                qDebug() << "[TxOpt] Retry loadInitialHistoryForWallet after networks delay";
                guard->loadInitialHistoryForWallet(walletName, isTxExplorer);
            }
        });
        return;
    }

    m_networkRetryCount = 0;
    
    // Check if cache is already loading for this wallet
    if (m_cache->isLoading() && m_cache->activeWallet() == walletName)
    {
        qDebug() << "[TxOpt] loadInitialHistoryForWallet skipped - cache already loading for wallet:"
                 << walletName;
        return;
    }

    m_loadingWalletName = walletName;

    int limit = m_config->getLimitForContext(isVerticalMode(), isTxExplorer);

    qDebug() << "[TxOpt] loadInitialHistoryForWallet using new cache API:"
             << "wallet=" << walletName
             << "limit=" << limit
             << "networks=" << networks;

    // Setup cache context and request initial load
    setupCacheContext(walletName);
    m_cache->requestInitial(limit);
}

void DapModuleTxExplorer::loadInitialHistory(bool isTxExplorer)
{
    qDebug() << "[TxOpt] loadInitialHistory called, isTxExplorer:" << isTxExplorer 
             << "moduleInit:" << m_isModuleInitialized;
    
    if (!m_config || !m_cache)
    {
        qWarning() << "[DapModuleTxExplorer] Optimized components not initialized";
        return;
    }
    
    const QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    loadInitialHistoryForWallet(walletName, isTxExplorer);
}

void DapModuleTxExplorer::loadMoreHistory()
{
    qDebug() << "[TxOpt] loadMoreHistory() called";
    
    if (!m_config || !m_cache)
    {
        qWarning() << "[TxOpt] loadMoreHistory: components not initialized";
        return;
    }
    
    // Prevent duplicate requests while cache is loading
    if (m_cache->isLoading())
    {
        qDebug() << "[TxOpt] loadMoreHistory: cache already loading, skipping";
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
    
    qDebug() << QString("[TxOpt] loadMoreHistory using new cache API: wallet=%1, batchSize=%2, networks=%3")
                    .arg(walletName)
                    .arg(batchSize)
                    .arg(networks.join(", "));
    
    // Ensure cache context is set
    setupCacheContext(walletName);
    
    // Request more for each network that has more data
    for (const QString &network : networks)
    {
        bool hasMore = m_cache->hasMoreData(walletName, network);
        
        qDebug() << QString("[TxOpt] loadMoreHistory: network=%1, hasMore=%2")
                        .arg(network)
                        .arg(hasMore);
        
        if (hasMore)
        {
            m_cache->requestMore(network, batchSize);
            break; // Process one network at a time (sequential)
        }
    }
}

void DapModuleTxExplorer::refreshHistory()
{
    const QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    refreshHistoryForWallet(walletName);
}

void DapModuleTxExplorer::refreshHistoryForWallet(const QString &walletName)
{
    qDebug() << "[TxOpt] refreshHistoryForWallet called:"
             << "walletName=" << walletName
             << "dataManager=" << s_serviceCtrl->getDataManager()->getCurrentWallet().second;

    if (!m_config || !m_cache)
    {
        // Fallback to old method only if components not initialized
        qWarning() << "[DapModuleTxExplorer] Optimized components not initialized, using legacy updateHistory()";
        updateHistory();
        return;
    }

    if (walletName.isEmpty())
    {
        qDebug() << "[TxOpt] refreshHistoryForWallet skipped - empty walletName";
        return;
    }

    QStringList networks = getActiveNetworks();

    // Protection: Don't add requests if networks not loaded yet
    if (networks.isEmpty())
    {
        qDebug() << "[TxOpt] refreshHistoryForWallet skipped - no networks available yet";
        return;
    }

    // Check if cache is already loading
    if (m_cache->isLoading())
    {
        qDebug() << "[TxOpt] refreshHistoryForWallet skipped - cache already loading";
        return;
    }

    const auto &walletInfo = getWalletManager()->getWalletsInfo().value(walletName);

    // Check if ALL addresses are loaded before proceeding
    bool allAddressesReady = true;
    for (const QString &network : networks)
    {
        QString walletAddr = walletInfo.walletInfo.value(network).address;
        if (walletAddr.isEmpty())
        {
            qDebug() << "[TxOpt] refreshHistoryForWallet: address not ready for" << network;
            allAddressesReady = false;
            break;
        }
    }

    if (!allAddressesReady)
    {
        // Defer refresh until addresses are loaded
        if (m_refreshRetryCount < MAX_REFRESH_RETRIES)
        {
            m_refreshRetryCount++;
            qDebug() << "[TxOpt] refreshHistoryForWallet deferred - waiting for addresses (attempt"
                     << m_refreshRetryCount << "/" << MAX_REFRESH_RETRIES << ")";
            QPointer<DapModuleTxExplorer> guard(this);
            QTimer::singleShot(REFRESH_RETRY_INTERVAL_MS, this, [guard, walletName]() {
                if (guard)
                {
                    guard->refreshHistoryForWallet(walletName);
                }
            });
            return;
        }
        else
        {
            qWarning() << "[TxOpt] refreshHistoryForWallet: gave up waiting for addresses after"
                       << MAX_REFRESH_RETRIES << "attempts";
            m_refreshRetryCount = 0;
            // Continue with available addresses only
        }
    }
    else
    {
        // Reset retry counter on success
        m_refreshRetryCount = 0;
    }

    // Track which wallet we're loading for
    m_loadingWalletName = walletName;

    int refreshLimit = m_config->refreshLimit();

    qDebug() << "[TxOpt] refreshHistoryForWallet using new cache API:"
             << "wallet=" << walletName
             << "limit=" << refreshLimit
             << "networks=" << networks;

    // Setup cache context and request refresh
    setupCacheContext(walletName);
    m_cache->requestRefresh(refreshLimit);
}

void DapModuleTxExplorer::onRequestCompleted(const TransactionRequestQueue::RequestParams &params,
                                              const QVariant &data)
{
    qDebug() << "[TxOpt] onRequestCompleted for" << params.walletName << "/" << params.networkName;
    
    const QString dataManagerWalletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    const QString activeWalletName = m_lastWalletName; // wallet-change truth (race-safe vs DataManager lag)
    if (params.walletName != dataManagerWalletName && params.walletName != activeWalletName)
    {
        qDebug() << "[TxOpt] onRequestCompleted IGNORED - wallet changed during request."
                 << "Request wallet:" << params.walletName 
                 << "Current wallet:" << dataManagerWalletName;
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
        
        // For pagination requests (not refresh): update offset and check end
        if (!params.isRefresh)
        {
            // Update pagination offset (offset + received count = next offset)
            m_cache->updatePaginationOffset(params.walletName, params.networkName, 
                                            params.offset, resultList.size());
            
            // Mark end reached if received fewer transactions than requested
            if (resultList.size() < params.limit)
            {
                m_cache->setEndReached(params.walletName, params.networkName, true);
                qDebug() << "[TxOpt] End reached for" << params.networkName 
                         << "(received" << resultList.size() << "of" << params.limit << ")";
            }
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
    
    if (params.walletName == activeWalletName && !resultList.isEmpty())
    {
        updateModelFromCache(activeWalletName);
        qDebug() << "[TxOpt] Incremental update after" << params.networkName << ":" 
                 << m_historyModel->size() << "total items";

        if (m_historyModel && m_historyModel->size() > 0)
        {
            scheduleFinishHistoryLoadingForWalletIfReady(activeWalletName, false, "requestCompleted.firstApply");
        }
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
    
    QString currentWallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    
    // Check if wallet was switched during loading
    if (!m_loadingWalletName.isEmpty() && m_loadingWalletName != currentWallet)
    {
        qDebug() << "[TxOpt] Wallet changed during loading. Loaded:" << m_loadingWalletName 
                 << "Current:" << currentWallet;
        
        m_loadingWalletName.clear();
        
        // Prevent infinite reload loop
        if (m_walletChangeReloadCount >= MAX_WALLET_CHANGE_RELOADS)
        {
            qWarning() << "[TxOpt] Max wallet change reloads reached, stopping";
            m_walletChangeReloadCount = 0;
            // Still update model with whatever we have
            if (!currentWallet.isEmpty())
            {
                updateModelFromCache(currentWallet);
            }
        }
        else if (!currentWallet.isEmpty())
        {
            m_walletChangeReloadCount++;
            bool isTxExplorer = m_historyProxyModel ? !m_historyProxyModel->isLastActions() : false;
            qDebug() << "[TxOpt] Reloading for new wallet (attempt" << m_walletChangeReloadCount << "), context:" << (isTxExplorer ? "TxExplorer" : "LastActions");
            loadInitialHistory(isTxExplorer);
            return;
        }
    }
    else
    {
        // Successful load - reset reload counter
        m_walletChangeReloadCount = 0;
    }
    
    m_loadingWalletName.clear();
    
    // Check if there's more data to load
    bool hasMoreData = false;
    int totalLoaded = 0;
    if (m_cache && !currentWallet.isEmpty())
    {
        totalLoaded = m_cache->getAllTransactionsForWallet(currentWallet).size();
        QStringList networks = getActiveNetworks();
        for (const QString &network : networks)
        {
            if (m_cache->hasMoreData(currentWallet, network))
            {
                hasMoreData = true;
                break;
            }
        }
    }
    
    if (!currentWallet.isEmpty())
    {
        updateModelFromCache(currentWallet);
        qDebug() << "[TxOpt] Model updated:" << totalLoaded << "transactions";
    }
    
    // Set UI ready flags (only once on initial load)
    if (!m_isInitialLoadDone)
    {
        setStatusInit(true);
        setDataIsLoad(true);
        emit historyLoadingFinished();
        emit updateHistoryModel();
        m_isInitialLoadDone = true;
        
        // Start update timer - UI is now responsive
        m_timerHistoryUpdate->start(TIME_OUT_HISTORY_UPDATE);
    }

    if (m_historyLoading && !m_historyLoadingWalletName.isEmpty())
    {
        const QString activeWalletName = m_lastWalletName;
        const bool cacheEmpty = !m_cache || m_cache->getAllTransactionsForWallet(activeWalletName).isEmpty();
        const bool modelEmpty = !m_historyModel || m_historyModel->size() == 0;
        if (cacheEmpty && modelEmpty)
        {
            setHistoryEmptyConfirmedInternal(true, activeWalletName, "allRequestsCompleted.emptyConfirmed");
        }
        scheduleFinishHistoryLoadingForWalletIfReady(m_historyLoadingWalletName, true, "allRequestsCompleted");
    }
    
    // Handle auto-pagination
    if (hasMoreData)
    {
        // Infinite loop protection
        if (totalLoaded == m_lastLoadedCount && m_lastLoadedCount > 0)
        {
            qWarning() << "[TxOpt] Auto-pagination stopped: no new transactions (bug in hasMoreData?)";
            m_isBackgroundPagination = false;
            m_lastLoadedCount = 0;
            // Final model update
            if (!currentWallet.isEmpty())
            {
                updateModelFromCache(currentWallet);
            }
        }
        else
        {
            m_lastLoadedCount = totalLoaded;
            m_isBackgroundPagination = true;
            qDebug() << "[TxOpt] Background pagination:" << totalLoaded << "loaded, continuing...";
            // Queue next batch
            QMetaObject::invokeMethod(this, "loadMoreHistory", Qt::QueuedConnection);
        }
    }
    else
    {
        // All data loaded
        qDebug() << "[TxOpt] All history loaded:" << totalLoaded << "transactions";
        m_isBackgroundPagination = false;
        m_lastLoadedCount = 0;
    }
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
    
    // Add pending transactions from queue BEFORE sorting
    updateHistoryByQueue(allTransactions, walletName);
    
    qDebug() << "[TxOpt] updateModelFromCache: total" << allTransactions.size() 
             << "transactions (including pending)";
    
    // Sort ALL transactions by date (newest first)
    std::sort(allTransactions.begin(), allTransactions.end(),
              [](const HistoryItem &a, const HistoryItem &b) {
                  return a.date_to_secs > b.date_to_secs;
              });
    
    updateModelIncremental(allTransactions);
    setDataIsLoad(true);
    
    // Proxy mode is driven by QML; do not override it from the backend.
    
    m_historyProxyModel->resetAndInvalidate();
    
    qDebug() << "[TxOpt] updateModelFromCache finished";
    qDebug() << "[TxOpt] Source model size:" << m_historyModel->size() 
             << "Proxy model size:" << m_historyProxyModel->rowCount()
             << "isLastActions:" << m_historyProxyModel->isLastActions();
}

void DapModuleTxExplorer::updateModelIncremental(const HistoryList &newTransactions)
{
    if (!m_historyModel)
    {
        qWarning() << "[TxOpt] updateModelIncremental: model is null!";
        return;
    }
    
    if (m_historyModel->isEmpty())
    {
        qDebug() << "[TxOpt] updateModelIncremental: model empty, using addItems for" << newTransactions.size() << "items";
        m_historyModel->addItems(newTransactions);
        return;
    }
    
    QHash<QString, int> existingHashes;
    for (int i = 0; i < m_historyModel->size(); ++i)
    {
        const HistoryItem &item = m_historyModel->getItem(i);
        if (!item.tx_hash.isEmpty())
        {
            existingHashes[item.tx_hash] = i;
        }
    }
    
    QSet<QString> newHashes;
    for (const HistoryItem &item : newTransactions)
    {
        if (!item.tx_hash.isEmpty())
        {
            newHashes.insert(item.tx_hash);
        }
    }
    
    int addedCount = 0;
    int updatedCount = 0;
    int removedCount = 0;
    
    for (const HistoryItem &newItem : newTransactions)
    {
        if (newItem.tx_hash.isEmpty())
        {
            continue;
        }
        
        if (!existingHashes.contains(newItem.tx_hash))
        {
            int insertPos = 0;
            for (int i = 0; i < m_historyModel->size(); ++i)
            {
                const HistoryItem &existing = m_historyModel->getItem(i);
                if (newItem.date_to_secs > existing.date_to_secs)
                {
                    insertPos = i;
                    break;
                }
                insertPos = i + 1;
            }
            
            m_historyModel->insert(insertPos, newItem);
            addedCount++;
            
            for (auto it = existingHashes.begin(); it != existingHashes.end(); ++it)
            {
                if (it.value() >= insertPos)
                {
                    it.value()++;
                }
            }
            existingHashes[newItem.tx_hash] = insertPos;
        }
        else
        {
            int existingIndex = existingHashes[newItem.tx_hash];
            const HistoryItem &existingItem = m_historyModel->getItem(existingIndex);
            
            if (existingItem.tx_status != newItem.tx_status ||
                existingItem.status != newItem.status ||
                existingItem.value != newItem.value)
            {
                m_historyModel->set(existingIndex, newItem);
                updatedCount++;
            }
        }
    }
    
    QList<int> indicesToRemove;
    for (auto it = existingHashes.constBegin(); it != existingHashes.constEnd(); ++it)
    {
        if (!newHashes.contains(it.key()))
        {
            indicesToRemove.append(it.value());
        }
    }
    
    std::sort(indicesToRemove.begin(), indicesToRemove.end(), std::greater<int>());
    for (int index : indicesToRemove)
    {
        m_historyModel->remove(index);
        removedCount++;
    }
    
    qDebug() << "[TxOpt] updateModelIncremental: added=" << addedCount 
             << "updated=" << updatedCount << "removed=" << removedCount;
}

QStringList DapModuleTxExplorer::getActiveNetworks() const
{
    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (walletName.isEmpty())
    {
        return {};
    }
    
    const auto &walletInfo = getWalletManager()->getWalletsInfo().value(walletName);
    QStringList allNetworks = walletInfo.walletInfo.keys();
    
    if (isVerticalMode())
    {
        // Vertical mode: only current active network
        QString currentNetwork = s_serviceCtrl->getDataManager()->getCurrentNetwork();
        if (!currentNetwork.isEmpty() && allNetworks.contains(currentNetwork))
        {
            qDebug() << "[TxOpt] getActiveNetworks (vertical): current network:" << currentNetwork;
            return {currentNetwork};
        }
        // Fallback: if no current network, use first available
        if (!allNetworks.isEmpty())
        {
            qDebug() << "[TxOpt] getActiveNetworks (vertical): no current network, using first:" << allNetworks.first();
            return {allNetworks.first()};
        }
        qDebug() << "[TxOpt] getActiveNetworks (vertical): no networks available";
        return {};
    }
    
    // Horizontal mode: all networks regardless of online/offline status
    qDebug() << "[TxOpt] getActiveNetworks (horizontal): all" << allNetworks.size() 
             << "networks:" << allNetworks;
    return allNetworks;
}

bool DapModuleTxExplorer::isVerticalMode() const
{
    QString guiMode = ConfigDataManger().getSettings()->value("gui_mode", "horizontal").toString();
    return guiMode == "vertical";
}

