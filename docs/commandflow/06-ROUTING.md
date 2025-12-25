# Маршрутизация операций (Routing)

## Обзор

Маршрутизация определяет **путь выполнения команды** на основе:
1. Типа команды (Read / Write)
2. Использования очереди (usesQueue)
3. Результата проверки квот (AutoApproved / ApprovalRequired)

---

## Типы операций (OperationType)

```cpp
enum class OperationType {
    Read,           // Read — без изменений в blockchain
    WriteQueued,    // Write с очередью (транзакции)
    WriteNoQueue    // Write без очереди (сертификаты, кошельки)
};
```

### Определение типа

```cpp
// OperationProcessorFactory::determineType()
OperationType determineType(const ICommandDescriptor* descriptor) {
    if (descriptor->type() == CommandType::Read) {
        return OperationType::Read;
    }
    
    return descriptor->usesTransactionQueue() 
        ? OperationType::WriteQueued 
        : OperationType::WriteNoQueue;
}
```

---

## Operation Processors

### 1. ReadOperationProcessor

**Назначение**: Read операции — получение данных без изменения состояния.

```cpp
class ReadOperationProcessor : public QObject, public IOperationProcessor {
public:
    OperationType operationType() const override { return OperationType::Read; }
    
    // No enrichment needed
    bool prepare(DapDataManager*) override { return true; }
    
    // Direct execution via DapTaskRunner
    void execute(ResultCallback callback) override {
        DapTaskRunner::runWithContext(
            m_commandName,
            m_params,
            m_context,
            m_session,
            [this, callback](const QVariant& result) {
                if (m_onSuccess) m_onSuccess(result);
                if (callback) callback(ExecutionResult::ok(result));
                emit finished();
                deleteLater();
            });
    }
};
```

**Примеры команд**:
- `DapGetWalletInfoCommand`
- `DapGetNetworkListCommand`
- `DapHistoryCommand`
- `MempoolCheckCommand`

### 2. QueuedWriteProcessor

**Назначение**: Write операции с использованием очереди транзакций.

```cpp
class QueuedWriteProcessor : public QObject, public IOperationProcessor {
public:
    OperationType operationType() const override { return OperationType::WriteQueued; }
    
    // REQUIRES enrichment
    bool prepare(DapDataManager* dataManager) override {
        if (!enrichWalletData(dataManager)) return false;
        if (!enrichFeeData(dataManager)) return false;
        
        m_context.nodeUrl = dataManager->nodeConfig().nodeUrl;
        m_context.nodeMode = dataManager->nodeConfig().nodeMode;
        m_context.dataPath = dataManager->getDataPath();
        
        m_prepared = true;
        return true;
    }
    
    // Send to queue
    void execute(ResultCallback callback) override {
        DapQueueTransactionChooser::sendTxWithContext(
            m_workerClassName,
            m_context.effectiveParams,
            m_context,
            queueCallback
        );
    }
};
```

**Примеры команд**:
- `DapTxCreate` (обычный перевод)
- `DapTxStakeLock` (стейкинг)
- `DapTxDexOrderCreate` (DEX ордера)
- `DapTxCondCreate` (условные транзакции)

### 3. NoQueueWriteProcessor

**Назначение**: Write операции без очереди (не создают UTxO-конфликты).

```cpp
class NoQueueWriteProcessor : public QObject, public IOperationProcessor {
public:
    OperationType operationType() const override { return OperationType::WriteNoQueue; }
    
    // Minimal preparation
    bool prepare(DapDataManager* dataManager) override {
        m_context.nodeUrl = dataManager->nodeConfig().nodeUrl;
        m_context.nodeMode = dataManager->nodeConfig().nodeMode;
        return true;
    }
    
    // Direct execution (no queue)
    void execute(ResultCallback callback) override {
        DapTaskRunner::runWithContext(
            m_commandName,
            m_params,
            m_context,
            m_session,
            [this, callback](const QVariant& result) {
                // ...
            });
    }
};
```

**Примеры команд**:
- `CreateCertificateCommand`
- `DeleteCertificateCommand`
- `DapCreateWalletCommand`
- `DapDeleteWalletCommand`

---

## Маршрутизация по квотам

### Полный флоу в CommandRouter

```cpp
void CommandRouter::route(const CommandRequest& request,
                         const ICommandDescriptor* descriptor,
                         QuotaDecision quotaDecision)
{
    // Step 1: Create processor via factory
    auto processor = OperationProcessorFactory::create(request, descriptor, nodeConfig);
    
    // Step 2: Prepare (enrichment for WriteQueued)
    if (!processor->prepare(m_dataManager)) {
        handlePrepareError(processor.get(), request);
        return;
    }
    
    // Step 3: Route based on quota decision
    IOperationProcessor* rawProcessor = processor.release();
    
    if (quotaDecision == QuotaDecision::ApprovalRequired) {
        routeToApproval(rawProcessor);
    } else {
        executeDirectly(rawProcessor);
    }
}
```

### Путь с подтверждением (ApprovalRequired)

