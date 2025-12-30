/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WEB3_METHOD_H
#define WEB3_METHOD_H

#include <QObject>
#include <QString>
#include <QStringList>
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonValue>
#include <QVariant>
#include <functional>
#include <memory>
#include <map>
#include <vector>
#include <initializer_list>

#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// Forward declarations
class Web3Dispatcher;
class IWeb3Session;

// ==================== Parameter Definition System ====================

/**
 * @brief Parameter type enumeration
 */
enum class ParamType {
    String,
    Number,
    Boolean,
    Array,
    Object
};

/**
 * @brief Single parameter definition
 * 
 * Defines external name, internal key mapping, type, and validation rules.
 * Use builder pattern for fluent API.
 */
class ParamDef {
public:
    ParamDef(const QString& name, ParamType type, bool required = true)
        : m_name(name), m_type(type), m_required(required), m_internalKey(name) {}
    
    // Builder methods
    ParamDef& aliases(const QStringList& aliases) { m_aliases = aliases; return *this; }
    ParamDef& aliases(std::initializer_list<QString> aliases) { m_aliases = QStringList(aliases); return *this; }
    ParamDef& internalKey(const QString& key) { m_internalKey = key; return *this; }
    ParamDef& description(const QString& desc) { m_description = desc; return *this; }
    ParamDef& defaultValue(const QJsonValue& val) { m_defaultValue = val; m_hasDefault = true; return *this; }
    
    // Accessors
    QString name() const { return m_name; }
    ParamType type() const { return m_type; }
    bool isRequired() const { return m_required; }
    QStringList aliasesList() const { return m_aliases; }
    QStringList allNames() const { return QStringList{m_name} + m_aliases; }
    QString internalKey() const { return m_internalKey; }
    QString description() const { return m_description; }
    bool hasDefault() const { return m_hasDefault; }
    QJsonValue defaultValue() const { return m_defaultValue; }
    
    // Type to JSON Schema type string
    static QString typeToString(ParamType t) {
        switch (t) {
            case ParamType::String: return "string";
            case ParamType::Number: return "number";
            case ParamType::Boolean: return "boolean";
            case ParamType::Array: return "array";
            case ParamType::Object: return "object";
        }
        return "string";
    }

private:
    QString m_name;
    ParamType m_type;
    bool m_required;
    QStringList m_aliases;
    QString m_internalKey;
    QString m_description;
    QJsonValue m_defaultValue;
    bool m_hasDefault = false;
};

// ==================== Helper functions for creating parameters ====================

namespace Param {
    inline ParamDef Required(const QString& name, ParamType type = ParamType::String) {
        return ParamDef(name, type, true);
    }
    
    inline ParamDef Optional(const QString& name, ParamType type = ParamType::String) {
        return ParamDef(name, type, false);
    }
}

// ==================== Parameter List ====================

using ParamList = std::vector<ParamDef>;

/**
 * @brief Base class for all Web3 methods
 * 
 * Each method implementation:
 * - Defines its metadata (name, approval required, category)
 * - Defines parameters via parameters() method (recommended)
 * - Or overrides preprocessRequest() for custom logic
 * - Self-registers via REGISTER_WEB3_METHOD macro
 * 
 * New declarative API example:
 * @code
 * ParamList parameters() const override {
 *     return {
 *         Param::Required("network").aliases({"net"}).internalKey(Dap::KeysParam::NETWORK_NAME).description("Network name"),
 *         Param::Optional("format").description("Output format"),
 *     };
 * }
 * @endcode
 */
class Web3Method {
public:
    using ResultCallback = std::function<void(const QJsonValue& result)>;
    using ErrorCallback = std::function<void(int code, const QString& message)>;
    
    virtual ~Web3Method() = default;
    
    /**
     * @brief Set global Web3Module for session management
     */
    static void setWeb3Module(QObject* module) { s_web3Module = module; }
    static QObject* web3Module() { return s_web3Module; }
    
    /**
     * @brief Set global Web3Dispatcher (set once at startup)
     */
    static void setWeb3Dispatcher(Web3Dispatcher* dispatcher) { s_web3Dispatcher = dispatcher; }
    static Web3Dispatcher* web3Dispatcher() { return s_web3Dispatcher; }
    
    // ==================== Metadata (override in subclass) ====================
    
    /**
     * @brief Method name as called by dApp (e.g., "cellframe_getWallets")
     */
    virtual QString methodName() const = 0;
    
    /**
     * @brief Legacy method name aliases for backward compatibility
     * 
     * Example: "cellframe_getWallets" can have alias "GetWallets"
     * to support old HTTP API format.
     */
    virtual QStringList methodAliases() const = 0;
    
    /**
     * @brief Human-readable description
     */
    virtual QString description() const { return QString(); }
    
    /**
     * @brief Get method signature with parameters
     * 
     * Auto-generated from methodName() and parameters().
     * Example: "cellframe_getMempoolList(network, address, chain)"
     * 
     * @return Signature string
     */
    virtual QString methodSignature() const;
    
