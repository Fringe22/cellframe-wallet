/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef PING_METHOD_H
#define PING_METHOD_H

#include "Web3Method.h"
#include <QDateTime>

namespace Web3 {

/**
 * @brief cellframe_ping - Simple ping/pong for connectivity check
 * 
 * Request: {} (no parameters)
 * Response: { "pong": true, "timestamp": 1702900000000 }
 */
class PingMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_ping"; }
    QStringList methodAliases() const override { return {"ping", "Ping"}; }
    QString category() const override { return "info"; }
    bool requiresApproval() const override { return false; }
    QString description() const override { return "Ping the wallet to check connectivity"; }
    
    // No backend command needed
    QString commandClass() const override { return QString(); }
    
    // Override execute() to respond directly without DapTaskRunner
    void execute(const QJsonObject& params,
                 const QString& nodeUrl,
                 const QString& nodeMode,
                 ResultCallback onResult,
                 ErrorCallback onError) const override {
        Q_UNUSED(params)
        Q_UNUSED(nodeUrl)
        Q_UNUSED(nodeMode)
        Q_UNUSED(onError)
        
        QJsonObject result;
        result["pong"] = true;
        result["timestamp"] = QDateTime::currentMSecsSinceEpoch();
        
        if (onResult) {
            onResult(result);
        }
    }
};

REGISTER_WEB3_METHOD(PingMethod)

} // namespace Web3

#endif // PING_METHOD_H

