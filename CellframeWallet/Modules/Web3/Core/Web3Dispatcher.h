/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WEB3_DISPATCHER_H
#define WEB3_DISPATCHER_H

#include <QObject>
#include <QJsonObject>
#include <QJsonValue>
#include <QDateTime>
#include <QTimer>
#include <functional>

namespace Web3 {

class IWeb3Session;

/**
 * @brief Single entry point for ALL Web3 requests (HTTP and WalletConnect)
 * 
 * Responsibilities:
 * - Routes method name → Web3MethodRegistry
 * - Executes method with proper context
 * - Handles approval flow for write methods
 * - Sends response back via callback
 * 
 * Does NOT:
 * - Know about transport specifics (HTTP/WC)
 * - Handle encryption/decryption (Session's job)
 * - Contain business logic (Method's job)
 */
class Web3Dispatcher : public QObject {
    Q_OBJECT

public:
    using ResponseCallback = std::function<void(const QJsonValue& result)>;
    using ErrorCallback = std::function<void(int code, const QString& message)>;
    using ApprovalCallback = std::function<void(bool approved)>;
    
    /**
     * @brief Request context with all necessary info
     */
    struct RequestContext {
        QString requestId;           // Unique request ID
        QString method;              // Method name (e.g., "cellframe_getWallets")
        QJsonObject params;          // Method parameters
        IWeb3Session* session;       // Session that received the request
        ResponseCallback onResponse; // Success callback
        ErrorCallback onError;       // Error callback
        QDateTime createdAt;         // When request was created (for timeout)
    };
    
    /**
     * @brief Default timeout for pending approvals (5 minutes)
     */
    static constexpr int DEFAULT_APPROVAL_TIMEOUT_MS = 5 * 60 * 1000;
    
    explicit Web3Dispatcher(QObject* parent = nullptr);
    ~Web3Dispatcher() override = default;
    
    /**
     * @brief Process incoming request
     * Routes to appropriate method, handles approval if needed
     */
    void dispatch(const RequestContext& ctx);
    
    /**
     * @brief Set node configuration for method execution
     */
    void setNodeConfig(const QString& nodeUrl, const QString& nodeMode);
    
    /**
     * @brief Get list of all available methods
     */
    QStringList availableMethods() const;
    
    /**
     * @brief Check if method requires user approval
     */
    bool methodRequiresApproval(const QString& method) const;
    
    /**
     * @brief Get method info for UI display
     */
    QJsonObject getMethodInfo(const QString& method) const;

signals:
    /**
     * @brief Emitted when a request requires user approval
     * UI should show confirmation dialog
     */
    void approvalRequired(const QString& requestId, 
                         const QString& method,
                         const QJsonObject& params,
                         const QString& sessionInfo);
    
    /**
     * @brief Emitted when request is completed (for logging/monitoring)
     */
    void requestCompleted(const QString& requestId, bool success);
    
    /**
     * @brief Emitted when pending approval times out
     */
    void approvalTimedOut(const QString& requestId);

public slots:
    /**
     * @brief User approved pending request
     */
    void approveRequest(const QString& requestId);
    
    /**
     * @brief User rejected pending request
     */
    void rejectRequest(const QString& requestId, const QString& reason = "User rejected");

private:
    void executeMethod(const RequestContext& ctx);
    void cleanupExpiredApprovals();
    
    QString m_nodeUrl;
    QString m_nodeMode;
    
    // Pending requests awaiting approval
    QMap<QString, RequestContext> m_pendingApprovals;
    
    // Timer for cleanup of expired approvals
    QTimer* m_cleanupTimer = nullptr;
};

} // namespace Web3

#endif // WEB3_DISPATCHER_H

