#include "DapHistoryCacheManager.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QDateTime>
#include <QDebug>
#include <QPointer>

#include "DapCoin.h"
#include "NodeGlobals.h"
#include "Helpers/CommandKeys.h"
#include "handlers/Core/SessionRegistry.h"
#include "handlers/Dispatcher/AppCommandRunner.h"

DapHistoryCacheManager::DapHistoryCacheManager(QObject* parent)
    : QObject(parent)
    , m_timerHistoryUpdate(new QTimer(this))
    , m_alarmHistoryRequest(new QTimer(this))
{
    connect(m_timerHistoryUpdate, &QTimer::timeout,
            this, &DapHistoryCacheManager::onTimerHistoryUpdate, Qt::QueuedConnection);

    connect(m_alarmHistoryRequest, &QTimer::timeout,
            this, &DapHistoryCacheManager::onAlarmTimeout);
}

DapHistoryCacheManager::~DapHistoryCacheManager()
{
    m_timerHistoryUpdate->stop();
    m_alarmHistoryRequest->stop();
}

void DapHistoryCacheManager::setWalletInfoGetter(WalletInfoGetter getter)
{
    m_walletInfoGetter = std::move(getter);
}

void DapHistoryCacheManager::setCurrentWalletGetter(CurrentWalletGetter getter)
{
    m_currentWalletGetter = std::move(getter);
}

void DapHistoryCacheManager::setCurrentNetworkGetter(CurrentNetworkGetter getter)
{
    m_currentNetworkGetter = std::move(getter);
}

void DapHistoryCacheManager::setWalletAddresses(const QString& walletName,
                                                 const QList<WalletAddressInfo>& addresses)
{
    m_currentWalletName = walletName;
    m_currentAddresses = addresses;
    m_currentAddressIndex = 0;
    m_isRequestInProgress = false;

    qDebug() << QString("[DapHistoryCacheManager] setWalletAddresses: wallet=%1, addresses count=%2")
                    .arg(walletName)
                    .arg(addresses.size());
}

void DapHistoryCacheManager::setPaginationParams(int limit, int offset)
{
    m_limit = limit;
    m_offset = offset;
}

void DapHistoryCacheManager::onNodeModeChanged()
{
    // Clear all cached data
    m_addressCache.clear();
    clearCache();

    // Clear current wallet data to prevent stale requests
    m_currentWalletName.clear();
    m_currentAddresses.clear();
    m_currentAddressIndex = 0;
    m_isRequestInProgress = false;

    // Don't emit dataLoadStateChanged(true) here - let DapModuleTxExplorer decide
    // when to hide loader based on actual wallet/network availability
}

void DapHistoryCacheManager::requestUpdate()
{
    if(m_isRequestInProgress)
    {
        return;
    }
    if(m_currentWalletName.isEmpty())
    {
        qDebug() << "[DapHistoryCacheManager] requestUpdate: no wallet set - keeping loader";
        // Don't emit dataLoadStateChanged(true) - keep loader visible
        // Loader will be hidden when wallets are confirmed unavailable
        emit historyUpdateCompleted();
        return;
    }

    if(m_currentAddresses.isEmpty())
    {
        qDebug() << "[DapHistoryCacheManager] requestUpdate: no addresses set - keeping loader";
        // Don't emit dataLoadStateChanged(true) - addresses may appear later
        // when wallet info is loaded
        emit historyUpdateCompleted();
        return;
    }

    // Timer-based update: reset to offset=0, limit=TIMER_UPDATE_LIMIT
    m_isMoreUpdateMode = false;
    m_offset = 0;
    m_limit = TIMER_UPDATE_LIMIT;

    m_currentAddressIndex = 0;
    requestNextAddress();
}

