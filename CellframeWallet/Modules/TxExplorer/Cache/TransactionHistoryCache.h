#ifndef TRANSACTIONHISTORYCACHE_H
#define TRANSACTIONHISTORYCACHE_H

#include <QObject>
#include <QMap>
#include <QList>
#include <QByteArray>
#include <QMutex>
#include <QTimer>
#include <QPointer>
#include <functional>

// Path relative to cellframe-ui-sdk/wallet (added via include_directories in CMake)
#include "models/transactionHistory/HistoryItemStruct.h"

/**
 * @brief Transaction history caching and fetching class
 * @details Stores transaction history by wallets and networks.
 *          Executes DapTaskRunner requests internally.
 *          Supports pagination, lazy loading, and auto-refresh.
 * 
 * @note Requests are executed strictly sequentially per network.
 *       Next network starts ONLY after previous one completes.
 */
class TransactionHistoryCache : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool loading READ isLoading NOTIFY loadingChanged)
    Q_PROPERTY(bool autoRefreshEnabled READ isAutoRefreshEnabled WRITE setAutoRefreshEnabled NOTIFY autoRefreshEnabledChanged)
    Q_PROPERTY(int totalCount READ totalCount NOTIFY totalCountChanged)

public:
    using HistoryList = QList<HistoryItem>;
    
    /**
     * @brief Request executor function type (DI for DapTaskRunner)
     * @param taskName - name of the command to execute
     * @param request - request parameters
     * @param callback - completion callback
     */
    using RequestExecutor = std::function<void(const QString &taskName,
                                               const QVariantMap &request, 
                                               std::function<void(const QVariant &)> callback)>;

    /**
     * @brief Cache metadata for a specific network
     * @details Public type returned by getMetadata()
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

    explicit TransactionHistoryCache(QObject *parent = nullptr);
    ~TransactionHistoryCache() override;

    /**
     * @brief Transaction merge mode
     */
    enum class MergeMode
    {
        Replace,    ///< Replace existing
        Append,     ///< Add to end (for pagination)
        Prepend     ///< Add to beginning (for refresh)
    };
    
    // =========================================================================
    // REQUEST EXECUTOR (DI)
    // =========================================================================
    
    /**
     * @brief Set request executor (DapTaskRunner wrapper)
     * @note Must be called before any request methods
     */
    void setRequestExecutor(RequestExecutor executor);
    
    /**
     * @brief Check if executor is configured
     */
    bool hasExecutor() const { return m_executor != nullptr; }
    
    // =========================================================================
    // CONTEXT MANAGEMENT
    // =========================================================================
    
    /**
     * @brief Network address info for requests
     */
    struct NetworkAddress
    {
        QString networkName;
        QString walletAddress;
    };
    
    struct TxHistoryEnvironment
    {
        QString nodeUrl;
        QString walletName;
        QString walletAddress;
        
        bool isValid() const
        {
            return !nodeUrl.isEmpty() && !walletName.isEmpty() && !walletAddress.isEmpty();
        }
    };
    
    using EnvironmentProvider = std::function<TxHistoryEnvironment()>;
    
    void setEnvironmentProvider(EnvironmentProvider provider);
    
    void setContext(const QString &walletName, const QStringList &networks);
    
    bool refreshEnvironment();
    
    /**
     * @brief Set active context for loading
     * @param walletName - wallet name
     * @param networks - list of networks with addresses
     */
    void setActiveContext(const QString &walletName, const QList<NetworkAddress> &networks);
    
    /**
     * @brief Get current active wallet
     */
    QString activeWallet() const { return m_activeWalletName; }
    
    // =========================================================================
    // REQUEST METHODS
    // =========================================================================
    
    /**
     * @brief Request initial history load for active context
     * @param limit - transactions per network
     */
    void requestInitial(int limit);
    
    /**
     * @brief Request refresh (new transactions only)
     * @param limit - max transactions to check
     */
    void requestRefresh(int limit);
    
    /**
     * @brief Request next page for specific network
     * @param networkName - network to load more
     * @param batchSize - number of transactions
     */
    void requestMore(const QString &networkName, int batchSize);
    
    /**
     * @brief Cancel all pending requests
     */
    void cancelRequests();
    
    /**
     * @brief Check if loading is in progress
     */
    bool isLoading() const { return m_loading; }
    
    // =========================================================================
    // AUTO-REFRESH CONTROL
    // =========================================================================
    
    /**
     * @brief Enable/disable auto-refresh timer
     */
    void setAutoRefreshEnabled(bool enabled);
    bool isAutoRefreshEnabled() const { return m_autoRefreshEnabled; }
    
    /**
     * @brief Set auto-refresh interval
     * @param intervalMs - interval in milliseconds
     */
    void setAutoRefreshInterval(int intervalMs);
    int autoRefreshInterval() const { return AUTO_REFRESH_INTERVAL_MS; }
    
    /**
     * @brief Trigger manual refresh (external notification)
     */
    Q_INVOKABLE void triggerManualRefresh();
    
    /**
     * @brief Prepare for shutdown - stop timers, cancel requests, set shutdown flag
     */
    void prepareForShutdown();
    
    // =========================================================================
    // TOTAL COUNT
    // =========================================================================
    
    /**
     * @brief Get total transaction count for active wallet
     */
    int totalCount() const;
    
    /**
     * @brief Get transaction count per network
     */
    int networkCount(const QString &networkName) const;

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

    /**
     * @brief Get next offset for pagination requests
     * @details Returns lastRequestedOffset, updated after each successful request
     * @note This is NOT the same as cached transaction count!
     */
    int getNextPaginationOffset(const QString &walletName, const QString &networkName) const;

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
     * @brief Set raw data hash (for change detection)
     */
    void setRawDataHash(const QString &walletName, const QString &networkName, const QByteArray &hash);

    /**
     * @brief Clear entire cache
     */
    void clearAll();

    /**
     * @brief Get cache metadata (for testing/debugging)
     */
    CacheMetadata getMetadata(const QString &walletName, const QString &networkName) const;
    
    /**
     * @brief Get actual count of cached transactions (for testing)
     */
    int cachedTransactionCount(const QString &walletName, const QString &networkName) const;
    
    /**
     * @brief Check if data has changed (for testing)
     */
    bool isDataChanged(const QString &walletName, const QString &networkName, const QByteArray &newHash) const;
    
    /**
     * @brief Get list of cached wallets (for testing)
     */
    QStringList cachedWallets() const;
    
    /**
     * @brief Get total cache size (for testing)
     */
    int totalCacheSize() const;
    
    /**
     * @brief Get maximum cache size per network
     */
    int maxCachePerNetwork() const { return m_maxCachePerNetwork; }

