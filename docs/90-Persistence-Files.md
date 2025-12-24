# Persistence Files

> Document: 90-Persistence-Files.md

## Overview

The wallet persists various data to disk for state recovery across restarts. All files use JSON format with `.bin` extension.

## File Summary

| File | Purpose | Location |
|------|---------|----------|
| `DapTrQueue.bin` | Transaction queue | Data directory |
| `DapTrQueueRemoved.bin` | Removed operation history | Data directory |
| `DapSessions.bin` | Web3 sessions with quotas | Data directory |

## Data Directory

```cpp
QString getDataDirectory()
{
    // Platform-specific data location
    #ifdef Q_OS_WIN
        return QStandardPaths::writableLocation(
            QStandardPaths::AppDataLocation);
    #elif defined(Q_OS_MACOS)
        return QStandardPaths::writableLocation(
            QStandardPaths::AppDataLocation);
    #elif defined(Q_OS_LINUX)
        return QStandardPaths::writableLocation(
            QStandardPaths::AppDataLocation);
    #elif defined(Q_OS_IOS)
        return QStandardPaths::writableLocation(
            QStandardPaths::DocumentsLocation);
    #elif defined(Q_OS_ANDROID)
        return QStandardPaths::writableLocation(
            QStandardPaths::AppDataLocation);
    #endif
}
```

## DapTrQueue.bin

### Purpose

Persists pending transactions for recovery after restart.

### Format

```json
{
    "wallet_address_1": [
        {
            "queueHash": "550e8400-e29b-41d4-a716-446655440000",
            "commandName": "DapSendTokenCmd",
            "bootstrapParams": {
                "to": "recipient_address",
                "value": "100",
                "token": "CELL"
            },
            "effectiveParams": {
                "to": "recipient_address",
                "value": "100",
                "token": "CELL",
                "walletAddress": "wallet_address_1",
                "fee": "0.01",
                "feeToken": "CELL"
            },
            "sessionId": "session-uuid",
            "txHash": "",
            "needsSign": true,
            "walletPath": "/path/to/wallet.dwallet",
            "walletAddress": "wallet_address_1",
            "feeNet": "Backbone",
            "feeNetAddr": "fee_address",
            "nodeUrl": "http://localhost:8079",
            "nodeMode": "local",
            "dataPath": "/path/to/data",
            "requestId": "req-123",
            "startTime": 1703260800000
        }
    ],
    "wallet_address_2": []
}
```

### Fields

| Field | Type | Description |
|-------|------|-------------|
| `queueHash` | string | UUID identifying the operation |
| `commandName` | string | Internal command class name |
| `bootstrapParams` | object | Original user parameters |
| `effectiveParams` | object | Enriched parameters for execution |
| `sessionId` | string | Session that created the operation |
| `txHash` | string | Transaction hash (empty until submitted) |
| `needsSign` | boolean | Requires wallet signature |
| `walletPath` | string | Path to wallet file |
| `walletAddress` | string | Wallet address |
| `feeNet` | string | Network for fees |
| `feeNetAddr` | string | Fee validator address |
| `nodeUrl` | string | Node URL for execution |
| `nodeMode` | string | Node mode (local/remote) |
| `dataPath` | string | Application data path |
| `requestId` | string | Original request ID |
| `startTime` | number | Creation timestamp (ms since epoch) |

### Read/Write

```cpp
// Write
void DapTransactionQueueController::saveToFile()
{
    QJsonObject root;
    for (auto it = m_queueStack.begin(); it != m_queueStack.end(); ++it) {
        QJsonArray walletQueue;
        for (const auto& op : it.value()) {
            walletQueue.append(op.toJson());
        }
        root[it.key()] = walletQueue;
    }
    
    QFile file(m_dataPath + "/DapTrQueue.bin");
    file.open(QIODevice::WriteOnly);
    file.write(QJsonDocument(root).toJson(QJsonDocument::Compact));
}

// Read
void DapTransactionQueueController::loadFromFile()
{
    QFile file(m_dataPath + "/DapTrQueue.bin");
    if (!file.open(QIODevice::ReadOnly)) return;
    
    QJsonObject root = QJsonDocument::fromJson(file.readAll()).object();
    for (const QString& wallet : root.keys()) {
        QJsonArray arr = root[wallet].toArray();
        for (const auto& item : arr) {
            QueuedOperation op;
            op.fromJson(item.toObject());
            m_queueStack[wallet].append(op);
        }
    }
}
```

## DapTrQueueRemoved.bin

### Purpose

