# OperationContext — Контекст операции

## Обзор

`OperationContext` — это **единый источник истины** для выполнения и восстановления операций. Содержит всё необходимое для:
- Сериализации на диск (персистентность)
- Восстановления после перезапуска
- Отображения в UI approval popup
- Выполнения команды через ноду

---

## Структура

```cpp
struct OperationContext {
    // === Command identity ===
    QString commandName;           // Class name для factory (e.g., "DapTxCreate")
    QVariantMap bootstrapParams;   // Оригинальные параметры (неизменяемые)
    QVariantMap effectiveParams;   // Bootstrap + defaults (для выполнения и UI)
    
    // === Queue management ===
    QString queueHash;             // Уникальный ID операции
    qint64 createdAt = 0;          // Unix timestamp создания
    
    // === Session tracking ===
    QString sessionId;             // Session ID для lookup при восстановлении
    
    // === Execution result ===
    QString txHash;                // Transaction hash от ноды (после выполнения)
    bool isExecuting = false;      // Флаг текущего выполнения
    
    // === Service flags ===
    bool needsSign = true;         // Нужна ли подпись кошельком
    QString walletPath;            // Путь к файлу кошелька
    QString walletAddress;         // Адрес кошелька (ключ очереди)
    QString nativeTicker;          // Тикер нативного токена (для UI)
    
    // === Network fee data (runtime) ===
    QString feeNet;                // Комиссия сети в datoshi
    QString feeNetAddr;            // Адрес комиссии сети
    
    // === Routing context ===
    QString nodeUrl;               // URL ноды для маршрутизации
    QString nodeMode;              // Режим подключения к ноде
    QString dataPath;              // Путь к данным (debug/temp)
    
    // === Request tracking ===
    QString requestId;             // ID запроса
    qint64 startTime = 0;          // Время начала выполнения
};
```

---

## Разделение ответственности (Separation of Concerns)

### 1. bootstrapParams — Исходные параметры

**Что это**: Оригинальные неизменяемые параметры от пользователя/dApp.

**Примеры**:
```json
{
  "wallet_name": "MyWallet",
  "network": "Backbone", 
  "to_addr": "mJUDC...",
  "token": "CELL",
  "amount": "10.5"
}
```

**Важно**: Никогда не модифицируются после создания.

### 2. effectiveParams — Параметры для выполнения

**Что это**: `bootstrapParams` + значения по умолчанию и обогащённые данные.

**Что добавляется**:
- `fee` — комиссия валидатора (если не указана)
- `wallet_address` — адрес кошелька (если не указан)
- Форматированные значения (datoshi для сумм)

**Примеры**:
```json
{
  "wallet_name": "MyWallet",
  "network": "Backbone",
  "to_addr": "mJUDC...",
  "token": "CELL",
  "amount": "10.5",
  "wallet_address": "mJUDC...",  // Добавлено
  "fee": "50000000000000000"       // Добавлено в datoshi
}
```

### 3. Routing context — Контекст маршрутизации

**Что это**: Данные для отправки команды ноде (не часть параметров транзакции).

| Поле | Описание |
|------|----------|
| `nodeUrl` | URL ноды (или "local" для локального режима) |
| `nodeMode` | Режим: `Dap::NodeMode::REMOTE_MODE` / `LOCAL_MODE` |
| `dataPath` | Путь к временным файлам |

### 4. Service/management data — Служебные данные

**Что это**: Данные для управления очередью и отслеживания.

| Поле | Описание |
|------|----------|
| `queueHash` | Уникальный ID операции в очереди |
| `sessionId` | ID сессии для восстановления |
| `txHash` | Hash транзакции в mempool |
| `createdAt` | Timestamp создания |
| `startTime` | Timestamp начала выполнения |

---

## Создание контекста

### OperationContextBuilder (рекомендуемый способ)

```cpp
// В QueuedWriteProcessor::prepare()
OperationContext ctx = OperationContextBuilder()
    .withCommandName("DapTxCreate")
    .withBootstrapParams(request.params)
    .withEffectiveParams(enrichedParams)
    .withSessionId(session->sessionId())
    .withNodeUrl(nodeConfig.nodeUrl)
    .withNodeMode(nodeConfig.nodeMode)
    .withWalletAddress(walletAddress)
    .withFee(fee)
    .build();
```