void DapHistoryCacheManager::requestMoreHistory()
{
    if(m_isRequestInProgress)
    {
        return;
    }

    if(m_currentWalletName.isEmpty() || m_currentAddresses.isEmpty())
    {
        qDebug() << "[DapHistoryCacheManager] requestMoreHistory: no wallet or addresses set";
        emit dataLoadStateChanged(true);
        emit historyUpdateCompleted();
        return;
    }

    // Stop timer to prevent concurrent updates
    stopUpdateTimer();

    m_isMoreUpdateMode = true;
    m_limit = MORE_UPDATE_LIMIT;

    // Find first address that has more data to load
    bool hasMoreData = false;
    for(int i = 0; i < m_currentAddresses.size(); i++)
    {
        const WalletAddressInfo& addrInfo = m_currentAddresses[i];
        if(!m_addressCache.contains(addrInfo.address))
        {
            // No cache yet - start from 0
            m_offset = 0;
            m_currentAddressIndex = i;
            hasMoreData = true;
            break;
        }

        AddressCacheData& cache = m_addressCache[addrInfo.address];

        // Check if all transactions are already loaded
        if(cache.isFullyLoaded)
        {
            continue;  // All transactions loaded for this address
        }

        // Calculate offset for next portion
        if(cache.lastOffset == -1)
        {
            // First request
            m_offset = 0;
        }
        else
        {
            // Next portion: offset = lastOffset + 1
            m_offset = cache.lastOffset;
        }

        m_currentAddressIndex = i;
        hasMoreData = true;
        break;
    }

    if(!hasMoreData)
    {
        qDebug() << "[DapHistoryCacheManager] requestMoreHistory: all history already loaded";
        m_isMoreUpdateMode = false;
        startUpdateTimer();
        emit dataLoadStateChanged(true);
        emit historyUpdateCompleted();
        return;
    }

    qDebug() << QString("[DapHistoryCacheManager] requestMoreHistory: offset=%1, limit=%2")
                    .arg(m_offset)
                    .arg(m_limit);

    requestNextAddress();
}

void DapHistoryCacheManager::requestNextAddress()
{
    if(m_currentAddressIndex >= m_currentAddresses.size())
    {
        // All addresses processed, start timer for next update cycle
        m_isMoreUpdateMode = false;
        startUpdateTimer();
        qDebug() << QString("[DapHistoryCacheManager] History survey for wallet %1 completed (%2 addresses)")
                        .arg(m_currentWalletName)
                        .arg(m_currentAddresses.size());
        m_currentAddressIndex = 0;
        emit dataLoadStateChanged(true);
        emit historyUpdateCompleted();
        return;
    }

    const WalletAddressInfo& addrInfo = m_currentAddresses[m_currentAddressIndex];

    if(addrInfo.address.isEmpty())
    {
        m_currentAddressIndex++;
        requestNextAddress();
        return;
    }

    // Calculate offset for this specific address
    int addressOffset = m_offset;  // Default from requestMoreHistory/requestUpdate
    if(m_isMoreUpdateMode && m_addressCache.contains(addrInfo.address))
    {
        const AddressCacheData& cache = m_addressCache.value(addrInfo.address);

        // Skip if fully loaded
        if(cache.isFullyLoaded)
        {
            m_currentAddressIndex++;
            requestNextAddress();
            return;
        }

        // Calculate proper offset for this address
        addressOffset = (cache.lastOffset == -1) ? 0 : cache.lastOffset;
    }

    QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL
                           ? Dap::NodeMode::LOCAL_MODE
                           : Dap::NodeMode::REMOTE_MODE;
    QVariantMap request =
    {
        {Dap::KeysParam::NETWORK_NAME, addrInfo.network},
        {Dap::KeysParam::WALLET_ADDRESS, addrInfo.address},
        {Dap::KeysParam::WALLET_NAME, addrInfo.walletName},
        {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()},
        {Dap::KeysParam::NODE_MODE_KEY, nodeMode},
        {Dap::KeysParam::LIMIT, m_limit},
        {Dap::KeysParam::OFFSET, addressOffset}
    };

    QPointer<DapHistoryCacheManager> self = this;
    AppCommandRunner::runWithSession("DapGetWalletHistoryCommand", request,
        CommandExecution::SessionRegistry::instance()->systemSession(),
        [self](const QVariant& result) {
            if(self) self->processHistoryResponse(result);
        });

    stopUpdateTimer();
    m_alarmHistoryRequest->start(TIME_OUT_ALARM_HISTORY);
    m_isRequestInProgress = true;

    qDebug() << QString("[DapHistoryCacheManager] Requesting history for address %1 (network: %2, limit: %3, offset: %4)")
                    .arg(addrInfo.address, addrInfo.network)
                    .arg(m_limit)
                    .arg(addressOffset);
}

