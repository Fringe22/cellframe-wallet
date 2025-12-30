/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Info category Web3 methods
 */

#ifndef INFO_CATEGORY_METHODS_H
#define INFO_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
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
    bool handlesExecutionDirectly() const override { return true; }  // Local response, no node call
    QString commandClass() const override { return QString(); }
    
    void execute(const QJsonObject& params,
                 IWeb3Session* session,
                 ResultCallback onResult,
                 ErrorCallback onError) const override {
        Q_UNUSED(params)
        Q_UNUSED(session)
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
    bool handlesExecutionDirectly() const override { return true; }  // Registry lookup, no node call
    QString commandClass() const override { return QString(); }
    
    void execute(const QJsonObject& params,
                 IWeb3Session* session,
                 ResultCallback onResult,
                 ErrorCallback onError) const override {
        Q_UNUSED(params)
        Q_UNUSED(session)
        Q_UNUSED(onError)
        
        auto* registry = Web3MethodRegistry::instance();
        QStringList names = registry->getMethodNames();
        
        QJsonArray methodsArray;
        QJsonObject detailsObject;
        
        for(const QString& name : names) 
        {
            methodsArray.append(name);
            
            Web3Method* method = registry->findMethod(name);
            if(method)
            {
                QString signature = method->methodSignature();
                QJsonObject methodInfo{
                    {"category", method->category()},
                    {"requiresApproval", method->requiresApproval()},
                    {"description", method->description()},
                    {"signature", signature}
                };
                
                QJsonObject schema = method->paramsSchema();
                if(!schema.isEmpty())
                {
                    methodInfo["params"] = schema;
                }
                
                // Key format: "cellframe_getMethods (GetMethods)" - name + (aliases)
                QString keyWithAliases = name;
                QStringList aliases = method->methodAliases();
                if(!aliases.isEmpty())
                {
                    keyWithAliases = name + " (" + aliases.join(", ") + ")";
                }
                detailsObject[keyWithAliases] = methodInfo;
            }
        }
        
        QJsonObject result;
        result["methods"] = methodsArray;
        result["details"] = detailsObject;
        result["count"] = names.size();
        
        if(onResult)
        {
            onResult(result);
        }
    }
};
REGISTER_WEB3_METHOD(GetMethodsMethod)

// ==================== GetVersions ====================
/**
 * @brief Get node and wallet versions
 * 
 * Transforms command result to Web3 format.
 * 
 * Command returns: { "result": { "lastVersion": "node_version" } }
 * Web3 returns: { "cellframe-wallet": "...", "cellframe-node": "..." }
 */
class GetVersionsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getVersions"; }
    QStringList methodAliases() const override { return {"GetVersions"}; }
    QString description() const override { return "Get node, SDK and wallet versions"; }
    QString category() const override { return "info"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetNodeVersionCommand"; }
    
    /**
     * @brief Transform command result to Web3 format
     */
    QJsonValue postprocessResponse(const QVariant& result) const override {
        // Parse command result
        QJsonValue baseResult = Web3Method::postprocessResponse(result);
        
        QJsonObject sourceData;
        if (baseResult.isObject()) {
            sourceData = baseResult.toObject();
        }
        
        // Transform to Web3 format
        // UI command returns "lastVersion", we add wallet version here
        QJsonObject web3Data;
        web3Data.insert("cellframe-wallet", DAP_VERSION);
        web3Data.insert("cellframe-node", sourceData.value("lastVersion"));
        
        return web3Data;
    }
};
REGISTER_WEB3_METHOD(GetVersionsMethod)

} // namespace Web3

#endif // INFO_CATEGORY_METHODS_H


