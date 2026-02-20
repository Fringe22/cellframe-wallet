/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "Web3Method.h"
#include "../Methods/AllMethods.h"  // Include all methods to trigger static registration
#include "wallet/handlers/Dispatcher/AppCommandDispatcher.h"
#include "wallet/handlers/Core/CommandRegistry.h"
#include "wallet/Helpers/CommandKeys.h"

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

QString Web3Method::methodSignature() const
{
    QStringList paramNames;
    for(const auto& param : parameters())
    {
        paramNames << param.name();
    }
    
    if(paramNames.isEmpty())
    {
        return methodAliases().first() + "()";
    }
    return methodAliases().first() + "(" + paramNames.join(", ") + ")";
}

// addCommonParams removed - nodeUrl/nodeMode are now part of OperationContext

void Web3Method::execute(const QJsonObject& params,
                         IWeb3Session* session,
                         ResultCallback onResult,
                         ErrorCallback onError) const {
    Q_UNUSED(params)
    Q_UNUSED(session)
    Q_UNUSED(onResult)
    
    // This base implementation should NOT be called for Web3 methods.
    //
    // For methods with handlesExecutionDirectly() == true:
    //   - Must override execute() with custom implementation
    //   - Examples: PingMethod, GetMethodsMethod, ConnectMethod, DisconnectMethod
    //
    // For methods with handlesExecutionDirectly() == false:
    //   - execute() is NEVER called
    //   - Web3Dispatcher::dispatch() routes them through AppCommandDispatcher
    //     with proper Web3ExecutionSession (not UI session)
    //
    // If you see this error, either:
    // 1. Override execute() in your method class (if handlesExecutionDirectly() == true)
    // 2. Or ensure handlesExecutionDirectly() returns false to use standard dispatch
    
    qCritical() << LOG_TAG << "Base Web3Method::execute() called for" << methodName()
                << "- this is likely a bug. Methods with handlesExecutionDirectly()==true"
                << "must override execute().";
    
    if (onError) {
        onError(-32603, QString("Internal error: method %1 has no execute() implementation").arg(methodName()));
    }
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

QStringList Web3MethodRegistry::validateCommandReferences() const {
    using namespace CommandExecution;
    
    QStringList unregistered;
    
    qInfo() << LOG_TAG << "Validating Web3 method -> Command references...";
    
    for (const auto& [name, method] : m_methods) {
        // Skip methods that handle execution directly (they don't reference commands)
        if (method->handlesExecutionDirectly()) {
            continue;
        }
        
        QString cmdClass = method->commandClass();
        
        Q_ASSERT_X(!cmdClass.isEmpty(),
                   "Web3MethodRegistry::validateCommandReferences",
                   qPrintable(QString("Web3 method '%1' has empty commandClass() but handlesExecutionDirectly()==false")
                              .arg(name)));
        
        const ICommandDescriptor* descriptor = CommandRegistry::instance()->findCommand(cmdClass.toStdString());
        
        Q_ASSERT_X(descriptor != nullptr,
                   "Web3MethodRegistry::validateCommandReferences",
                   qPrintable(QString("Web3 method '%1' references unregistered command '%2' - add REGISTER_COMMAND_*")
                              .arg(name, cmdClass)));
        
        if (!descriptor) {
            unregistered.append(QString("%1 -> %2").arg(name, cmdClass));
        }
    }
    
    if (unregistered.isEmpty()) {
        qInfo() << LOG_TAG << "All Web3 methods reference registered commands ✓";
    }
    
    return unregistered;
}

} // namespace Web3