History of removed operations for debugging and audit.

### Retention

7 days (168 hours). Older entries are pruned on load.

### Format

```json
[
    {
        "operation": {
            "queueHash": "550e8400-e29b-41d4-a716-446655440000",
            "commandName": "DapSendTokenCmd",
            "bootstrapParams": {...},
            "effectiveParams": {...},
            ...
        },
        "reason": 8,
        "txHash": "0xabc123...",
        "removedAt": 1703347200000
    }
]
```

### Removal Reasons

| Code | Reason | Description |
|------|--------|-------------|
| 0 | NoHash | Command didn't generate hash |
| 1 | InvalidHash | Hash validation failed |
| 2 | CreationFailed | Transaction creation failed |
| 3 | ManualRequest | User cancelled |
| 4 | InsufficientFunds | Balance too low |
| 5 | LedgerCleanup | Ledger cleanup removed it |
| 6 | Timeout | Execution timeout |
| 7 | MempoolLeft | Transaction left mempool (success) |
| 8 | SessionClosed | Session terminated |

### Read/Write

```cpp
// Write
void DapTransactionQueueController::saveRemovedHistory()
{
    QJsonArray arr;
    for (const auto& removed : m_removedHistory) {
        QJsonObject obj;
        obj["operation"] = removed.operation.toJson();
        obj["reason"] = static_cast<int>(removed.reason);
        obj["txHash"] = removed.txHash;
        obj["removedAt"] = removed.removedAt;
        arr.append(obj);
    }
    
    QFile file(m_dataPath + "/DapTrQueueRemoved.bin");
    file.open(QIODevice::WriteOnly);
    file.write(QJsonDocument(arr).toJson(QJsonDocument::Compact));
}

// Read with pruning
void DapTransactionQueueController::loadRemovedHistory()
{
    QFile file(m_dataPath + "/DapTrQueueRemoved.bin");
    if (!file.open(QIODevice::ReadOnly)) return;
    
    qint64 cutoff = QDateTime::currentMSecsSinceEpoch() - 
                    (7 * 24 * 60 * 60 * 1000);
    
    QJsonArray arr = QJsonDocument::fromJson(file.readAll()).array();
    for (const auto& item : arr) {
        QJsonObject obj = item.toObject();
        qint64 removedAt = obj["removedAt"].toVariant().toLongLong();
        
        // Skip old entries
        if (removedAt < cutoff) continue;
        
        RemovedOperation removed;
        removed.operation.fromJson(obj["operation"].toObject());
        removed.reason = static_cast<RemovalReason>(obj["reason"].toInt());
        removed.txHash = obj["txHash"].toString();
        removed.removedAt = removedAt;
        
        m_removedHistory.append(removed);
    }
}
```

## DapSessions.bin

### Purpose

Persists Web3 sessions and their quotas for recovery.

### Format

```json
[
    {
        "sessionId": "wc:abc123",
        "source": 2,
        "state": 0,
        "createdAt": "2024-12-22T10:00:00Z",
        "lastActiveAt": "2024-12-22T12:30:00Z",
        "peerOrigin": "https://example-dapp.com",
        "peerHost": "example-dapp.com",
        "metadata": {
            "name": "Example dApp",
            "icon": "https://example-dapp.com/icon.png"
        },
        "capabilities": {
            "allowedNetworks": ["Backbone", "KelVPN"],
            "allowedWallets": ["main-wallet"],
            "allowedMethods": ["cell_getBalance", "cell_sendTransaction"]
        },
        "quotas": [
            {
                "type": "ReadOnlyAutoApproveQuota"
            },
            {
                "type": "AmountLimitQuota",
                "maxAmount": "1000",
                "token": "CELL",
                "network": "Backbone",
                "periodSeconds": 86400
            },
            {
                "type": "TransactionLimitQuota",
                "maxTransactions": 10,
                "periodSeconds": 3600,
                "usedTransactions": 3,
                "periodStart": 1703260800000
            }
        ]
    }
]
```

### Session Source Codes

| Code | Source |
|------|--------|
| 0 | UI |
| 1 | Web3Http |
| 2 | Web3WC |
| 3 | Internal |
| 4 | Script |

### Session State Codes

| Code | State |
|------|-------|
| 0 | Active |
| 1 | Suspended |
| 2 | Terminated |

### Quota Types

Each quota type has its own fields:

**ReadOnlyAutoApproveQuota**
```json
{
    "type": "ReadOnlyAutoApproveQuota"
}
```

