#ifndef TRANSACTIONREQUESTQUEUE_H
#define TRANSACTIONREQUESTQUEUE_H

#include <QObject>
#include <QQueue>
#include <QVariantMap>
#include <QPointer>

/**
 * @brief Sequential transaction history request queue
 * @details Guarantees sequential request execution to the node.
 *          Supports pagination and batch loading by networks.
 * 
 * @note MANDATORY: requests are executed strictly sequentially,
 *       not in parallel, even if there are multiple networks.
 */
class TransactionRequestQueue : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool running READ isRunning NOTIFY runningChanged)
    Q_PROPERTY(int pendingCount READ pendingCount NOTIFY queueChanged)
    Q_PROPERTY(int completedCount READ completedCount NOTIFY progressChanged)

public:
    /**
     * @brief Single request parameters
     */
    struct RequestParams
    {
        QString walletName;         ///< Wallet name
        QString walletAddress;      ///< Wallet address
        QString networkName;        ///< Network name
        int limit = 100;            ///< Transaction limit
        int offset = 0;             ///< Offset for pagination
        bool isRefresh = false;     ///< Refresh request (new only)
        QVariantMap extraParams;    ///< Additional parameters

        bool isValid() const { 
            return !walletName.isEmpty() && !networkName.isEmpty(); 
        }
    };

    /**
     * @brief Request priority
     */
    enum class Priority
    {
        Normal = 0,     ///< Normal priority
        High = 1,       ///< High priority (refresh)
        Low = -1        ///< Low priority (loading more)
    };
    Q_ENUM(Priority)

    explicit TransactionRequestQueue(QObject *parent = nullptr);
    ~TransactionRequestQueue() override;

    // ==================== Queue Management ====================

    /**
     * @brief Add request to queue
     * @param params - request parameters
     * @param priority - priority (higher priority executes first)
     */
    void enqueue(const RequestParams &params, Priority priority = Priority::Normal);

    /**
     * @brief Add batch of requests for multiple networks
     * @param walletName - wallet name
     * @param walletAddress - wallet address
     * @param networks - network list
     * @param limitPerNetwork - limit per network
     * @param priority - priority
     */
    void enqueueBatch(const QString &walletName,
                      const QString &walletAddress,
                      const QStringList &networks,
                      int limitPerNetwork,
                      Priority priority = Priority::Normal);

    /**
     * @brief Start queue processing
     */
    Q_INVOKABLE void start();

    /**
     * @brief Stop processing (current request will complete)
     */
    Q_INVOKABLE void stop();

    /**
     * @brief Clear queue (current request is NOT interrupted)
     */
    Q_INVOKABLE void clear();

    /**
     * @brief Clear queue for specific wallet
     */
    void clearForWallet(const QString &walletName);

    // ==================== State ====================

    bool isRunning() const { return m_running; }
    int pendingCount() const { return m_queue.size(); }
    int completedCount() const { return m_completedCount; }
    int totalCount() const { return m_totalCount; }
    RequestParams currentRequest() const { return m_currentRequest; }

    /**
     * @brief Check if there are requests for wallet in queue
     */
    bool hasRequestsForWallet(const QString &walletName) const;

signals:
    // ==================== State Signals ====================

    void runningChanged(bool running);
    void queueChanged();
    void progressChanged(int completed, int total);

    // ==================== Result Signals ====================

    /**
     * @brief Request completed successfully
     * @param params - request parameters
     * @param data - received data (QByteArray with JSON)
     */
    void requestCompleted(const TransactionRequestQueue::RequestParams &params, 
                         const QVariant &data);

    /**
     * @brief Request failed with error
     * @param params - request parameters
     * @param error - error message
     */
    void requestFailed(const TransactionRequestQueue::RequestParams &params, 
                      const QString &error);

    /**
     * @brief All requests in queue completed
     */
    void allRequestsCompleted();

    /**
     * @brief Batch of requests completed
     * @param walletName - wallet name
     * @param successCount - successful request count
     * @param failCount - failed request count
     */
    void batchCompleted(const QString &walletName, int successCount, int failCount);

private slots:
    void processNextRequest();
    void onRequestFinished(const QVariant &data);

private:
    void executeRequest(const RequestParams &params);
    void sortQueue();

    struct QueueItem
    {
        RequestParams params;
        Priority priority;
        qint64 timestamp;
    };

    QQueue<QueueItem> m_queue;
    RequestParams m_currentRequest;
    bool m_running = false;
    int m_completedCount = 0;
    int m_totalCount = 0;
    
    // Optimization: lazy sorting - sort only when extracting
    bool m_needsSort = false;
    
    // Batch tracking
    QString m_currentBatchWallet;
    int m_batchSuccessCount = 0;
    int m_batchFailCount = 0;
};

// For use in QVariant
Q_DECLARE_METATYPE(TransactionRequestQueue::RequestParams)

#endif // TRANSACTIONREQUESTQUEUE_H
