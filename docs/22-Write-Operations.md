# Write Operations (Transactions)

## Overview

Write operations modify blockchain state. They:
- Create transactions
- Require user confirmation
- Use the transaction queue (usually)
- Need parameter enrichment
- Are persisted for recovery

## Characteristics

| Property | Write Operations |
|----------|------------------|
| CommandType | `Write` |
| Default Approval | `ApprovalRequirement::Optional` (can be auto-approved by quota) |
| Uses Queue | Yes (by default) |
| Needs Enrichment | Yes |
| Can Fail | Yes (network, insufficient funds) |

## Execution Flow

```
Request 
    │
    ▼
AppCommandDispatcher
    │ type == Write
    ▼
OperationRouter::routeWriteOperation()
    │
    ├─► Create Processor (DapTransactionProcessorFactory)
    │
    ├─► Set Session
    │
    ├─► Enrich Parameters
    │   - Wallet: address, path, needsSign
    │   - Fee: validator, network, ticker
    │   - Routing: nodeUrl, nodeMode
    │
    ▼
needsApproval?
    │
    ├─► Yes: DapOperationUIManager (popup)
    │         │
    │         ├─► User Rejects → Error Response
    │         │
    │         └─► User Approves → Continue
    │
    └─► No: Auto-approve (executeDirectly)
              │
              ▼
handleUserConfirmation(true)
    │
    ├─► isNoQueue? ──► Yes ──► Direct DapTaskRunner
    │
    └─► No ──► DapQueueTransactionChooser
                    │
                    ├─► Queue Ready? ──► Yes ──► Execute + Add to Queue
                    │
                    └─► No ──► Add to Queue, Return "Queued"
                                    │
                                    ▼
                         Queue processes when ready
```

## DapTransactionProcessor

Base class for all transaction processors:

```cpp
class DapTransactionProcessor : public QObject, public IOperationProcessor {
    Q_OBJECT
public:
    enum class ProcessingType {
        DIRECT,     // Via DapTaskRunner directly
        QUEUED      // Via DapQueueTransactionChooser
    };
    
    // Factory creates specific subclass
    virtual bool updateTransactionData(DapDataManager* dataManager);
    
    // Format for approval popup
    virtual QVariantMap formatTransactionInfo() = 0;
    
    // IOperationProcessor
    QString commandName() const override { return m_commandTx; }
    QVariantMap userParams() const override { return m_userParams; }
    IExecutionSession* session() const override { return m_session; }
    OperationType operationType() const override { return OperationType::Write; }
    
    void handleUserConfirmation(bool approved) override;
    void finishProcess(const QVariant& rcvData);
    
protected:
    QString m_commandTx;
    QVariantMap m_userParams;       // Original (immutable)
    QVariantMap m_currentParams;    // Enriched
    CommonWallet::WalletInfo m_walletInfo;
    TransactionCallback m_currentCallback;
    bool m_isNoQueue;
    
    IExecutionSession* m_session;
    OperationContext m_opContext;
};
```

## Specific Transaction Processors

Located in `TransactionModule/Processors/`:

| Processor | Command | Purpose |
|-----------|---------|---------|
| `DapTxCreateProcessor` | `DapTxCreate` | Standard token transfer |
| `DapTxCondProcessor` | `DapTxCond` | Conditional transaction |
| `DapTxCondRefillProcessor` | `DapTxCondRefill` | Refill conditional tx |
| `DapTxCondRemoveProcessor` | `DapTxCondRemove` | Remove conditional tx |
| `DapTxDexOrderCreateProcessor` | `DapTxDexOrderCreate` | Create DEX order |
| `DapTxDexPurchaseProcessor` | `DapTxDexPurchase` | Purchase from DEX |
| `DapTxStakeDelegateProcessor` | `DapTxStakeDelegate` | Delegate stake |
| `DapTxStakeTakeProcessor` | `DapTxStakeTake` | Take back stake |
| `DapTxVoteProcessor` | `DapTxVote` | Vote in poll |
| `DapTxVotingProcessor` | `DapTxVoting` | Create voting |
| `DapTxSharedHoldProcessor` | `DapTxSharedHold` | Shared wallet hold |
| `DapTxSharedSignProcessor` | `DapTxSharedSign` | Sign shared tx |
| `DapTxJsonProcessor` | `DapTxJson` | Raw JSON transaction |

## Creating a Transaction Processor

```cpp
// 1. Inherit from DapTransactionProcessor
class DapTxMyOperationProcessor : public DapTransactionProcessor {
public:
    DapTxMyOperationProcessor(const QVariantMap& params,
                               TransactionCallback callback,
                               bool isNoQueue,
                               QObject* parent = nullptr);
    
    QVariantMap formatTransactionInfo() override;
    
    // Optional: override enrichment
    bool updateTransactionData(DapDataManager* dataManager) override;
};

// 2. Implement formatTransactionInfo for UI popup
QVariantMap DapTxMyOperationProcessor::formatTransactionInfo() {
    QJsonObject head;
    head["title"] = tr("My Operation");
    head["description"] = tr("Perform my operation");
    
    QJsonArray body;
    body.append(getBodyObject(WALLET_NAME_TEXT, m_walletInfo.name));
    body.append(getBodyObject(NETWORK_TEXT, m_currentParams["network"].toString()));
    body.append(getBodyObject(AMOUNT_TEXT, formatAmount()));
    body.append(getBodyObject(FEE_VARIDATOR_TEXT, formatFee()));
    
    QVariantMap result;
    result[HEAD_KEY] = head;
    result[BODY_KEY] = body;
    return result;
}

// 3. Register in factory
DapTransactionProcessorFactory::instance()->registerProcessor(
    "DapTxMyOperation",
    [](const QVariantMap& params, TransactionCallback cb, bool noQueue) {
        return new DapTxMyOperationProcessor(params, cb, noQueue);
    }
);

// 4. Register command descriptor
CommandRegistry::instance()->registerWriteCommand(
    "DapTxMyOperation",
    "transaction",
    "Perform my custom operation",
    true  // useQueue
);
```

