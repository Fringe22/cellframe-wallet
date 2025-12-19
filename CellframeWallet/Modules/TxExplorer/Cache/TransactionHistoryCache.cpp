#include "TransactionHistoryCache.h"

#include <QMutexLocker>
#include <QDateTime>
#include <QDebug>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <algorithm>

#include "Helpers/CommandKeys.h"

static const QString kWalletHistoryCommand = QStringLiteral("DapGetWalletHistoryCommand");

TransactionHistoryCache::TransactionHistoryCache(QObject *parent)
    : QObject(parent)
    , m_autoRefreshTimer(new QTimer(this))
{
    m_autoRefreshTimer->setSingleShot(false);
    connect(m_autoRefreshTimer, &QTimer::timeout, this, [this]() {
        if (!m_shuttingDown && m_autoRefreshEnabled && !m_loading)
        {
            qDebug() << "[TransactionHistoryCache] Auto-refresh timer triggered";
            triggerManualRefresh();
        }
    });
}

TransactionHistoryCache::~TransactionHistoryCache()
{
    m_shuttingDown = true;
    stopAutoRefreshTimer();
    cancelRequests();
}


void TransactionHistoryCache::setRequestExecutor(RequestExecutor executor)
{
    m_executor = std::move(executor);
}


void TransactionHistoryCache::setEnvironmentProvider(EnvironmentProvider provider)
{
    m_envProvider = std::move(provider);
}

void TransactionHistoryCache::setContext(const QString &walletName, const QStringList &networks)
{
    bool walletChanged = (m_activeWalletName != walletName);
    
    m_activeWalletName = walletName;
    m_environment.walletName = walletName;
    
    if (walletChanged)
    {
        cancelRequests();
    }
}

bool TransactionHistoryCache::refreshEnvironment()
{
    if (!m_envProvider)
    {
        qWarning() << "[TransactionHistoryCache] refreshEnvironment: no provider configured";
        return false;
    }
    
    TxHistoryEnvironment oldEnv = m_environment;
    TxHistoryEnvironment newEnv = m_envProvider();
    
    newEnv.walletName = m_activeWalletName;
    
    if (!newEnv.isValid())
    {
        qWarning() << "[TransactionHistoryCache] refreshEnvironment: provider returned invalid environment";
        return false;
    }
    
    bool nodeUrlChanged = (oldEnv.nodeUrl != newEnv.nodeUrl);
    bool walletAddressChanged = (oldEnv.walletAddress != newEnv.walletAddress);
    
    m_environment = newEnv;
    
    if (nodeUrlChanged || walletAddressChanged)
    {
        cancelRequests();
    }
    
    return true;
}

void TransactionHistoryCache::setActiveContext(const QString &walletName, 
                                               const QList<NetworkAddress> &networks)
{
    if (walletName == m_activeWalletName)
    {
        m_activeNetworks = networks;
        qDebug() << "[TransactionHistoryCache] Updated networks for" << walletName 
                 << ":" << networks.size();
        return;
    }
    
    // Cancel pending requests for old wallet
    if (!m_activeWalletName.isEmpty())
    {
        cancelRequests();
    }
    
    m_activeWalletName = walletName;
    m_activeNetworks = networks;
    
    qDebug() << "[TransactionHistoryCache] Active context set:"
             << "wallet=" << walletName
             << "networks=" << networks.size();
}


void TransactionHistoryCache::requestInitial(int limit)
{
    if (m_activeWalletName.isEmpty() || m_activeNetworks.isEmpty())
    {
        qWarning() << "[TransactionHistoryCache] requestInitial: no active context";
        return;
    }
    
    if (!m_executor)
    {
        qWarning() << "[TransactionHistoryCache] requestInitial: no executor configured";
        return;
    }
    
    stopAutoRefreshTimer();
    
    cancelRequests();
    
    qDebug() << "[TransactionHistoryCache] requestInitial:"
             << "wallet=" << m_activeWalletName
             << "networks=" << m_activeNetworks.size()
             << "limit=" << limit;
    
    m_requestQueue.clear();
    m_currentNetworkIndex = 0;
    m_totalNetworksToLoad = m_activeNetworks.size();
    
    for (const auto &net : m_activeNetworks)
    {
        PendingRequest req;
        req.networkName = net.networkName;
        req.walletAddress = net.walletAddress;
        req.limit = limit;
        req.offset = 0;
        req.isRefresh = false;
        m_requestQueue.append(req);
    }
    
    setLoading(true);
    processNextRequest();
}

