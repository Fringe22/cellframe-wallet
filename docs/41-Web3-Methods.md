# Web3 Methods

> Document: 41-Web3-Methods.md

## Overview

Web3Methods define the external API for dApps to interact with the wallet. Each method maps an external name to an internal command, with parameter validation and transformation.

## Web3Method Base Class

```cpp
class Web3Method : public QObject {
    Q_OBJECT
public:
    // Method identification
    virtual QString methodName() const = 0;
    virtual QStringList methodAliases() const { return {}; }
    virtual QString description() const { return ""; }
    
    // Classification
    virtual QString category() const = 0;
    virtual CommandType commandType() const;
    virtual bool requiresApproval() const;
    virtual bool usesQueue() const;
    
    // Internal command mapping
    virtual QString commandClass() const = 0;
    
    // Parameter handling
    virtual ParamList parameters() const { return {}; }
    virtual QString validateParams(const QVariantMap& params) const;
    virtual QVariantMap preprocessRequest(const QVariantMap& params) const;
    virtual QVariant postprocessResponse(const QVariant& result) const;
    
    // Direct execution (for special methods)
    virtual bool handlesExecutionDirectly() const { return false; }
    virtual void execute(const QVariantMap& params,
                        IWeb3Session* session,
                        std::function<void(const QVariant&)> callback);
};
```

## Parameter Definition

### ParamDef Structure

```cpp
struct ParamDef {
    QString name;           // Parameter name
    QString type;           // Type: "string", "number", "boolean", "object", "array"
    bool required;          // Is parameter required?
    QVariant defaultValue;  // Default if not provided
    QString description;    // Documentation
    
    // Validation
    QStringList allowedValues;  // For enums
    int minLength;              // For strings
    int maxLength;              // For strings
    double minValue;            // For numbers
    double maxValue;            // For numbers
};

using ParamList = QList<ParamDef>;
```

### Example Parameter Definition

```cpp
ParamList GetBalanceMethod::parameters() const
{
    return {
        {"network", "string", true, {}, "Network name (e.g., 'Backbone')"},
        {"address", "string", true, {}, "Wallet address"},
        {"token", "string", false, "CELL", "Token ticker"}
    };
}
```

## Validation

```cpp
QString Web3Method::validateParams(const QVariantMap& params) const
{
    for (const ParamDef& param : parameters()) {
        // Check required
        if (param.required && !params.contains(param.name)) {
            return QString("Missing required parameter: %1")
                .arg(param.name);
        }
        
        if (params.contains(param.name)) {
            QVariant value = params[param.name];
            
            // Type check
            if (!validateType(value, param.type)) {
                return QString("Invalid type for %1: expected %2")
                    .arg(param.name, param.type);
            }
            
            // Enum check
            if (!param.allowedValues.isEmpty() &&
                !param.allowedValues.contains(value.toString())) {
                return QString("Invalid value for %1: must be one of [%2]")
                    .arg(param.name, param.allowedValues.join(", "));
            }
            
            // Range checks
            if (param.type == "string") {
                QString str = value.toString();
                if (param.minLength > 0 && str.length() < param.minLength) {
                    return QString("%1 too short: minimum %2 characters")
                        .arg(param.name).arg(param.minLength);
                }
                if (param.maxLength > 0 && str.length() > param.maxLength) {
                    return QString("%1 too long: maximum %2 characters")
                        .arg(param.name).arg(param.maxLength);
                }
            }
        }
    }
    
    return "";  // No error
}
```

## Parameter Preprocessing

Transform Web3 parameters to internal command format:

```cpp
QVariantMap SendTokenMethod::preprocessRequest(
    const QVariantMap& params) const
{
    QVariantMap internal;
    
    // Direct mappings
    internal["network"] = params["chainId"];  // Rename parameter
    internal["to"] = params["to"];
    internal["value"] = params["value"];
    
    // Parse amount from hex to decimal
    if (params.contains("value")) {
        QString hex = params["value"].toString();
        internal["value"] = hexToDecimal(hex);
    }
    
    // Add defaults
    internal["token"] = params.value("token", "CELL");
    
    // Transform address format
    if (params.contains("from")) {
        internal["walletAddress"] = params["from"];
    }
    
    return internal;
}
```

## Response Postprocessing

Transform internal response to Web3 format:

```cpp
QVariant SendTokenMethod::postprocessResponse(
    const QVariant& result) const
{
    QVariantMap internal = result.toMap();
    QVariantMap web3Response;
    
    // Extract transaction hash
    web3Response["txHash"] = internal.value("hash", "");
    
    // Add block info if available
    if (internal.contains("blockNumber")) {
        web3Response["blockNumber"] = 
            QString("0x%1").arg(internal["blockNumber"].toInt(), 0, 16);
    }
    
    return web3Response;
}
```

## Direct Execution Methods

Some methods handle execution directly without going through AppCommandDispatcher:

```cpp
class GetChainIdMethod : public Web3Method {
public:
    QString methodName() const override { return "eth_chainId"; }
    QString commandClass() const override { return ""; }  // No command
    
    bool handlesExecutionDirectly() const override { return true; }
    
    void execute(const QVariantMap& params,
                IWeb3Session* session,
                std::function<void(const QVariant&)> callback) override
    {
        // Direct response without command execution
        QString chainId = getChainIdForSession(session);
        callback(QVariant(chainId));
    }
};
```

## Method Registration

### Auto-Registration Macro

