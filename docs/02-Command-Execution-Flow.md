# Command Execution Flow

## Overview

This document describes the complete flow of command execution from request initiation to response delivery.

## Flow Diagram

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                              REQUEST SOURCES                                  │
├──────────────┬─────────────────────┬───────────────────┬────────────────────┤
│   QML/UI     │    Web3 HTTP        │   WalletConnect   │   Internal Timer   │
│  (direct)    │  (HttpProtocol)     │   (WcProtocol)    │   (SystemSession)  │
└──────┬───────┴──────────┬──────────┴─────────┬─────────┴─────────┬──────────┘
       │                  │                    │                   │
       │ UISession        │ Web3ExecutionSession                   │ SystemSession
       │                  │                    │                   │
       └──────────────────┴────────────────────┴───────────────────┘
                                    │
                                    ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│                          AppCommandDispatcher                                 │
│  1. Generate requestId                                                        │
│  2. Default to UISession if no session                                        │
│  3. Find command in CommandRegistry                                           │
│  4. Check session.canExecuteCommand()                                         │
│  5. Check quotas (allowed check)                                              │
│  6. Determine needsApproval                                                   │
│  7. Call m_writeHandler or m_readHandler                                      │
│  8. Record execution in session                                               │
└─────────────────────────────────────────────┬────────────────────────────────┘
                                              │
              ┌───────────────────────────────┴───────────────────────────────┐
              │                                                               │
              ▼ CommandType::Read                          CommandType::Write ▼
┌─────────────────────────────────┐             ┌─────────────────────────────────┐
│        Read Handler             │             │         Write Handler           │
│  (default via TaskRunner)       │             │      (OperationRouter)          │
└───────────────┬─────────────────┘             └───────────────┬─────────────────┘
                │                                               │
                │ needsApproval?                                │
      ┌─────────┴─────────┐                     ┌───────────────┴───────────────┐
      ▼ No                ▼ Yes                 ▼                               │
┌───────────┐     ┌─────────────────┐   ┌─────────────────┐                    │
│ Direct    │     │ Create          │   │ Create          │                    │
│ Execution │     │ ReadProcessor   │   │ TxProcessor     │                    │
└─────┬─────┘     └────────┬────────┘   │ (via Factory)   │                    │
      │                    │            └────────┬────────┘                    │
      │                    │                     │                             │
      │                    │                     ▼                             │
      │                    │            ┌─────────────────┐                    │
      │                    │            │   Enrichment    │                    │
      │                    │            │ (fee, address,  │                    │
      │                    │            │  node info)     │                    │
      │                    │            └────────┬────────┘                    │
      │                    │                     │                             │
      │                    │           needsApproval?                          │
      │                    │        ┌────────────┴────────────┐                │
      │                    │        ▼ Yes                     ▼ No             │
      │                    │ ┌─────────────────┐      ┌─────────────────┐      │
      │                    │ │ UIManager       │      │ Auto-approve    │      │
      │                    │ │ (approval popup)│      │ executeDirectly │      │
      │                    │ └───────┬─────────┘      └────────┬────────┘      │
      │                    │         │                         │               │
      │                    │    User Decision                  │               │
      │                    │    ┌────┴────┐                    │               │
      │                    │    ▼         ▼                    │               │
      │                    │ Reject    Approve                 │               │
      │                    │    │         │                    │               │
      │                    │    ▼         ▼                    ▼               │
      │                    │  Error   ┌────────────────────────────────┐       │
      │                    │  Return  │   handleUserConfirmation(true)  │       │
      │                    │          └───────────────┬────────────────┘       │
      │                    │                          │                        │
      │                    │            ┌─────────────┴─────────────┐          │
      │                    │            ▼ isNoQueue?               ▼           │
      │                    │     ┌──────────────┐         ┌──────────────────┐ │
      │                    │     │ Direct via   │         │ DapQueueTx       │ │
      │                    │     │ DapTaskRunner│         │ Chooser          │ │
      │                    │     └──────┬───────┘         └─────────┬────────┘ │
      │                    │            │                           │          │
      │                    │            │              ┌────────────┴──────────┤
      │                    │            │              ▼                       │
      │                    │            │     ┌────────────────┐               │
      │                    │            │     │ Queue Ready?   │               │
      │                    │            │     └───────┬────────┘               │
      │                    │            │      ┌──────┴───────┐                │
      │                    │            │      ▼ Yes          ▼ No             │
      │                    │            │  Execute now   Add to queue          │
      │                    │            │      │              │                │
      │                    │            │      │         Return "queued"       │
      └────────────────────┴────────────┴──────┴──────────────┘                │
                                               │                               │
                                               ▼                               │