    /**
     * @brief Method category for grouping
     */
    virtual QString category() const { return "general"; }
    
    /**
     * @brief Whether this method requires user approval before execution
     */
    virtual bool requiresApproval() const { return false; }
    
    /**
     * @brief Whether this method handles execution directly (not via DapTaskRunner)
     * 
     * Most methods return false and use DapTaskRunner via commandClass().
     * Override to return true for methods that handle their own execution logic
     * (e.g., session methods, info methods that process data locally).
     * 
     * When true, Web3Dispatcher calls execute() directly instead of going
     * through AppCommandDispatcher.
     */
    virtual bool handlesExecutionDirectly() const { return false; }
    
    /**
     * @brief Internal command class name to execute (e.g., "DapGetListWalletManager")
     * 
     * Ignored if handlesExecutionDirectly() returns true.
     */
    virtual QString commandClass() const = 0;
    
    // ==================== Declarative Parameter Definition ====================
    
    /**
     * @brief Define method parameters declaratively
     * 
     * Override this to declare parameters. paramsSchema() and preprocessRequest()
     * will be auto-generated from this definition.
     * 
     * @return List of parameter definitions
     */
    virtual ParamList parameters() const { return {}; }
    
    /**
     * @brief JSON Schema for method parameters
     * 
     * Auto-generated from parameters() if not overridden.
     * Override for custom schema or backward compatibility.
     */
    virtual QJsonObject paramsSchema() const;
    
    // ==================== Request/Response Processing ====================
    
    /**
     * @brief Pre-process request params before execution
     * 
     * Auto-generated from parameters() if not overridden.
     * Override for custom validation/transformation logic.
     * 
     * @param params Input params from dApp
     * @param error Set error message if validation fails
     * @return Processed params for command execution
     */
    virtual QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const;
    
    /**
     * @brief Post-process command result before sending to dApp
     * Override to transform/filter response
     * @param result Raw result from command
     * @return Processed result for dApp
     */
    virtual QJsonValue postprocessResponse(const QVariant& result) const;
    
    // ==================== Execution ====================
    
    /**
     * @brief Execute the method directly (MUST be overridden if handlesExecutionDirectly() == true)
     * 
     * This method is ONLY called for methods where handlesExecutionDirectly() returns true.
     * Such methods MUST override execute() with their own implementation.
     * 
     * For standard methods (handlesExecutionDirectly() == false):
     *   - execute() is NEVER called
     *   - Web3Dispatcher::dispatch() routes them through AppCommandDispatcher
     *     with proper Web3ExecutionSession containing permissions, quotas, etc.
     * 
     * Base implementation logs error and returns failure - override required!
     * 
     * @param params Request params
     * @param session The Web3 session making this request (never null for direct methods)
     * @param onResult Success callback
     * @param onError Error callback (called if base implementation reached)
     */
    virtual void execute(const QJsonObject& params,
                         IWeb3Session* session,
                         ResultCallback onResult,
                         ErrorCallback onError) const;

private:
    static inline QObject* s_web3Module = nullptr;
    static inline Web3Dispatcher* s_web3Dispatcher = nullptr;
};

// ==================== Method Registry ====================

class Web3MethodRegistry {
public:
    static Web3MethodRegistry* instance();
    
    void registerMethod(std::unique_ptr<Web3Method> method);
    Web3Method* findMethod(const QString& name) const;
    QStringList getMethodNames() const;
    QList<Web3Method*> getAllMethods() const;
    QList<Web3Method*> getMethodsByCategory(const QString& category) const;
    
    /**
     * @brief Resolve alias to canonical method name
     * @param alias Legacy method name (e.g., "GetWallets")
     * @return Canonical name (e.g., "cellframe_getWallets") or empty if not found
     */
    QString resolveAlias(const QString& alias) const;
    
    /**
     * @brief Validate that all Web3 methods reference registered commands
     * 
     * Call this at application startup AFTER both Web3MethodRegistry and 
     * CommandRegistry are fully populated. Will assert on any mismatches.
     * 
     * @return List of unregistered command names (empty if all valid)
     */
    QStringList validateCommandReferences() const;
    
private:
    Web3MethodRegistry() = default;
    std::map<QString, std::unique_ptr<Web3Method>> m_methods;
    std::map<QString, QString> m_aliases;  // alias -> canonical name
};

// ==================== Auto-registration Macro ====================

template<typename T>
class Web3MethodRegistrar {
public:
    Web3MethodRegistrar() {
        Web3MethodRegistry::instance()->registerMethod(std::make_unique<T>());
    }
};

#define REGISTER_WEB3_METHOD(ClassName) \
    static Web3::Web3MethodRegistrar<ClassName> s_##ClassName##_registrar;

} // namespace Web3

#endif // WEB3_METHOD_H

