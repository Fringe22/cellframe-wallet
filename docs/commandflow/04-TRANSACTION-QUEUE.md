# Очередь транзакций (Transaction Queue)

## Назначение

`DapTransactionQueueController` решает критическую проблему **UTxO-конфликтов**: если две транзакции от одного кошелька отправлены параллельно, они могут попытаться потратить одни и те же UTxO, что приведёт к отклонению одной из них.

**Решение**: Последовательное выполнение транзакций — следующая транзакция отправляется только после того, как предыдущая покинула mempool.

---

## Архитектура

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                     DapTransactionQueueController                            │
│                          (Singleton)                                         │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│   m_queue: QMap<QString, QVector<QueuedOperation>>                           │
│            └─ walletAddress → [op1, op2, op3, ...]                           │
│                                                                              │
│   m_removedHistory: QMap<QString, QVector<RemovedOperation>>                 │
│                     └─ walletAddress → [removed1, removed2, ...]             │
│                                                                              │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│   Files:                                                                     │
│   • DapTrQueue.bin       ← Активная очередь (JSON)                           │
│   • DapTrQueueRemoved.bin ← История удалённых операций                       │
│                                                                              │
│   Timer: m_requestTimer (5 sec) → updateInfoHash() → мониторинг mempool      │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Типы данных

### QueuedOperation (alias for OperationContext)

```cpp
using QueuedOperation = OperationContext;
```

Полный контекст операции. Содержит всё для выполнения и восстановления.

### RemovedOperation — История удалённых

```cpp
struct RemovedOperation {
    QString commandName;
    QString queueHash;
    QString sessionId;
    QString txHash;           // Если была выполнена
    QString walletAddress;
    qint64 createdAt = 0;
    qint64 removedAt = 0;
    RemovalReason reason;
};
```

### RemovalReason — Причины удаления

```cpp
enum class RemovalReason : quint8 {
    Unknown = 0,
    NoHash,            // Операция не получила txHash
    InvalidHash,       // Некорректный формат hash
    CreationFailed,    // Ошибка при создании транзакции
    ManualRequest,     // Ручное удаление пользователем
    InsufficientFunds, // Недостаточно средств
    LedgerCleanup,     // Очистка ledger
    Timeout,           // Таймаут (1 час)
    MempoolLeft,       // Транзакция покинула mempool
    SessionClosed      // Сессия закрыта (Web3)
};
```

---

## Жизненный цикл операции

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  1. ДОБАВЛЕНИЕ В ОЧЕРЕДЬ                                                     │
│     addOperation(op)                                                         │
│     • Валидация: walletAddress обязателен                                    │
│     • Добавление в m_queue[walletAddress]                                    │
│     • saveToFile() → персистентность                                         │
│     • emit queueUpdated(walletAddr)                                          │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  2. ПРОВЕРКА ГОТОВНОСТИ                                                      │
│     isReady(walletAddr)                                                      │
│     • true: очередь пуста ИЛИ первая операция без txHash                     │
│     • false: первая операция уже в mempool (имеет txHash)                    │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  3. ВЫПОЛНЕНИЕ ОПЕРАЦИИ                                                      │
│     executeNextOperation(walletAddr)                                         │
│     • Получить первую операцию из очереди                                    │
│     • Проверить txHash.isEmpty() && !isExecuting                             │
│     • Найти сессию: SessionRegistry::findSession(op.sessionId)               │
│     • Если сессия не найдена → clearCurrentOperation(SessionClosed)          │
│     • Запросить баланс кошелька → walletInfoReceived()                       │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  4. ПРОВЕРКА БАЛАНСА                                                         │
│     walletInfoReceived(requestData)                                          │
│     • Получить токены кошелька                                               │
│     • Проверить balance > amount для основного токена                        │
│     • Проверить balance > feeNet для нативного токена                        │
│     • Если недостаточно → clearCurrentOperation(InsufficientFunds)           │
│     • Если OK → DapTaskRunner::runWithContext()                              │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  5. ПОЛУЧЕНИЕ HASH ТРАНЗАКЦИИ                                                │
│     createTransactionRespond(rcvData, op)                                    │
│     • Извлечь txHash из результата                                           │
│     • Если hash пустой → clearCurrentOperation(CreationFailed)               │
│     • Если hash OK → setTransactionHash(walletAddr, hash)                    │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  6. МОНИТОРИНГ MEMPOOL                                                       │
│     updateInfoHash() (каждые 5 сек)                                          │
│     • Для каждой операции с txHash:                                          │
│       → MempoolCheckCommand(network, txHash)                                 │
│       → transactionDataReceived() обрабатывает результат                     │
│     • Если не в mempool → clearCurrentOperation(MempoolLeft)                 │
│     • Если timeout (1 час) → clearCurrentOperation(Timeout)                  │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  7. ЗАВЕРШЕНИЕ ОПЕРАЦИИ                                                      │
│     clearCurrentOperation(walletAddr, reason)                                │
│     • recordRemovedOperation() → история                                     │
│     • queue.removeFirst()                                                    │
│     • Если очередь не пуста → executeNextOperation()                         │
│     • saveToFile() + saveRemovedHistory()                                    │
│     • emit queueUpdated(walletAddr)                                          │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Сохранение на диск