┌──────────────────────────────────────────────────────────────────────────────┤
│                            DapTaskRunner                                      │
│  1. Assert session != nullptr                                                 │
│  2. Assert opContext.commandName not empty                                    │
│  3. Assert opContext.sessionId not empty                                      │
│  4. Assert opContext.nodeUrl not empty                                        │
│  5. Assert opContext.nodeMode not empty                                       │
│  6. Create command via DapWorkerFactory                                       │
│  7. Set session and operationContext on command                               │
│  8. Connect dataGetedSignal                                                   │
│  9. Execute via QtConcurrent::run                                             │
└─────────────────────────────────────────────┬────────────────────────────────┘
                                              │
                                              ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│                          DapAbstractCommand                                   │
│  - Subclass.respondToClient() executes logic                                  │
│  - Access params via args                                                     │
│  - Access context via operationContext()                                      │
│  - Access session via session()                                               │
│  - Emit result via dataGetedSignal                                            │
└─────────────────────────────────────────────┬────────────────────────────────┘
                                              │
                                              ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│                              Response                                         │
│  - Via callback chain back to source                                          │
│  - Queue controller notified for tx tracking                                  │
│  - Session recordExecution() called                                           │
└──────────────────────────────────────────────────────────────────────────────┘
```

## Detailed Steps

### Step 1: Request Initiation

Requests originate from:

**UI (QML):**
```cpp
// Via helper that uses OperationRouter
DapCommandInvocationHelper::executeTransaction(commandClass, params, callback);
```

**Web3 HTTP:**
```cpp
// HttpProtocol parses HTTP request
HttpProtocol::handleMethodCommand(request) 
    → Web3Dispatcher::dispatch(ctx)
    → AppCommandDispatcher::dispatch(request)
```

**Internal Timer:**
```cpp
// Background tasks use SystemSession
auto [ctx, session] = OperationContextBuilder::create("SomeCommand")
    .withSystemSession()
    .withParams(params)
    .build();
DapTaskRunner::runWithContext(cmd, params, ctx, session, callback);
```

### Step 2: Session Resolution

```cpp
// AppCommandDispatcher::dispatch
if (!req.session) {
    req.session = m_uiSession.get();
}
```

Sessions provide:
- `sessionId`: Unique identifier
- `source`: UI, Web3Http, Web3WC, Internal, Script
- `state`: Active, Suspended, Terminated
- Permissions: allowedNetworks, allowedWallets, allowedCategories
- Quotas: List of ISessionQuota

### Step 3: Command Lookup

```cpp
const ICommandDescriptor* descriptor = CommandRegistry::instance()->findCommand(request.commandName);
```

Descriptor provides:
- `type()`: Read or Write
- `approvalRequirement()`: None, Optional, Required
- `category()`: For permission grouping
- `usesTransactionQueue()`: Whether to use queue
- `requiresEnrichment()`: Whether to enrich params

### Step 4: Permission Check

```cpp
bool AppCommandDispatcher::checkPermissions(const CommandRequest& request,
                                             const ICommandDescriptor* descriptor) {
    // Check session can execute command (state, category restrictions)
    if (!request.session->canExecuteCommand(descriptor)) return false;
    
    // Check network access
    QString network = request.params.value("network").toString();
    if (!network.isEmpty() && !request.session->canAccessNetwork(network)) return false;
    
    // Check wallet access
    QString wallet = request.params.value("walletName").toString();
    if (!wallet.isEmpty() && !request.session->canAccessWallet(wallet)) return false;
    
    return true;
}
```

### Step 5: Quota Check

```cpp
for (const auto& quota : request.session->quotas()) {
    QuotaCheckResult result = quota->check(descriptor, request.params);
    if (!result.allowed) {
        handleError(request, -32000, result.message);
        return;
    }
}
```

### Step 6: Approval Determination

```cpp
bool AppCommandDispatcher::needsApproval(const CommandRequest& request,
                                         const ICommandDescriptor* descriptor) {
    ApprovalRequirement req = descriptor->approvalRequirement();
    
    if (req == ApprovalRequirement::None) return false;
    if (req == ApprovalRequirement::Required) return true;
    
    // Optional - check session quotas for auto-approve
    return request.session->needsApproval(descriptor, request.params);
}
```

### Step 7: Handler Routing

```cpp
if (type == CommandType::Write && m_writeHandler) {
    m_writeHandler(request, descriptor, approval);
} else if (m_readHandler) {
    m_readHandler(request, descriptor, approval);
}
```

### Step 8: Write Operation Processing

For write operations, `OperationRouter` handles:

1. **Processor Creation:**
```cpp
auto* processor = factory->createProcessor(commandClass, params, callback, isNoQueue);
processor->setSession(request.session);
```

2. **Enrichment:**
```cpp
bool enrichIfNeeded(IOperationProcessor* processor, const ICommandDescriptor* descriptor) {
    // Set wallet info (address, path, needsSign)
    // Set fee info (validator fee, network fee)
    // Set routing info (nodeUrl, nodeMode, dataPath)
    return txProcessor->updateTransactionData(m_dataManager);
}
```

3. **Routing Decision:**
```cpp
if (needsApproval) {
    routeToApproval(processor);  // Shows UI popup
} else {
    executeDirectly(processor);  // Auto-approve
}
```

### Step 9: User Approval (if required)

```cpp
// DapOperationUIManager::setOperation
bool DapOperationUIManager::setOperation(IOperationProcessor* processor) {
    if (m_processor != nullptr) {
        return false;  // Another operation pending
    }
    m_processor = processor;
    sendDataToUI();  // Emits sendOperationData signal to QML
    return true;
}