signals:
    // =========================================================================
    // LOADING STATE SIGNALS
    // =========================================================================
    
    /**
     * @brief Loading state changed
     */
    void loadingChanged(bool loading);
    
    /**
     * @brief Progress changed during loading
     * @param currentNetwork - currently loading network
     * @param networkIndex - index of current network (0-based)
     * @param totalNetworks - total networks to load
     */
    void progressChanged(const QString &currentNetwork, int networkIndex, int totalNetworks);
    
    /**
     * @brief Single network request finished
     * @param networkName - network that finished
     * @param success - true if successful
     */
    void networkRequestFinished(const QString &networkName, bool success);
    
    /**
     * @brief All requests completed
     */
    void allRequestsCompleted();
    
    // =========================================================================
    // DATA SIGNALS
    // =========================================================================
    
    /**
     * @brief Cache updated for specific network
     */
    void cacheUpdated(const QString &walletName, const QString &networkName);
    
    /**
     * @brief History data changed (for model updates)
     * @param walletName - affected wallet
     */
    void historyUpdated(const QString &walletName);

    /**
     * @brief Cache cleared
     */
    void cacheCleared(const QString &walletName);
    
    /**
     * @brief Total count changed
     */
    void totalCountChanged(int total);
    
    // =========================================================================
    // ERROR SIGNALS
    // =========================================================================
    
    /**
     * @brief Error occurred during request
     */
    void errorOccurred(const QString &walletName, const QString &networkName, const QString &error);
    
    // =========================================================================
    // AUTO-REFRESH SIGNALS
    // =========================================================================
    
    /**
     * @brief Auto-refresh enabled state changed
     */
    void autoRefreshEnabledChanged(bool enabled);

protected:
    void clearNetwork(const QString &walletName, const QString &networkName);
    void clearWallet(const QString &walletName);
    void removeNetworks(const QStringList &networks);
    QStringList cachedNetworks(const QString &walletName) const;
    void trimCache();
    void setMaxCachePerNetwork(int maxSize);
    void setTotalAvailable(const QString &walletName, const QString &networkName, int total);
    
    int loadedCount(const QString &walletName, const QString &networkName) const;

private:
    struct NetworkCacheData
    {
        HistoryList transactions;
        CacheMetadata metadata;
    };

    struct WalletCacheData
    {
        QMap<QString, NetworkCacheData> networks;
    };
    
    // =========================================================================
    // REQUEST QUEUE STATE
    // =========================================================================
    
    struct PendingRequest
    {
        QString networkName;
        QString walletAddress;
        int limit = 0;
        int offset = 0;
        bool isRefresh = false;
    };
    
    void processNextRequest();
    void executeRequest(const PendingRequest &request);
    void onRequestFinished(const QString &capturedWalletName,
                           const QString &capturedNetworkName,
                           const QString &capturedWalletAddress,
                           bool capturedIsRefresh,
                           int capturedOffset,
                           int capturedLimit,
                           const QVariant &data);
    void onRequestFailed(const QString &networkName, const QString &error);
    void setLoading(bool loading);
    void updateTotalCount();
    void startAutoRefreshTimer();
    void stopAutoRefreshTimer();
    
    // Cache data
    QMap<QString, WalletCacheData> m_cache;
    mutable QMutex m_mutex;
    int m_maxCachePerNetwork = 1000;
    static constexpr int DEFAULT_MAX_CACHE_PER_NETWORK = 1000;
    
    // Active context
    QString m_activeWalletName;
    QList<NetworkAddress> m_activeNetworks;
    
    EnvironmentProvider m_envProvider;
    TxHistoryEnvironment m_environment;
    
    QList<PendingRequest> m_requestQueue;
    PendingRequest m_currentRequest;
    bool m_loading = false;
    int m_currentNetworkIndex = 0;
    int m_totalNetworksToLoad = 0;
    
    // Request executor (DI)
    RequestExecutor m_executor;
    
    // Auto-refresh
    QTimer *m_autoRefreshTimer = nullptr;
    static constexpr int AUTO_REFRESH_INTERVAL_MS = 60000;
    static constexpr int LAST_REFRESH_LIMIT = 15;
    
    bool m_autoRefreshEnabled = true;
    
    bool m_shuttingDown = false;
    
    friend class Test_TransactionHistoryCache;
};

#endif // TRANSACTIONHISTORYCACHE_H
