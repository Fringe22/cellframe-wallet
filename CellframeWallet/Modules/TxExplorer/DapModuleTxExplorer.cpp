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
#include "TransactionQueue/DapTransactionQueueController.h"
#include "Helpers/CommandKeys.h"
#include "node_globals/NodeGlobals.h"

DapModuleTxExplorer::DapModuleTxExplorer(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_cacheManager(new DapHistoryCacheManager(this))
    , m_historyProxyModel(new DapHistoryProxyModel())
    , m_historyModel(new DapGenericModel<HistoryItem>())
{
    m_historyProxyModel->setSourceModel(m_historyModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("modelHistory", m_historyProxyModel);

    connect(m_modulesCtrl, &DapModulesController::initDone, this, [this]()
    {
        qDebug() << "[DapModuleTxExplorer] initDone";
        initConnect();
        initCacheManager();
        updateHistory();
    });

    auto walletManager = getWalletManager();
    connect(walletManager, &DapWalletsManager::currentWalletChanged, this, &DapModuleTxExplorer::cleareData);
    connect(m_historyProxyModel, &DapHistoryProxyModel::sigUpdatedFiltrNetwork, this, &DapModuleTxExplorer::slotFiltrNetworkAccept);

    connect(m_modulesCtrl, &DapModulesController::sigNodeModeChagned, this, [this]()
    {
        m_cacheManager->onNodeModeChanged();
        cleareData();
    });

    // Connect cache manager signals
    connect(m_cacheManager, &DapHistoryCacheManager::historyDataChanged,
            this, &DapModuleTxExplorer::onHistoryDataChanged);

    connect(m_cacheManager, &DapHistoryCacheManager::dataLoadStateChanged,
            this, [this](bool isLoaded)
            {
                setDataIsLoad(isLoaded);
            });

    connect(m_cacheManager, &DapHistoryCacheManager::historyUpdateCompleted,
            this, [this]()
            {
                if(!statusInit())
                {
                    setStatusInit(true);
                }
            });
}

void DapModuleTxExplorer::initCacheManager()
{
    // Set up callbacks for cache manager
    m_cacheManager->setWalletInfoGetter([this](const QString& walletName)
    {
        return getWalletManager()->getWalletsInfo().value(walletName);
    });

    m_cacheManager->setCurrentWalletGetter([this]()
    {
        return s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    });

    m_cacheManager->setCurrentNetworkGetter([this]()
    {
        return s_serviceCtrl->getDataManager()->getCurrentNetwork();
    });
}

void DapModuleTxExplorer::initConnect()
{
    auto *networkManager = s_serviceCtrl->getDataManager()->getNetworkManager();
    connect(networkManager, &DapNetworksManagerBase::deleteNetworksSignal, this,
            &DapModuleTxExplorer::deleteNetworksSlot);

    connect(m_modulesCtrl, &DapModulesController::nodeWorkingChanged, this,
            [this]()
            {
                if(!m_modulesCtrl->isNodeWorking())
                {
                    this->cleareData();
                }
            });

    auto walletManager = getWalletManager();
    connect(walletManager, &DapWalletsManager::walletInfoChanged, this, &DapModuleTxExplorer::walletInfoChangedSlot);

    connect(walletManager, &DapWalletsManager::walletStatusChanged, this, [this](const QString& walletName)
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
            [this](const QString& addr)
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
            });
}

void DapModuleTxExplorer::slotUpdateData()
{
    m_historyModel->clear();
    // m_cacheManager->clearCache();
    setStatusInit(false);
    updateHistory();
}

void DapModuleTxExplorer::onHistoryDataChanged(const QString& walletName, const HistoryList& history)
{
    QString currentWallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if(currentWallet != walletName)
    {
        return;
    }

    updateModel(walletName);
    setStatusInit(true);
    emit updateHistoryModel();
}

void DapModuleTxExplorer::deleteNetworksSlot(const QStringList& list)
{
    m_cacheManager->deleteNetworks(list);
    updateModelBySaves();
}

void DapModuleTxExplorer::updateModel(const QString& walletName)
{
    HistoryList txList = m_cacheManager->getFullHistory(walletName);
    updateHistoryByQueue(txList, walletName);

    std::sort(txList.begin(), txList.end(),
              [](const HistoryItem& a, const HistoryItem& b)
              {
                  return a.date_to_secs > b.date_to_secs;
              });

    m_historyModel->updateModel(txList);

    QString currentNet = s_serviceCtrl->getDataManager()->getCurrentNetwork();
    if(m_cacheManager->hasCachedDataForNetwork(walletName, currentNet) ||
        m_historyProxyModel->getNetworkFiltr() == "All")
    {
        setDataIsLoad(true);
    }
}

bool DapModuleTxExplorer::updateModelBySaves()
{
    QString wallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if(!wallet.isEmpty())
    {
        if(!m_cacheManager->hasCachedData(wallet))
        {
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

void DapModuleTxExplorer::updateHistoryByQueue(HistoryList& txList, const QString& walletName)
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
    for(const auto& netInfo : walletInfo.walletInfo)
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

    for(const QString& addr : addresses)
    {
        QJsonArray queueArray = controller->getHistoryInfo(addr);
        for(const auto& itemValue : queueArray)
        {
            QJsonObject item = itemValue.toObject();
            HistoryItem historyItem;
            historyItem.value = item.value("value").toString();
            historyItem.m_value = item.value("m_value").toString();
            historyItem.m_token = item.value("m_token").toString();
            historyItem.m_direction = item.value("m_direction").toString();
            historyItem.x_value = item.value("x_value").toString();
            historyItem.x_token = item.value("x_token").toString();
            historyItem.x_direction = item.value("x_direction").toString();
            historyItem.direction = item.value("direction").toString();
            historyItem.token = item.value("token").toString();
            historyItem.status = item.value("status").toString();
            historyItem.address = item.value("address").toString();
            historyItem.date_to_secs = item.value("date_to_secs").toString().toLongLong();
            historyItem.date = item.value("date").toString();
            historyItem.wallet_name = item.value("wallet_name").toString();
            historyItem.network = item.value("network").toString();
            historyItem.atom = item.value("atom").toString();
            historyItem.tx_hash = item.value("tx_hash").toString();
            historyItem.tx_status = item.value("tx_status").toString();
            historyItem.queue_hash = item.value(Dap::KeysParam::HASH_QUEUE_KEY).toString();
            historyItem.fee_token = item.value("fee_token").toString();
            historyItem.fee_net = item.value("fee_net").toString();
            historyItem.fee_validator = item.value("fee").toString();
            historyItem.wallet_addr = item.value(Dap::JsonKeys::WALLET_ADDRESS).toString();

            Dap::Coin validatorFee(historyItem.fee_validator);
            Dap::Coin networkFee(historyItem.fee_net);
            Dap::Coin sumFee = validatorFee + networkFee;
            historyItem.fee = sumFee.toCoinsString();

            QDateTime time = QDateTime::fromSecsSinceEpoch(historyItem.date_to_secs);
            historyItem.time = time.toString("hh:mm:ss");

            txList.append(historyItem);
        }
    }
}

void DapModuleTxExplorer::cleareData()
{
    slotDataIsLoadReset();
    m_cacheManager->setCurrentWallet(QString());
    updateHistory();
    m_historyModel->clear();
    if(!updateModelBySaves())
    {
        setStatusInit(false);
    }
}

void DapModuleTxExplorer::slotDataIsLoadReset()
{
    const auto& walletInfo = getWalletManager()->getCurrentWalletInfo();
    bool isLoad = walletInfo.status == Dap::WalletStatus::NON_ACTIVE_KEY;
    setDataIsLoad(isLoad);
}

void DapModuleTxExplorer::slotFiltrNetworkAccept()
{
    const QString currentNet = s_serviceCtrl->getDataManager()->getCurrentNetwork();
    const QString currentWallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if(!currentNet.isEmpty() && currentNet != "" &&
        m_cacheManager->hasCachedDataForNetwork(currentWallet, currentNet))
    {
        setDataIsLoad(true);
    }
}

void DapModuleTxExplorer::updateHistory()
{
    QString currentWallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    m_cacheManager->setCurrentWallet(currentWallet);
    m_cacheManager->requestUpdate();
}

void DapModuleTxExplorer::tryRemoveTransactions(const QVariant& transaction)
{
    QVariantMap request = transaction.toMap();
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    DapTaskRunner::run(
        "DapRemoveTransactionsQueueCommand", request,
        [this](const QVariant& rcvData) { emit transactionRemoved(rcvData); });
}

void DapModuleTxExplorer::walletInfoChangedSlot(const QString& walletName, const QString& networkName)
{
    Q_UNUSED(networkName)
    auto walletManager = getWalletManager();
    if(walletManager->getCurrentWallet().second == walletName)
    {
        updateHistory();
    }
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