// QML receives data, shows popup, user decides
void DapOperationUIManager::userOperationApproved(bool approved) {
    m_processor->handleUserConfirmation(approved);
}
```

### Step 10: Queue Management (for transactions)

```cpp
void DapTransactionProcessor::handleUserConfirmation(bool approved) {
    if (!approved) {
        finishProcess(getErrorTransaction("User refused"));
        return;
    }
    
    if (!m_isNoQueue) {
        // Go through queue
        DapQueueTransactionChooser::sendTxWithContext(m_commandTx, execParams, m_opContext, callback);
    } else {
        // Direct execution
        DapTaskRunner::runWithContext(m_commandTx, execParams, m_opContext, session, callback);
    }
}
```

Queue decision:
```cpp
bool DapQueueTransactionChooser::toQueueManager(...) {
    if (controller->isReady(walletAddr)) {
        // Queue is ready - execute immediately
        controller->addOperation(op, false);
        return true;
    } else {
        // Queue busy - add to queue, return "queued" response
        controller->addOperation(op, true);
        respond = buildQueuedResponse(op);
        return false;
    }
}
```

### Step 11: Command Execution

```cpp
void DapTaskRunner::start(...) {
    // Strict validation
    Q_ASSERT_X(session != nullptr, ...);
    Q_ASSERT_X(!opContext.commandName.isEmpty(), ...);
    Q_ASSERT_X(!opContext.sessionId.isEmpty(), ...);
    Q_ASSERT_X(!opContext.nodeUrl.isEmpty(), ...);
    Q_ASSERT_X(!opContext.nodeMode.isEmpty(), ...);
    
    // Create command
    DapAbstractCommand* task = DapWorkerFactory::instance()->createWorker(className, helper);
    task->setSession(session);
    task->setOperationContext(opContext);
    
    // Connect result signal
    connect(taskPtr.data(), &DapAbstractCommand::dataGetedSignal, ...);
    
    // Execute in thread pool
    QtConcurrent::run([taskPtr, paramCopy]() {
        taskPtr->replyToClient(paramCopy);
    });
}
```

### Step 12: Response Delivery

```cpp
// In DapAbstractCommand subclass
QVariant MyCommand::respondToClient(const QVariant& args) {
    QVariantMap params = args.toMap();
    
    // Execute command logic
    QJsonObject result = executeLogic(params);
    
    // Return result - will be emitted via dataGetedSignal
    return QJsonDocument(result).toJson();
}

// Result flows back through callback chain
void DapTaskRunner::onResult(const QVariant& reply) {
    QMetaObject::invokeMethod(QCoreApplication::instance(), [onResult, reply]() {
        if (onResult) {
            onResult(reply);
        }
    }, Qt::QueuedConnection);
}
```

## Error Flow

Errors can occur at any stage:

| Stage | Error Example | Handling |
|-------|---------------|----------|
| Permission | "Permission denied by session" | onError(-32600) |
| Quota | "Transaction limit exceeded" | onError(-32000) |
| Enrichment | "Wallet not found" | finishProcess(errorJson) |
| Approval | "Another operation pending" | finishProcess(errorJson) |
| User Decision | "User refused" | finishProcess(errorJson) |
| Queue | "Invalid hash" | clearCurrentOperation() |
| Execution | Node error | Return error in result JSON |

## Special Cases

### Read Operations with Approval

Some read operations may require approval (e.g., accessing private keys):
```cpp
class PrivateKeyMethod : public Web3Method {
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapGetPrivateKeyCommand"; }
};
```

These go through DapReadOperationProcessor which handles approval flow similarly to transactions.

### No-Queue Transactions

Some write operations bypass the queue:
- Certificate operations
- Non-UTxO operations
- Operations explicitly marked isNoQueue

### Session-less Execution (Legacy)

Some legacy code paths may not have explicit session:
- Default to UISession
- Assertions will fail if context fields missing
- Gradually being migrated to explicit session usage
