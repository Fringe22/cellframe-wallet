#include "DapModuleTxExplorer.h"
#include "DapCoin.h"
#include "DataManager/DapDataManager.h"
#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlContext>

#include <QDebug>
#include "handlers/Factory/DapTaskRunner.h"

DapModuleTxExplorer::DapModuleTxExplorer(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_timerHistoryUpdate(new QTimer(this))
    , m_timerRequest(new QTimer(this))
    , m_historyProxyModel(new DapHistoryProxyModel())
    , m_historyModel(new DapHistoryModel)
{
    m_historyProxyModel->setSourceModel(m_historyModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty(
        "modelLastActions", m_historyProxyModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty(
        "modelHistory", m_historyProxyModel);

    connect(m_modulesCtrl, &DapModulesController::initDone, this, [this]() {
        qDebug() << "[DapModuleTxExplorer] initDone";
        initConnect();
        updateHistory();
    });

    connect(s_serviceCtrl->getDataManager()->getWalletManager(),
            &DapWalletsManager::currentWalletChanged, this,
            &DapModuleTxExplorer::cleareData);
    connect(s_serviceCtrl->getDataManager()->getWalletManager(),
            &DapWalletsManager::currentNetworkChanged, this,
            &DapModuleTxExplorer::slotDataIsLoadReset);
    connect(m_historyProxyModel, &DapHistoryProxyModel::sigUpdatedFiltrNetwork,
            this, &DapModuleTxExplorer::slotFiltrNetworkAccept);
}

void DapModuleTxExplorer::initConnect() {
    auto *networkManager = s_serviceCtrl->getDataManager()->getNetworkManager();
    connect(networkManager, &DapNetworksManagerBase::deleteNetworksSignal, this,
            &DapModuleTxExplorer::deleteNetworksSlot);

    connect(m_modulesCtrl, &DapModulesController::nodeWorkingChanged, this,
            [this]() {
                if (!m_modulesCtrl->isNodeWorking()) {
                    this->cleareData();
                }
            });
    connect(m_timerHistoryUpdate, &QTimer::timeout, this,
            &DapModuleTxExplorer::slotHistoryUpdate, Qt::QueuedConnection);
    connect(m_timerRequest, &QTimer::timeout, this,
            &DapModuleTxExplorer::slotHistoryUpdate, Qt::QueuedConnection);

    auto walletManager = getWalletManager();
    connect(walletManager, &DapWalletsManager::walletInfoChanged, this,
            &DapModuleTxExplorer::walletInfoChangedSlot);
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

    DapTransactionQueueController *controller =
        DapTransactionQueueController::getTransactionController();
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

void DapModuleTxExplorer::slotUpdateData() {
    m_timerHistoryUpdate->stop();
    m_timerRequest->stop();
    m_historyModel->clear();
    m_listsWallets.clear();
    setStatusInit(false);
    isSendReqeust = false;
    updateHistory();
}

void DapModuleTxExplorer::setHistoryModel(const QVariant &rcvData) {
    isSendReqeust = false;
    m_timerRequest->stop();
    auto historyByte = rcvData.toByteArray();

    QJsonDocument doc = QJsonDocument::fromJson(historyByte);

    if (!doc.isObject())
        return;

    QString walletName = doc["walletName"].toString();
    QString networkName = doc["networkName"].toString();

    if (s_serviceCtrl->getDataManager()->getCurrentWallet().second !=
        walletName) {
        return;
    }

    auto &walletData = m_listsWallets[walletName];
    auto &networkByteArray = walletData.testCash[networkName];
    if (networkByteArray == historyByte) {
        return;
    }
    networkByteArray = historyByte;

    QJsonArray historyArray = doc["history"].toArray();

    HistoryList resultList;

    int historySize =
        historyArray.size(); // Store size to prevent race conditions
    for (auto i = 0; i < historySize; i++) {
        // Additional bounds check in case array was modified during iteration
        if (i >= historyArray.size()) {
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
    for (auto &item : m_listsWallets) {
        for (const auto &net : list) {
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
              [](const DapHistoryModel::Item &a, const DapHistoryModel::Item &b) {
                  return a.date_to_secs > b.date_to_secs;
              });
    m_historyModel->updateModel(txList);

    QString currentNet = s_serviceCtrl->getDataManager()->getCurrentNetwork();

    if (m_historyModel->constainsNetwork(currentNet) ||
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

DapHistoryModel::Item DapModuleTxExplorer::getItemFromValue(const QJsonObject &value)
{
    DapHistoryModel::Item itemHistory;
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
    itemHistory.date_to_secs =
        value.value("date_to_secs").toString().toLongLong();
    itemHistory.date = value.value("date").toString();
    itemHistory.wallet_name = value.value("wallet_name").toString();
    itemHistory.network = value.value("network").toString();
    itemHistory.atom = value.value("atom").toString();
    itemHistory.tx_hash = value.value("tx_hash").toString();
    itemHistory.tx_status = value.value("tx_status").toString();
    itemHistory.queue_hash =
        value.value(Dap::KeysParam::HASH_QUEUE_KEY).toString();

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

DapModuleTxExplorer::HistoryList DapModuleTxExplorer::getFullList(const QString &walletName) {
    HistoryList resultList;
    const auto &walletData = m_listsWallets.value(walletName);
    for (auto &netItem : walletData.history) {
        for (const auto &item : netItem) {
            resultList.append(item);
        }
    }

    return std::move(resultList);
}

void DapModuleTxExplorer::cleareData() {
    slotDataIsLoadReset();
    m_lastWalletName.clear();
    m_lastNetworkName.clear();
    m_timerHistoryUpdate->stop();
    m_timerRequest->stop();
    isSendReqeust = false;
    updateHistory();
    m_historyModel->clear();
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

void DapModuleTxExplorer::slotFiltrNetworkAccept() {
    const QString currentNet =
        s_serviceCtrl->getDataManager()->getCurrentNetwork();

    if (!currentNet.isEmpty() && currentNet != "" &&
        m_historyModel->constainsNetwork(currentNet)) {
        setDataIsLoad(true);
    }
}

void DapModuleTxExplorer::slotHistoryUpdate() { updateHistory(); }

void DapModuleTxExplorer::updateHistory() {
    if (isSendReqeust)
    {
        return;
    }
    QString currantWalletName =
        s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (m_lastWalletName != currantWalletName)
    {
        m_lastWalletName = currantWalletName;
    }
    if (m_lastWalletName.isEmpty())
    {
        return;
    }
    const auto &walletInfo =
        getWalletManager()->getWalletsInfo().value(m_lastWalletName);
    if (walletInfo.status == Dap::WalletStatus::NON_ACTIVE_KEY ||
        walletInfo.walletInfo.isEmpty())
    {
        setDataIsLoad(true);
        return;
    }
    QString network = getNewLastNetwork();
    if (network.isEmpty())
    {
        qDebug() << QString("[DapModuleTxExplorer] The history survey for wallet "
                            "%1 is completed")
                        .arg(m_lastWalletName);
        m_lastWalletName.clear();
        m_timerHistoryUpdate->start(TIME_OUT_HISTORY_UPDATE);
        return;
    }

    QString walletAddr = walletInfo.walletInfo.value(network).address;
    if (walletAddr.isEmpty())
    {
        qWarning() << QString("[DapModuleTxExplorer] Wallet address not found. "
                              "wallet: %1 network: %2")
                          .arg(m_lastWalletName)
                          .arg(network);
        return;
    }

    QString nodeMade = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL
                           ? Dap::NodeMode::LOCAL_MODE
                           : Dap::NodeMode::REMOTE_MODE;
    if (m_timerRequest->isActive())
    {
        m_timerRequest->stop();
    }

    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, network},
                           {Dap::KeysParam::WALLET_ADDRESS, walletAddr},
                           {Dap::KeysParam::WALLET_NAME, m_lastWalletName},
                           {Dap::KeysParam::NODE_MODE_KEY, nodeMade},
                           {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};


    DapTaskRunner::run("DapGetWalletHistoryCommand", request, this,
                       &DapModuleTxExplorer::setHistoryModel);
    m_timerRequest->start(TIME_OUT_HISTORY_REQUEST);
    isSendReqeust = true;
}

void DapModuleTxExplorer::tryRemoveTransactions(const QVariant &transaction) {
    QVariantMap request = transaction.toMap();
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    DapTaskRunner::run(
        "DapRemoveTransactionsQueueCommand", request,
        [this](const QVariant &rcvData) { emit transactionRemoved(rcvData); });
}

void DapModuleTxExplorer::walletInfoChangedSlot(const QString &walletName,
                                                const QString &networkName) {
    auto walletManager = getWalletManager();
    if (walletManager->getCurrentWallet().second == walletName &&
        !isSendReqeust) {
        updateHistory();
    }
}

QString DapModuleTxExplorer::getNewLastNetwork() {
    const auto &walletInfo =
        getWalletManager()->getWalletsInfo().value(m_lastWalletName);
    auto netList = walletInfo.walletInfo.keys();
    if (m_lastNetworkName.isEmpty()) {
        m_lastNetworkName.append(netList.first());
    } else {
        for (int i = 0; i < netList.size(); i++) {
            if (!m_lastNetworkName.contains(netList[i]) &&
                !walletInfo.walletInfo[netList[i]].address.isEmpty()) {
                m_lastNetworkName.append(netList[i]);
                break;
            } else if (i == netList.size() - 1) {
                m_lastNetworkName.clear();
            }
        }
    }
    return m_lastNetworkName.isEmpty() ? QString() : m_lastNetworkName.last();
}

DapWalletsManager *DapModuleTxExplorer::getWalletManager() const {
    Q_ASSERT_X(s_serviceCtrl, "DapModuleWallet", "ModuleController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager(), "DapModuleWallet",
               "ManagerController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager()->getWalletManager(),
               "DapModuleWallet", "WalletManager not found");
    return s_serviceCtrl->getDataManager()->getWalletManager();
}