void TransactionHistoryCache::requestRefresh(int limit)
{
    if (m_activeWalletName.isEmpty() || m_activeNetworks.isEmpty())
    {
        qWarning() << "[TransactionHistoryCache] requestRefresh: no active context";
        return;
    }
    
    if (!m_executor)
    {
        qWarning() << "[TransactionHistoryCache] requestRefresh: no executor configured";
        return;
    }
    
    if (m_loading)
    {
        qDebug() << "[TransactionHistoryCache] requestRefresh: already loading, skipping";
        return;
    }
    
    stopAutoRefreshTimer();
    
    qDebug() << "[TransactionHistoryCache] requestRefresh:"
             << "wallet=" << m_activeWalletName
             << "networks=" << m_activeNetworks.size()
             << "limit=" << limit;
    
    m_requestQueue.clear();
    m_currentNetworkIndex = 0;
    m_totalNetworksToLoad = m_activeNetworks.size();
    
    for (const auto &net : m_activeNetworks)
    {
        PendingRequest req;
        req.networkName = net.networkName;
        req.walletAddress = net.walletAddress;
        req.limit = limit;
        req.offset = 0;
        req.isRefresh = true;
        m_requestQueue.append(req);
    }
    
    setLoading(true);
    processNextRequest();
}

void TransactionHistoryCache::requestMore(const QString &networkName, int batchSize)
{
    if (m_activeWalletName.isEmpty())
    {
        qWarning() << "[TransactionHistoryCache] requestMore: no active context";
        return;
    }
    
    if (!m_executor)
    {
        qWarning() << "[TransactionHistoryCache] requestMore: no executor configured";
        return;
    }
    
    // Find network address
    QString walletAddress;
    for (const auto &net : m_activeNetworks)
    {
        if (net.networkName == networkName)
        {
            walletAddress = net.walletAddress;
            break;
        }
    }
    
    if (walletAddress.isEmpty())
    {
        qWarning() << "[TransactionHistoryCache] requestMore: network not in active context:" 
                   << networkName;
        return;
    }
    
    int offset = getNextPaginationOffset(m_activeWalletName, networkName);
    
    if (!hasMoreData(m_activeWalletName, networkName))
    {
        qDebug() << "[TransactionHistoryCache] requestMore: no more data for" << networkName;
        return;
    }
    
    qDebug() << "[TransactionHistoryCache] requestMore:"
             << "network=" << networkName
             << "offset=" << offset
             << "batchSize=" << batchSize;
    
    PendingRequest req;
    req.networkName = networkName;
    req.walletAddress = walletAddress;
    req.limit = batchSize;
    req.offset = offset;
    req.isRefresh = false;
    
    m_requestQueue.append(req);
    m_totalNetworksToLoad = m_requestQueue.size();
    
    if (!m_loading)
    {
        setLoading(true);
        processNextRequest();
    }
}

void TransactionHistoryCache::cancelRequests()
{
    int pending = m_requestQueue.size();
    bool wasLoading = m_loading;
    
    m_requestQueue.clear();
    m_currentRequest = PendingRequest{};
    m_currentNetworkIndex = 0;
    m_totalNetworksToLoad = 0;
    
    if (m_loading)
    {
        setLoading(false);
    }
    
    qDebug() << "[TransactionHistoryCache] CANCEL -> drained"
             << "wasLoading=" << wasLoading
             << "pendingRequests=" << pending
             << "signalsSuppressed=" << m_shuttingDown;
}

