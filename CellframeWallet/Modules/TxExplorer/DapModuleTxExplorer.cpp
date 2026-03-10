#include "DapModuleTxExplorer.h"
#include "DapCoin.h"
#include "DataManager/DapDataManager.h"
#include "ConfigData/ConfigDataManger.h"
#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlContext>
#include <QSet>
#include <algorithm>

#include <QDebug>
#include "handlers/Factory/DapTaskRunner.h"
#include "TransactionQueue/DapTransactionQueueController.h"
#include "Helpers/CommandKeys.h"
#include "NodeGlobals.h"

DapModuleTxExplorer::DapModuleTxExplorer(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_cacheManager(new DapHistoryCacheManager(this))
    , m_historyProxyModel(new DapHistoryProxyModel())
    , m_historyModel(new DapTxHistoryModel())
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
    
    // Handle wallet list changes (e.g., when last wallet is deleted)
    connect(walletManager, &DapWalletsManager::walletListChanged, this, [this]()
    {
        auto* walletManager = getWalletManager();
        if (walletManager && walletManager->getWalletsInfo().isEmpty())
        {
            qDebug() << "[DapModuleTxExplorer] All wallets deleted - hiding spinner";
            m_cacheManager->stopAllUpdates();
            m_historyModel->clear();
            setIsUpdating(false);
            setDataIsLoad(true); // Hide spinner when no wallets exist
        }
    });
    
    // Connect to walletInfoChanged to update history when wallet addresses become available
    connect(walletManager, &DapWalletsManager::walletInfoChanged, this, [this](const QString& wallet, const QString& network)
    {
        Q_UNUSED(network)
        QString currentWallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
        if (!currentWallet.isEmpty() && wallet == currentWallet)
        {
            // Skip updates for deactivated wallets — no history should be fetched
            auto wStatus = getWalletManager()->getCurrentWalletInfo().status;
            if (wStatus == Dap::WalletStatus::NON_ACTIVE_KEY)
            {
                return;
            }
            // Wallet info updated for current wallet - try to update history again
            // This handles the case when wallet addresses weren't available during initial updateHistory()
            updateWalletAddresses();
            m_cacheManager->requestUpdate();
        }
    });

    connect(m_modulesCtrl, &DapModulesController::sigNodeModeChagned, this, [this]()
    {
        m_cacheManager->onNodeModeChanged();
        cleareData();
    });

    // Connect cache manager signals
    connect(m_cacheManager, &DapHistoryCacheManager::historyDataChanged,
            this, &DapModuleTxExplorer::onHistoryDataChanged);

    connect(m_cacheManager, &DapHistoryCacheManager::newTransactionsFound,
            this, &DapModuleTxExplorer::onNewTransactionsFound);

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
                setIsUpdating(false);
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
                    // Node stopped working - stop updates and show cached data (or empty state)
                    m_cacheManager->stopAllUpdates();
                    m_historyModel->clear();
                    setIsUpdating(false);
                    setDataIsLoad(true); // Hide spinner - show whatever we have (cached or empty)
                }
                else
                {
                    // Node started working again - reload data
                    cleareData();
                }
            });

    auto walletManager = getWalletManager();

    // Handle network change for vertical mode
    connect(walletManager, &DapWalletsManager::currentNetworkChanged, this,
            [this]()
            {
                // In vertical mode, network change requires updating wallet addresses
                if(!isHorizontalMode())
                {
                    qDebug() << "[DapModuleTxExplorer] Current network changed, updating history for vertical mode";
                    updateWalletAddresses();
                    setIsUpdating(true);
                    m_cacheManager->requestUpdate();
                }
            });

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

void DapModuleTxExplorer::updateWalletAddresses()
{
    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if(walletName.isEmpty())
    {
        return;
    }

    auto walletInfo = getWalletManager()->getWalletInfo(walletName);
    QStringList currentNetworks = getCurrentNetworks();

    // Build list of addresses only for current networks
    QList<DapHistoryCacheManager::WalletAddressInfo> addresses;
    for(auto it = walletInfo.walletInfo.constBegin(); it != walletInfo.walletInfo.constEnd(); ++it)
    {
        const QString& network = it.key();
        const auto& netInfo = it.value();

        // Skip networks not in current list
        if(!currentNetworks.contains(network))
        {
            continue;
        }

        if(!netInfo.address.isEmpty())
        {
            DapHistoryCacheManager::WalletAddressInfo addrInfo;
            addrInfo.walletName = walletName;
            addrInfo.network = network;
            addrInfo.address = netInfo.address;
            addresses.append(addrInfo);
        }
    }

    // Check if update is needed:
    // 1. If addresses are empty and were empty - no need to update
    if(addresses.isEmpty() && m_lastAddresses.isEmpty())
    {
        return;
    }

    // 2. If count doesn't match current networks - data is not ready yet
    if(!addresses.isEmpty() && addresses.size() != currentNetworks.size())
    {
        return;
    }

    // 3. Check if addresses actually changed
    bool addressesChanged = (addresses.size() != m_lastAddresses.size());
    if(!addressesChanged)
    {
        for(const auto& addr : addresses)
        {
            bool found = false;
            for(const auto& lastAddr : m_lastAddresses)
            {
                if(lastAddr.address == addr.address &&
                    lastAddr.network == addr.network &&
                    lastAddr.walletName == addr.walletName)
                {
                    found = true;
                    break;
                }
            }
            if(!found)
            {
                addressesChanged = true;
                break;
            }
        }
    }

    if(!addressesChanged)
    {
        return;
    }

    m_lastAddresses = addresses;
    m_cacheManager->setWalletAddresses(walletName, addresses);
}

