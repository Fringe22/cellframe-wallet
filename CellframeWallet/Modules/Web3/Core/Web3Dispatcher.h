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
#include <QPointer>
#include <functional>

namespace CommandExecution {
class AppCommandDispatcher;
}

namespace Web3 {

class IWeb3Session;
class Web3ExecutionSession;

/**
 * @brief Entry point for Web3 requests - delegates to AppCommandDispatcher
 * 
 * This class is a thin facade that:
 * 1. Receives Web3 requests (HTTP/WalletConnect)
 * 2. Wraps Web3Session as ExecutionSession
 * 3. Delegates to AppCommandDispatcher for unified processing
 * 
 * All approval, queuing, and execution logic is handled by AppCommandDispatcher.
 * This ensures Web3 uses the same flow as UI-initiated commands.
 */
class Web3Dispatcher : public QObject {
    Q_OBJECT

public:
    using ResponseCallback = std::function<void(const QJsonValue& result)>;
    using ErrorCallback = std::function<void(int code, const QString& message)>;
    
    /**
     * @brief Request context for Web3 requests
     */
    struct RequestContext {
        QString requestId;
        QString method;
        QJsonObject params;
        IWeb3Session* session;
        ResponseCallback onResponse;
        ErrorCallback onError;
        QDateTime createdAt;
    };
    
    explicit Web3Dispatcher(QObject* parent = nullptr);
    ~Web3Dispatcher() override = default;
    
    /**
     * @brief Process incoming Web3 request
     * 
     * Routes through AppCommandDispatcher which handles:
     * - Session permissions
     * - Quota checks
     * - Approval flow
     * - Transaction queue
     * - Execution
     */
    void dispatch(const RequestContext& ctx);
    
    /**
     * @brief Get list of all available Web3 methods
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

    /**
     * @brief Initialize Web3 methods in CommandRegistry
     * 
     * Registers all Web3 methods in the unified registry.
     * Called once during application initialization.
     */
    static void registerWeb3Methods();
    
    /**
     * @brief User approved a pending request
     */
    void approveRequest(const QString& requestId);
    
    /**
     * @brief User rejected a pending request
     */
    void rejectRequest(const QString& requestId, const QString& reason = QString());
    
    /**
     * @brief Ensure session is registered in SessionRegistry
     * 
     * Called when Web3 sessions are loaded from disk to register them
     * in SessionRegistry so transaction queue can find them on restore.
     */
    void registerSessionInRegistry(IWeb3Session* session);

signals:
    /**
     * @brief Emitted when request is completed
     */
    void requestCompleted(const QString& requestId, bool success);
    
    /**
     * @brief Emitted when user approval is required for a request
     */
    void approvalRequired(const QString& requestId, const QString& method,
                          const QJsonObject& params, IWeb3Session* session);

private:
    /**
     * @brief Get or create execution session for Web3 session
     */
    Web3ExecutionSession* getExecutionSession(IWeb3Session* web3Session);
    
    /**
     * @brief Clean up orphaned execution sessions
     */
    void cleanupSessions();
    
    /**
     * @brief Execute request that was approved (internal helper)
     */
    void executeApprovedRequest(const RequestContext& ctx);
    
    // Cache of execution session adapters
    QMap<QString, Web3ExecutionSession*> m_executionSessions;
    
    // Pending requests waiting for approval
    QMap<QString, RequestContext> m_pendingRequests;
};

} // namespace Web3

#endif // WEB3_DISPATCHER_H
