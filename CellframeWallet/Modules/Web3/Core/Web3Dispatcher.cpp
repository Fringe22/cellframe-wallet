/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "Web3Dispatcher.h"
#include "Web3ExecutionSession.h"
#include "Web3Method.h"
#include "IWeb3Session.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/CommandRegistry.h"
#include "handlers/Core/SessionRegistry.h"
#include <DapJsonCpp/DapJsonObject.h>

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

QStringList Web3Dispatcher::availableMethods() const
{
    return Web3MethodRegistry::instance()->getMethodNames();
}

CommandExecution::QuotaCheckResult Web3Dispatcher::checkMethodPermission(
    const QString& method,
    IWeb3Session* session,
    const QJsonObject& params) const
{
    using namespace CommandExecution;

    Web3Method* web3Method = Web3MethodRegistry::instance()->findMethod(method);
    if(!web3Method)
    {
        return QuotaCheckResult::deny(QString("Unknown method: %1").arg(method).toStdString());
    }

    if(web3Method->handlesExecutionDirectly())
    {
        if(web3Method->requiresApproval())
        {
            return QuotaCheckResult::requireApproval(
                QString("Method %1 requires user approval").arg(method).toStdString());
        }
        return QuotaCheckResult::autoApprove("Local method - no approval needed");
    }

    QString commandClass = web3Method->commandClass();
    const ICommandDescriptor* descriptor = CommandRegistry::instance()->findCommand(commandClass.toStdString());
    if(!descriptor)
    {
        return QuotaCheckResult::deny(QString("Command not found: %1").arg(commandClass).toStdString());
    }

    Web3ExecutionSession* execSession = const_cast<Web3Dispatcher*>(this)->getExecutionSession(session);
    if(!execSession)
    {
        return QuotaCheckResult::deny("No valid session");
    }

    QString preprocessError;
    QVariantMap commandParams = web3Method->preprocessRequest(params, preprocessError);
    if(!preprocessError.isEmpty())
    {
        return QuotaCheckResult::deny(preprocessError.toStdString());
    }

    DapJsonObject dapParams;
    for(auto it = commandParams.constBegin(); it != commandParams.constEnd(); ++it)
        dapParams.insert(it.key().toStdString(), it.value().toString().toStdString());
    return execSession->checkQuotas(descriptor, dapParams);
}

void Web3Dispatcher::dispatch(const RequestContext& ctx)
{
    qDebug() << LOG_TAG << "Dispatching:" << ctx.method << "requestId:" << ctx.requestId;

    Web3Method* method = Web3MethodRegistry::instance()->findMethod(ctx.method);
    if(!method)
    {
        qWarning() << LOG_TAG << "Unknown method:" << ctx.method;
        if(ctx.onError)
        {
            ctx.onError(-32601, QString("Method not found: %1").arg(ctx.method));
        }
        emit requestCompleted(ctx.requestId, false);
        return;
    }

    if(method->handlesExecutionDirectly())
    {
        dispatchDirectMethod(ctx, method);
        return;
    }

    dispatchCommandMethod(ctx, method);
}

// ==================== Direct Method Dispatch ====================

void Web3Dispatcher::dispatchDirectMethod(const RequestContext& ctx, Web3Method* method)
{
    qDebug() << LOG_TAG << "Dispatching direct method:" << ctx.method;

    auto quotaResult = checkMethodPermission(ctx.method, ctx.session, ctx.params);

    if(quotaResult.decision == CommandExecution::QuotaDecision::Denied)
    {
        qWarning() << LOG_TAG << "Direct method denied:" << QString::fromStdString(quotaResult.message);
        if(ctx.onError)
        {
            ctx.onError(-32003, QString::fromStdString(quotaResult.message));
        }
        emit requestCompleted(ctx.requestId, false);
        return;
    }

    if(quotaResult.decision == CommandExecution::QuotaDecision::ApprovalRequired)
    {
        qInfo() << LOG_TAG << "Direct method requires approval:" << ctx.method;
        m_pendingDirectApprovals[ctx.requestId] = ctx;
        emit directMethodApprovalRequired(ctx.requestId);
        return;
    }

    method->execute(ctx.params, ctx.session, ctx.onResponse, ctx.onError);
}

// ==================== Command Method Dispatch ====================