void TransactionHistoryCache::processNextRequest()
{
    if (m_shuttingDown)
    {
        return;
    }
    
    if (m_requestQueue.isEmpty())
    {
        qDebug() << "[TransactionHistoryCache] QUEUE DRAINED -> loading=false"
                 << "wallet=" << m_activeWalletName;
        setLoading(false);
        startAutoRefreshTimer();
        
        if (!m_shuttingDown)
        {
            emit allRequestsCompleted();
        }
        return;
    }
    
    m_currentRequest = m_requestQueue.takeFirst();
    m_currentNetworkIndex++;
    
    if (!m_shuttingDown)
    {
        emit progressChanged(m_currentRequest.networkName, 
                            m_currentNetworkIndex, 
                            m_totalNetworksToLoad);
    }
    
    executeRequest(m_currentRequest);
}

void TransactionHistoryCache::executeRequest(const PendingRequest &request)
{
    if (m_shuttingDown || !m_executor)
    {
        return;
    }
    
    if (request.networkName.isEmpty())
    {
        qWarning() << "[TransactionHistoryCache] executeRequest: empty networkName, rejecting";
        onRequestFailed("", "Empty network name");
        return;
    }
    
    if (!m_environment.isValid())
    {
        if (!refreshEnvironment())
        {
            qWarning() << "[TransactionHistoryCache] executeRequest: failed to refresh environment";
            onRequestFailed(request.networkName, "Environment not configured");
            return;
        }
    }
    
    qDebug() << "[TransactionHistoryCache] START network=" << request.networkName
             << "wallet=" << m_activeWalletName
             << "offset=" << request.offset
             << "limit=" << request.limit
             << "isRefresh=" << request.isRefresh;
    
    QVariantMap fullRequest;
    
    fullRequest[Dap::KeysParam::NODE_URL] = m_environment.nodeUrl;
    
    fullRequest[Dap::KeysParam::WALLET_NAME] = m_activeWalletName;
    fullRequest[Dap::KeysParam::WALLET_ADDRESS] = request.walletAddress;
    fullRequest[Dap::KeysParam::NETWORK_NAME] = request.networkName;
    fullRequest[Dap::KeysParam::LIMIT] = request.limit;
    fullRequest[Dap::KeysParam::OFFSET] = request.offset;
    
    QString capturedWalletName = m_activeWalletName;
    QString capturedNetworkName = request.networkName;
    QString capturedWalletAddress = request.walletAddress;
    bool capturedIsRefresh = request.isRefresh;
    int capturedOffset = request.offset;
    int capturedLimit = request.limit;
    
    QPointer<TransactionHistoryCache> guard(this);
    
    m_executor(kWalletHistoryCommand, fullRequest, 
               [guard, capturedWalletName, capturedNetworkName, 
                capturedWalletAddress, capturedIsRefresh, capturedOffset, capturedLimit](const QVariant &data) {
        if (!guard)
        {
            return;
        }
        
        guard->onRequestFinished(capturedWalletName, capturedNetworkName, 
                                capturedWalletAddress, capturedIsRefresh, capturedOffset, 
                                capturedLimit, data);
    });
}