void DapHistoryCacheManager::processHistoryResponse(const QVariant& rcvData)
{
    m_alarmHistoryRequest->stop();
    m_isRequestInProgress = false;

    auto historyByte = rcvData.toByteArray();
    QJsonDocument doc = QJsonDocument::fromJson(historyByte);

    if(!doc.isObject())
    {
        m_currentAddressIndex++;
        requestNextAddress();
        return;
    }

    QJsonObject historyObject = doc.object();
    QString walletName = historyObject.value("walletName").toString();
    QString networkName = historyObject.value("networkName").toString();
    QString walletAddr = historyObject.value("walletAddr").toString();

    // Check if this is still the current wallet
    QString sessionWallet = m_currentWalletGetter ? m_currentWalletGetter() : m_currentWalletName;
    if(sessionWallet != walletName && sessionWallet != m_currentWalletName)
    {
        qDebug() << "[DapHistoryCacheManager] Response for different wallet, skipping";
        return;
    }

    // Get or create cache entry for this address (using walletAddr from response)
    AddressCacheData& cacheData = m_addressCache[walletAddr];
    cacheData.walletName = walletName;
    cacheData.network = networkName;

    QJsonArray historyArray = historyObject.value("history").toArray();
    int newTransactionsCount = 0;
    int updatedTransactionsCount = 0;
    int receivedCount = historyArray.size();
    int pendingCount = 0;
    int skippedEmptyHash = 0;

    // Process each transaction and check for new ones or status changes
    for(int i = 0; i < historyArray.size(); i++)
    {
        HistoryItem item = parseHistoryItem(historyArray.at(i).toObject());

        if(item.status == "Pending") pendingCount++;

        if(item.tx_hash.isEmpty())
        {
            skippedEmptyHash++;
            continue;
        }

        if(!cacheData.historyByHash.contains(item.tx_hash))
        {
            // New transaction
            cacheData.historyByHash.insert(item.tx_hash, item);
            newTransactionsCount++;
        }
        else
        {
            // Transaction exists - check if status changed
            const HistoryItem& cachedItem = cacheData.historyByHash.value(item.tx_hash);
            if(cachedItem.status != item.status || cachedItem.tx_status != item.tx_status)
            {
                // Status changed - update the cached item
                cacheData.historyByHash[item.tx_hash] = item;
                updatedTransactionsCount++;
                qDebug() << QString("[DapHistoryCacheManager] Transaction %1 status changed: %2/%3 -> %4/%5")
                                .arg(item.tx_hash)
                                .arg(cachedItem.status, cachedItem.tx_status)
                                .arg(item.status, item.tx_status);
            }
        }
    }

    cacheData.count = cacheData.historyByHash.size();

    // Update lastOffset based on received data
    if(receivedCount > 0)
    {
        cacheData.lastOffset = m_offset + receivedCount - 1;
    }

    if(receivedCount < m_limit)
    {
        cacheData.isFullyLoaded = true;
        qDebug() << QString("[DapHistoryCacheManager] Address %1 fully loaded: received %2 < limit %3")
                        .arg(walletAddr)
                        .arg(receivedCount)
                        .arg(m_limit);
    }
    else if(m_isMoreUpdateMode && receivedCount > 0 && newTransactionsCount == 0)
    {
        cacheData.isFullyLoaded = true;
        qDebug() << QString("[DapHistoryCacheManager] Address %1 fully loaded: moreUpdate returned only duplicates")
                        .arg(walletAddr);
    }

    if(!m_isMoreUpdateMode && receivedCount == TIMER_UPDATE_LIMIT && newTransactionsCount == receivedCount)
    {
        cacheData.lastOffset = -1;
        cacheData.isFullyLoaded = false;
        qDebug() << QString("[DapHistoryCacheManager] Address %1: all %2 transactions are new, resetting for full reload")
                        .arg(walletAddr)
                        .arg(receivedCount);
    }

    qDebug() << QString("[DapHistoryCacheManager] Processed %1 transactions for address %2, %3 new, %4 updated, lastOffset=%5, isFullyLoaded=%6")
                    .arg(historyArray.size())
                    .arg(walletAddr)
                    .arg(newTransactionsCount)
                    .arg(updatedTransactionsCount)
                    .arg(cacheData.lastOffset)
                    .arg(cacheData.isFullyLoaded);

    // Emit signals if new transactions found or statuses updated
    if(newTransactionsCount > 0 || updatedTransactionsCount > 0)
    {
        if(newTransactionsCount > 0)
        {
            emit newTransactionsFound(walletName, walletAddr, newTransactionsCount);
        }

        // Emit full history for model update
        HistoryList fullHistory = getFullHistory(walletName);
        emit historyDataChanged(walletName, fullHistory);
    }

    // Emit moreHistoryLoaded if this was a pagination request
    if(m_isMoreUpdateMode)
    {
        emit moreHistoryLoaded(walletName, receivedCount);
    }

    emit dataLoadStateChanged(true);

    // Continue to next address
    m_currentAddressIndex++;
    requestNextAddress();
}

