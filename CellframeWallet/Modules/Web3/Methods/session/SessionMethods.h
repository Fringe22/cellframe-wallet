/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Session category Web3 methods
 */

#ifndef SESSION_CATEGORY_METHODS_H
#define SESSION_CATEGORY_METHODS_H

#include "../Web3Method.h"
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
        };
    }
    
    void execute(const QJsonObject& params,
                 const QString& nodeUrl,
                 const QString& nodeMode,
                 ResultCallback onResult,
                 ErrorCallback onError) const override {
        Q_UNUSED(nodeUrl)
        Q_UNUSED(nodeMode)
        
        // Connection is handled by the protocol layer (WalletConnect, HTTP)
        // This method just confirms the connection request was received
        QJsonObject result;
        result["success"] = true;
        result["message"] = "Connection request received";
        
        // Extract metadata if provided
        if (params.contains("name")) {
            result["name"] = params["name"];
        }
        if (params.contains("url")) {
            result["url"] = params["url"];
        }
        
        if (onResult) {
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
                 const QString& nodeUrl,
                 const QString& nodeMode,
                 ResultCallback onResult,
                 ErrorCallback onError) const override {
        Q_UNUSED(nodeUrl)
        Q_UNUSED(nodeMode)
        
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

} // namespace Web3

#endif // SESSION_CATEGORY_METHODS_H