void TransactionHistoryCache::setTransactions(const QString &walletName,
                                              const QString &networkName,
                                              const HistoryList &transactions,
                                              MergeMode mode)
{
    if (walletName.isEmpty() || networkName.isEmpty())
    {
        qWarning() << "[TransactionHistoryCache] Invalid wallet or network name";
        return;
    }

    QMutexLocker locker(&m_mutex);

    auto &walletData = m_cache[walletName];
    auto &networkData = walletData.networks[networkName];

    switch (mode)
    {
    case MergeMode::Replace:
        networkData.transactions = transactions;
        break;
        
    case MergeMode::Append:
    {
        // Add new transactions to END, avoiding duplicates by hash
        QSet<QString> existingHashes;
        for (const auto &tx : networkData.transactions)
        {
            existingHashes.insert(tx.tx_hash);
        }

        for (const auto &tx : transactions)
        {
            if (!existingHashes.contains(tx.tx_hash))
            {
                networkData.transactions.append(tx);
            }
        }
        break;
    }
    
    case MergeMode::Prepend:
    {
        // Optimized: Insert at BEGINNING without copying entire list
        // Avoid duplicates by hash
        QSet<QString> existingHashes;
        existingHashes.reserve(networkData.transactions.size());
        for (const auto &tx : networkData.transactions)
        {
            existingHashes.insert(tx.tx_hash);
        }

        // Collect only unique new transactions
        HistoryList uniqueNew;
        uniqueNew.reserve(transactions.size());
        for (const auto &tx : transactions)
        {
            if (!existingHashes.contains(tx.tx_hash))
            {
                uniqueNew.append(tx);
            }
        }
        
        // Prepend: insert at beginning of existing list (more efficient than creating new)
        if (!uniqueNew.isEmpty())
        {
            // Qt6 QList is a deque, insertion at beginning is relatively efficient
            for (int i = uniqueNew.size() - 1; i >= 0; --i)
            {
                networkData.transactions.prepend(uniqueNew.at(i));
            }
        }
        break;
    }
    }

    networkData.metadata.cachedCount = networkData.transactions.size();
    networkData.metadata.lastUpdateTime = QDateTime::currentSecsSinceEpoch();
    
    // Trim if exceeded limit
    if (m_maxCachePerNetwork > 0 && networkData.transactions.size() > m_maxCachePerNetwork)
    {
        int toRemove = networkData.transactions.size() - m_maxCachePerNetwork;
        networkData.transactions.remove(m_maxCachePerNetwork, toRemove);
        networkData.metadata.cachedCount = networkData.transactions.size();
        qDebug() << QString("[TransactionHistoryCache] Auto-trimmed %1 transactions for %2/%3")
                        .arg(toRemove)
                        .arg(walletName, networkName);
    }

    int finalSize = networkData.transactions.size();
    locker.unlock();

    qDebug() << QString("[TransactionHistoryCache] Updated cache for %1/%2: %3 transactions (mode: %4)")
                    .arg(walletName, networkName)
                    .arg(finalSize)
                    .arg(static_cast<int>(mode));

    if (!m_shuttingDown)
    {
        emit cacheUpdated(walletName, networkName);
    }
}

TransactionHistoryCache::HistoryList TransactionHistoryCache::getTransactions(
    const QString &walletName,
    const QString &networkName) const
{
    QMutexLocker locker(&m_mutex);

    if (!m_cache.contains(walletName))
    {
        return {};
    }

    const auto &walletData = m_cache[walletName];

    if (networkName.isEmpty())
    {
        // Return all wallet transactions
        HistoryList result;
        for (const auto &networkData : walletData.networks)
        {
            result.append(networkData.transactions);
        }
        return result;
    }

    if (!walletData.networks.contains(networkName))
    {
        return {};
    }

    return walletData.networks[networkName].transactions;
}

TransactionHistoryCache::HistoryList TransactionHistoryCache::getAllTransactionsForWallet(
    const QString &walletName) const
{
    return getTransactions(walletName, QString());
}

bool TransactionHistoryCache::hasData(const QString &walletName, const QString &networkName) const
{
    QMutexLocker locker(&m_mutex);

    if (!m_cache.contains(walletName))
    {
        return false;
    }

    const auto &walletData = m_cache[walletName];

    if (networkName.isEmpty())
    {
        return !walletData.networks.isEmpty();
    }

    return walletData.networks.contains(networkName) &&
           !walletData.networks[networkName].transactions.isEmpty();
}


int TransactionHistoryCache::getNextPaginationOffset(const QString &walletName, const QString &networkName) const
{
    QMutexLocker locker(&m_mutex);

    if (!m_cache.contains(walletName) ||
        !m_cache[walletName].networks.contains(networkName))
    {
        return 0;
    }

    // Return lastRequestedOffset for proper pagination
    // This ensures we request the next batch even if previous response had duplicates
    return m_cache[walletName].networks[networkName].metadata.lastRequestedOffset;
}

int TransactionHistoryCache::loadedCount(const QString &walletName, const QString &networkName) const
{
    // DEPRECATED: For backward compatibility, redirect to pagination offset
    return getNextPaginationOffset(walletName, networkName);
}

int TransactionHistoryCache::cachedTransactionCount(const QString &walletName, const QString &networkName) const
{
    QMutexLocker locker(&m_mutex);
    
    if (!m_cache.contains(walletName) ||
        !m_cache[walletName].networks.contains(networkName))
    {
        return 0;
    }
    
    return m_cache[walletName].networks[networkName].metadata.cachedCount;
}