### В QueuedWriteProcessor

```cpp
QueuedWriteProcessor::QueuedWriteProcessor(...) {
    // Initialize operation context
    m_context.commandName = m_workerClassName;
    m_context.bootstrapParams = request.params;
    m_context.effectiveParams = request.params;  // Will be enriched in prepare()
    m_context.nodeUrl = nodeConfig.nodeUrl;
    m_context.nodeMode = nodeConfig.nodeMode;
    m_context.requestId = request.requestId;
    m_context.sessionId = m_session->sessionId();
}

bool QueuedWriteProcessor::enrichWalletData(DapDataManager* dm) {
    // ... validation ...
    
    m_context.walletAddress = walletAddress;
    m_context.needsSign = !m_walletInfo.isNodeWallet;
    if (!m_walletInfo.isNodeWallet) {
        m_context.walletPath = m_walletInfo.path;
    }
    
    m_context.effectiveParams = effective;
    return true;
}

bool QueuedWriteProcessor::enrichFeeData(DapDataManager* dm) {
    // ... get fee info ...
    
    effective.insert(Dap::KeysParam::FEE, fee);
    
    m_context.feeNet = feeInfo.netFee.value(Dap::FeeKeys::FEE_DATOSHI);
    m_context.feeNetAddr = feeInfo.netFee.value(Dap::FeeKeys::FEE_ADDR);
    m_context.nativeTicker = feeInfo.validatorFee.value(Dap::FeeKeys::FEE_TICKER);
    
    m_context.effectiveParams = effective;
    return true;
}
```

---

## Сериализация

### toJson() — Сохранение на диск

```cpp
QJsonObject OperationContext::toJson() const {
    QJsonObject json;
    
    // Command identity and parameters
    json["commandName"] = commandName;
    json["bootstrapParams"] = QJsonObject::fromVariantMap(bootstrapParams);
    json["effectiveParams"] = QJsonObject::fromVariantMap(effectiveParams);
    
    // Queue management
    json["queueHash"] = queueHash;
    json["createdAt"] = createdAt;
    
    // Session tracking
    json["sessionId"] = sessionId;
    
    // Execution result
    json["txHash"] = txHash;
    json["isExecuting"] = isExecuting;
    
    // Service flags
    json["needsSign"] = needsSign;
    json["walletPath"] = walletPath;
    json["walletAddress"] = walletAddress;
    json["nativeTicker"] = nativeTicker;
    
    // Network fee data
    json["feeNet"] = feeNet;
    json["feeNetAddr"] = feeNetAddr;
    
    // Routing context
    json["nodeUrl"] = nodeUrl;
    json["nodeMode"] = nodeMode;
    json["dataPath"] = dataPath;
    
    // Request tracking
    json["requestId"] = requestId;
    json["startTime"] = startTime;
    
    return json;
}
```

### fromJson() — Восстановление с диска

```cpp
OperationContext OperationContext::fromJson(const QJsonObject& json) {
    OperationContext ctx;
    
    ctx.commandName = json["commandName"].toString();
    
    // New format: bootstrapParams and effectiveParams
    if (json.contains("bootstrapParams")) {
        ctx.bootstrapParams = json["bootstrapParams"].toObject().toVariantMap();
        ctx.effectiveParams = json["effectiveParams"].toObject().toVariantMap();
    }
    // Backward compatibility: operationBootstrapParams
    else if (json.contains("operationBootstrapParams")) {
        ctx.bootstrapParams = json["operationBootstrapParams"].toObject().toVariantMap();
        ctx.effectiveParams = json["effectiveParams"].toObject().toVariantMap();
    }
    // Backward compatibility: userParams/enrichedParams
    else if (json.contains("userParams")) {
        ctx.bootstrapParams = json["userParams"].toObject().toVariantMap();
        ctx.effectiveParams = json["enrichedParams"].toObject().toVariantMap();
    }
    
    // ... restore other fields ...
    
    return ctx;
}
```

---

## Использование в DapTaskRunner