### Формат DapTrQueue.bin (JSON)

```json
[
  {
    "walletAddress": "mJUDC...",
    "operations": [
      {
        "commandName": "DapTxCreate",
        "bootstrapParams": {"to_addr": "...", "amount": "10"},
        "effectiveParams": {"to_addr": "...", "amount": "10", "fee": "..."},
        "queueHash": "uuid-1234-...",
        "createdAt": 1703520000,
        "sessionId": "ui-session",
        "txHash": "",
        "isExecuting": false,
        "needsSign": true,
        "walletAddress": "mJUDC...",
        "walletPath": "/path/to/wallet.dwallet",
        "nativeTicker": "CELL",
        "feeNet": "500000000000000",
        "feeNetAddr": "mABC...",
        "nodeUrl": "https://node.cellframe.net",
        "nodeMode": "remote"
      }
    ]
  }
]
```

### Сохранение

```cpp
void DapTransactionQueueController::saveToFile() {
    if (m_pathToSave.isEmpty()) return;
    
    QFile file(m_pathToSave + "/" + FILE_NAME);  // DapTrQueue.bin
    if (!file.open(QIODevice::WriteOnly)) return;
    
    file.write(getJsonQueue().toJson());
    file.close();
}

QJsonDocument DapTransactionQueueController::getJsonQueue() const {
    QJsonArray mainArray;
    for (auto it = m_queue.constBegin(); it != m_queue.constEnd(); ++it) {
        QJsonObject walletObj;
        walletObj["walletAddress"] = it.key();
        
        QJsonArray opsArray;
        for (const QueuedOperation& op : it.value()) {
            opsArray.append(op.toJson());  // OperationContext::toJson()
        }
        walletObj["operations"] = opsArray;
        mainArray.append(walletObj);
    }
    return QJsonDocument(mainArray);
}
```

### Загрузка

```cpp
void DapTransactionQueueController::loadFromFile() {
    if (m_pathToSave.isEmpty()) return;
    
    QFile file(m_pathToSave + "/" + FILE_NAME);
    if (!file.open(QIODevice::ReadOnly)) return;
    
    QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    file.close();
    
    if (!doc.isNull()) {
        queueFromJson(doc);
    }
}
```

---

## Восстановление с валидацией сессий

```cpp
void DapTransactionQueueController::queueFromJson(const QJsonDocument& document) {
    m_queue.clear();
    
    auto* sessionRegistry = SessionRegistry::instance();
    const QJsonArray mainArray = document.array();
    
    for (const QJsonValue& walletValue : mainArray) {
        QJsonObject walletObj = walletValue.toObject();
        QString walletAddr = walletObj["walletAddress"].toString();
        
        QVector<QueuedOperation> ops;
        QJsonArray opsArray = walletObj["operations"].toArray();
        
        for (const QJsonValue& opValue : opsArray) {
            QueuedOperation op = QueuedOperation::fromJson(opValue.toObject());
            
            // === SESSION VALIDATION ===
            bool sessionValid = true;
            if (!op.sessionId.isEmpty() && 
                op.sessionId != SessionRegistry::UI_SESSION_ID) {
                
                // Web3 session - check if still active
                if (!sessionRegistry->isSessionActive(op.sessionId)) {
                    qInfo() << "Session" << op.sessionId 
                            << "closed, cancelling operation:" << op.queueHash;
                    sessionValid = false;
                    
                    // Record as removed
                    RemovedOperation removed;
                    removed.commandName = op.commandName;
                    removed.queueHash = op.queueHash;
                    removed.sessionId = op.sessionId;
                    removed.walletAddress = op.walletAddress;
                    removed.createdAt = op.createdAt;
                    removed.removedAt = QDateTime::currentSecsSinceEpoch();
                    removed.reason = RemovalReason::SessionClosed;
                    m_removedHistory[walletAddr].append(removed);
                }
            }
            
            if (sessionValid) {
                ops.append(op);
            }
        }
        
        if (!ops.isEmpty()) {
            m_queue.insert(walletAddr, ops);
        }
    }
}
```

---