void TransactionHistoryCache::updatePaginationOffset(const QString &walletName, 
                                                      const QString &networkName,
                                                      int offset, int receivedCount)
{
    QMutexLocker locker(&m_mutex);
    
    if (!m_cache.contains(walletName) ||
        !m_cache[walletName].networks.contains(networkName))
    {
        return;
    }
    
    auto &metadata = m_cache[walletName].networks[networkName].metadata;
    
    // Update to next offset (current offset + received count)
    int newOffset = offset + receivedCount;
    if (newOffset > metadata.lastRequestedOffset)
    {
        metadata.lastRequestedOffset = newOffset;
        qDebug() << "[TransactionHistoryCache] Pagination offset for" 
                 << networkName << ":" << metadata.lastRequestedOffset;
    }
}

bool TransactionHistoryCache::hasMoreData(const QString &walletName, const QString &networkName) const
{
    QMutexLocker locker(&m_mutex);

    if (!m_cache.contains(walletName) ||
        !m_cache[walletName].networks.contains(networkName))
    {
        return true; // If no data - possibly something to load
    }

    const auto &metadata = m_cache[walletName].networks[networkName].metadata;

    if (metadata.endReached)
    {
        return false;
    }

    if (metadata.totalAvailable >= 0)
    {
        // Use lastRequestedOffset, not cachedCount!
        // cachedCount may be lower due to duplicate filtering
        return metadata.lastRequestedOffset < metadata.totalAvailable;
    }

    return true; // Unknown total count - assume more available
}

void TransactionHistoryCache::setEndReached(const QString &walletName,
                                            const QString &networkName,
                                            bool reached)
{
    QMutexLocker locker(&m_mutex);

    if (m_cache.contains(walletName) &&
        m_cache[walletName].networks.contains(networkName))
    {
        m_cache[walletName].networks[networkName].metadata.endReached = reached;
    }
}

void TransactionHistoryCache::setTotalAvailable(const QString &walletName,
                                                const QString &networkName,
                                                int total)
{
    QMutexLocker locker(&m_mutex);

    if (!m_cache.contains(walletName))
    {
        m_cache[walletName] = WalletCacheData{};
    }

    if (!m_cache[walletName].networks.contains(networkName))
    {
        m_cache[walletName].networks[networkName] = NetworkCacheData{};
    }

    m_cache[walletName].networks[networkName].metadata.totalAvailable = total;
}


TransactionHistoryCache::CacheMetadata TransactionHistoryCache::getMetadata(
    const QString &walletName,
    const QString &networkName) const
{
    QMutexLocker locker(&m_mutex);

    if (!m_cache.contains(walletName) ||
        !m_cache[walletName].networks.contains(networkName))
    {
        return CacheMetadata{};
    }

    return m_cache[walletName].networks[networkName].metadata;
}

void TransactionHistoryCache::setRawDataHash(const QString &walletName,
                                             const QString &networkName,
                                             const QByteArray &hash)
{
    QMutexLocker locker(&m_mutex);

    if (!m_cache.contains(walletName))
    {
        m_cache[walletName] = WalletCacheData{};
    }

    if (!m_cache[walletName].networks.contains(networkName))
    {
        m_cache[walletName].networks[networkName] = NetworkCacheData{};
    }

    m_cache[walletName].networks[networkName].metadata.rawDataHash = hash;
}

bool TransactionHistoryCache::isDataChanged(const QString &walletName,
                                            const QString &networkName,
                                            const QByteArray &newHash) const
{
    QMutexLocker locker(&m_mutex);

    if (!m_cache.contains(walletName) ||
        !m_cache[walletName].networks.contains(networkName))
    {
        return true; // No data - consider changed
    }

    return m_cache[walletName].networks[networkName].metadata.rawDataHash != newHash;
}


void TransactionHistoryCache::clearNetwork(const QString &walletName, const QString &networkName)
{
    QMutexLocker locker(&m_mutex);

    if (m_cache.contains(walletName))
    {
        m_cache[walletName].networks.remove(networkName);
        qDebug() << QString("[TransactionHistoryCache] Cleared cache for %1/%2")
                        .arg(walletName, networkName);
    }
}