```cpp
void DapTaskRunner::start(..., const OperationContext& opContext) {
    // === STRICT REQUIREMENTS ===
    Q_ASSERT_X(!opContext.commandName.isEmpty(), ...);
    Q_ASSERT_X(!opContext.sessionId.isEmpty(), ...);
    Q_ASSERT_X(!opContext.nodeUrl.isEmpty(), ...);
    Q_ASSERT_X(!opContext.nodeMode.isEmpty(), ...);

    DapAbstractCommand* task = DapWorkerFactory::instance()
        ->createWorker(className, helper);
    
    task->setSession(session);
    task->setOperationContext(opContext);  // ← Передаём весь контекст

    QtConcurrent::run([taskPtr, paramCopy]() {
        taskPtr->replyToClient(paramCopy);
    });
}
```

---

## Доступ в DapAbstractCommand

```cpp
class DapAbstractCommand {
protected:
    OperationContext m_opContext;
    
public:
    // Установка
    void setOperationContext(const OperationContext& ctx) { m_opContext = ctx; }
    
    // Доступ
    OperationContext& operationContext() { return m_opContext; }
    const OperationContext& operationContext() const { return m_opContext; }
    
    // Convenience accessors
    const QString& nodeUrl() const { return m_opContext.nodeUrl; }
    const QString& nodeMode() const { return m_opContext.nodeMode; }
};
```

Использование в команде:
```cpp
QVariant MyCommand::respondToClient(const QVariant& args) {
    // Доступ к routing context
    QString url = nodeUrl();
    QString mode = nodeMode();
    
    // Доступ к полному контексту
    QString walletAddr = operationContext().walletAddress;
    QString queueHash = operationContext().queueHash;
    
    // ...
}
```

---

## toVariantMap() — Для UI отображения

```cpp
QVariantMap OperationContext::toVariantMap() const {
    QVariantMap result;
    // commandName excluded - already shown at top level
    
    if (!bootstrapParams.isEmpty()) result["bootstrapParams"] = bootstrapParams;
    if (!effectiveParams.isEmpty()) result["effectiveParams"] = effectiveParams;
    if (!queueHash.isEmpty()) result["queueHash"] = queueHash;
    if (createdAt > 0) result["createdAt"] = createdAt;
    if (!sessionId.isEmpty()) result["sessionId"] = sessionId;
    if (!txHash.isEmpty()) result["txHash"] = txHash;
    result["needsSign"] = needsSign;
    // ... other fields with isEmpty() checks ...
    
    return result;
}
```

Используется в `DapOperationUIManager::formatWithFormatter()` для технического вида в approval popup.

---

## Валидация

```cpp
// Проверка наличия данных
bool OperationContext::isEmpty() const {
    return commandName.isEmpty() && queueHash.isEmpty();
}

// Проверка готовности к выполнению
bool OperationContext::isValid() const {
    return !commandName.isEmpty() 
        && !queueHash.isEmpty() 
        && !sessionId.isEmpty();
}
```

---

## Lifecycle в очереди транзакций

```
┌─────────────────────────────────────────────────────────────────────────┐
│  1. CREATE: QueuedWriteProcessor::prepare()                              │
│     • bootstrapParams = request.params                                   │
│     • effectiveParams = enriched params                                  │
│     • sessionId = session->sessionId()                                   │
│     • queueHash = generateUUID()                                         │
│     • createdAt = currentTimestamp                                       │
└─────────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  2. ADD TO QUEUE: DapTransactionQueueController::addOperation()          │
│     • m_queue[walletAddress].append(op)                                  │
│     • saveToFile() → DapTrQueue.bin                                      │
└─────────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  3. EXECUTE: DapTaskRunner::runWithContext()                             │
│     • isExecuting = true                                                 │
│     • Command runs with opContext                                        │
└─────────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  4. UPDATE HASH: setTransactionHash()                                    │
│     • txHash = "0x..."                                                   │
│     • startTime = currentTimestamp                                       │
│     • saveToFile()                                                       │
└─────────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  5. COMPLETE: clearCurrentOperation()                                    │
│     • recordRemovedOperation() → history                                 │
│     • removeFirst() from queue                                           │
│     • saveToFile()                                                       │
│     • executeNextOperation() if queue not empty                          │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Backward Compatibility

При десериализации поддерживаются старые форматы:
- `userParams` / `enrichedParams` → `bootstrapParams` / `effectiveParams`
- `operationBootstrapParams` → `bootstrapParams`
- Миграция отдельных полей в `effectiveParams` при необходимости

