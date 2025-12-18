/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef DISCONNECT_METHOD_H
#define DISCONNECT_METHOD_H

#include "Web3Method.h"
#include <QMetaObject>
#include <QDebug>

namespace Web3 {

/**
 * @brief cellframe_disconnect - Disconnect/forget current session
 * 
 * This method allows a dApp to gracefully disconnect its session.
 * The session will be removed from the wallet's active sessions list.
 * 
 * Request: { "sessionId": "optional-session-id" }
 *   - If sessionId is provided, disconnects that specific session
 *   - If sessionId is empty/omitted, dApp should provide its own session ID
 * 
 * Response: { "success": true, "message": "Session disconnected" }
 * 
 * Error: { "code": -32602, "message": "Session ID required" }
 */
class DisconnectMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_disconnect"; }
    QStringList methodAliases() const override { return {"disconnect", "Disconnect", "session_disconnect"}; }
    QString category() const override { return "session"; }
    bool requiresApproval() const override { return false; }  // No approval needed for disconnect
    QString description() const override { return "Disconnect and forget the current session"; }
    
    // No backend command needed - we handle this directly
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
        
        // Call disconnectSession via Qt meta-object system
        // This allows calling the Q_INVOKABLE method without direct include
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

#endif // DISCONNECT_METHOD_H


