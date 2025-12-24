# Transaction Queue

> Document: 30-Transaction-Queue.md

## Overview

`DapTransactionQueueController` manages per-wallet transaction queues, ensuring sequential execution to prevent UTxO conflicts on the blockchain. The queue handles persistence, mempool monitoring, and automatic recovery.

## Purpose

### UTxO Conflict Prevention

Cellframe uses UTxO (Unspent Transaction Output) model. If two transactions reference the same UTxO, only one succeeds. The queue ensures:

1. Only one transaction per wallet executes at a time
2. Next transaction waits for previous to leave mempool
3. Failed transactions don't block subsequent operations

### Benefits

- Predictable transaction ordering
- No lost transactions from conflicts
- Full history and recovery capability
- Status tracking for user visibility

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│              DapTransactionQueueController               │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  ┌─────────────────────────────────────────────────┐    │
│  │              QueueStack (by wallet)              │    │
│  │  ┌─────────────────────────────────────────┐    │    │
│  │  │ wallet_addr_1: [Op1, Op2, Op3]          │    │    │
│  │  │ wallet_addr_2: [Op4]                    │    │    │
│  │  │ wallet_addr_3: [Op5, Op6]               │    │    │
│  │  └─────────────────────────────────────────┘    │    │
│  └─────────────────────────────────────────────────┘    │
│                                                          │
│  ┌─────────────────────────────────────────────────┐    │
│  │              RemovedHistory                      │    │
│  │  [RemovedOp1, RemovedOp2, ...] (7-day retention)│    │
│  └─────────────────────────────────────────────────┘    │
│                                                          │
│  ┌─────────────────────────────────────────────────┐    │
│  │              Mempool Monitor                     │    │
│  │  Timer → check transaction status → advance     │    │
│  └─────────────────────────────────────────────────┘    │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

## Core Types

### QueuedOperation

Alias for `DapAbstractCommand::OperationContext`:

```cpp
using QueuedOperation = DapAbstractCommand::OperationContext;
```

Contains all data needed to restore and execute an operation.

### QueueStack

```cpp
using QueueStack = QMap<QString, QList<QueuedOperation>>;
//            walletAddress -> operations list
```

Per-wallet queues ensure transactions from one wallet don't block another.

### RemovalReason

```cpp
enum class RemovalReason {
    NoHash,           // Command didn't generate hash
    InvalidHash,      // Hash validation failed
    CreationFailed,   // Transaction creation failed
    ManualRequest,    // User cancelled
    InsufficientFunds,// Insufficient balance
    LedgerCleanup,    // Removed by ledger cleanup
    Timeout,          // Execution timeout
    MempoolLeft,      // Transaction left mempool (success)
    SessionClosed     // Session terminated
};
```

### RemovedOperation

```cpp
struct RemovedOperation {
    QueuedOperation operation;
    RemovalReason reason;
    QString txHash;
    qint64 removedAt;  // Timestamp
};
```

## Queue Operations

### Adding Operations

```cpp
bool DapTransactionQueueController::addOperation(
    const QString& walletAddress,
    const QueuedOperation& operation)
{
    QMutexLocker locker(&m_mutex);
    
    // Validate operation has queueHash
    if (operation.queueHash.isEmpty()) {
        qWarning() << "Operation missing queueHash";
        return false;
    }
    
    // Check for duplicates
    for (const auto& existing : m_queueStack[walletAddress]) {
        if (existing.queueHash == operation.queueHash) {
            qWarning() << "Duplicate queueHash:" << operation.queueHash;
            return false;
        }
    }
    
    // Add to wallet's queue
    m_queueStack[walletAddress].append(operation);
    
    // Persist
    saveToFile();
    
    // If first in queue, start execution
    if (m_queueStack[walletAddress].size() == 1) {
        executeNextOperation(walletAddress);
    }
    
    emit queueChanged(walletAddress);
    return true;
}
```

### Executing Operations