bool DapModuleTxExplorer::isHorizontalMode() const
{
    return ConfigDataManger().getSettings()->value("gui_mode", "horizontal").toString() == "horizontal";
}

QStringList DapModuleTxExplorer::getCurrentNetworks() const
{
    if(isHorizontalMode())
    {
        // Horizontal mode: all networks for current wallet
        QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
        if(walletName.isEmpty())
        {
            return {};
        }
        auto walletInfo = getWalletManager()->getWalletInfo(walletName);
        return walletInfo.walletInfo.keys();
    }
    else
    {
        // Vertical mode: only current network
        QString currentNetwork = s_serviceCtrl->getDataManager()->getCurrentNetwork();
        if(currentNetwork.isEmpty())
        {
            return {};
        }
        return {currentNetwork};
    }
}

void DapModuleTxExplorer::slotUpdateData()
{
    m_historyModel->clear();
    m_cacheManager->clearCache();
    setStatusInit(false);
    updateHistory();
}

void DapModuleTxExplorer::onHistoryDataChanged(const QString& walletName, const HistoryList& history)
{
    Q_UNUSED(history)
    QString currentWallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if(currentWallet != walletName)
    {
        return;
    }

    updateModel(walletName);
    setStatusInit(true);
    emit updateHistoryModel();
}

void DapModuleTxExplorer::onNewTransactionsFound(const QString& walletName, const QString& address, int newCount)
{
    qDebug() << QString("[DapModuleTxExplorer] New transactions found: wallet=%1, address=%2, count=%3")
                    .arg(walletName, address)
                    .arg(newCount);

    QString currentWallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if(currentWallet == walletName)
    {
        updateModel(walletName);
    }
}

void DapModuleTxExplorer::deleteNetworksSlot(const QStringList& list)
{
    m_cacheManager->deleteNetworks(list);
    updateWalletAddresses();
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

    // Use merge for incremental update (preserves scroll position)
    if(m_historyModel->size() > 0 && m_isLoadingMore)
    {
        m_historyModel->mergeHistoryItems(txList);
    }
    else
    {
        // Full replacement for initial load or timer update
        m_historyModel->updateModel(txList);
    }

    // Force proxy model to re-filter after source model update
    // This fixes the issue where proxy shows 0 rows even when source has data
    // because setLastActions(true) doesn't call invalidateFilter() when flag hasn't changed
    // Use forceInvalidate() to also reset m_passInitialized so counters are recalculated
    m_historyProxyModel->forceInvalidate();

    QString currentNet = s_serviceCtrl->getDataManager()->getCurrentNetwork();
    if(m_cacheManager->hasCachedData(walletName) ||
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
            historyItem.service_fee = item.value("service_fee").toString();
            historyItem.service_fee_token = item.value("service_fee_token").toString();
            historyItem.wallet_addr = item.value(Dap::JsonKeys::WALLET_ADDRESS).toString();

            Dap::Coin validatorFee(historyItem.fee_validator);
            Dap::Coin networkFee(historyItem.fee_net);
            Dap::Coin serviceFee(historyItem.service_fee);
            Dap::Coin sumFee = validatorFee + networkFee + serviceFee;
            historyItem.fee = sumFee.toCoinsString();

            QDateTime time = QDateTime::fromSecsSinceEpoch(historyItem.date_to_secs);
            historyItem.time = time.toString("hh:mm:ss");

            txList.append(historyItem);
        }
    }

    // Remove stale "PROCESSING" cache entries for transactions that were
    // removed from queue (e.g. rejected by mempool with "Double spend")
    const auto& removedHistory = controller->getRemovedHistory();
    QSet<QString> removedTxHashes;
    for (auto it = removedHistory.constBegin(); it != removedHistory.constEnd(); ++it)
    {
        for (const auto& removed : it.value())
        {
            if (!removed.hash.isEmpty())
            {
                removedTxHashes.insert(removed.hash);
            }
        }
    }

    if (!removedTxHashes.isEmpty())
    {
        txList.erase(
            std::remove_if(txList.begin(), txList.end(),
                [&removedTxHashes](const HistoryItem& item)
                {
                    return item.tx_status == "PROCESSING"
                        && removedTxHashes.contains(item.tx_hash);
                }),
            txList.end());
    }
}

