/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_METHODS_METHOD_H
#define GET_METHODS_METHOD_H

#include "Web3Method.h"
#include <QJsonArray>
#include <QJsonObject>

namespace Web3 {

/**
 * @brief cellframe_getMethods - Returns list of all registered Web3 methods
 * 
 * Response:
 * {
 *   "methods": ["cellframe_getWallets", "cellframe_getNetworks", ...],
 *   "details": {
 *     "cellframe_getWallets": {
 *       "category": "wallet",
 *       "requiresApproval": false,
 *       "description": "Get list of wallets"
 *     },
 *     ...
 *   }
 * }
 */
class GetMethodsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getMethods"; }
    QStringList methodAliases() const override { return {"GetMethods"}; }
    QString category() const override { return "info"; }
    bool requiresApproval() const override { return false; }
    QString description() const override { return "Get list of all available Web3 methods"; }
    QString commandClass() const override { return QString(); }  // No backend command
    
    // No parameters - empty ParamList uses auto-generated empty schema
    
    // Override execute to return methods list directly (does not use commandClass)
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
                
                // Add params schema if defined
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

} // namespace Web3

#endif // GET_METHODS_METHOD_H
