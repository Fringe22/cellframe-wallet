#include "NodeGlobals.h"
#include "DapModuleTxExplorer.h"
#include "DapCoin.h"
#include "DataManager/DapDataManager.h"
#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlContext>

#include <QDebug>
#include "Helpers/DapCommandInvocationHelper.h"
#include "handlers/Core/SessionRegistry.h"

DapModuleTxExplorer::DapModuleTxExplorer(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_timerHistoryUpdate(new QTimer(this))
    , m_alarmHistoryRequest(new QTimer(this))
    , m_historyProxyModel(new DapHistoryProxyModel())
    , m_historyModel(new DapGenericModel<HistoryItem>())
{
    m_historyProxyModel->setSourceModel(m_historyModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty( "modelHistory", m_historyProxyModel);

    connect(m_modulesCtrl, &DapModulesController::initDone, this, [this]() {
        qDebug() << "[DapModuleTxExplorer] initDone";
        initConnect();
        executeUpdateHistory(CommandExecution::SessionRegistry::instance()->systemSession());
    });

    auto walletManager = getWalletManager();
    connect(walletManager, &DapWalletsManager::currentWalletChanged, this, &DapModuleTxExplorer::cleareData);
    // connect(walletManager, &DapWalletsManager::currentNetworkChanged, this, &DapModuleTxExplorer::slotDataIsLoadReset);
    connect(m_historyProxyModel, &DapHistoryProxyModel::sigUpdatedFiltrNetwork, this, &DapModuleTxExplorer::slotFiltrNetworkAccept);

    connect(m_modulesCtrl, &DapModulesController::sigNodeModeChagned, this, [this] ()
    {
        m_listsWallets.clear();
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
        executeUpdateHistory(CommandExecution::SessionRegistry::instance()->systemSession());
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
    executeUpdateHistory(CommandExecution::SessionRegistry::instance()->systemSession());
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
    executeUpdateHistory(CommandExecution::SessionRegistry::instance()->systemSession());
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
    
    // Sort order: Pending (in mempool) -> Queued (waiting) -> History (by timestamp)
    std::sort(txList.begin(), txList.end(),
              [](const HistoryItem &a, const HistoryItem &b) {
                  // 1. Pending operations always at top
                  bool aIsPending = (a.status == "Pending");
                  bool bIsPending = (b.status == "Pending");
                  if (aIsPending != bIsPending) return aIsPending;
                  
                  // 2. Queued operations after Pending
                  bool aIsQueued = (a.status == "Queued");
                  bool bIsQueued = (b.status == "Queued");
                  if (aIsQueued != bIsQueued) return aIsQueued;
                  
                  // 3. Within queue - sort by position (FIFO order)
                  if (aIsQueued && bIsQueued) {
                      return a.queue_position < b.queue_position;
                  }
                  
                  // 4. History items - sort by timestamp (newest first)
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
    
    // Build set of existing tx_hashes to avoid duplicates
    // (transaction may already be in blockchain history AND still in queue)
    QSet<QString> existingTxHashes;
    for(const auto& item: txList)
    {
        if(!item.tx_hash.isEmpty() && item.tx_hash != "UNKNOWN")
        {
            existingTxHashes.insert(item.tx_hash);
        }
    }
    
    for(const QString& addr: addresses)
    {
        QJsonArray queueArray = controller->getHistoryInfo(addr);
        for(const auto& itemValue: queueArray)
        {
            QJsonObject item = itemValue.toObject();
            QString txHash = item.value("tx_hash").toString();
            
            // Skip if transaction already exists in history (by tx_hash)
            // This prevents duplication when tx is both in blockchain and queue
            if(!txHash.isEmpty() && txHash != "UNKNOWN" && existingTxHashes.contains(txHash))
            {
                qDebug() << "[DapModuleTxExplorer] Skipping duplicate tx from queue:" << txHash;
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
    itemHistory.queue_position = value.value("queue_position").toInt(-1);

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
    executeUpdateHistory(CommandExecution::SessionRegistry::instance()->systemSession());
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
    executeUpdateHistory(CommandExecution::SessionRegistry::instance()->systemSession());
}

void DapModuleTxExplorer::updateHistory()
{
    // Q_INVOKABLE - called from UI
    executeUpdateHistory(CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapModuleTxExplorer::executeUpdateHistory(CommandExecution::IExecutionSession* session)
{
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

    QString nodeMade = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL
                           ? Dap::NodeMode::LOCAL_MODE
                           : Dap::NodeMode::REMOTE_MODE;

    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, network},
                           {Dap::KeysParam::WALLET_ADDRESS, walletAddr},
                           {Dap::KeysParam::WALLET_NAME, m_lastWalletName},
                           {Dap::KeysParam::NODE_MODE_KEY, nodeMade},
                           {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};


    RUN_COMMAND_WITH_SESSION("DapGetWalletHistoryCommand", request, session, setHistoryModel);
    m_timerHistoryUpdate->stop();
    m_alarmHistoryRequest->start(TIME_OUT_ALARM_HISTORY);
    isSendReqeust = true;
}

void DapModuleTxExplorer::tryRemoveTransactions(const QVariant &transaction)
{
    QVariantMap request = transaction.toMap();
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    QPointer<DapModuleTxExplorer> self = this;
    RUN_UI_COMMAND_LAMBDA("DapRemoveTransactionsQueueCommand", request,
        [self](const QVariant &rcvData) { if (self) emit self->transactionRemoved(rcvData); });
}

void DapModuleTxExplorer::walletInfoChangedSlot(const QString &walletName, const QString &networkName)
{
    auto walletManager = getWalletManager();
    if (walletManager->getCurrentWallet().second == walletName && !isSendReqeust)
    {
        executeUpdateHistory(CommandExecution::SessionRegistry::instance()->systemSession());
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
