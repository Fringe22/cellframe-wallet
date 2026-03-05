/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Session category Web3 methods
 */

#ifndef SESSION_CATEGORY_METHODS_H
#define SESSION_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
#include "../../Core/Web3Dispatcher.h"
#include "handlers/Core/ISessionQuota.h"
#include <QMetaObject>
#include <QDebug>

namespace Web3 {

// ==================== Connect ====================
/**
 * @brief Request connection/session approval from wallet
 * 
 * This method initiates a connection request from dApp to wallet.
 * The wallet will show approval dialog with dApp metadata.
 */
class ConnectMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_connect"; }
    QStringList methodAliases() const override { return {"connect", "Connect", "session_connect"}; }
    QString category() const override { return "session"; }
    bool requiresApproval() const override { return true; }  // Requires user approval
    QString description() const override { return "Request connection approval from wallet"; }
    bool handlesExecutionDirectly() const override { return true; }  // Session methods don't use DapTaskRunner
    QString commandClass() const override { return QString(); }
    
    ParamList parameters() const override {
        return {
            Param::Optional("name", ParamType::String)
                .description("dApp name"),
            Param::Optional("description", ParamType::String)
                .description("dApp description"),
            Param::Optional("url", ParamType::String)
                .description("dApp URL"),
            Param::Optional("icons", ParamType::Array)
                .description("dApp icon URLs"),
            Param::Optional("pKeyHashCert", ParamType::String)
                .description("Public key hash of certificate for session authentication"),
            Param::Optional("methods", ParamType::Array)
                .description("List of allowed methods for this session (empty = all allowed)"),
            Param::Optional("lifetimeDays", ParamType::Number)
                .description("Session lifetime in days (0 or omitted = app lifetime, requires pKeyHashCert for persistent sessions)"),
        };
    }
    
    void execute(const QJsonObject& params,
                 IWeb3Session* session,
                 ResultCallback onResult,
                 ErrorCallback onError) const override {
        Q_UNUSED(session)
        Q_UNUSED(onError)
        
        // Connection is handled by the protocol layer (WalletConnect, HTTP)
        // This method just confirms the connection request was received
        QJsonObject result;
        result["success"] = true;
        result["message"] = "Connection request received";
        
        // Extract metadata if provided
        if(params.contains("name"))
        {
            result["name"] = params["name"];
        }
        if(params.contains("url"))
        {
            result["url"] = params["url"];
        }
        if(params.contains("description"))
        {
            result["description"] = params["description"];
        }
        if(params.contains("pKeyHashCert"))
        {
            result["pKeyHashCert"] = params["pKeyHashCert"];
        }
        if(params.contains("methods"))
        {
            result["methods"] = params["methods"];
        }
        if(params.contains("lifetimeDays"))
        {
            result["lifetimeDays"] = params["lifetimeDays"];
        }
        
        if(onResult)
        {
            onResult(result);
        }
    }
};
REGISTER_WEB3_METHOD(ConnectMethod)

// ==================== Disconnect ====================
/**
 * @brief Disconnect/forget current session
 */
class DisconnectMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_disconnect"; }
    QStringList methodAliases() const override { return {"disconnect", "Disconnect", "session_disconnect"}; }
    QString category() const override { return "session"; }
    bool requiresApproval() const override { return false; }
    QString description() const override { return "Disconnect and forget the current session"; }
    bool handlesExecutionDirectly() const override { return true; }
    QString commandClass() const override { return QString(); }
    
    ParamList parameters() const override {
        return {
            Param::Required("sessionId", ParamType::String)
                .description("Session ID to disconnect")
        };
    }
    
    void execute(const QJsonObject& params,
                 IWeb3Session* session,
                 ResultCallback onResult,
                 ErrorCallback onError) const override {
        Q_UNUSED(session)
        
        QString sessionId = params.value("sessionId").toString();
        
        if (sessionId.isEmpty()) {
            qWarning() << "[DisconnectMethod] Session ID is required";
            if (onError) {
                onError(-32602, "Session ID is required");
            }
            return;
        }
        
        QObject* module = web3Module();
        if (!module) {
            qWarning() << "[DisconnectMethod] Web3Module not available";
            if (onError) {
                onError(-32603, "Internal error: Web3 module not available");
            }
            return;
        }
        
        bool invoked = QMetaObject::invokeMethod(
            module,
            "disconnectSession",
            Qt::QueuedConnection,
            Q_ARG(QString, sessionId)
        );
        
        if (!invoked) {
            qWarning() << "[DisconnectMethod] Failed to invoke disconnectSession";
            if (onError) {
                onError(-32603, "Internal error: Failed to disconnect session");
            }
            return;
        }
        
        qInfo() << "[DisconnectMethod] Session disconnect initiated:" << sessionId;
        
        QJsonObject result;
        result["success"] = true;
        result["message"] = "Session disconnected";
        result["sessionId"] = sessionId;
        
        if (onResult) {
            onResult(result);
        }
    }
};
REGISTER_WEB3_METHOD(DisconnectMethod)

// ==================== Check Method Permission ====================
/**
 * @brief Check if a method can be executed and what approval is required
 * 
 * Allows dApps to check method permissions before making actual requests.
 * This enables better UX by showing users what will happen before they act.
 * 
 * Response includes:
 * - allowed: boolean - whether method can be executed
 * - approval: "auto" | "required" | "denied"  
 * - reason: string - explanation of the decision
 */
class CheckMethodPermissionMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_checkMethodPermission"; }
    QStringList methodAliases() const override { return {"checkMethodPermission", "checkPermission"}; }
    QString category() const override { return "session"; }
    bool requiresApproval() const override { return false; }  // Meta-method, no approval needed
    QString description() const override { return "Check if a method can be executed and what approval level is required"; }
    bool handlesExecutionDirectly() const override { return true; }  // Doesn't use DapCommand
    QString commandClass() const override { return QString(); }
    
    ParamList parameters() const override {
        return {
            Param::Required("method", ParamType::String)
                .description("Target method name to check"),
            Param::Optional("params", ParamType::Object)
                .description("Optional parameters for the target method (affects quota checks)")
        };
    }
    
    void execute(const QJsonObject& params,
                 IWeb3Session* session,
                 ResultCallback onResult,
                 ErrorCallback onError) const override {
        QString targetMethod = params.value("method").toString();
        
        if (targetMethod.isEmpty()) {
            if (onError) {
                onError(-32602, "Parameter 'method' is required");
            }
            return;
        }
        
        Web3Dispatcher* dispatcher = web3Dispatcher();
        if (!dispatcher) {
            qWarning() << "[CheckMethodPermission] Web3Dispatcher not available";
            if (onError) {
                onError(-32603, "Internal error: dispatcher not available");
            }
            return;
        }
        
        // Get optional params for the target method
        QJsonObject targetParams = params.value("params").toObject();
        
        // Check permission through dispatcher (uses quota system)
        auto result = dispatcher->checkMethodPermission(targetMethod, session, targetParams);
        
        // Convert to JSON response
        QJsonObject response;
        
        QString approvalStr;
        switch (result.decision) {
            case CommandExecution::QuotaDecision::AutoApproved:
                response["allowed"] = true;
                approvalStr = "auto";
                break;
            case CommandExecution::QuotaDecision::ApprovalRequired:
                response["allowed"] = true;
                approvalStr = "required";
                break;
            case CommandExecution::QuotaDecision::Denied:
                response["allowed"] = false;
                approvalStr = "denied";
                break;
        }
        
        response["approval"] = approvalStr;
        response["reason"] = QString::fromStdString(result.message);
        response["method"] = targetMethod;
        
        if (onResult) {
            onResult(response);
        }
    }
};
REGISTER_WEB3_METHOD(CheckMethodPermissionMethod)

} // namespace Web3

#endif // SESSION_CATEGORY_METHODS_H