```cpp
void DapTransactionQueueController::executeNextOperation(
    const QString& walletAddress)
{
    QMutexLocker locker(&m_mutex);
    
    if (!m_queueStack.contains(walletAddress) ||
        m_queueStack[walletAddress].isEmpty()) {
        return;
    }
    
    QueuedOperation& op = m_queueStack[walletAddress].first();
    
    // Get wallet info for node URL
    auto walletInfo = DapDataManager::getInstance()
        .getWalletManager()->getWallet(op.walletName);
    
    if (!walletInfo.isValid()) {
        removeOperation(walletAddress, op.queueHash, 
                       RemovalReason::CreationFailed);
        return;
    }
    
    // Restore session
    auto session = SessionRegistry::getInstance()
        .findSession(op.sessionId);
    
    if (!session) {
        // Use system session as fallback
        session = SystemSession::getInstance();
    }
    
    // Execute via DapTaskRunner
    DapTaskRunner::runWithContext(
        op.commandName,
        op.effectiveParams,
        op,
        session,
        [this, walletAddress, queueHash = op.queueHash](
            const QVariant& result) {
            createTransactionRespond(walletAddress, queueHash, result);
        });
}
```

### Handling Results

```cpp
void DapTransactionQueueController::createTransactionRespond(
    const QString& walletAddress,
    const QString& queueHash,
    const QVariant& result)
{
    QMutexLocker locker(&m_mutex);
    
    // Find operation
    int idx = findOperationIndex(walletAddress, queueHash);
    if (idx < 0) {
        qWarning() << "Operation not found:" << queueHash;
        return;
    }
    
    QueuedOperation& op = m_queueStack[walletAddress][idx];
    QVariantMap response = result.toMap();
    
    // Check for error
    if (response.contains("error")) {
        QString error = response["error"].toString();
        RemovalReason reason = parseErrorReason(error);
        removeOperation(walletAddress, queueHash, reason);
        return;
    }
    
    // Extract transaction hash
    QString txHash = response.value("hash", "").toString();
    
    if (txHash.isEmpty()) {
        removeOperation(walletAddress, queueHash, RemovalReason::NoHash);
        return;
    }
    
    // Update operation with hash
    op.txHash = txHash;
    saveToFile();
    
    // Start mempool monitoring
    startMempoolMonitor(walletAddress);
    
    emit transactionCreated(walletAddress, queueHash, txHash);
}
```

## Mempool Monitoring

### Purpose

After transaction submission, monitor mempool to:
- Track transaction status for user
- Detect when transaction leaves mempool (success or failure)
- Advance to next queued operation

### Implementation

```cpp
void DapTransactionQueueController::updateInfoHash()
{
    // Called by timer
    for (const QString& walletAddress : m_queueStack.keys()) {
        if (m_queueStack[walletAddress].isEmpty()) {
            continue;
        }
        
        QueuedOperation& op = m_queueStack[walletAddress].first();
        
        if (op.txHash.isEmpty()) {
            continue;  // Not yet submitted
        }
        
        // Check mempool status
        checkMempoolStatus(walletAddress, op.txHash);
    }
}

void DapTransactionQueueController::checkMempoolStatus(
    const QString& walletAddress,
    const QString& txHash)
{
    // Query node for mempool status
    DapNodeRequest::mempoolCheck(
        op.nodeUrl,
        op.feeNet,
        txHash,
        [this, walletAddress, txHash](bool inMempool, bool success) {
            if (!inMempool) {
                // Transaction left mempool
                handleMempoolExit(walletAddress, txHash, success);
            }
        });
}

void DapTransactionQueueController::handleMempoolExit(
    const QString& walletAddress,
    const QString& txHash,
    bool success)
{
    QMutexLocker locker(&m_mutex);
    
    int idx = findOperationByHash(walletAddress, txHash);
    if (idx < 0) return;
    
    // Remove from queue
    removeOperation(walletAddress, 
                   m_queueStack[walletAddress][idx].queueHash,
                   RemovalReason::MempoolLeft);
    
    // Signal result
    emit transactionCompleted(walletAddress, txHash, success);
    
    // Execute next operation
    if (!m_queueStack[walletAddress].isEmpty()) {
        executeNextOperation(walletAddress);
    }
}
```

## Persistence

### Queue File

**File**: `DapTrQueue.bin`

