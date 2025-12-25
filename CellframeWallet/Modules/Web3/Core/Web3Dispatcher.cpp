/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "Web3Dispatcher.h"
#include "Web3ExecutionSession.h"
#include "Web3Method.h"
#include "IWeb3Session.h"
#include "handlers/Dispatcher/AppCommandDispatcher.h"
#include "handlers/Core/CommandRegistry.h"
#include "handlers/Core/SessionRegistry.h"

#include <QDebug>
#include <QJsonDocument>
#include <memory>

static const char* LOG_TAG = "[Web3Dispatcher]";

namespace Web3 {

Web3Dispatcher::Web3Dispatcher(QObject* parent)
    : QObject(parent)
{
    QStringList methods = Web3MethodRegistry::instance()->getMethodNames();
    qInfo() << LOG_TAG << "Initialized with" << methods.size() << "methods";
}

QStringList Web3Dispatcher::availableMethods() const {
    return Web3MethodRegistry::instance()->getMethodNames();
}

CommandExecution::QuotaCheckResult Web3Dispatcher::checkMethodPermission(
    const QString& method,
    IWeb3Session* session,
    const QJsonObject& params) const 
{
    using namespace CommandExecution;
    
    // Find Web3 method
    Web3Method* web3Method = Web3MethodRegistry::instance()->findMethod(method);
    if (!web3Method) {
        return QuotaCheckResult::deny(QString("Unknown method: %1").arg(method));
    }
    
    // Methods that handle execution directly (ping, session, getMethods)
    // Check their own requiresApproval() flag
    if (web3Method->handlesExecutionDirectly()) {
        if (web3Method->requiresApproval()) {
            return QuotaCheckResult::requireApproval(
                QString("Method %1 requires user approval").arg(method));
        }
        return QuotaCheckResult::autoApprove("Local method - no approval needed");
    }
    
    // Get command descriptor for the underlying DapCommand
    QString commandClass = web3Method->commandClass();
    const ICommandDescriptor* descriptor = CommandRegistry::instance()->findCommand(commandClass);
    if (!descriptor) {
        return QuotaCheckResult::deny(QString("Command not found: %1").arg(commandClass));
    }
    
    // Get or create execution session for quota check
    // Note: const_cast needed because getExecutionSession modifies cache
    Web3ExecutionSession* execSession = const_cast<Web3Dispatcher*>(this)->getExecutionSession(session);
    if (!execSession) {
        return QuotaCheckResult::deny("No valid session");
    }
    
    // Preprocess params to get the actual command parameters
    QString preprocessError;
    QVariantMap commandParams = web3Method->preprocessRequest(params, preprocessError);
    if (!preprocessError.isEmpty()) {
        return QuotaCheckResult::deny(preprocessError);
    }
    
    // Check quotas through session
    return execSession->checkQuotas(descriptor, commandParams);
}

void Web3Dispatcher::dispatch(const RequestContext& ctx) {
    qDebug() << LOG_TAG << "Dispatching:" << ctx.method << "requestId:" << ctx.requestId;
    
    // Find Web3 method
    Web3Method* method = Web3MethodRegistry::instance()->findMethod(ctx.method);
    if (!method) {
        qWarning() << LOG_TAG << "Unknown method:" << ctx.method;
        if (ctx.onError) {
            ctx.onError(-32601, QString("Method not found: %1").arg(ctx.method));
        }
        emit requestCompleted(ctx.requestId, false);
        return;
    }
    
    // Direct methods don't go through AppCommandDispatcher/DapTaskRunner
    if (method->handlesExecutionDirectly()) {
        dispatchDirectMethod(ctx, method);
        return;
    }
    
    // Command-based methods go through AppCommandDispatcher
    dispatchCommandMethod(ctx, method);
}

// ==================== Direct Method Dispatch ====================

void Web3Dispatcher::dispatchDirectMethod(const RequestContext& ctx, Web3Method* method) {
    qDebug() << LOG_TAG << "Dispatching direct method:" << ctx.method;
    
    // Check quotas for direct methods too
    auto quotaResult = checkMethodPermission(ctx.method, ctx.session, ctx.params);
    
    if (quotaResult.decision == CommandExecution::QuotaDecision::Denied) {
        qWarning() << LOG_TAG << "Direct method denied:" << quotaResult.message;
        if (ctx.onError) {
            ctx.onError(-32003, quotaResult.message);
        }
        emit requestCompleted(ctx.requestId, false);
        return;
    }
    
    // ApprovalRequired - route to approval UI
    if (quotaResult.decision == CommandExecution::QuotaDecision::ApprovalRequired) {
        qInfo() << LOG_TAG << "Direct method requires approval:" << ctx.method;
        
        m_pendingDirectApprovals[ctx.requestId] = ctx;
        emit directMethodApprovalRequired(ctx.requestId);
        return;
    }
    
    // AutoApproved - execute
    method->execute(ctx.params, ctx.session, ctx.onResponse, ctx.onError);
}

// ==================== Command Method Dispatch ====================

void Web3Dispatcher::dispatchCommandMethod(const RequestContext& ctx, Web3Method* method) {
    qDebug() << LOG_TAG << "Dispatching command method:" << ctx.method;
    
    // Store context for callbacks
    m_pendingRequests[ctx.requestId] = ctx;
    
    // Preprocess request to validate and map parameters
    QString preprocessError;
    QVariantMap params = method->preprocessRequest(ctx.params, preprocessError);
    if (!preprocessError.isEmpty()) {
        qWarning() << LOG_TAG << "Preprocess error:" << preprocessError;
        m_pendingRequests.remove(ctx.requestId);
        if (ctx.onError) {
            ctx.onError(-32602, preprocessError);
        }
        emit requestCompleted(ctx.requestId, false);
        return;
    }
    
    // Get or create execution session adapter
    Web3ExecutionSession* execSession = getExecutionSession(ctx.session);
    if (!execSession) {
        qWarning() << LOG_TAG << "Failed to get execution session";
        m_pendingRequests.remove(ctx.requestId);
        if (ctx.onError) {
            ctx.onError(-32603, "Internal error: failed to create session");
        }
        emit requestCompleted(ctx.requestId, false);
        return;
    }
    
    // Create command request for AppCommandDispatcher
    CommandExecution::CommandRequest request;
    request.requestId = ctx.requestId;
    request.commandName = method->commandClass();
    request.params = params;
    request.session = execSession;
    
    // Success callback
    request.onSuccess = [this, ctx, method](const QVariant& result) {
        qDebug() << LOG_TAG << "Request completed:" << ctx.method;
        m_pendingRequests.remove(ctx.requestId);
        
        if (ctx.onResponse) {
            QJsonValue jsonResult = method->postprocessResponse(result);
            ctx.onResponse(jsonResult);
        }
        emit requestCompleted(ctx.requestId, true);
    };
    
    // Error callback
    request.onError = [this, ctx](int code, const QString& message) {
        qWarning() << LOG_TAG << "Request failed:" << ctx.method << "-" << message;
        m_pendingRequests.remove(ctx.requestId);
        if (ctx.onError) {
            ctx.onError(code, message);
        }
        emit requestCompleted(ctx.requestId, false);
    };
    
    // Dispatch through AppCommandDispatcher
    CommandExecution::AppCommandDispatcher::instance()->dispatch(request);
}

// ==================== Session Management ====================

Web3ExecutionSession* Web3Dispatcher::getExecutionSession(IWeb3Session* web3Session) {
    if (!web3Session) {
        qCritical() << LOG_TAG << "getExecutionSession called with null session - this is a bug!";
        return nullptr;
    }
    
    QString sessionId = web3Session->sessionId();
    
    // Check cache
    if (m_executionSessions.contains(sessionId)) {
        Web3ExecutionSession* cached = m_executionSessions[sessionId];
        // If cached adapter exists, it must point to the same IWeb3Session
        // (destroyed signal should have removed stale entries)
        Q_ASSERT_X(cached && cached->web3Session() == web3Session,
                   "Web3Dispatcher::getExecutionSession",
                   "Stale adapter in cache - destroyed signal not delivered?");
        return cached;
    }
    
    // Create new adapter
    auto* execSession = new Web3ExecutionSession(web3Session, this);
    m_executionSessions[sessionId] = execSession;
    
    // Register in SessionRegistry for queue restoration
    CommandExecution::SessionRegistry::instance()->registerSession(execSession);
    
    // Connect to cleanup when Web3 session is destroyed
    connect(web3Session, &QObject::destroyed, this, [this, sessionId]() {
        if (m_executionSessions.contains(sessionId)) {
            // Unregister from SessionRegistry
            CommandExecution::SessionRegistry::instance()->unregisterSession(sessionId);
            
            auto* session = m_executionSessions.take(sessionId);
            if (session) {
                session->deleteLater();
            }
        }
    });
    
    return execSession;
}

void Web3Dispatcher::registerSessionInRegistry(IWeb3Session* session) {
    // Simply delegate to getExecutionSession which handles:
    // - Creating Web3ExecutionSession adapter
    // - Registering in SessionRegistry
    // - Setting up cleanup connections
    getExecutionSession(session);
}

// ==================== Direct Method Approval ====================

void Web3Dispatcher::approveDirectMethod(const QString& requestId) {
    if (!m_pendingDirectApprovals.contains(requestId)) {
        qWarning() << LOG_TAG << "Direct approval not found:" << requestId;
        return;
    }
    
    RequestContext ctx = m_pendingDirectApprovals.take(requestId);
    qInfo() << LOG_TAG << "Approved direct method:" << ctx.method << "request:" << requestId;
    
    // Find method and execute
    Web3Method* method = Web3MethodRegistry::instance()->findMethod(ctx.method);
    if (!method) {
        qWarning() << LOG_TAG << "Method not found after approval:" << ctx.method;
        if (ctx.onError) {
            ctx.onError(-32601, QString("Method not found: %1").arg(ctx.method));
        }
        emit requestCompleted(requestId, false);
        return;
    }
    
    method->execute(ctx.params, ctx.session, ctx.onResponse, ctx.onError);
}

void Web3Dispatcher::rejectDirectMethod(const QString& requestId, const QString& reason) {
    if (!m_pendingDirectApprovals.contains(requestId)) {
        qWarning() << LOG_TAG << "Direct approval not found:" << requestId;
        return;
    }
    
    RequestContext ctx = m_pendingDirectApprovals.take(requestId);
    qInfo() << LOG_TAG << "Rejected direct method:" << ctx.method 
            << "request:" << requestId << "reason:" << reason;
    
    if (ctx.onError) {
        ctx.onError(-32003, reason.isEmpty() ? "User rejected" : reason);
    }
    emit requestCompleted(requestId, false);
}

QStringList Web3Dispatcher::pendingDirectApprovalIds() const {
    return m_pendingDirectApprovals.keys();
}

QVariantMap Web3Dispatcher::getDirectApprovalInfo(const QString& requestId) const {
    if (!m_pendingDirectApprovals.contains(requestId)) {
        return {};
    }
    
    const RequestContext& ctx = m_pendingDirectApprovals[requestId];
    
    QVariantMap info;
    info["requestId"] = ctx.requestId;
    info["method"] = ctx.method;
    info["params"] = ctx.params.toVariantMap();
    info["createdAt"] = ctx.createdAt;
    
    if (ctx.session) {
        info["sessionId"] = ctx.session->sessionId();
        info["sessionName"] = ctx.session->peerName();
        info["sessionIcon"] = ctx.session->peerIcon();
        info["sessionUrl"] = ctx.session->peerUrl();
    }
    
    return info;
}

} // namespace Web3
