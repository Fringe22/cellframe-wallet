#ifndef TRANSACTIONHISTORYCACHE_H
#define TRANSACTIONHISTORYCACHE_H

#include <QObject>
#include <QMap>
#include <QList>
#include <QByteArray>
#include <QMutex>

// Path relative to cellframe-ui-sdk/wallet (added via include_directories in CMake)
#include "models/transactionHistory/HistoryItemStruct.h"

/**
 * @brief Independent transaction history caching class
 * @details Stores transaction history by wallets and networks.
 *          Does NOT clear data when switching wallets.
 *          Supports pagination and lazy loading.
 * 
 * @note Class does not depend on singletons and managers.
 *       Created and passed as a dependency.
 */
class TransactionHistoryCache : public QObject
{
    Q_OBJECT

public:
    using HistoryList = QList<HistoryItem>;

    /**
     * @brief Cache metadata for a specific network
     */
    struct CacheMetadata
    {
        int cachedCount = 0;        ///< Actual number of transactions in cache
        int totalAvailable = -1;    ///< Total count on node (-1 = unknown)
        bool endReached = false;    ///< End of list reached
        qint64 lastUpdateTime = 0;  ///< Last update time (Unix timestamp)
        QByteArray rawDataHash;     ///< Raw data hash for comparison
        int lastRequestedOffset = 0; ///< Last requested offset (for pagination)
    };

    /**
     * @brief Cache data for a single network
     */
    struct NetworkCacheData
    {
        HistoryList transactions;   ///< Transaction list
        CacheMetadata metadata;     ///< Metadata
    };

    /**
     * @brief Cache data for a single wallet
     */
    struct WalletCacheData
    {
        QMap<QString, NetworkCacheData> networks;  ///< Data by networks
    };

    explicit TransactionHistoryCache(QObject *parent = nullptr);
    ~TransactionHistoryCache() override = default;

    // ==================== Core Operations ====================

    /**
     * @brief Transaction merge mode
     */
    enum class MergeMode
    {
        Replace,    ///< Replace existing
        Append,     ///< Add to end (for pagination)
        Prepend     ///< Add to beginning (for refresh)
    };

    /**
     * @brief Add/update transactions in cache
     * @param walletName - wallet name
     * @param networkName - network name
     * @param transactions - transaction list
     * @param mode - merge mode (Replace/Append/Prepend)
     */
    void setTransactions(const QString &walletName, 
                        const QString &networkName,
                        const HistoryList &transactions,
                        MergeMode mode = MergeMode::Replace);

    /**
     * @brief Get transactions from cache
     * @param walletName - wallet name
     * @param networkName - network name (empty = all networks)
     * @return Transaction list
     */
    HistoryList getTransactions(const QString &walletName, 
                               const QString &networkName = QString()) const;

    /**
     * @brief Get all wallet transactions across all networks
     * @param walletName - wallet name
     * @return Combined transaction list
     */
    HistoryList getAllTransactionsForWallet(const QString &walletName) const;

    /**
     * @brief Check for cached data presence
     */
    bool hasData(const QString &walletName, const QString &networkName = QString()) const;

    // ==================== Pagination ====================

    /**
     * @brief Get next offset for pagination requests
     * @details Returns lastRequestedOffset, updated after each successful request
     * @note This is NOT the same as cached transaction count!
     */
    int getNextPaginationOffset(const QString &walletName, const QString &networkName) const;
    
    /**
     * @brief Legacy method - now returns pagination offset, NOT cached count
     * @deprecated Use getNextPaginationOffset() instead. 
     *             For actual cached count use getMetadata().cachedCount or getTransactions().size()
     * @warning Name is misleading - this returns lastRequestedOffset for backward compatibility
     */
    int loadedCount(const QString &walletName, const QString &networkName) const;
    
    /**
     * @brief Get actual count of cached transactions for a network
     * @return Number of transactions currently in cache
     */
    int cachedTransactionCount(const QString &walletName, const QString &networkName) const;

    /**
     * @brief Update the last requested offset after a successful pagination request
     * @param walletName - wallet name
     * @param networkName - network name  
     * @param offset - the offset that was requested
     * @param receivedCount - how many transactions were received
     */
    void updatePaginationOffset(const QString &walletName, const QString &networkName,
                                int offset, int receivedCount);


    /**
     * @brief Check if more data is available for loading
     */
    bool hasMoreData(const QString &walletName, const QString &networkName) const;

    /**
     * @brief Set end of list reached flag
     */
    void setEndReached(const QString &walletName, const QString &networkName, bool reached = true);

    /**
     * @brief Set total transactions count on node
     */
    void setTotalAvailable(const QString &walletName, const QString &networkName, int total);

    // ==================== Metadata ====================

    /**
     * @brief Get cache metadata
     */
    CacheMetadata getMetadata(const QString &walletName, const QString &networkName) const;

    /**
     * @brief Set raw data hash (for change detection)
     */
    void setRawDataHash(const QString &walletName, const QString &networkName, const QByteArray &hash);

    /**
     * @brief Check if data has changed
     */
    bool isDataChanged(const QString &walletName, const QString &networkName, const QByteArray &newHash) const;

    // ==================== Clearing ====================

    /**
     * @brief Clear cache for a specific network
     */
    void clearNetwork(const QString &walletName, const QString &networkName);

    /**
     * @brief Clear cache for entire wallet
     */
    void clearWallet(const QString &walletName);

    /**
     * @brief Clear entire cache
     */
    void clearAll();

    /**
     * @brief Remove specific networks from all wallets
     * @param networks - list of network names to remove
     */
    void removeNetworks(const QStringList &networks);

    // ==================== Utilities ====================

    /**
     * @brief Get list of cached wallets
     */
    QStringList cachedWallets() const;

    /**
     * @brief Get list of cached networks for wallet
     */
    QStringList cachedNetworks(const QString &walletName) const;

    /**
     * @brief Get total cache size (transaction count)
     */
    int totalCacheSize() const;

    /**
     * @brief Trim cache to maximum size
     * @details Removes oldest transactions if limit exceeded
     */
    void trimCache();

    /**
     * @brief Set maximum cache size per network
     * @param maxSize - maximum transaction count (0 = no limit)
     */
    void setMaxCachePerNetwork(int maxSize);

    /**
     * @brief Get maximum cache size per network
     */
    int maxCachePerNetwork() const { return m_maxCachePerNetwork; }

signals:
    /**
     * @brief Cache updated for specific network
     */
    void cacheUpdated(const QString &walletName, const QString &networkName);

    /**
     * @brief Cache cleared
     */
    void cacheCleared(const QString &walletName);

private:
    QMap<QString, WalletCacheData> m_cache;  ///< wallet -> cache data
    mutable QMutex m_mutex;                   ///< Thread safety
    
    // Memory leak protection: cache limit
    int m_maxCachePerNetwork = 1000;  ///< Max transactions per network (0 = no limit)
    
    static constexpr int DEFAULT_MAX_CACHE_PER_NETWORK = 1000;
};

#endif // TRANSACTIONHISTORYCACHE_H