void TransactionHistoryCache::clearWallet(const QString &walletName)
{
    QMutexLocker locker(&m_mutex);

    m_cache.remove(walletName);
    qDebug() << QString("[TransactionHistoryCache] Cleared cache for wallet: %1")
                    .arg(walletName);

    locker.unlock();
    emit cacheCleared(walletName);
}

void TransactionHistoryCache::clearAll()
{
    QMutexLocker locker(&m_mutex);

    m_cache.clear();
    qDebug() << "[TransactionHistoryCache] Cleared all cache";

    locker.unlock();
    emit cacheCleared(QString());
}

void TransactionHistoryCache::removeNetworks(const QStringList &networks)
{
    QMutexLocker locker(&m_mutex);

    for (auto &walletData : m_cache)
    {
        for (const QString &network : networks)
        {
            walletData.networks.remove(network);
        }
    }

    qDebug() << QString("[TransactionHistoryCache] Removed networks: %1")
                    .arg(networks.join(", "));
}


QStringList TransactionHistoryCache::cachedWallets() const
{
    QMutexLocker locker(&m_mutex);
    return m_cache.keys();
}

QStringList TransactionHistoryCache::cachedNetworks(const QString &walletName) const
{
    QMutexLocker locker(&m_mutex);

    if (!m_cache.contains(walletName))
    {
        return {};
    }

    return m_cache[walletName].networks.keys();
}

int TransactionHistoryCache::totalCacheSize() const
{
    QMutexLocker locker(&m_mutex);

    int total = 0;
    for (const auto &walletData : m_cache)
    {
        for (const auto &networkData : walletData.networks)
        {
            total += networkData.transactions.size();
        }
    }
    return total;
}

void TransactionHistoryCache::setMaxCachePerNetwork(int maxSize)
{
    QMutexLocker locker(&m_mutex);
    m_maxCachePerNetwork = maxSize;
    locker.unlock();
    
    // Apply limit to existing data
    if (maxSize > 0)
    {
        trimCache();
    }
}

void TransactionHistoryCache::trimCache()
{
    QMutexLocker locker(&m_mutex);
    
    if (m_maxCachePerNetwork <= 0)
    {
        return;  // No limit
    }
    
    int trimmedTotal = 0;
    
    for (auto &walletData : m_cache)
    {
        for (auto &networkData : walletData.networks)
        {
            int currentSize = networkData.transactions.size();
            if (currentSize > m_maxCachePerNetwork)
            {
                int toRemove = currentSize - m_maxCachePerNetwork;
                // Remove oldest (at list end, since newest at beginning)
                networkData.transactions.remove(m_maxCachePerNetwork, toRemove);
                networkData.metadata.cachedCount = networkData.transactions.size();
                trimmedTotal += toRemove;
            }
        }
    }
    
    if (trimmedTotal > 0)
    {
        qDebug() << QString("[TransactionHistoryCache] Trimmed %1 transactions to stay within limit %2")
                        .arg(trimmedTotal)
                        .arg(m_maxCachePerNetwork);
    }
}


