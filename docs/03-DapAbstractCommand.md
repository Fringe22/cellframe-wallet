# DapAbstractCommand & OperationContext

## Overview

`DapAbstractCommand` is the base class for all wallet commands. It provides:
- Execution context (session, operation context)
- Signal-based result delivery
- Error handling utilities
- Graceful shutdown support

## Class Structure

```cpp
class DapAbstractCommand : public QObject
{
    Q_OBJECT
    
public:
    struct OperationContext { ... };
    
    const QString& getName() const;
    void setSession(CommandExecution::IExecutionSession* session);
    CommandExecution::IExecutionSession* session() const;
    void setOperationContext(const OperationContext& ctx);
    OperationContext& operationContext();
    const OperationContext& operationContext() const;
    
signals:
    void toDataSignal(const QVariant& args);
    void dataGetedSignal(const QVariant& reply);
    
public slots:
    void replyToClient(const QVariant& args);
    virtual QVariant respondToClient(const QVariant& args = QVariant());
    virtual void forceStopAllOperations();
    bool isShuttingDown() const;
    
protected:
    explicit DapAbstractCommand(const QString& asServiceName, QObject* parent = nullptr);
    QString getParamsByKey(const QString& key, const QStringList& params);
    static QString checkFeeInfo(QVariantMap& data);
    static NodeErrorResult collectNodeErrors(const QJsonObject& request);
    
protected:
    QObject* m_parent;
    QString m_sName;
    bool m_shuttingDown;
    CommandExecution::IExecutionSession* m_session;
    OperationContext m_opContext;
};
```

## OperationContext

The `OperationContext` struct is the **single source of truth** for command execution and persistence:

```cpp
struct OperationContext {
    // === Command Identity ===
    QString commandName;            // Class name for factory (e.g., "DapTxCreate")
    QVariantMap bootstrapParams;    // Original params from user/dApp (IMMUTABLE)
    QVariantMap effectiveParams;    // Bootstrap + defaults (for execution & UI)
    
    // === Queue Management ===
    QString queueHash;              // Unique operation ID (UUID)
    qint64 createdAt = 0;           // Unix timestamp when queued
    
    // === Session Tracking ===
    QString sessionId;              // Session ID for lookup on restore
    
    // === Execution Result ===
    QString txHash;                 // Transaction hash from node (after execution)
    bool isExecuting = false;       // Currently being executed
    
    // === Service Flags (affect logic, not tx params) ===
    bool needsSign = true;          // Whether wallet needs signing
    QString walletPath;             // Path to wallet file for signing
    QString walletAddress;          // Wallet address (key for queue, used by composer)
    QString nativeTicker;           // Native token ticker (for fee display)
    
    // === Network Fee Data (runtime, cannot be changed by user) ===
    QString feeNet;                 // Network fee in datoshi
    QString feeNetAddr;             // Network fee address
    
    // === Routing Context (how to send, not what to send) ===
    QString nodeUrl;                // Node URL for command routing
    QString nodeMode;               // Node connection mode
    QString dataPath;               // Data path for transaction files
    
    // === Request Tracking ===
    QString requestId;
    qint64 startTime = 0;
    
    // Methods
    QJsonObject toJson() const;
    static OperationContext fromJson(const QJsonObject& json);
    QVariantMap toVariantMap() const;
    bool isEmpty() const;
    bool isValid() const;
};
```

### Parameter Separation

The key design principle is **separation of concerns**:

| Field | Purpose | Mutability | Persistence |
|-------|---------|------------|-------------|
| `bootstrapParams` | What user/dApp explicitly requested | IMMUTABLE | Yes |
| `effectiveParams` | Bootstrap + defaults for execution | Enriched once | Yes |
| `walletPath`, `needsSign` | Service flags (not tx params) | Set during enrichment | Yes |
| `feeNet`, `feeNetAddr` | Network fee (runtime) | Set during enrichment | Yes |
| `nodeUrl`, `nodeMode` | Routing info | Set from global settings | Yes |
| `queueHash`, `createdAt` | Queue management | Set when queuing | Yes |
| `txHash`, `isExecuting` | Execution state | Updated during execution | Yes |

### Example: Parameter Flow

```
User Request:
{
    "walletName": "MyWallet",
    "network": "Backbone",
    "to": "addr123...",
    "amount": "100",
    "token": "CELL"
}
↓
bootstrapParams = {walletName, network, to, amount, token}  // IMMUTABLE

↓ Enrichment
effectiveParams = bootstrapParams + {
    "walletAddress": "enriched_addr...",
    "fee": "50000000000"  // 0.05 CELL in datoshi
}

Service flags:
walletPath = "/path/to/wallet.dwallet"
needsSign = true
nativeTicker = "CELL"

Runtime data:
feeNet = "1000000000"
feeNetAddr = "fee_collector_addr..."

Routing:
nodeUrl = "http://localhost:8079"
nodeMode = "embedded"
```

## Creating a Command

### Step 1: Inherit from DapAbstractCommand

```cpp
// DapMyCommand.h
class DapMyCommand : public DapAbstractCommand
{
    Q_OBJECT
public:
    explicit DapMyCommand(const QString& asServiceName, QObject* parent = nullptr);
    QVariant respondToClient(const QVariant& args) override;
};
```

### Step 2: Implement respondToClient

