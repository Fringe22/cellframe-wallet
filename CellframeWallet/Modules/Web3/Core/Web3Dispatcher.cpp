/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "Web3Dispatcher.h"
#include "../Methods/Web3Method.h"
#include "node_globals/NodeGlobals.h"

#include <QDebug>
#include <QUuid>

static const char* LOG_TAG = "[Web3Dispatcher]";

namespace Web3 {

Web3Dispatcher::Web3Dispatcher(QObject* parent)
    : QObject(parent)
{
    // Get node config from global settings
    m_nodeUrl = DapNodeMode::getNodeUrl();
    m_nodeMode = DapNodeMode::getNodeModeString();
    
    QStringList methods = Web3MethodRegistry::instance()->getMethodNames();
    qInfo() << LOG_TAG << "Initialized with" << methods.size() << "methods";
    if (!methods.isEmpty()) {
        qInfo() << LOG_TAG << "Available methods:" << methods;
    }
}

void Web3Dispatcher::setNodeConfig(const QString& nodeUrl, const QString& nodeMode) {
    m_nodeUrl = nodeUrl;
    m_nodeMode = nodeMode;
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
        {"requiresApproval", m->requiresApproval()},
        {"canExecuteInBackground", m->canExecuteInBackground()}
    };
}

void Web3Dispatcher::dispatch(const RequestContext& ctx) {
    qDebug() << LOG_TAG << "Dispatching:" << ctx.method << "requestId:" << ctx.requestId;
    
    // Find method in registry
    Web3Method* method = Web3MethodRegistry::instance()->findMethod(ctx.method);
    
    if (!method) {
        qWarning() << LOG_TAG << "Unknown method:" << ctx.method;
        if (ctx.onError) {
            ctx.onError(-32601, QString("Method not found: %1").arg(ctx.method));
        }
        emit requestCompleted(ctx.requestId, false);
        return;
    }
    
    // Check if approval required
    if (method->requiresApproval()) {
        qInfo() << LOG_TAG << "Method requires approval:" << ctx.method;
        
        // Store request for later
        m_pendingApprovals[ctx.requestId] = ctx;
        
        // Get session info for UI
        QString sessionInfo = ctx.session ? "Session active" : "No session";
        
        emit approvalRequired(ctx.requestId, ctx.method, ctx.params, sessionInfo);
        return;
    }
    
    // Execute immediately
    executeMethod(ctx);
}

void Web3Dispatcher::executeMethod(const RequestContext& ctx) {
    Web3Method* method = Web3MethodRegistry::instance()->findMethod(ctx.method);
    
    if (!method) {
        if (ctx.onError) {
            ctx.onError(-32601, "Method not found");
        }
        emit requestCompleted(ctx.requestId, false);
        return;
    }
    
    qInfo() << LOG_TAG << "Executing:" << ctx.method;
    
    // Execute via Method's execute() which calls internal commands
    method->execute(
        ctx.params,
        m_nodeUrl,
        m_nodeMode,
        [this, ctx](const QJsonValue& result) {
            qDebug() << LOG_TAG << "Method completed successfully:" << ctx.method;
            if (ctx.onResponse) {
                ctx.onResponse(result);
            }
            emit requestCompleted(ctx.requestId, true);
        },
        [this, ctx](int code, const QString& message) {
            qWarning() << LOG_TAG << "Method failed:" << ctx.method << "-" << message;
            if (ctx.onError) {
                ctx.onError(code, message);
            }
            emit requestCompleted(ctx.requestId, false);
        }
    );
}

void Web3Dispatcher::approveRequest(const QString& requestId) {
    if (!m_pendingApprovals.contains(requestId)) {
        qWarning() << LOG_TAG << "Unknown request ID for approval:" << requestId;
        return;
    }
    
    RequestContext ctx = m_pendingApprovals.take(requestId);
    qInfo() << LOG_TAG << "Request approved:" << ctx.method;
    
    executeMethod(ctx);
}

void Web3Dispatcher::rejectRequest(const QString& requestId, const QString& reason) {
    if (!m_pendingApprovals.contains(requestId)) {
        qWarning() << LOG_TAG << "Unknown request ID for rejection:" << requestId;
        return;
    }
    
    RequestContext ctx = m_pendingApprovals.take(requestId);
    qInfo() << LOG_TAG << "Request rejected:" << ctx.method << "-" << reason;
    
    if (ctx.onError) {
        ctx.onError(4001, reason);  // User rejected code
    }
    emit requestCompleted(requestId, false);
}

} // namespace Web3