**TrustedMethodsQuota**
```json
{
    "type": "TrustedMethodsQuota",
    "trustedMethods": ["cell_getBalance", "cell_accounts"]
}
```

**AmountLimitQuota**
```json
{
    "type": "AmountLimitQuota",
    "maxAmount": "1000",
    "token": "CELL",
    "network": "Backbone",
    "periodSeconds": 86400,
    "usedAmount": "250",
    "periodStart": 1703260800000
}
```

**TransactionLimitQuota**
```json
{
    "type": "TransactionLimitQuota",
    "maxTransactions": 10,
    "periodSeconds": 3600,
    "usedTransactions": 3,
    "periodStart": 1703260800000
}
```

**CategoryRestrictionQuota**
```json
{
    "type": "CategoryRestrictionQuota",
    "deniedCategories": ["wallet", "sign"]
}
```

### Read/Write

```cpp
// Write
void SessionPersistence::saveSession(IExecutionSession* session)
{
    QMutexLocker locker(&m_mutex);
    
    QJsonArray sessions = loadJsonArray();
    
    // Find and update existing or add new
    int idx = findSessionIndex(sessions, session->sessionId());
    QJsonObject sessionJson = session->toJson();
    
    if (idx >= 0) {
        sessions[idx] = sessionJson;
    } else {
        sessions.append(sessionJson);
    }
    
    saveJsonArray(sessions);
}

// Read
QList<IExecutionSession*> SessionPersistence::loadSessions()
{
    QMutexLocker locker(&m_mutex);
    QList<IExecutionSession*> result;
    
    QJsonArray sessions = loadJsonArray();
    for (const auto& item : sessions) {
        QJsonObject obj = item.toObject();
        
        // Create session via factory
        IExecutionSession* session = m_sessionFactory(obj);
        if (!session) continue;
        
        // Restore state
        session->restoreFromJson(obj);
        
        result.append(session);
    }
    
    return result;
}

// Internal helpers
QJsonArray SessionPersistence::loadJsonArray()
{
    QFile file(m_storageDir + "/DapSessions.bin");
    if (!file.open(QIODevice::ReadOnly)) {
        return QJsonArray();
    }
    return QJsonDocument::fromJson(file.readAll()).array();
}

void SessionPersistence::saveJsonArray(const QJsonArray& arr)
{
    QFile file(m_storageDir + "/DapSessions.bin");
    file.open(QIODevice::WriteOnly);
    file.write(QJsonDocument(arr).toJson(QJsonDocument::Compact));
}
```

## Initialization Order

```
Application Start
       │
       ▼
┌─────────────────────┐
│ Load DapSessions.bin│  ← Sessions first (needed by queue)
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ Load DapTrQueue.bin │  ← Then queue (references sessions)
└──────────┬──────────┘
           │
           ▼
┌──────────────────────────┐
│ Load DapTrQueueRemoved   │  ← History (standalone)
│ Prune old entries        │
└──────────┬───────────────┘
           │
           ▼
┌─────────────────────┐
│ Resume queue ops    │  ← Start processing
└─────────────────────┘
```

## Data Not Persisted

The following data is computed at runtime:

| Data | Source |
|------|--------|
| Wallet list | Scanned from wallet directory |
| Network list | From node configuration |
| Token info | Queried from node |
| Balance | Queried from node |
| Fee info | Queried from node |
| Mempool status | Queried from node |

## Backup and Recovery

### Manual Backup

```bash
# Copy data directory
cp -r ~/.cellframe-wallet/data backup/

# Individual files
cp ~/.cellframe-wallet/data/DapTrQueue.bin backup/
cp ~/.cellframe-wallet/data/DapSessions.bin backup/
```

### Recovery

Replace files in data directory and restart wallet.

### File Corruption

If a file fails to parse:
- Operation continues with empty data
- Warning logged
- File overwritten on next save

```cpp
QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
if (doc.isNull()) {
    qWarning() << "Failed to parse" << filePath;
    return QJsonArray();  // Return empty, not crash
}
```

## Thread Safety

All persistence operations use mutex locking:

```cpp
class DapTransactionQueueController {
    mutable QMutex m_mutex;
    
    void saveToFile() {
        QMutexLocker locker(&m_mutex);
        // ... write file
    }
};
```

## See Also

- [30-Transaction-Queue.md](30-Transaction-Queue.md) - Queue management
- [12-Session-Persistence.md](12-Session-Persistence.md) - Session storage details
- [03-DapAbstractCommand.md](03-DapAbstractCommand.md) - OperationContext structure