**Format**: JSON array of wallet queues

```json
{
    "wallet_addr_1": [
        {
            "queueHash": "uuid-1",
            "commandName": "DapSendTokenCmd",
            "bootstrapParams": {...},
            "effectiveParams": {...},
            "sessionId": "session-uuid",
            "txHash": "0x...",
            "needsSign": true,
            "walletPath": "/path/to/wallet",
            "walletAddress": "wallet_addr_1",
            "feeNet": "Backbone",
            "nodeUrl": "http://localhost:8079",
            "startTime": 1703260800000
        }
    ]
}
```

### Save Operation

```cpp
void DapTransactionQueueController::saveToFile()
{
    QString path = m_dataPath + "/DapTrQueue.bin";
    
    QJsonObject root;
    for (auto it = m_queueStack.begin(); it != m_queueStack.end(); ++it) {
        QJsonArray walletQueue;
        for (const auto& op : it.value()) {
            walletQueue.append(op.toJson());
        }
        root[it.key()] = walletQueue;
    }
    
    QFile file(path);
    if (file.open(QIODevice::WriteOnly)) {
        file.write(QJsonDocument(root).toJson(QJsonDocument::Compact));
    }
}
```

### Load Operation

```cpp
void DapTransactionQueueController::loadFromFile()
{
    QString path = m_dataPath + "/DapTrQueue.bin";
    
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        return;
    }
    
    QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    QJsonObject root = doc.object();
    
    for (const QString& walletAddr : root.keys()) {
        QJsonArray walletQueue = root[walletAddr].toArray();
        for (const auto& opJson : walletQueue) {
            QueuedOperation op;
            op.fromJson(opJson.toObject());
            m_queueStack[walletAddr].append(op);
        }
    }
}
```

## Removed History

### Purpose

Track removed operations for:
- User visibility into past operations
- Debugging failed transactions
- Audit trail

### Persistence

**File**: `DapTrQueueRemoved.bin`

**Retention**: 7 days (168 hours)

```cpp
void DapTransactionQueueController::saveRemovedHistory()
{
    QString path = m_dataPath + "/DapTrQueueRemoved.bin";
    
    QJsonArray array;
    for (const auto& removed : m_removedHistory) {
        QJsonObject obj;
        obj["operation"] = removed.operation.toJson();
        obj["reason"] = static_cast<int>(removed.reason);
        obj["txHash"] = removed.txHash;
        obj["removedAt"] = removed.removedAt;
        array.append(obj);
    }
    
    QFile file(path);
    if (file.open(QIODevice::WriteOnly)) {
        file.write(QJsonDocument(array).toJson(QJsonDocument::Compact));
    }
}

void DapTransactionQueueController::pruneRemovedHistory()
{
    qint64 cutoff = QDateTime::currentMSecsSinceEpoch() - 
                    (7 * 24 * 60 * 60 * 1000);  // 7 days
    
    m_removedHistory.erase(
        std::remove_if(m_removedHistory.begin(), m_removedHistory.end(),
            [cutoff](const RemovedOperation& op) {
                return op.removedAt < cutoff;
            }),
        m_removedHistory.end());
    
    saveRemovedHistory();
}
```

## Initialization

```cpp
void DapTransactionQueueController::onInit()
{
    // Load persisted queues
    loadFromFile();
    loadRemovedHistory();
    
    // Clean up old history
    pruneRemovedHistory();
    
    // Start mempool monitor timer
    m_mempoolTimer = new QTimer(this);
    connect(m_mempoolTimer, &QTimer::timeout,
            this, &DapTransactionQueueController::updateInfoHash);
    m_mempoolTimer->start(10000);  // 10 seconds
    
    // Resume any pending operations
    for (const QString& walletAddr : m_queueStack.keys()) {
        if (!m_queueStack[walletAddr].isEmpty()) {
            QueuedOperation& op = m_queueStack[walletAddr].first();
            
            if (op.txHash.isEmpty()) {
                // Not yet submitted - re-execute
                executeNextOperation(walletAddr);
            }
            // If has txHash, mempool timer will monitor it
        }
    }
}
```

## Queue State Query