## User Confirmation Flow

### Showing Popup

```cpp
bool DapOperationUIManager::setOperation(IOperationProcessor* processor) {
    if (m_processor != nullptr) {
        return false;  // Another pending
    }
    
    m_processor = processor;
    
    // Connect finished signal for cleanup
    if (QObject* qobj = processor->asQObject()) {
        m_processorQObject = qobj;
        connect(qobj, SIGNAL(finished()), this, SLOT(operationFinished()));
    }
    
    sendDataToUI();
    return true;
}

void DapOperationUIManager::sendDataToUI() {
    QVariantMap data = m_processor->formatOperationInfo();
    
    // Add operation type
    data["operationType"] = m_processor->operationType() == OperationType::Write 
                            ? "write" : "read";
    
    // Add command name
    data["commandName"] = m_processor->commandName();
    
    // Add session info
    if (auto* session = m_processor->session()) {
        data["session"] = session->toVariantMap();
    }
    
    emit sendOperationData(data);
}
```

### QML Popup

```qml
// TransactionConfirmPopup.qml
Connections {
    target: DapOperationUIManager
    
    function onSendOperationData(data) {
        popup.headText = data.head.title;
        popup.bodyItems = data.body;
        popup.operationType = data.operationType;
        popup.show();
    }
}

DapPopup {
    id: popup
    
    DapButton {
        text: "Approve"
        onClicked: {
            DapOperationUIManager.userOperationApproved(true);
            popup.close();
        }
    }
    
    DapButton {
        text: "Reject"
        onClicked: {
            DapOperationUIManager.userOperationApproved(false);
            popup.close();
        }
    }
}
```

### Handling Decision

```cpp
void DapTransactionProcessor::handleUserConfirmation(bool approved) {
    if (!approved) {
        QVariant rcvData = getErrorTransaction(m_userParams, 
            "The user refused to create a transaction.", 1, m_opContext);
        finishProcess(rcvData);
        return;
    }
    
    auto callback = [this](const QVariant& rcvData) {
        finishProcess(rcvData);
    };
    
    QVariantMap execParams = enrichedParams();
    
    if (!m_isNoQueue) {
        // Go through queue
        DapQueueTransactionChooser::sendTxWithContext(
            m_commandTx, execParams, m_opContext, callback);
    } else {
        // Direct execution
        auto* session = SessionRegistry::instance()->findSession(m_opContext.sessionId);
        DapTaskRunner::runWithContext(
            m_commandTx, execParams, m_opContext, session, callback);
    }
}
```

## Transaction Response Format

### Success

```json
{
  "result": {
    "success": true,
    "txHash": "0x1234abcd...",
    "walletAddress": "addr...",
    "network": "Backbone"
  }
}
```

### Queued

```json
{
  "result": {
    "success": true,
    "status": "queued",
    "queueHash": "uuid...",
    "position": 2,
    "walletAddress": "addr..."
  }
}
```

### Error

```json
{
  "error": "Insufficient funds",
  "result": {
    "success": false,
    "message": "Insufficient funds",
    "numberError": 6,
    "walletAddress": "addr..."
  }
}
```

## Queue vs No-Queue

### With Queue (Default)

Used for operations that:
- Spend UTxOs
- Can conflict with parallel transactions
- Need tracking in mempool

Flow: User Confirm → Queue → Execute when ready → Track in mempool

### Without Queue (isNoQueue=true)

Used for operations that:
- Don't spend UTxOs (e.g., voting)
- Are one-time operations
- Don't need mempool tracking

Flow: User Confirm → Execute directly

```cpp
// No-queue operation
CommandRegistry::instance()->registerCommand(
    std::make_unique<CommandDescriptor>(
        "DapTxVote",
        CommandType::Write,
        "voting",
        ApprovalRequirement::Optional,
        "Vote in poll",
        {},    // aliases
        false, // useQueue = false
        true   // requiresEnrichment
    )
);
```

## Error Handling

### Validation Errors (before execution)

```cpp
bool DapTransactionProcessor::updateTransactionData(...) {
    if (walletName.isEmpty()) {
        finishProcess(getErrorTransaction(m_userParams, "Wallet name is empty", 2));
        return false;
    }
    
    if (!networkManager->hasNetwork(network)) {
        finishProcess(getErrorTransaction(m_userParams, "Network not found", 4));
        return false;
    }
    
    // ... etc
}
```

### Execution Errors (from node)

Handled by command's `collectNodeErrors()`:

```cpp
QVariant DapTxCreate::respondToClient(const QVariant& args) {
    // ... execute ...
    
    auto errors = collectNodeErrors(response);
    if (errors.hasErrors) {
        QJsonObject result;
        result["error"] = errors.message;
        result["errors"] = errors.errors;
        return QJsonDocument(result).toJson();
    }
}
```

### Queue Errors

- Invalid hash format
- Insufficient funds (detected before execution)
- Session closed
- Timeout in mempool

