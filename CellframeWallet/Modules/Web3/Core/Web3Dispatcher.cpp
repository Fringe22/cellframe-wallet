/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "Web3Dispatcher.h"
#include "Web3ExecutionSession.h"
#include "Web3MethodDescriptor.h"
#include "../Methods/Web3Method.h"
#include "../Protocol/IWeb3Session.h"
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

bool Web3Dispatcher::methodRequiresApproval(const QString& method) const {
    Web3Method* m = Web3MethodRegistry::instance()->findMethod(method);
    return m ? m->requiresApproval() : false;
}

QJsonObject Web3Dispatcher::getMethodInfo(const QString& method) const {
    Web3Method* m = Web3MethodRegistry::instance()->findMethod(method);
    if (!m) {
        return QJsonObject{{"error", "Method not found"}};
    }
    
    return QJsonObject{
        {"name", m->methodName()},
        {"description", m->description()},
        {"category", m->category()},
        {"requiresApproval", m->requiresApproval()}
    };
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
    
    // Check if method handles execution directly (e.g., session, ping, getMethods)
    // These don't go through AppCommandDispatcher/DapTaskRunner
    if (method->handlesExecutionDirectly()) {
        qDebug() << LOG_TAG << "Method handles execution directly:" << ctx.method;
        method->execute(ctx.params, ctx.onResponse, ctx.onError);
        return;
    }
    
    // Store context for callbacks from approval UI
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
    
    // nodeUrl and nodeMode are now part of OperationContext, not params
    // They are filled during enrichment in DapTransactionProcessor::updateTransactionData()
    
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
    // Approval will be handled by TransactionDispatcherIntegration AFTER enrichment
    CommandExecution::CommandRequest request;
    request.requestId = ctx.requestId;
    request.commandName = method->commandClass();
    request.params = params;
    request.session = execSession;
    
    // Success callback - use method's postprocessResponse for result transformation
    request.onSuccess = [this, ctx, method](const QVariant& result) {
        qDebug() << LOG_TAG << "Request completed:" << ctx.method;
        m_pendingRequests.remove(ctx.requestId);
        
        if (ctx.onResponse) {
            // Use Web3Method's postprocessResponse - handles unwrapping {"result": ...}
            // and allows method-specific transformations via override chain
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
    
    // Dispatch through unified dispatcher
    // TransactionDispatcherIntegration will:
    // 1. Create processor
    // 2. Call updateTransactionData() (enrichment with fee, wallet address, etc.)
    // 3. Show approval popup via DapOperationUIManager
    // 4. Execute on approval
    CommandExecution::AppCommandDispatcher::instance()->dispatch(request);
}

Web3ExecutionSession* Web3Dispatcher::getExecutionSession(IWeb3Session* web3Session) {
    if (!web3Session) {
        return nullptr;
    }
    
    QString sessionId = web3Session->sessionId();
    
    // Check cache
    if (m_executionSessions.contains(sessionId)) {
        Web3ExecutionSession* cached = m_executionSessions[sessionId];
        if (cached && cached->web3Session() == web3Session) {
            return cached;
        }
        // Session changed, remove old and unregister
        CommandExecution::SessionRegistry::instance()->unregisterSession(sessionId);
        m_executionSessions.remove(sessionId);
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

void Web3Dispatcher::cleanupSessions() {
    QList<QString> toRemove;
    
    for (auto it = m_executionSessions.begin(); it != m_executionSessions.end(); ++it) {
        Web3ExecutionSession* session = it.value();
        if (!session || !session->web3Session() || !session->web3Session()->isActive()) {
            toRemove.append(it.key());
        }
    }
    
    for (const QString& id : toRemove) {
        // Unregister from SessionRegistry
        CommandExecution::SessionRegistry::instance()->unregisterSession(id);
        
        auto* session = m_executionSessions.take(id);
        if (session) {
            session->deleteLater();
        }
    }
    
    if (!toRemove.isEmpty()) {
        qDebug() << LOG_TAG << "Cleaned up" << toRemove.size() << "stale sessions";
    }
}

void Web3Dispatcher::registerSessionInRegistry(IWeb3Session* session) {
    // Simply delegate to getExecutionSession which handles:
    // - Creating Web3ExecutionSession adapter
    // - Registering in SessionRegistry
    // - Setting up cleanup connections
    getExecutionSession(session);
}

// These are no longer used - approval is handled by TransactionDispatcherIntegration
void Web3Dispatcher::approveRequest(const QString& requestId) {
    Q_UNUSED(requestId);
    qWarning() << LOG_TAG << "approveRequest called but approval is now handled by TransactionDispatcherIntegration";
}

void Web3Dispatcher::rejectRequest(const QString& requestId, const QString& reason) {
    qInfo() << LOG_TAG << "User rejected request:" << requestId << "reason:" << reason;
    
    // Find and remove the pending request
    if (m_pendingRequests.contains(requestId)) {
        RequestContext ctx = m_pendingRequests.take(requestId);
        if (ctx.onError) {
            ctx.onError(-32003, reason.isEmpty() ? "User rejected the request" : reason);
        }
        emit requestCompleted(requestId, false);
    }
}

void Web3Dispatcher::registerWeb3Methods() {
    auto* registry = CommandExecution::CommandRegistry::instance();
    QStringList methods = Web3MethodRegistry::instance()->getMethodNames();
    
    for (const QString& methodName : methods) {
        Web3Method* method = Web3MethodRegistry::instance()->findMethod(methodName);
        if (method) {
            // Create descriptor for Web3 method
            registry->registerCommand(std::make_unique<Web3MethodDescriptor>(method));
        }
    }
    
    qInfo() << LOG_TAG << "Registered" << methods.size() << "Web3 methods in CommandRegistry";
}

} // namespace Web3