void TransactionHistoryCache::onRequestFinished(const QString &capturedWalletName,
                                                 const QString &capturedNetworkName,
                                                 const QString &capturedWalletAddress,
                                                 bool capturedIsRefresh,
                                                 int capturedOffset,
                                                 int capturedLimit,
                                                 const QVariant &data)
{
    qDebug() << "[TransactionHistoryCache] FINISH network=" << capturedNetworkName << "status=success";
    
    QByteArray byteData = data.toByteArray();
    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(byteData, &parseError);
    
    if (parseError.error != QJsonParseError::NoError)
    {
        qWarning() << "[TransactionHistoryCache] JSON parse error:" << parseError.errorString();
        onRequestFailed(capturedNetworkName, parseError.errorString());
        return;
    }
    
    QJsonObject root = doc.object();
    
    if (root.contains("error") && !root["error"].toString().isEmpty())
    {
        onRequestFailed(capturedNetworkName, root["error"].toString());
        return;
    }
    
    QJsonArray historyArray = root["history"].toArray();
    
    qDebug() << "[TransactionHistoryCache] Received" << historyArray.size() 
             << "transactions for" << capturedNetworkName;
    
    HistoryList transactions;
    transactions.reserve(historyArray.size());
    
    int txIndex = 0;
    for (const QJsonValue &val : historyArray)
    {
        QJsonObject txObj = val.toObject();
        
        HistoryItem item;
        item.network = capturedNetworkName;
        item.wallet_name = txObj["wallet_name"].toString();
        if (item.wallet_name.isEmpty())
        {
            item.wallet_name = capturedWalletName;
        }
        item.tx_hash = txObj["tx_hash"].toString();
        item.atom = txObj["atom"].toString();
        item.date = txObj["date"].toString();
        item.status = txObj["status"].toString();
        item.direction = txObj["direction"].toString();
        item.tx_status = txObj["tx_status"].toString();
        item.address = txObj["address"].toString();
        item.token = txObj["token"].toString();
        item.value = txObj["value"].toString();
        item.wallet_addr = capturedWalletAddress;
        item.date_to_secs = txObj["date_to_secs"].toString().toLongLong();
        
        QDateTime time = QDateTime::fromSecsSinceEpoch(item.date_to_secs);
        item.time = time.toString("hh:mm:ss");
        
        item.fee_token = txObj["fee_token"].toString();
        item.fee_net = txObj["fee_net"].toString();
        item.fee_validator = txObj["fee"].toString();
        item.queue_hash = txObj["hash_queue"].toString();
        
        QString validatorFeeStr = item.fee_validator;
        QString networkFeeStr = item.fee_net;
        if (!validatorFeeStr.isEmpty() && !networkFeeStr.isEmpty())
        {
            double validatorFee = validatorFeeStr.toDouble();
            double networkFee = networkFeeStr.toDouble();
            item.fee = QString::number(validatorFee + networkFee, 'f', 9);
        }
        else if (!validatorFeeStr.isEmpty())
        {
            item.fee = validatorFeeStr;
        }
        else if (!networkFeeStr.isEmpty())
        {
            item.fee = networkFeeStr;
        }
        
        item.m_value = txObj["m_value"].toString();
        item.m_token = txObj["m_token"].toString();
        item.m_direction = txObj["m_direction"].toString();
        
        item.x_value = txObj["x_value"].toString();
        item.x_token = txObj["x_token"].toString();
        item.x_direction = txObj["x_direction"].toString();
        
        if (!item.tx_hash.isEmpty())
        {
            transactions.append(item);
        }
        
        ++txIndex;
    }
    
    MergeMode mode = capturedIsRefresh ? MergeMode::Prepend :
                     (capturedOffset > 0 ? MergeMode::Append : MergeMode::Replace);
    
    setTransactions(capturedWalletName, capturedNetworkName, transactions, mode);
    
    updatePaginationOffset(capturedWalletName, capturedNetworkName, 
                          capturedOffset, transactions.size());
    
    if (transactions.size() < capturedLimit)
    {
        setEndReached(capturedWalletName, capturedNetworkName, true);
        qDebug() << "[TransactionHistoryCache] End reached for" << capturedNetworkName;
    }
    
    int oldCount = totalCount();
    updateTotalCount();
    int newCount = totalCount();
    
    bool isCurrentContext = (m_activeWalletName == capturedWalletName);
    if (!isCurrentContext)
    {
        qDebug() << "[TransactionHistoryCache] Context changed, data cached but UI not updated";
        return;
    }
    
    if (oldCount != newCount && !m_shuttingDown)
    {
        emit totalCountChanged(newCount);
    }
    
    if (!m_shuttingDown)
    {
        emit networkRequestFinished(capturedNetworkName, true);
        emit historyUpdated(capturedWalletName);
    }
    
    processNextRequest();
}

void TransactionHistoryCache::onRequestFailed(const QString &networkName, const QString &error)
{
    if (m_shuttingDown)
    {
        return;
    }
    
    qWarning() << "[TransactionHistoryCache] FINISH network=" << networkName << "status=FAIL error=" << error;
    
    if (!m_shuttingDown)
    {
        emit networkRequestFinished(networkName, false);
        emit errorOccurred(m_activeWalletName, networkName, error);
    }
    
    // Continue with next network even on error (strictly sequential)
    processNextRequest();
}