## Порядок загрузки при старте приложения

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  1. Application Start                                                        │
│     • SessionRegistry::instance() создаёт UISession, SystemSession           │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  2. Web3 Protocol Initialization                                             │
│     • HTTP/WalletConnect загружают сессии с диска                            │
│     • Регистрируют в SessionRegistry                                         │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  3. Queue Controller Setup                                                   │
│     controller->setPathToSaves(path, deferLoading=true)                      │
│     // НЕ загружаем сразу!                                                   │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  4. Load Queue (после инициализации сессий)                                  │
│     controller->loadQueue()                                                  │
│     • loadFromFile() → queueFromJson() с валидацией сессий                   │
│     • loadRemovedHistory()                                                   │
│     • pruneRemovedHistory() → очистка старых (>7 дней)                       │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  5. Queue Controller Initialization                                          │
│     controller->onInit()                                                     │
│     • tryStartTransactions() → проверка операций без hash                    │
│     • tryUpdateInfo() → emit signals                                         │
│     • m_requestTimer->start(5000) → мониторинг mempool                       │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Интеграция с DapQueueTransactionChooser

```cpp
// В QueuedWriteProcessor::sendToQueue()
DapQueueTransactionChooser::sendTxWithContext(
    m_workerClassName,
    m_context.effectiveParams,
    m_context,
    queueCallback
);

// DapQueueTransactionChooser определяет: добавить в очередь или выполнить сразу
static void sendTxWithContext(...) {
    auto* controller = DapTransactionQueueController::getTransactionController();
    
    if (controller->isReady(opContext.walletAddress)) {
        // Очередь свободна - выполняем сразу
        controller->addOperation(opContext);
        DapTaskRunner::runWithContext(cmdClass, params, opContext, session, callback);
    } else {
        // В очереди есть операции - добавляем и ждём
        controller->addOperation(opContext);
        // Операция будет выполнена через executeNextOperation()
    }
}
```

---

## API для QML

### Получение информации об очереди

```cpp
// DapTransactionsInfoQueueCommand
QVariant DapTransactionsInfoQueueCommand::respondToClient(const QVariant &args) {
    QString queueHash = paramsMap.value(HASH_QUEUE_KEY).toString();
    QString walletAddr = paramsMap.value(WALLET_ADDRESS).toString();
    
    // Поиск в активной очереди
    if (controller->getQueue().contains(walletAddr)) {
        // ... find by queueHash ...
        resultObject.insert("status", txHash.isEmpty() ? "in_queue" : "in_mempool");
    }
    
    // Поиск в истории удалённых
    if (!found && controller->getRemovedHistory().contains(walletAddr)) {
        // ... find by queueHash ...
        resultObject.insert("status", "removed");
        resultObject.insert("reason", reasonString);
    }
}
```

### Удаление транзакций

```cpp
QJsonObject DapTransactionQueueController::tryRemoveTransactions(const QVariant& params) {
    // type="all" + hard=true → очистить всю очередь
    // type="all" + hard=false → очистить всё кроме первой (в mempool)
    // type != "all" + hard=true → удалить конкретную (даже из mempool)
    // type != "all" + hard=false → удалить только если не в mempool
}
```

---

## Таймауты и константы

```cpp
const int TIMEOUT_TRANSACTION = 3600000;  // 1 час в mempool
const int TIMEOUT_REQUEST = 5000;         // 5 сек между проверками
const qint64 REMOVED_HISTORY_RETENTION_SECS = 7 * 24 * 3600;  // 7 дней

const QString FILE_NAME = "DapTrQueue.bin";
const QString REMOVED_FILE_NAME = "DapTrQueueRemoved.bin";
```

---

## Обработка ошибок

### Недостаточно средств

```cpp
void walletInfoReceived(const QVariant& requestData) {
    // ...
    if (!checkBalance(tokenName, valueStr)) {
        clearCurrentOperation(walletAddr, RemovalReason::InsufficientFunds);
        return;
    }
    
    if (!nativeTicker.isEmpty() && !feeNet.isEmpty()) {
        if (!checkBalance(nativeTicker, feeNet)) {
            clearCurrentOperation(walletAddr, RemovalReason::InsufficientFunds);
            return;
        }
    }
}
```

### Сессия закрыта

```cpp
void executeNextOperation(const QString& walletAddr) {
    auto* session = sessionRegistry->findSession(op.sessionId);
    
    if (!session) {
        qWarning() << "Session" << op.sessionId << "not found, cancelling";
        clearCurrentOperation(walletAddr, RemovalReason::SessionClosed);
        return;
    }
}
```

### Invalid hash

```cpp
void updateInfoHash() {
    if (!op.txHash.contains(REGULAR_HASH)) {  // QRegularExpression(R"(0x[a-fA-F0-9])")
        clearCurrentOperation(walletAddr, RemovalReason::InvalidHash);
    }
}
```