```cpp
// DapMyCommand.cpp
#include "DapMyCommand.h"
#include "Factory/DapWorkerFactory.h"

REGISTER_DAP_COMMAND(DapMyCommand)

DapMyCommand::DapMyCommand(const QString& asServiceName, QObject* parent)
    : DapAbstractCommand(asServiceName, parent)
{
}

QVariant DapMyCommand::respondToClient(const QVariant& args)
{
    // Access params
    QVariantMap params = args.toMap();
    QString network = params.value("network").toString();
    
    // Access operation context if needed
    const auto& ctx = operationContext();
    QString nodeUrl = ctx.nodeUrl;
    
    // Access session if needed
    if (session()) {
        QString sessionId = session()->sessionId();
    }
    
    // Execute logic
    QJsonObject result;
    result["status"] = "ok";
    result["data"] = executeLogic(params);
    
    return QJsonDocument(result).toJson();
}
```

### Step 3: Register in CommandRegistry

```cpp
// In initialization code
CommandRegistry::instance()->registerReadCommand(
    "DapMyCommand",
    "myCategory",
    "Description of my command"
);

// Or for write commands
CommandRegistry::instance()->registerWriteCommand(
    "DapMyWriteCommand",
    "transaction",
    "Creates a transaction",
    true  // useQueue
);
```

## Accessing Context in Command

```cpp
QVariant MyCommand::respondToClient(const QVariant& args)
{
    // === User Parameters ===
    QVariantMap params = args.toMap();  // From DapTaskRunner
    
    // === Operation Context ===
    const auto& ctx = operationContext();
    
    // Original request (for audit/logging)
    QVariantMap bootstrap = ctx.bootstrapParams;
    
    // Enriched params (for execution)
    QVariantMap effective = ctx.effectiveParams;
    
    // Wallet info (for signing)
    QString walletPath = ctx.walletPath;
    bool needsSign = ctx.needsSign;
    
    // Fee info (for display/calculation)
    QString feeNet = ctx.feeNet;
    QString nativeTicker = ctx.nativeTicker;
    
    // Routing (for node communication)
    QString nodeUrl = ctx.nodeUrl;
    
    // Queue tracking
    QString queueHash = ctx.queueHash;
    QString sessionId = ctx.sessionId;
    
    // === Session ===
    if (session()) {
        // Check permissions
        if (!session()->canAccessNetwork(network)) {
            return errorResponse("Network access denied");
        }
        
        // Get session info for logging
        QString source = session()->sessionId();
        auto metadata = session()->peerMetadata();
    }
    
    // ... execute logic
}
```

## Serialization

### To JSON (for persistence)

```cpp
QJsonObject ctx.toJson() const {
    QJsonObject json;
    json["commandName"] = commandName;
    json["bootstrapParams"] = QJsonObject::fromVariantMap(bootstrapParams);
    json["effectiveParams"] = QJsonObject::fromVariantMap(effectiveParams);
    json["queueHash"] = queueHash;
    json["createdAt"] = createdAt;
    json["sessionId"] = sessionId;
    json["txHash"] = txHash;
    json["isExecuting"] = isExecuting;
    json["needsSign"] = needsSign;
    json["walletPath"] = walletPath;
    json["walletAddress"] = walletAddress;
    json["nativeTicker"] = nativeTicker;
    json["feeNet"] = feeNet;
    json["feeNetAddr"] = feeNetAddr;
    json["nodeUrl"] = nodeUrl;
    json["nodeMode"] = nodeMode;
    json["dataPath"] = dataPath;
    json["requestId"] = requestId;
    json["startTime"] = startTime;
    return json;
}
```

### From JSON (for restoration)

```cpp
OperationContext ctx = OperationContext::fromJson(json);

// Handles backward compatibility with old formats:
// - "operationBootstrapParams" → bootstrapParams
// - "userParams" → bootstrapParams
// - "enrichedParams" → effectiveParams
```

## Error Handling

### NodeErrorResult

```cpp
struct NodeErrorResult {
    bool hasErrors = false;
    QString message;
    QJsonArray errors;
};

NodeErrorResult result = DapAbstractCommand::collectNodeErrors(response);
if (result.hasErrors) {
    return errorResponse(result.message);
}
```

### Error Response Format

```cpp
static QVariant getErrorTransaction(const QVariantMap& params, 
                                    const QString& error, 
                                    int errorNumber = 0,
                                    const OperationContext& ctx = {}) {
    QJsonObject result;
    result["error"] = error;
    result["result"] = QJsonObject{
        {"success", false},
        {"message", error},
        {"numberError", errorNumber},
        {"walletAddress", params.value("walletAddress").toString()}
    };
    return QJsonDocument(result).toJson();
}
```

## Graceful Shutdown

Commands can be notified of application shutdown:

```cpp
void DapAbstractCommand::forceStopAllOperations() {
    m_shuttingDown = true;
    // Override in subclass to cancel pending operations
}

// In command execution:
if (isShuttingDown()) {
    return; // Abort operation
}
```

## Thread Safety

- Commands execute in QtConcurrent thread pool
- Access to shared data must be synchronized
- Use `QMetaObject::invokeMethod` for cross-thread calls
- Use `QPointer` for safe callback receivers

```cpp
// Safe callback pattern
QPointer<MyClass> self = this;
DapTaskRunner::runWithContext(cmd, params, ctx, session,
    [self](const QVariant& result) {
        if (self) {
            self->handleResult(result);
        }
    });
```