```cpp
void CommandRouter::routeToApproval(IOperationProcessor* processor) {
    if (!m_uiManager->setOperation(processor)) {
        // Another operation is pending
        processor->cancel("Another operation is pending");
    }
    // UIManager now owns the processor
}
```

**Флоу**:
```
routeToApproval(processor)
        │
        ▼
DapOperationUIManager::setOperation(processor)
        │
        ├─ Another pending? → cancel()
        │
        ▼
sendDataToUI()
        │
        ▼
emit sendOperationData(data) → QML Popup
        │
        ▼
User clicks Approve/Reject
        │
        ▼
userOperationApproved(bool approved)
        │
        ├─ approved=true  → processor->handleUserConfirmation(true)
        │                        → processor->execute()
        │
        └─ approved=false → processor->handleUserConfirmation(false)
                                 → processor->cancel("User rejected")
```

### Путь без подтверждения (AutoApproved)

```cpp
void CommandRouter::executeDirectly(IOperationProcessor* processor) {
    processor->execute([](const ExecutionResult&) {
        // Result handled via original callbacks
    });
}
```

**Флоу**:
```
executeDirectly(processor)
        │
        ▼
processor->execute(callback)
        │
        ├─ Read/WriteNoQueue → DapTaskRunner::runWithContext()
        │
        └─ WriteQueued → DapQueueTransactionChooser::sendTxWithContext()
                              │
                              ├─ Queue ready? → execute immediately
                              │
                              └─ Queue busy? → add to queue, wait
```

---

## Диаграмма маршрутизации

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                        AppCommandDispatcher.dispatch()                       │
│                                                                              │
│  Input: CommandRequest { commandName, params, session, callbacks }           │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  1. CommandRegistry::findCommand(commandName)                                │
│     → ICommandDescriptor { type, category, usesQueue, approvalRequirement }  │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  2. checkPermissions(request, descriptor)                                    │
│     • session.canExecuteCommand(descriptor)                                  │
│     • session.canAccessNetwork(network)                                      │
│     • session.canAccessWallet(wallet)                                        │
│                                                                              │
│  → If failed: handleError(-32600, "Permission denied")                       │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  3. session.checkQuotas(descriptor, params)                                  │
│     → QuotaCheckResult { decision, message }                                 │
│                                                                              │
│  → If Denied: handleError(-32000, message)                                   │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  4. Call handler (read or write)                                             │
│     → CommandRouter::route(request, descriptor, quotaDecision)               │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  5. OperationProcessorFactory::create(request, descriptor, nodeConfig)       │
│                                                                              │
│  ┌─────────────┬─────────────────────┬────────────────────────────────────┐ │
│  │ CommandType │ usesTransactionQueue│ Processor                          │ │
│  ├─────────────┼─────────────────────┼────────────────────────────────────┤ │
│  │ Read        │ -                   │ ReadOperationProcessor             │ │
│  │ Write       │ true                │ QueuedWriteProcessor               │ │
│  │ Write       │ false               │ NoQueueWriteProcessor              │ │
│  └─────────────┴─────────────────────┴────────────────────────────────────┘ │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  6. processor->prepare(dataManager)                                          │
│                                                                              │
│  ┌──────────────────────┬───────────────────────────────────────────────────┐│
│  │ Processor            │ prepare() action                                  ││
│  ├──────────────────────┼───────────────────────────────────────────────────┤│
│  │ ReadOperationProcessor │ No-op (return true)                             ││
│  │ QueuedWriteProcessor   │ enrichWalletData() + enrichFeeData()            ││
│  │ NoQueueWriteProcessor  │ Set nodeUrl/nodeMode only                       ││
│  └──────────────────────┴───────────────────────────────────────────────────┘│
│                                                                              │
│  → If failed: handlePrepareError() → callback with error                     │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  7. Route based on QuotaDecision                                             │
│                                                                              │
│  ┌──────────────────────────┬───────────────────────────────────────────────┐│
│  │ ApprovalRequired         │ routeToApproval(processor)                    ││
│  │                          │   → DapOperationUIManager::setOperation()     ││
│  │                          │   → emit sendOperationData() to QML           ││
│  │                          │   → Wait for user approval                    ││
│  ├──────────────────────────┼───────────────────────────────────────────────┤│
│  │ AutoApproved             │ executeDirectly(processor)                    ││
│  │                          │   → processor->execute(callback)              ││
│  └──────────────────────────┴───────────────────────────────────────────────┘│
└──────────────────────────────────────────────────────────────────────────────┘
```

---

## UI Approval Flow

### DapOperationUIManager

```cpp
class DapOperationUIManager : public QObject {
public:
    bool setOperation(IOperationProcessor* processor) {
        if (m_processor != nullptr) {
            return false;  // Another operation pending
        }
        
        m_processor = processor;
        m_processorQObject = processor->asQObject();
        
        // Connect to finished signal for cleanup
        connect(m_processorQObject, SIGNAL(finished()), 
                this, SLOT(operationFinished()));
        
        sendDataToUI();
        return true;
    }
    