### Get Queue for Wallet

```cpp
QList<QueuedOperation> DapTransactionQueueController::getQueue(
    const QString& walletAddress) const
{
    QMutexLocker locker(&m_mutex);
    return m_queueStack.value(walletAddress);
}
```

### Get Current Operation

```cpp
std::optional<QueuedOperation> DapTransactionQueueController::getCurrentOperation(
    const QString& walletAddress) const
{
    QMutexLocker locker(&m_mutex);
    
    if (!m_queueStack.contains(walletAddress) ||
        m_queueStack[walletAddress].isEmpty()) {
        return std::nullopt;
    }
    
    return m_queueStack[walletAddress].first();
}
```

### Get All Pending Count

```cpp
int DapTransactionQueueController::getPendingCount() const
{
    QMutexLocker locker(&m_mutex);
    
    int count = 0;
    for (const auto& queue : m_queueStack) {
        count += queue.size();
    }
    return count;
}
```

## Signals

```cpp
signals:
    // Queue contents changed
    void queueChanged(const QString& walletAddress);
    
    // Transaction submitted to mempool
    void transactionCreated(const QString& walletAddress,
                           const QString& queueHash,
                           const QString& txHash);
    
    // Transaction left mempool
    void transactionCompleted(const QString& walletAddress,
                             const QString& txHash,
                             bool success);
    
    // Operation removed from queue
    void operationRemoved(const QString& walletAddress,
                         const QString& queueHash,
                         RemovalReason reason);
```

## Manual Operations

### Cancel Operation

```cpp
bool DapTransactionQueueController::cancelOperation(
    const QString& walletAddress,
    const QString& queueHash)
{
    QMutexLocker locker(&m_mutex);
    
    int idx = findOperationIndex(walletAddress, queueHash);
    if (idx < 0) {
        return false;
    }
    
    // Only allow cancellation if not yet submitted
    if (!m_queueStack[walletAddress][idx].txHash.isEmpty()) {
        qWarning() << "Cannot cancel - already submitted";
        return false;
    }
    
    removeOperation(walletAddress, queueHash, RemovalReason::ManualRequest);
    return true;
}
```

### Clear Wallet Queue

```cpp
void DapTransactionQueueController::clearQueue(const QString& walletAddress)
{
    QMutexLocker locker(&m_mutex);
    
    for (const auto& op : m_queueStack[walletAddress]) {
        if (op.txHash.isEmpty()) {
            // Not yet submitted - can remove
            addToRemovedHistory(op, RemovalReason::ManualRequest, "");
        }
        // Submitted transactions cannot be cancelled
    }
    
    m_queueStack[walletAddress].clear();
    saveToFile();
    
    emit queueChanged(walletAddress);
}
```

## Thread Safety

All queue operations use mutex locking:

```cpp
class DapTransactionQueueController : public QObject {
    // ...
private:
    mutable QMutex m_mutex;
    QueueStack m_queueStack;
    QList<RemovedOperation> m_removedHistory;
};
```

## Error Handling

### Error Reason Mapping

```cpp
RemovalReason parseErrorReason(const QString& error)
{
    if (error.contains("insufficient", Qt::CaseInsensitive) ||
        error.contains("balance", Qt::CaseInsensitive)) {
        return RemovalReason::InsufficientFunds;
    }
    
    if (error.contains("timeout", Qt::CaseInsensitive)) {
        return RemovalReason::Timeout;
    }
    
    if (error.contains("invalid hash", Qt::CaseInsensitive)) {
        return RemovalReason::InvalidHash;
    }
    
    return RemovalReason::CreationFailed;
}
```

## Related Components

- **DapQueueTransactionChooser** - Entry point for adding to queue
- **DapTransactionProcessor** - Calls queue via chooser
- **DapTaskRunner** - Executes operations from queue
- **OperationContext** - Data structure stored in queue

## See Also

- [22-Write-Operations.md](22-Write-Operations.md) - How operations enter queue
- [03-DapAbstractCommand.md](03-DapAbstractCommand.md) - OperationContext details
- [90-Persistence-Files.md](90-Persistence-Files.md) - File format details