HistoryItem DapHistoryCacheManager::parseHistoryItem(const QJsonObject& value)
{
    HistoryItem item;

    item.value = value.value("value").toString();
    item.m_value = value.value("m_value").toString();
    item.m_token = value.value("m_token").toString();
    item.m_direction = value.value("m_direction").toString();
    item.x_value = value.value("x_value").toString();
    item.x_token = value.value("x_token").toString();
    item.x_direction = value.value("x_direction").toString();
    item.direction = value.value("direction").toString();
    item.token = value.value("token").toString();
    item.status = value.value("status").toString();
    item.address = value.value("address").toString();
    item.date_to_secs = value.value("date_to_secs").toString().toLongLong();
    item.date = value.value("date").toString();
    item.wallet_name = value.value("wallet_name").toString();
    item.network = value.value("network").toString();
    item.atom = value.value("atom").toString();
    item.tx_hash = value.value("tx_hash").toString();
    item.tx_status = value.value("tx_status").toString();
    item.queue_hash = value.value(Dap::KeysParam::HASH_QUEUE_KEY).toString();

    item.fee_token = value.value("fee_token").toString();
    item.fee_net = value.value("fee_net").toString();
    item.fee_validator = value.value("fee").toString();
    item.service_fee = value.value("service_fee").toString();
    item.service_fee_token = value.value("service_fee_token").toString();
    item.wallet_addr = value.value(Dap::JsonKeys::WALLET_ADDRESS).toString();

    Dap::Coin validatorFee(item.fee_validator.toStdString());
    Dap::Coin networkFee(item.fee_net.toStdString());
    Dap::Coin serviceFee(item.service_fee.toStdString());
    Dap::Coin sumFee = validatorFee + networkFee + serviceFee;

    item.fee = QString::fromStdString(sumFee.toCoinsString());

    QDateTime time = QDateTime::fromSecsSinceEpoch(item.date_to_secs);
    item.time = time.toString("hh:mm:ss");

    return item;
}

