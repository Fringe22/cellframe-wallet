# Operation Router

## Overview

`OperationRouter` is the unified entry point for operation processing. It handles:
1. Processor creation (Read or Write)
2. Parameter enrichment (fee, wallet address, node info)
3. Approval routing (UI popup or auto-approve)
4. Execution dispatch

## Responsibilities

```
AppCommandDispatcher
        │
        ▼ Calls registered handler
┌───────────────────────────────────────────────────────────────────────┐
│                         OperationRouter                                │
│                                                                        │
│  ┌─────────────────────────────────────────────────────────────────┐  │
│  │                    1. Create Processor                           │  │
│  │  - Write: DapTransactionProcessorFactory::createProcessor()     │  │
│  │  - Read: new DapReadOperationProcessor()                        │  │
│  └─────────────────────────────────────────────────────────────────┘  │
│                              │                                         │
│                              ▼                                         │
│  ┌─────────────────────────────────────────────────────────────────┐  │
│  │                    2. Enrichment                                 │  │
│  │  - Wallet: address, path, needsSign                             │  │
│  │  - Fee: validator fee, network fee, native ticker               │  │
│  │  - Routing: nodeUrl, nodeMode, dataPath                         │  │
│  └─────────────────────────────────────────────────────────────────┘  │
│                              │                                         │
│                              ▼                                         │
│  ┌─────────────────────────────────────────────────────────────────┐  │
│  │                    3. Routing Decision                           │  │
│  │  needsApproval? ────────────────────────────────────────────    │  │
│  │        │                                                 │       │  │
│  │        ▼ Yes                                             ▼ No    │  │
│  │  routeToApproval()                              executeDirectly()│  │
│  │  (DapOperationUIManager)                         (auto-approve)  │  │
│  └─────────────────────────────────────────────────────────────────┘  │
└───────────────────────────────────────────────────────────────────────┘
```

## Class Interface

```cpp
class OperationRouter : public QObject {
    Q_OBJECT
public:
    static OperationRouter* instance();
    
    void setDataManager(DapDataManager* dataManager);
    
    // Route from AppCommandDispatcher
    void routeWriteOperation(
        const CommandExecution::CommandRequest& request,
        const CommandExecution::ICommandDescriptor* descriptor,
        bool needsApproval);
    
    void routeReadOperation(
        const CommandExecution::CommandRequest& request,
        const CommandExecution::ICommandDescriptor* descriptor,
        bool needsApproval);
    
    // Route from legacy UI code
    void routeUIWriteOperation(
        const QString& commandClass,
        const QVariantMap& params,
        std::function<void(const QVariant&)> callback,
        bool isNoQueue = false);
    
private:
    void routeOperation(
        IOperationProcessor* processor,
        const CommandExecution::ICommandDescriptor* descriptor,
        bool needsApproval,
        const CommandExecution::CommandRequest& request);
    
    bool enrichIfNeeded(
        IOperationProcessor* processor,
        const CommandExecution::ICommandDescriptor* descriptor);
    
    void routeToApproval(IOperationProcessor* processor);
    void executeDirectly(IOperationProcessor* processor);
    
    DapDataManager* m_dataManager;
};
```

## Write Operation Flow

```cpp
void OperationRouter::routeWriteOperation(
    const CommandRequest& request,
    const ICommandDescriptor* descriptor,
    bool needsApproval)
{
    QString commandClass = descriptor ? descriptor->workerClassName() : request.commandName;
    bool useQueue = descriptor ? descriptor->usesTransactionQueue() : true;
    
    // 1. Create processor via factory
    auto* factory = DapTransactionProcessorFactory::instance();
    auto* processor = factory->createProcessor(
        commandClass, 
        request.params, 
        request.onSuccess, 
        !useQueue  // isNoQueue
    );
    
    if (!processor) {
        request.onError(-32603, "Failed to create transaction processor");
        return;
    }
    
    // 2. Set session
    processor->setSession(request.session);
    
    // 3. Connect cleanup
    connect(processor, &DapTransactionProcessor::finished,
            processor, &QObject::deleteLater);
    
    // 4. Common routing
    routeOperation(processor, descriptor, needsApproval, request);
}
```

## Read Operation Flow

```cpp
void OperationRouter::routeReadOperation(
    const CommandRequest& request,
    const ICommandDescriptor* descriptor,
    bool needsApproval)
{
    QString commandClass = descriptor ? descriptor->workerClassName() : request.commandName;
    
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
    
    // Create read processor for approval flow
    auto* processor = new DapReadOperationProcessor(
        request.commandName,
        request.params,
        request.session,
        descriptor,
        request.onSuccess,
        request.onError
    );
    
    routeOperation(processor, descriptor, needsApproval, request);
}
```

## Enrichment

Enrichment fills in default values and service data:

```cpp
bool OperationRouter::enrichIfNeeded(
    IOperationProcessor* processor,
    const ICommandDescriptor* descriptor)
{
    // Check if enrichment required
    bool needsEnrichment = descriptor ? descriptor->requiresEnrichment() :
                           (processor->operationType() == OperationType::Write);
    
    if (!needsEnrichment) {
        return true;  // Skip enrichment
    }
    
    // Only transaction processors need enrichment
    auto* txProcessor = dynamic_cast<DapTransactionProcessor*>(processor);
    if (!txProcessor) {
        return true;
    }
    
    // Set wallet info
    QString walletName = txProcessor->getWalletName();
    if (!walletName.isEmpty()) {
        auto walletInfo = m_dataManager->getWalletManager()->getWalletInfo(walletName);
        txProcessor->setWalletInfo(walletInfo);
    }
    
    // Perform enrichment (fills effectiveParams, sets fee, routing)
    return txProcessor->updateTransactionData(m_dataManager);
}
```

### What Enrichment Does

```cpp
bool DapTransactionProcessor::updateTransactionData(DapDataManager* dataManager) {
    QVariantMap effective = m_userParams;  // Start with bootstrap
    
    // === Validate ===
    // - walletName not empty
    // - network exists and is valid
    
    // === Wallet Enrichment ===
    if (effective["walletAddress"].isEmpty()) {
        effective["walletAddress"] = walletInfo.address;
    }
    m_opContext.walletAddress = effective["walletAddress"];
    m_opContext.needsSign = !walletInfo.isNodeWallet;
    m_opContext.walletPath = walletInfo.path;
    
    // === Fee Enrichment ===
    if (effective["fee"].isEmpty()) {
        effective["fee"] = feeInfo.validatorFee["median"];
    }
    m_opContext.feeNet = feeInfo.netFee["datoshi"];
    m_opContext.feeNetAddr = feeInfo.netFee["addr"];
    m_opContext.nativeTicker = feeInfo.validatorFee["ticker"];
    
    // === Routing Enrichment ===
    m_opContext.nodeUrl = DapNodeMode::getNodeUrl();
    m_opContext.nodeMode = DapNodeMode::getNodeModeString();
    m_opContext.dataPath = dataManager->getDataPath();
    
    // === Store ===
    m_opContext.effectiveParams = effective;
    m_currentParams = effective;  // Backward compatibility
    
    return true;
}
```

## Approval Routing

```cpp
void OperationRouter::routeToApproval(IOperationProcessor* processor) {
    auto* uiManager = DapOperationUIManager::instance();
    
    if (!uiManager->setOperation(processor)) {
        // Another operation is pending
        if (auto* txProcessor = dynamic_cast<DapTransactionProcessor*>(processor)) {
            QVariant result = DapTransactionProcessor::getErrorTransaction(
                processor->userParams(), 
                "Confirmation of another operation is pending."
            );
            txProcessor->finishProcess(result);
        } else {
            delete processor;
        }
    }
    // If setOperation succeeds, UIManager takes ownership
    // and shows approval popup
}

void OperationRouter::executeDirectly(IOperationProcessor* processor) {
    // Auto-approve
    processor->handleUserConfirmation(true);
}
```

## UI Write Operation (Legacy)

For direct calls from UI that don't go through dispatcher:

```cpp
void OperationRouter::routeUIWriteOperation(
    const QString& commandClass,
    const QVariantMap& params,
    std::function<void(const QVariant&)> callback,
    bool isNoQueue)
{
    // Create processor
    auto* factory = DapTransactionProcessorFactory::instance();
    auto* processor = factory->createProcessor(commandClass, params, callback, isNoQueue);
    
    if (!processor) {
        if (callback) {
            QVariant result = DapTransactionProcessor::getErrorTransaction(
                params, "Error: command not found");
            callback(result);
        }
        return;
    }
    
    // UI operations use default UI session
    processor->setSession(nullptr);  // Will use UISession
    
    // Connect cleanup
    connect(processor, &DapTransactionProcessor::finished,
            processor, &QObject::deleteLater);
    
    // Enrichment
    if (!enrichIfNeeded(processor, nullptr)) {
        return;  // Error already handled
    }
    
    // UI operations ALWAYS need approval
    routeToApproval(processor);
}
```

## Integration with AppCommandDispatcher

OperationRouter registers its handlers with dispatcher:

```cpp
// During initialization
void TransactionModule::initialize() {
    auto* dispatcher = AppCommandDispatcher::instance();
    auto* router = OperationRouter::instance();
    
    // Register write handler
    dispatcher->setWriteCommandHandler(
        [router](const CommandRequest& request,
                 const ICommandDescriptor* descriptor,
                 bool needsApproval) {
            router->routeWriteOperation(request, descriptor, needsApproval);
        });
    
    // Register read handler (uses default or custom)
    dispatcher->setReadCommandHandler(
        [router](const CommandRequest& request,
                 const ICommandDescriptor* descriptor,
                 bool needsApproval) {
            router->routeReadOperation(request, descriptor, needsApproval);
        });
}
```

## Error Handling

Errors at different stages:

| Stage | Error | Handling |
|-------|-------|----------|
| Processor creation | Factory returns null | onError(-32603) |
| Enrichment | Wallet not found | finishProcess(errorJson) |
| Enrichment | Network not found | finishProcess(errorJson) |
| Enrichment | Fee not available | finishProcess(errorJson) |
| Approval routing | Another pending | finishProcess(errorJson) |

## Thread Safety

OperationRouter is a singleton accessed from main thread. All processor operations occur on main thread until execution, which happens in QtConcurrent.

