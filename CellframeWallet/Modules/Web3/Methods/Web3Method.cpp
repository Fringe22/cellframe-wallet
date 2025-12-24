/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "Web3Method.h"
#include "AllMethods.h"  // Include all methods to trigger static registration
#include "wallet/handlers/Factory/DapTaskRunner.h"
#include "wallet/handlers/Factory/OperationContextBuilder.h"
#include "wallet/Helpers/CommandKeys.h"
#include "NodeGlobals.h"

#include <QJsonDocument>
#include <QJsonArray>
#include <QDebug>

#define LOG_TAG "[Web3Method]"

namespace Web3 {

// ==================== Web3Method Implementation ====================

QJsonObject Web3Method::paramsSchema() const {
    ParamList params = parameters();
    
    // If no declarative params, return empty schema
    if (params.empty()) {
        return QJsonObject{
            {"type", "object"},
            {"properties", QJsonObject{}},
            {"required", QJsonArray{}}
        };
    }
    
    // Build JSON Schema from parameter definitions
    QJsonObject properties;
    QJsonArray required;
    
    for (const auto& param : params) {
        QJsonObject propDef;
        propDef["type"] = ParamDef::typeToString(param.type());
        
        if (!param.description().isEmpty()) {
            propDef["description"] = param.description();
        }
        
        if (param.hasDefault()) {
            propDef["default"] = param.defaultValue();
        }
        
        // Add aliases as x-aliases extension (JSON Schema extension)
        QStringList aliases = param.aliasesList();
        if (!aliases.isEmpty()) {
            QJsonArray aliasArray;
            for (const QString& alias : aliases) {
                aliasArray.append(alias);
            }
            propDef["x-aliases"] = aliasArray;
        }
        
        properties[param.name()] = propDef;
        
        if (param.isRequired()) {
            required.append(param.name());
        }
    }
    
    return QJsonObject{
        {"type", "object"},
        {"properties", properties},
        {"required", required}
    };
}

QVariantMap Web3Method::preprocessRequest(const QJsonObject& params, QString& error) const {
    ParamList paramDefs = parameters();
    
    // If no declarative params, use simple passthrough
    if (paramDefs.empty()) {
        QVariantMap result;
        for (auto it = params.begin(); it != params.end(); ++it) {
            result[it.key()] = it.value().toVariant();
        }
        return result;
    }
    
    // Process parameters according to definitions
    QVariantMap result;
    
    for (const auto& paramDef : paramDefs) {
        // Try to find value using all possible names (name + aliases)
        QJsonValue value;
        bool found = false;
        
        for (const QString& key : paramDef.allNames()) {
            if (params.contains(key)) {
                value = params[key];
                found = true;
                break;
            }
        }
        
        // Check required
        if (!found) {
            if (paramDef.isRequired()) {
                error = QString("Missing required parameter: %1").arg(paramDef.name());
                return result;
            } else if (paramDef.hasDefault()) {
                value = paramDef.defaultValue();
                found = true;
            }
        }
        
        // Set value with internal key
        if (found) {
            QString key = paramDef.internalKey();
            
            switch (paramDef.type()) {
                case ParamType::String:
                    result[key] = value.toString();
                    break;
                case ParamType::Number:
                    result[key] = value.toDouble();
                    break;
                case ParamType::Boolean:
                    result[key] = value.toBool();
                    break;
                case ParamType::Array:
                case ParamType::Object:
                default:
                    result[key] = value.toVariant();
                    break;
            }
        }
    }
    
    return result;
}

QJsonValue Web3Method::postprocessResponse(const QVariant& result) const {
    // Try to parse as JSON and unwrap {"result": ...}
    if (result.canConvert<QByteArray>()) {
        QJsonParseError error;
        QJsonDocument doc = QJsonDocument::fromJson(result.toByteArray(), &error);
        if (error.error == QJsonParseError::NoError) {
            QJsonObject obj = doc.object();
            if (obj.contains("result")) {
                return obj["result"];
            }
            return doc.isArray() ? QJsonValue(doc.array()) : QJsonValue(obj);
        }
    }
    
    // Return as string if not JSON
    return QJsonValue(result.toString());
}

// addCommonParams removed - nodeUrl/nodeMode are now part of OperationContext

QString Web3Method::getStringParam(const QJsonObject& params, const QStringList& keys) const {
    for (const QString& key : keys) {
        if (params.contains(key)) {
            return params[key].toString();
        }
    }
    return QString();
}

void Web3Method::execute(const QJsonObject& params,
                         ResultCallback onResult,
                         ErrorCallback onError) const {
    
    // Pre-process params
    QString error;
    QVariantMap cmdParams = preprocessRequest(params, error);
    
    if (!error.isEmpty()) {
        qWarning() << LOG_TAG << methodName() << "preprocessing error:" << error;
        if (onError) {
            onError(-32602, error);
        }
        return;
    }
    
    // Note: This execute() is used for methods that don't go through AppCommandDispatcher
    // (e.g. info methods like GetVersions that don't require approval)
    // For these methods, we use UI session as they're essentially local requests
    
    QString cmd = commandClass();
    QString method = methodName();
    
    qInfo() << LOG_TAG << "Executing" << method << "via" << cmd;
    
    // Build OperationContext with UI session (read-only info methods)
    auto [opContext, session] = CommandExecution::OperationContextBuilder::create(cmd)
        .withUISession()
        .withParams(cmdParams)
        .withNodeUrl(DapNodeMode::getNodeUrl())
        .withNodeMode(DapNodeMode::getNodeModeString())
        .build();
    
    // Execute via DapTaskRunner with proper context
    DapTaskRunner::runWithContext(cmd, cmdParams, opContext, session,
        [this, method, onResult, onError](const QVariant& result) {
            qInfo() << LOG_TAG << method << "completed";
            
            // Post-process result
            QJsonValue jsonResult = postprocessResponse(result);
            
            // Check for error in result
            if (jsonResult.isObject()) {
                QJsonObject obj = jsonResult.toObject();
                if (obj.contains("error") && !obj.contains("result")) {
                    QString errorMsg = obj["error"].toString();
                    if (errorMsg.isEmpty() && obj["error"].isObject()) {
                        errorMsg = obj["error"].toObject()["message"].toString();
                    }
                    if (onError) {
                        onError(-32000, errorMsg.isEmpty() ? "Command failed" : errorMsg);
                    }
                    return;
                }
            }
            
            if (onResult) {
                onResult(jsonResult);
            }
        },
        s_dataManager);
}

// ==================== Web3MethodRegistry Implementation ====================

Web3MethodRegistry* Web3MethodRegistry::instance() {
    static Web3MethodRegistry registry;
    return &registry;
}

void Web3MethodRegistry::registerMethod(std::unique_ptr<Web3Method> method) {
    QString name = method->methodName();
    QStringList aliases = method->methodAliases();
    
    qInfo() << LOG_TAG << "Registering method:" << name 
            << "category:" << method->category()
            << "approval:" << method->requiresApproval();
    
    if (!aliases.isEmpty()) {
        qInfo() << LOG_TAG << "  aliases:" << aliases;
    }
    
    // Register aliases
    for (const QString& alias : aliases) {
        m_aliases[alias] = name;
    }
    
    m_methods[name] = std::move(method);
}

Web3Method* Web3MethodRegistry::findMethod(const QString& name) const {
    // Try exact match first
    auto it = m_methods.find(name);
    if (it != m_methods.end()) {
        return it->second.get();
    }
    
    // Try alias lookup
    auto aliasIt = m_aliases.find(name);
    if (aliasIt != m_aliases.end()) {
        auto methodIt = m_methods.find(aliasIt->second);
        if (methodIt != m_methods.end()) {
            return methodIt->second.get();
        }
    }
    
    return nullptr;
}

QString Web3MethodRegistry::resolveAlias(const QString& alias) const {
    auto it = m_aliases.find(alias);
    return (it != m_aliases.end()) ? it->second : QString();
}

QStringList Web3MethodRegistry::getMethodNames() const {
    QStringList names;
    for (const auto& [name, method] : m_methods) {
        names.append(name);
    }
    return names;
}

QList<Web3Method*> Web3MethodRegistry::getAllMethods() const {
    QList<Web3Method*> result;
    for (const auto& [name, method] : m_methods) {
        result.append(method.get());
    }
    return result;
}

QList<Web3Method*> Web3MethodRegistry::getMethodsByCategory(const QString& category) const {
    QList<Web3Method*> result;
    for (const auto& [name, method] : m_methods) {
        if (method->category() == category) {
            result.append(method.get());
        }
    }
    return result;
}

} // namespace Web3