void Web3Dispatcher::dispatchCommandMethod(const RequestContext& ctx, Web3Method* method)
{
    qDebug() << LOG_TAG << "Dispatching command method:" << ctx.method;

    m_pendingRequests[ctx.requestId] = ctx;

    QString preprocessError;
    QVariantMap params = method->preprocessRequest(ctx.params, preprocessError);
    if(!preprocessError.isEmpty())
    {
        qWarning() << LOG_TAG << "Preprocess error:" << preprocessError;
        m_pendingRequests.remove(ctx.requestId);
        if(ctx.onError)
        {
            ctx.onError(-32602, preprocessError);
        }
        emit requestCompleted(ctx.requestId, false);
        return;
    }

    Web3ExecutionSession* execSession = getExecutionSession(ctx.session);
    if(!execSession)
    {
        qWarning() << LOG_TAG << "Failed to get execution session";
        m_pendingRequests.remove(ctx.requestId);
        if(ctx.onError)
        {
            ctx.onError(-32603, "Internal error: failed to create session");
        }
        emit requestCompleted(ctx.requestId, false);
        return;
    }

    CommandExecution::CommandRequest request;
    request.requestId = ctx.requestId;
    request.commandName = method->commandClass();
    request.params = params;
    request.session = execSession;

    request.params["_web3MethodName"] = method->methodName();
    request.params["_web3MethodAliases"] = method->methodAliases();

    // Carry over signature and signed data from original request
    QVariant signature = ctx.params.value("_signature");
    if(signature.isValid() && !signature.toString().isEmpty())
    {
        request.params["_signature"]  = signature;
        request.params["_signedData"] = ctx.params.value("_signedData");
    }

    request.onSuccess = [this, ctx, method](const QVariant& result)
    {
        qDebug() << LOG_TAG << "Request completed:" << ctx.method;
        m_pendingRequests.remove(ctx.requestId);

        if(ctx.onResponse)
        {
            QJsonValue jsonResult = method->postprocessResponse(result);
            ctx.onResponse(jsonResult);
        }
        emit requestCompleted(ctx.requestId, true);
    };

    request.onError = [this, ctx](int code, const QString& message)
    {
        qWarning() << LOG_TAG << "Request failed:" << ctx.method << "-" << message;
        m_pendingRequests.remove(ctx.requestId);
        if(ctx.onError)
        {
            ctx.onError(code, message);
        }
        emit requestCompleted(ctx.requestId, false);
    };

    AppCommandRunner::dispatch(request);
}

// ==================== Session Management ====================

Web3ExecutionSession* Web3Dispatcher::getExecutionSession(IWeb3Session* web3Session)
{
    if(!web3Session)
    {
        qCritical() << LOG_TAG << "getExecutionSession called with null session";
        return nullptr;
    }

    QString sessionId = web3Session->sessionId();

    if(m_executionSessions.contains(sessionId))
    {
        Web3ExecutionSession* cached = m_executionSessions[sessionId];
        Q_ASSERT_X(cached && cached->web3Session() == web3Session,
                   "Web3Dispatcher::getExecutionSession",
                   "Stale adapter in cache - destroyed signal not delivered?");
        return cached;
    }

    auto* execSession = new Web3ExecutionSession(web3Session);
    m_executionSessions[sessionId] = execSession;

    CommandExecution::SessionRegistry::instance()->registerSession(execSession);

    connect(web3Session, &QObject::destroyed, this, [this, sessionId]()
    {
        if(m_executionSessions.contains(sessionId))
        {
            CommandExecution::SessionRegistry::instance()->unregisterSession(sessionId.toStdString());
            auto* session = m_executionSessions.take(sessionId);
            delete session;
        }
    });

    return execSession;
}

void Web3Dispatcher::registerSessionInRegistry(IWeb3Session* session)
{
    getExecutionSession(session);
}

// ==================== Direct Method Approval ====================

void Web3Dispatcher::approveDirectMethod(const QString& requestId)
{
    if(!m_pendingDirectApprovals.contains(requestId))
    {
        qWarning() << LOG_TAG << "Direct approval not found:" << requestId;
        return;
    }

    RequestContext ctx = m_pendingDirectApprovals.take(requestId);
    qInfo() << LOG_TAG << "Approved direct method:" << ctx.method << "request:" << requestId;

    Web3Method* method = Web3MethodRegistry::instance()->findMethod(ctx.method);
    if(!method)
    {
        qWarning() << LOG_TAG << "Method not found after approval:" << ctx.method;
        if(ctx.onError)
        {
            ctx.onError(-32601, QString("Method not found: %1").arg(ctx.method));
        }
        emit requestCompleted(requestId, false);
        return;
    }

    method->execute(ctx.params, ctx.session, ctx.onResponse, ctx.onError);
}

void Web3Dispatcher::rejectDirectMethod(const QString& requestId, const QString& reason)
{
    if(!m_pendingDirectApprovals.contains(requestId))
    {
        qWarning() << LOG_TAG << "Direct approval not found:" << requestId;
        return;
    }

    RequestContext ctx = m_pendingDirectApprovals.take(requestId);
    qInfo() << LOG_TAG << "Rejected direct method:" << ctx.method
            << "request:" << requestId << "reason:" << reason;

    if(ctx.onError)
    {
        ctx.onError(-32003, reason.isEmpty() ? "User rejected" : reason);
    }
    emit requestCompleted(requestId, false);
}

QStringList Web3Dispatcher::pendingDirectApprovalIds() const
{
    return m_pendingDirectApprovals.keys();
}

QVariantMap Web3Dispatcher::getDirectApprovalInfo(const QString& requestId) const
{
    if(!m_pendingDirectApprovals.contains(requestId))
    {
        return {};
    }

    const RequestContext& ctx = m_pendingDirectApprovals[requestId];

    QVariantMap info;
    info["requestId"] = ctx.requestId;
    info["method"] = ctx.method;
    info["params"] = ctx.params.toVariantMap();
    info["createdAt"] = ctx.createdAt;

    if(ctx.session)
    {
        info["sessionId"] = ctx.session->sessionId();
        info["sessionName"] = ctx.session->peerName();
        info["sessionIcon"] = ctx.session->peerIcon();
        info["sessionUrl"] = ctx.session->peerUrl();
    }

    return info;
}

} // namespace Web3