    void userOperationApproved(bool approved) {
        if (!m_processor) return;
        m_processor->handleUserConfirmation(approved);
    }
    
signals:
    void sendOperationData(const QVariantMap& data);
};
```

### Формат данных для QML

```cpp
void DapOperationUIManager::sendDataToUI() {
    QVariantMap data;
    
    // Operation type for UI differentiation
    data["operationType"] = (m_processor->operationType() == OperationType::Read) 
                            ? "read" : "write";
    
    // Command name
    data["commandName"] = m_processor->commandName();
    
    // Session info
    if (auto* session = m_processor->session()) {
        QVariantMap sessionInfo;
        sessionInfo["source"] = static_cast<int>(session->source());
        sessionInfo["displayName"] = session->displayName();
        sessionInfo["sessionId"] = session->sessionId();
        data["session"] = sessionInfo;
    }
    
    // Formatted display data from processor
    QVariantMap uiData = m_processor->uiDisplayData();
    data["head"] = uiData.value("head");
    data["body"] = uiData.value("body");
    
    // Technical view (full context)
    data["technicalView"] = m_processor->operationContext().toVariantMap();
    
    emit sendOperationData(data);
}
```

---

## handleUserConfirmation()

### QueuedWriteProcessor

```cpp
void QueuedWriteProcessor::handleUserConfirmation(bool approved) {
    if (!approved) {
        cancel(tr("User rejected the transaction"));
        return;
    }
    
    qInfo() << "User approved:" << m_commandName;
    execute(m_pendingCallback);
}

void QueuedWriteProcessor::cancel(const QString& reason) {
    m_lastError = reason.isEmpty() ? tr("Transaction cancelled") : reason;
    finishWithError(-32001, m_lastError);
}
```

### ReadOperationProcessor / NoQueueWriteProcessor

```cpp
void ReadOperationProcessor::handleUserConfirmation(bool approved) {
    if (!approved) {
        cancel(tr("User rejected the operation"));
        return;
    }
    
    execute(m_pendingCallback);
}

void ReadOperationProcessor::cancel(const QString& reason) {
    finishWithError(-32001, reason);
}
```

---

## Команды-исключения

### Команды без очереди (Write, но usesQueue=false)

Регистрируются через `REGISTER_COMMAND_WRITE_NO_QUEUE`:

```cpp
// Certificate commands
REGISTER_COMMAND_WRITE_NO_QUEUE(CreateCertificateCommand, "certificate")
REGISTER_COMMAND_WRITE_NO_QUEUE(DeleteCertificateCommand, "certificate")
REGISTER_COMMAND_WRITE_NO_QUEUE(CopyCertificateCommand, "certificate")

// Wallet management
REGISTER_COMMAND_WRITE_NO_QUEUE(DapCreateWalletCommand, "wallet")
REGISTER_COMMAND_WRITE_NO_QUEUE(DapDeleteWalletCommand, "wallet")
```

**Почему без очереди**:
- Не создают транзакции на blockchain
- Не используют UTxO
- Работают с локальными данными (файлы, конфиги)

### Команды с обязательным подтверждением

Регистрируются через `REGISTER_COMMAND_WRITE_REQUIRED_APPROVAL`:

```cpp
REGISTER_COMMAND_WRITE_REQUIRED_APPROVAL(DapTxStakeLockCreate, "staking")
```

**Особенность**: `ApprovalRequirement::Required` — квоты НЕ могут переопределить требование подтверждения.

---

## DapCommand Execution Flow (детально)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  DapTaskRunner::runWithContext(className, param, opContext, session, callback)
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  1. Validation (Q_ASSERT_X)                                                  │
│     • session != nullptr                                                     │
│     • opContext.commandName not empty                                        │
│     • opContext.sessionId not empty                                          │
│     • opContext.nodeUrl not empty                                            │
│     • opContext.nodeMode not empty                                           │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  2. Create command via factory                                               │
│     DapAbstractCommand* task = DapWorkerFactory::instance()                  │
│         ->createWorker(className, helper);                                   │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  3. Set context                                                              │
│     task->setSession(session);                                               │
│     task->setOperationContext(opContext);                                    │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  4. Connect signal                                                           │
│     connect(task, &DapAbstractCommand::dataGetedSignal,                      │
│             this, [callback](const QVariant& reply) {                        │
│                 QMetaObject::invokeMethod(..., callback, reply);             │
│             });                                                              │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  5. Run async                                                                │
│     QtConcurrent::run([taskPtr, paramCopy]() {                               │
│         taskPtr->replyToClient(paramCopy);                                   │
│     });                                                                      │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  6. In worker thread                                                         │
│     DapAbstractCommand::replyToClient(args)                                  │
│         → QVariant result = respondToClient(args);  // Virtual method        │
│         → emit dataGetedSignal(result);                                      │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  7. Callback in main thread                                                  │
│     callback(result)                                                         │
└─────────────────────────────────────────────────────────────────────────────┘
```

