#ifndef TRANSACTIONREQUESTQUEUE_H
#define TRANSACTIONREQUESTQUEUE_H

#include <QObject>
#include <QQueue>
#include <QVariantMap>
#include <QPointer>
#include <functional>

/**
 * @brief Sequential transaction history request queue
 * @details Guarantees sequential request execution to the node.
 *          Supports pagination and batch loading by networks.
 * 
 * @note MANDATORY: requests are executed strictly sequentially,
 *       not in parallel, even if there are multiple networks.
 * 
 * @note Uses Dependency Injection for request execution.
 *       Call setRequestExecutor() before using enqueue().
 */
class TransactionRequestQueue : public QObject
{
    Q_OBJECT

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

    using RequestCallback = std::function<void(const QVariant &data)>;
    
    using RequestExecutor = std::function<void(const QVariantMap &request, RequestCallback callback)>;

    explicit TransactionRequestQueue(QObject *parent = nullptr);
    ~TransactionRequestQueue() override;
    
    void prepareForShutdown();

    void setRequestExecutor(RequestExecutor executor);
    
    bool hasExecutor() const { return m_executor != nullptr; }

    /**
     * @brief Add request to queue
     * @param params - request parameters
     * @param priority - priority (higher priority executes first)
     */
    void enqueue(const RequestParams &params, Priority priority = Priority::Normal);

    /**
     * @brief Start queue processing manually
     * @note Usually not needed - enqueue() auto-starts the queue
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

    bool isRunning() const { return m_running; }

    /**
     * @brief Check if there are requests for wallet in queue
     */
    bool hasRequestsForWallet(const QString &walletName) const;
    
    int pendingCount() const { return m_queue.size(); }
    int completedCount() const { return m_completedCount; }
    int totalCount() const { return m_totalCount; }
    RequestParams currentRequest() const { return m_currentRequest; }

signals:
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
     * @brief Progress changed (for UI spinners)
     */
    void progressChanged(int completed, int total);

    void runningChanged(bool running);
    void queueChanged();
    void batchCompleted(const QString &walletName, int successCount, int failCount);

private slots:
    void processNextRequest();
    void onRequestFinished(const QVariant &data);

private:
    void executeRequest(const RequestParams &params);
    void sortQueue();
    
    void enqueueBatch(const QString &walletName,
                      const QString &walletAddress,
                      const QStringList &networks,
                      int limitPerNetwork,
                      Priority priority = Priority::Normal);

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
    
    RequestExecutor m_executor;
    
    bool m_needsSort = false;
    
    QString m_currentBatchWallet;
    int m_batchSuccessCount = 0;
    int m_batchFailCount = 0;
    
    bool m_shuttingDown = false;
    
    friend class Test_TransactionRequestQueue;
};

Q_DECLARE_METATYPE(TransactionRequestQueue::RequestParams)

#endif // TRANSACTIONREQUESTQUEUE_H