```cpp
#define REGISTER_WEB3_METHOD(ClassName) \
    static struct ClassName##Registrar { \
        ClassName##Registrar() { \
            Web3MethodRegistry::getInstance().registerMethod( \
                new ClassName()); \
        } \
    } g_##ClassName##Registrar;
```

### Usage

```cpp
// In GetBalanceMethod.cpp
class GetBalanceMethod : public Web3Method {
public:
    QString methodName() const override { return "cell_getBalance"; }
    QString category() const override { return "wallet"; }
    QString commandClass() const override { return "DapGetBalanceCmd"; }
    
    ParamList parameters() const override {
        return {
            {"network", "string", true, {}, "Network name"},
            {"address", "string", true, {}, "Wallet address"}
        };
    }
};

REGISTER_WEB3_METHOD(GetBalanceMethod)
```

## Web3MethodRegistry

```cpp
class Web3MethodRegistry {
public:
    static Web3MethodRegistry& getInstance();
    
    void registerMethod(Web3Method* method);
    Web3Method* findMethod(const QString& name) const;
    QList<Web3Method*> allMethods() const;
    QList<Web3Method*> methodsByCategory(const QString& category) const;
    
private:
    QMap<QString, Web3Method*> m_methods;
    QMap<QString, Web3Method*> m_aliases;
};

void Web3MethodRegistry::registerMethod(Web3Method* method)
{
    m_methods[method->methodName()] = method;
    
    for (const QString& alias : method->methodAliases()) {
        m_aliases[alias] = method;
    }
}

Web3Method* Web3MethodRegistry::findMethod(const QString& name) const
{
    if (m_methods.contains(name)) {
        return m_methods[name];
    }
    return m_aliases.value(name, nullptr);
}
```

## Standard Methods

### Account Methods

| Method | Description | Approval |
|--------|-------------|----------|
| `cell_accounts` | List connected accounts | No |
| `cell_requestAccounts` | Request account connection | Yes |

### Balance Methods

| Method | Description | Approval |
|--------|-------------|----------|
| `cell_getBalance` | Get token balance | No |
| `cell_getTokens` | List tokens for address | No |

### Transaction Methods

| Method | Description | Approval |
|--------|-------------|----------|
| `cell_sendTransaction` | Send token transfer | Yes |
| `cell_signTransaction` | Sign without broadcast | Yes |
| `cell_getTransaction` | Get transaction details | No |

### Network Methods

| Method | Description | Approval |
|--------|-------------|----------|
| `cell_chainId` | Get current chain ID | No |
| `cell_networks` | List available networks | No |

### Wallet Methods

| Method | Description | Approval |
|--------|-------------|----------|
| `cell_wallets` | List wallets | No |
| `cell_createWallet` | Create new wallet | Yes |

## Method Categories

Categories used for permission grouping:

- `account` - Account management
- `balance` - Balance queries
- `transaction` - Transaction operations
- `network` - Network information
- `wallet` - Wallet management
- `sign` - Signing operations
- `system` - System/meta operations

## Example Method Implementation

Complete implementation of a balance method:

```cpp
class GetBalanceMethod : public Web3Method {
    Q_OBJECT
public:
    QString methodName() const override {
        return "cell_getBalance";
    }
    
    QStringList methodAliases() const override {
        return {"getBalance", "wallet_getBalance"};
    }
    
    QString description() const override {
        return "Get token balance for an address";
    }
    
    QString category() const override {
        return "balance";
    }
    
    CommandType commandType() const override {
        return CommandType::Read;
    }
    
    bool requiresApproval() const override {
        return false;  // Read-only operation
    }
    
    QString commandClass() const override {
        return "DapGetBalanceCmd";
    }
    
    ParamList parameters() const override {
        return {
            {"network", "string", true, {}, 
             "Network name (e.g., 'Backbone', 'KelVPN')"},
            {"address", "string", true, {},
             "Wallet address to query"},
            {"token", "string", false, "CELL",
             "Token ticker (default: CELL)"}
        };
    }
    
    QVariantMap preprocessRequest(
        const QVariantMap& params) const override
    {
        QVariantMap internal;
        internal["network"] = params["network"];
        internal["walletAddress"] = params["address"];
        internal["token"] = params.value("token", "CELL");
        return internal;
    }
    
    QVariant postprocessResponse(
        const QVariant& result) const override
    {
        QVariantMap internal = result.toMap();
        QVariantMap response;
        
        response["balance"] = internal.value("balance", "0");
        response["token"] = internal.value("token", "CELL");
        response["network"] = internal.value("network");
        
        // Convert to hex if requested
        if (internal.contains("balanceWei")) {
            response["balanceHex"] = 
                "0x" + QString::number(
                    internal["balanceWei"].toLongLong(), 16);
        }
        
        return response;
    }
};

REGISTER_WEB3_METHOD(GetBalanceMethod)
```

## Error Responses

Methods can return errors via preprocessing:

```cpp
QString validateParams(const QVariantMap& params) const override
{
    QString base = Web3Method::validateParams(params);
    if (!base.isEmpty()) return base;
    
    // Custom validation
    QString address = params["address"].toString();
    if (!isValidCellframeAddress(address)) {
        return "Invalid Cellframe address format";
    }
    
    return "";
}
```

## See Also

- [40-Web3-Overview.md](40-Web3-Overview.md) - Web3 architecture
- [42-Web3-Protocols.md](42-Web3-Protocols.md) - Protocol details
- [02-Command-Execution-Flow.md](02-Command-Execution-Flow.md) - How methods execute