void DapHistoryCacheManager::clearCache()
{
    m_addressCache.clear();
    m_currentWalletName.clear();
    m_currentAddresses.clear();
    m_currentAddressIndex = 0;
    m_isRequestInProgress = false;
    emit cacheCleared();
}

void DapHistoryCacheManager::clearCacheForAddress(const QString& address)
{
    m_addressCache.remove(address);
}

void DapHistoryCacheManager::deleteNetworks(const QStringList& networks)
{
    QMutableHashIterator<QString, AddressCacheData> it(m_addressCache);
    while(it.hasNext())
    {
        it.next();
        if(networks.contains(it.value().network))
        {
            it.remove();
        }
    }
}

DapHistoryCacheManager::HistoryList DapHistoryCacheManager::getFullHistory(const QString& walletName) const
{
    HistoryList resultList;

    // Collect history from all addresses belonging to this wallet
    for(auto it = m_addressCache.constBegin(); it != m_addressCache.constEnd(); ++it)
    {
        if(it.value().walletName == walletName)
        {
            const auto& items = it.value().historyByHash.values();
            for(const auto& item : items)
            {
                resultList.append(item);
            }
        }
    }

    // Sort by date descending
    std::sort(resultList.begin(), resultList.end(),
              [](const HistoryItem& a, const HistoryItem& b)
              {
                  return a.date_to_secs > b.date_to_secs;
              });

    return resultList;
}

DapHistoryCacheManager::HistoryList DapHistoryCacheManager::getHistoryForAddress(const QString& address) const
{
    if(!m_addressCache.contains(address))
    {
        return HistoryList();
    }
    return m_addressCache.value(address).getSortedHistory();
}

bool DapHistoryCacheManager::hasCachedData(const QString& walletName) const
{
    for(auto it = m_addressCache.constBegin(); it != m_addressCache.constEnd(); ++it)
    {
        if(it.value().walletName == walletName && !it.value().historyByHash.isEmpty())
        {
            return true;
        }
    }
    return false;
}

bool DapHistoryCacheManager::hasCachedDataForAddress(const QString& address) const
{
    if(!m_addressCache.contains(address))
    {
        return false;
    }
    return !m_addressCache.value(address).historyByHash.isEmpty();
}

bool DapHistoryCacheManager::hasMoreData(const QString& walletName) const
{
    Q_UNUSED(walletName)

    if(m_currentAddresses.isEmpty())
    {
        return false;
    }

    for(const auto& addrInfo : m_currentAddresses)
    {
        if(!m_addressCache.contains(addrInfo.address))
        {
            // No cache yet - might have data to load
            continue;
        }

        const AddressCacheData& cache = m_addressCache.value(addrInfo.address);

        // Check if address is not fully loaded yet
        if(!cache.isFullyLoaded)
        {
            qDebug() << QString("[hasMoreData] Address %1: isFullyLoaded=false, cachedItems=%2 - has more data")
                            .arg(addrInfo.address)
                            .arg(cache.historyByHash.size());
            return true;
        }
    }

    return false;
}

void DapHistoryCacheManager::onTimerHistoryUpdate()
{
    requestUpdate();
}

void DapHistoryCacheManager::onAlarmTimeout()
{
    qWarning() << "[DapHistoryCacheManager] ALARM TIMEOUT - request took too long";
    m_isRequestInProgress = false;
    m_currentAddressIndex++;
    startUpdateTimer();
    requestNextAddress();
}

void DapHistoryCacheManager::startUpdateTimer()
{
    m_timerHistoryUpdate->start(TIME_OUT_HISTORY_UPDATE);
}

void DapHistoryCacheManager::stopUpdateTimer()
{
    m_timerHistoryUpdate->stop();
}

void DapHistoryCacheManager::stopAllUpdates()
{
    qDebug() << "[DapHistoryCacheManager] Stopping all updates";
    m_timerHistoryUpdate->stop();
    m_alarmHistoryRequest->stop();
    m_isRequestInProgress = false;
}

