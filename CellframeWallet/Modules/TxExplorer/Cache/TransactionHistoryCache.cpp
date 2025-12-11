#include "TransactionHistoryCache.h"

#include <QMutexLocker>
#include <QDateTime>
#include <QDebug>
#include <algorithm>

TransactionHistoryCache::TransactionHistoryCache(QObject *parent)
    : QObject(parent)
{
}

// ==================== Core Operations ====================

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

    emit cacheUpdated(walletName, networkName);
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

// ==================== Pagination ====================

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
    // WARNING: This is misleading - name suggests count but returns offset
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

// ==================== Metadata ====================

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

// ==================== Clearing ====================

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

// ==================== Utilities ====================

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

