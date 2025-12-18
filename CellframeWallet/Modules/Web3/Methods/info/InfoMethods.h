/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Info category Web3 methods
 */

#ifndef INFO_CATEGORY_METHODS_H
#define INFO_CATEGORY_METHODS_H

#include "../Web3Method.h"
#include <QDateTime>
#include <QJsonArray>
#include <QJsonObject>

namespace Web3 {

// ==================== Ping ====================
class PingMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_ping"; }
    QStringList methodAliases() const override { return {"ping", "Ping"}; }
    QString category() const override { return "info"; }
    bool requiresApproval() const override { return false; }
    QString description() const override { return "Ping the wallet to check connectivity"; }
    QString commandClass() const override { return QString(); }
    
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

// ==================== GetMethods ====================
class GetMethodsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getMethods"; }
    QStringList methodAliases() const override { return {"GetMethods"}; }
    QString category() const override { return "info"; }
    bool requiresApproval() const override { return false; }
    QString description() const override { return "Get list of all available Web3 methods"; }
    QString commandClass() const override { return QString(); }
    
    void execute(const QJsonObject& params,
                 const QString& nodeUrl,
                 const QString& nodeMode,
                 ResultCallback onResult,
                 ErrorCallback onError) const override {
        Q_UNUSED(params)
        Q_UNUSED(nodeUrl)
        Q_UNUSED(nodeMode)
        Q_UNUSED(onError)
        
        auto* registry = Web3MethodRegistry::instance();
        QStringList names = registry->getMethodNames();
        
        QJsonArray methodsArray;
        QJsonObject detailsObject;
        
        for (const QString& name : names) {
            methodsArray.append(name);
            
            Web3Method* method = registry->findMethod(name);
            if (method) {
                QJsonObject methodInfo{
                    {"category", method->category()},
                    {"requiresApproval", method->requiresApproval()},
                    {"description", method->description()}
                };
                
                QJsonObject schema = method->paramsSchema();
                if (!schema.isEmpty()) {
                    methodInfo["params"] = schema;
                }
                
                detailsObject[name] = methodInfo;
            }
        }
        
        QJsonObject result;
        result["methods"] = methodsArray;
        result["details"] = detailsObject;
        result["count"] = names.size();
        
        if (onResult) {
            onResult(result);
        }
    }
};
REGISTER_WEB3_METHOD(GetMethodsMethod)

// ==================== GetVersions ====================
class GetVersionsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getVersions"; }
    QStringList methodAliases() const override { return {"GetVersions"}; }
    QString description() const override { return "Get node, SDK and wallet versions"; }
    QString category() const override { return "info"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetNodeVersionCommand"; }
};
REGISTER_WEB3_METHOD(GetVersionsMethod)

} // namespace Web3

#endif // INFO_CATEGORY_METHODS_H


