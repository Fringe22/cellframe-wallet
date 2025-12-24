# Read Operations

## Overview

Read operations are commands that retrieve data without modifying blockchain state. They typically:
- Execute quickly
- Don't require user approval (usually)
- Don't use the transaction queue
- Don't need enrichment

## Characteristics

| Property | Read Operations |
|----------|-----------------|
| CommandType | `Read` |
| Default Approval | `ApprovalRequirement::None` |
| Uses Queue | No |
| Needs Enrichment | No |
| Blocking | No |

## Execution Flow

### Auto-Approved Read (Most Common)

```
Request → AppCommandDispatcher → needsApproval=false → Direct DapTaskRunner
```

```cpp
void OperationRouter::routeReadOperation(..., bool needsApproval) {
    if (!needsApproval) {
        // Direct execution - no processor needed
        auto [opContext, session] = OperationContextBuilder::create(commandClass)
            .withSession(request.session)
            .withParams(request.params)
            .build();
        
        DapTaskRunner::runWithContext(
            commandClass, 
            request.params, 
            opContext,
            session,
            request.onSuccess);
        return;
    }
}
```

### Read with Approval (Sensitive Data)

Some read operations may require approval:
- Private key export
- Seed phrase display
- Wallet decryption

```
Request → AppCommandDispatcher → needsApproval=true → DapReadOperationProcessor → UIManager → User Decision → Execute/Reject
```

## DapReadOperationProcessor

Lightweight processor for read operations needing approval:

```cpp
class DapReadOperationProcessor : public QObject, public IOperationProcessor {
    Q_OBJECT
public:
    DapReadOperationProcessor(
        const QString& commandName,
        const QVariantMap& params,
        IExecutionSession* session,
        const ICommandDescriptor* descriptor,
        ResultCallback onSuccess,
        ErrorCallback onError = nullptr,
        QObject* parent = nullptr);
    
    // IOperationProcessor
    QString commandName() const override { return m_commandName; }
    QVariantMap userParams() const override { return m_params; }
    IExecutionSession* session() const override { return m_session; }
    QVariantMap formatOperationInfo() override;
    void handleUserConfirmation(bool approved) override;
    OperationType operationType() const override { return OperationType::Read; }
    QObject* asQObject() override { return this; }
    
signals:
    void finished();
    
private:
    void executeCommand();
    void finishWithError(int code, const QString& message);
    
    QString m_commandName;
    QString m_workerClassName;
    QVariantMap m_params;
    IExecutionSession* m_session;
    const ICommandDescriptor* m_descriptor;
    ResultCallback m_onSuccess;
    ErrorCallback m_onError;
};
```

### Key Differences from Transaction Processor

| Aspect | DapReadOperationProcessor | DapTransactionProcessor |
|--------|---------------------------|------------------------|
| Enrichment | None | Fee, wallet, routing |
| Queue | Not used | Per-wallet queue |
| Persistence | None | Queue persisted |
| Callbacks | Result + Error | Result only |
| Complexity | Simple | Complex |

## Formatting for UI

Read operations show minimal info in approval popup:

```cpp
QVariantMap DapReadOperationProcessor::formatOperationInfo() {
    QVariantMap info;
    
    // Header
    info["head"] = m_descriptor ? m_descriptor->description() : m_commandName;
    
    // Body - show relevant params
    QJsonArray body;
    
    if (m_params.contains("wallet") || m_params.contains("walletName")) {
        body.append(formatItem("Wallet:", 
            m_params.value("wallet", m_params.value("walletName")).toString()));
    }
    
    if (m_params.contains("network")) {
        body.append(formatItem("Network:", m_params.value("network").toString()));
    }
    
    info["body"] = body;
    info["operationType"] = "read";
    
    return info;
}
```

## Handling User Decision

```cpp
void DapReadOperationProcessor::handleUserConfirmation(bool approved) {
    if (!approved) {
        finishWithError(-32000, "User rejected the request");
        return;
    }
    
    executeCommand();
}

void DapReadOperationProcessor::executeCommand() {
    // Build context
    auto [opContext, session] = OperationContextBuilder::create(m_workerClassName)
        .withSession(m_session)
        .withParams(m_params)
        .build();
    
    // Execute via DapTaskRunner
    DapTaskRunner::runWithContext(
        m_workerClassName,
        m_params,
        opContext,
        session,
        [this](const QVariant& result) {
            if (m_onSuccess) {
                m_onSuccess(result);
            }
            emit finished();
        });
}

void DapReadOperationProcessor::finishWithError(int code, const QString& message) {
    if (m_onError) {
        m_onError(code, message);
    } else if (m_onSuccess) {
        // Return error as JSON
        QJsonObject error;
        error["error"] = message;
        error["code"] = code;
        m_onSuccess(QJsonDocument(error).toJson());
    }
    emit finished();
}
```

## Example Read Commands

### Standard Read (Auto-Approved)

```cpp
// Registration
CommandRegistry::instance()->registerReadCommand(
    "DapGetWalletInfoCommand",
    "wallet",
    "Get wallet information"
);

// Execution
class DapGetWalletInfoCommand : public DapAbstractCommand {
    QVariant respondToClient(const QVariant& args) override {
        QVariantMap params = args.toMap();
        QString walletName = params.value("walletName").toString();
        
        // Get wallet info
        auto walletInfo = getWalletInfo(walletName);
        
        QJsonObject result;
        result["walletName"] = walletInfo.name;
        result["address"] = walletInfo.address;
        result["balance"] = walletInfo.balance;
        
        return QJsonDocument(result).toJson();
    }
};
```

### Sensitive Read (Requires Approval)

```cpp
// Registration with Required approval
CommandRegistry::instance()->registerCommand(
    std::make_unique<CommandDescriptor>(
        "DapExportPrivateKeyCommand",
        CommandType::Read,
        "wallet",
        ApprovalRequirement::Required,  // Always requires approval
        "Export wallet private key"
    )
);

// Execution - same as any read command
// Approval is handled by router before execution
```

## Auto-Approval via Quotas

Read operations can be auto-approved by quotas:

```cpp
// ReadOnlyAutoApproveQuota (added to UISession by default)
class ReadOnlyAutoApproveQuota : public ISessionQuota {
    QuotaCheckResult check(const ICommandDescriptor* descriptor,
                           const QVariantMap& params) const override {
        if (descriptor->type() == CommandType::Read) {
            return QuotaCheckResult::allow(true, "Read operation auto-approved");
        }
        return QuotaCheckResult::allow(false);
    }
};

// TrustedMethodsQuota for specific methods
session->addQuota(std::make_shared<TrustedMethodsQuota>(
    QStringList{"cellframe_getWallets", "cellframe_getBalance"}
));
```

## Session Context in Read Commands

```cpp
QVariant MyReadCommand::respondToClient(const QVariant& args) {
    // Access session if needed
    if (session()) {
        // Log source
        qInfo() << "Request from:" << session()->displayName();
        
        // Check additional permissions
        if (!session()->canAccessWallet(walletName)) {
            return errorResponse("Wallet access denied");
        }
    }
    
    // Execute logic...
}
```

## Error Responses

Read commands return errors in JSON format:

```cpp
// Error response pattern
QVariant errorResponse(const QString& message, int code = -1) {
    QJsonObject result;
    result["error"] = message;
    if (code >= 0) {
        result["code"] = code;
    }
    return QJsonDocument(result).toJson();
}

// Common errors
// - "Wallet not found"
// - "Network not found"
// - "Permission denied"
// - "Invalid parameters"
```