void DapModuleTxExplorer::cleareData()
{
    slotDataIsLoadReset();

    // Reset last addresses to force update on wallet change
    m_lastAddresses.clear();

    // Check if wallet is available before trying to load
    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if (walletName.isEmpty())
    {
        m_historyModel->clear();
        // Only hide loader if we know there are no wallets available (not just during transition)
        // Check if wallet model is empty - this indicates no wallets exist
        auto* walletManager = getWalletManager();
        if (walletManager && walletManager->getWalletsInfo().isEmpty())
        {
            setDataIsLoad(true);
        }
        setIsUpdating(false);
        return;
    }

    // Deactivated wallet: clear model and stop — no history should be shown or fetched
    const auto& currentWalletInfo = getWalletManager()->getCurrentWalletInfo();
    if (currentWalletInfo.status == Dap::WalletStatus::NON_ACTIVE_KEY)
    {
        m_cacheManager->stopAllUpdates();
        m_historyModel->clear();
        setIsUpdating(false);
        return;
    }

    updateWalletAddresses();

    // Try to load from cache first - if cached data exists, show it immediately
    if(!updateModelBySaves())
    {
        // No cached data for this wallet, clear model and show loading indicator
        m_historyModel->clear();
        setStatusInit(false);
    }

    // Request update to fetch new data (will be added to existing cache)
    setIsUpdating(true);
    m_cacheManager->requestUpdate();
}

void DapModuleTxExplorer::slotDataIsLoadReset()
{
    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    const auto& walletInfo = getWalletManager()->getCurrentWalletInfo();
    bool isLoad = walletInfo.status == Dap::WalletStatus::NON_ACTIVE_KEY;

    // If no wallet is selected, only hide loader if we know there are no wallets available
    if (walletName.isEmpty())
    {
        auto* walletManager = getWalletManager();
        if (walletManager && walletManager->getWalletsInfo().isEmpty())
        {
            isLoad = true;  // No wallets at all - hide loader
        }
        else
        {
            isLoad = false;  // Wallets exist but not selected yet - keep loader
        }
    }

    setDataIsLoad(isLoad);
}

void DapModuleTxExplorer::slotFiltrNetworkAccept()
{
    const QString currentNet = s_serviceCtrl->getDataManager()->getCurrentNetwork();
    const QString currentWallet = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    if(!currentNet.isEmpty() && currentNet != "" &&
        m_cacheManager->hasCachedData(currentWallet))
    {
        setDataIsLoad(true);
    }
}

void DapModuleTxExplorer::updateHistory()
{
    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;

    // If no wallet available, check if we should hide loader
    if (walletName.isEmpty())
    {
        // Only hide loader if we know there are no wallets available (not just during transition)
        auto* walletManager = getWalletManager();
        if (walletManager && walletManager->getWalletsInfo().isEmpty())
        {
            setDataIsLoad(true);
        }
        setIsUpdating(false);
        return;
    }

    // Deactivated wallet: no history should be loaded
    {
        const auto& wInfo = getWalletManager()->getCurrentWalletInfo();
        if (wInfo.status == Dap::WalletStatus::NON_ACTIVE_KEY)
        {
            setDataIsLoad(true);
            setIsUpdating(false);
            return;
        }
    }

    // Show loader while loading data
    setDataIsLoad(false);
    setIsUpdating(true);
    updateWalletAddresses();
    m_cacheManager->requestUpdate();
}

void DapModuleTxExplorer::moreUpdate()
{
    qDebug() << "[moreUpdate] Called! Starting more history load...";
    m_isLoadingMore = true;
    setIsUpdating(true);
    emit isLoadingMoreChanged();
    m_cacheManager->requestMoreHistory();
}

bool DapModuleTxExplorer::isLoadingMore() const
{
    qDebug() << QString("[isLoadingMore] m_isUpdating=%1, m_isLoadingMore=%2")
                    .arg(m_isUpdating)
                    .arg(m_isLoadingMore);
    return m_isUpdating && m_isLoadingMore;
}

bool DapModuleTxExplorer::hasMoreData() const
{
    if(!m_cacheManager)
    {
        qDebug() << "[hasMoreData] No cache manager - returning false";
        return false;
    }
    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    bool result = m_cacheManager->hasMoreData(walletName);
    qDebug() << QString("[hasMoreData] wallet=%1, result=%2").arg(walletName).arg(result);
    return result;
}

void DapModuleTxExplorer::setIsUpdating(bool updating)
{
    if(m_isUpdating != updating)
    {
        m_isUpdating = updating;

        // Reset loading more flag when update completes
        if(!updating)
        {
            m_isLoadingMore = false;
        }

        emit isUpdatingChanged();
        emit isLoadingMoreChanged();
        emit hasMoreDataChanged();
    }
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
        // Update addresses in case network list changed
        updateWalletAddresses();
        setIsUpdating(true);
        m_cacheManager->requestUpdate();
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
