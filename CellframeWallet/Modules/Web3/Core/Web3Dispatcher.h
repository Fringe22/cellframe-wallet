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

#include "handlers/Core/ISessionQuota.h"

namespace CommandExecution {
class AppCommandDispatcher;
class ICommandDescriptor;
}

namespace Web3 {

class IWeb3Session;
class Web3ExecutionSession;
class Web3Method;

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
     * @brief Check method permission for a specific session
     * 
     * Performs full quota check to determine if method can be executed
     * and what level of approval is required.
     * 
     * @param method Web3 method name
     * @param session Web3 session context (affects quota evaluation)
     * @param params Optional parameters (some quotas check amounts, etc.)
     * @return QuotaCheckResult with decision (AutoApproved/ApprovalRequired/Denied)
     */
    CommandExecution::QuotaCheckResult checkMethodPermission(
        const QString& method,
        IWeb3Session* session,
        const QJsonObject& params = {}) const;
    
    /**
     * @brief Ensure session is registered in SessionRegistry
     * 
     * Called when Web3 sessions are loaded from disk to register them
     * in SessionRegistry so transaction queue can find them on restore.
     */
    void registerSessionInRegistry(IWeb3Session* session);
    
    // ==================== Direct Method Approval ====================
    
    /**
     * @brief Approve a pending direct method request
     * @param requestId Request ID to approve
     */
    void approveDirectMethod(const QString& requestId);
    
    /**
     * @brief Reject a pending direct method request
     * @param requestId Request ID to reject
     * @param reason Optional rejection reason
     */
    void rejectDirectMethod(const QString& requestId, const QString& reason = "User rejected");
    
    /**
     * @brief Get pending direct method approval IDs
     */
    QStringList pendingDirectApprovalIds() const;
    
    /**
     * @brief Get info for a specific pending approval (for QML)
     * @param requestId Request ID
     * @return Approval info as QVariantMap, empty if not found
     */
    QVariantMap getDirectApprovalInfo(const QString& requestId) const;

signals:
    /**
     * @brief Emitted when request is completed
     */
    void requestCompleted(const QString& requestId, bool success);
    
    /**
     * @brief Emitted when a direct method requires user approval
     * @param requestId The request ID (use getDirectApprovalInfo() for details)
     */
    void directMethodApprovalRequired(const QString& requestId);

private:
    /**
     * @brief Dispatch a direct method (handles quota check and approval flow)
     */
    void dispatchDirectMethod(const RequestContext& ctx, Web3Method* method);
    
    /**
     * @brief Dispatch a command-based method through AppCommandDispatcher
     */
    void dispatchCommandMethod(const RequestContext& ctx, Web3Method* method);
    
    /**
     * @brief Get or create execution session for Web3 session
     */
    Web3ExecutionSession* getExecutionSession(IWeb3Session* web3Session);
    
    // Cache of execution session adapters
    QMap<QString, Web3ExecutionSession*> m_executionSessions;
    
    // Pending requests waiting for approval (for non-direct methods via AppCommandDispatcher)
    QMap<QString, RequestContext> m_pendingRequests;
    
    // Pending direct method requests waiting for user approval
    QMap<QString, RequestContext> m_pendingDirectApprovals;
};

} // namespace Web3

#endif // WEB3_DISPATCHER_H