void TransactionHistoryCache::setLoading(bool loading)
{
    if (m_loading == loading)
    {
        return;
    }
    
    m_loading = loading;
    qDebug() << "[TransactionHistoryCache] Loading:" << m_loading;
    
    if (!m_shuttingDown)
    {
        emit loadingChanged(m_loading);
    }
}


int TransactionHistoryCache::totalCount() const
{
    if (m_activeWalletName.isEmpty())
    {
        return 0;
    }
    
    QMutexLocker locker(&m_mutex);
    
    if (!m_cache.contains(m_activeWalletName))
    {
        return 0;
    }
    
    int total = 0;
    const auto &walletData = m_cache[m_activeWalletName];
    for (const auto &networkData : walletData.networks)
    {
        total += networkData.transactions.size();
    }
    return total;
}

int TransactionHistoryCache::networkCount(const QString &networkName) const
{
    return cachedTransactionCount(m_activeWalletName, networkName);
}

void TransactionHistoryCache::updateTotalCount()
{
    // Called after cache update to recalculate total
    // The actual count is computed in totalCount()
}


void TransactionHistoryCache::setAutoRefreshEnabled(bool enabled)
{
    if (m_autoRefreshEnabled == enabled)
    {
        return;
    }
    
    m_autoRefreshEnabled = enabled;
    qDebug() << "[TransactionHistoryCache] Auto-refresh enabled:" << m_autoRefreshEnabled;
    
    if (m_autoRefreshEnabled && !m_loading)
    {
        startAutoRefreshTimer();
    }
    else if (!m_autoRefreshEnabled)
    {
        stopAutoRefreshTimer();
    }
    
    if (!m_shuttingDown)
    {
        emit autoRefreshEnabledChanged(m_autoRefreshEnabled);
    }
}

void TransactionHistoryCache::setAutoRefreshInterval(int intervalMs)
{
    qDebug() << "[TransactionHistoryCache] Auto-refresh interval:" << intervalMs << "ms";
}

void TransactionHistoryCache::triggerManualRefresh()
{
    if (m_activeWalletName.isEmpty())
    {
        qDebug() << "[TransactionHistoryCache] triggerManualRefresh: no active context";
        return;
    }
    
    if (m_loading)
    {
        qDebug() << "[TransactionHistoryCache] triggerManualRefresh: already loading, skipping";
        return;
    }
    
    qDebug() << "[TransactionHistoryCache] Manual refresh triggered";
    requestRefresh(LAST_REFRESH_LIMIT);
}

void TransactionHistoryCache::prepareForShutdown()
{
    qDebug() << "[TransactionHistoryCache] SHUTDOWN INITIATED"
             << "loading=" << m_loading
             << "pending=" << m_requestQueue.size()
             << "wallet=" << m_activeWalletName;
    
    m_shuttingDown = true;
    
    // Stop auto-refresh timer
    if (m_autoRefreshTimer)
    {
        m_autoRefreshTimer->stop();
    }
    
    // Cancel any pending requests
    cancelRequests();
    
    // Clear loading state
    if (m_loading)
    {
        m_loading = false;
        emit loadingChanged(false);
    }
    
    qDebug() << "[TransactionHistoryCache] SHUTDOWN COMPLETE - all timers stopped, all requests cancelled";
}

void TransactionHistoryCache::startAutoRefreshTimer()
{
    if (!m_autoRefreshEnabled || m_shuttingDown)
    {
        return;
    }
    
    if (!m_autoRefreshTimer->isActive())
    {
        m_autoRefreshTimer->start(AUTO_REFRESH_INTERVAL_MS);
        qDebug() << "[TransactionHistoryCache] Auto-refresh timer started:" 
                 << AUTO_REFRESH_INTERVAL_MS << "ms";
    }
}

void TransactionHistoryCache::stopAutoRefreshTimer()
{
    if (m_autoRefreshTimer && m_autoRefreshTimer->isActive())
    {
        m_autoRefreshTimer->stop();
        qDebug() << "[TransactionHistoryCache] Auto-refresh timer stopped";
    }
}

