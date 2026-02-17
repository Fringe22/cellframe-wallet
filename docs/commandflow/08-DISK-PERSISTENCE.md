# Персистентность данных (Disk Persistence)

## Обзор

Система сохраняет на диск несколько категорий данных для восстановления состояния после перезапуска приложения. Данный документ описывает **что сохраняется, где, и в каком порядке загружается**.

---

## Обзор сохраняемых данных

| Категория | Файл | Формат | Что хранит |
|-----------|------|--------|------------|
| Очередь транзакций | `DapTrQueue.bin` | JSON | Активные операции по кошелькам |
| История удалённых | `DapTrQueueRemoved.bin` | JSON | Удалённые операции (7 дней) |
| Web3 сессии | Protocol-specific | JSON | WalletConnect/HTTP сессии |
| История команд | `command_history.json` | JSON | Последние N команд (опционально) |
| Квоты сессий | В составе сессий | JSON | Настройки auto-approve |

---

## 1. Очередь транзакций

### Файл: `{dataPath}/DapTrQueue.bin`

**Формат**: JSON array

**Структура**:
```json
[
  {
    "walletAddress": "mJUDC...",
    "operations": [
      {
        "commandName": "DapTxCreate",
        "bootstrapParams": {
          "to_addr": "mABC...",
          "amount": "10.5",
          "token": "CELL",
          "network": "Backbone",
          "wallet_name": "MyWallet"
        },
        "effectiveParams": {
          "to_addr": "mABC...",
          "amount": "10.5",
          "token": "CELL",
          "network": "Backbone",
          "wallet_name": "MyWallet",
          "wallet_address": "mJUDC...",
          "fee": "50000000000000000"
        },
        "queueHash": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
        "createdAt": 1703520000,
        "sessionId": "ui-session",
        "txHash": "",
        "isExecuting": false,
        "needsSign": true,
        "walletPath": "/Users/.../wallets/MyWallet.dwallet",
        "walletAddress": "mJUDC...",
        "nativeTicker": "CELL",
        "feeNet": "500000000000000",
        "feeNetAddr": "mFee...",
        "nodeUrl": "https://node.cellframe.net",
        "nodeMode": "remote",
        "dataPath": "/Users/.../data",
        "requestId": "req-1-1703520000000",
        "startTime": 0
      }
    ]
  }
]
```

### Когда сохраняется
- `addOperation()` — добавление операции
- `setTransactionHash()` — получение hash от ноды
- `clearCurrentOperation()` — завершение/удаление операции
- `tryRemoveTransactions()` — ручное удаление

### Когда загружается
- `loadQueue()` вызывается после инициализации Web3 сессий
- Важен порядок: сначала сессии, потом очередь

### Код сохранения
```cpp
void DapTransactionQueueController::saveToFile() {
    QFile file(m_pathToSave + "/" + FILE_NAME);
    if (!file.open(QIODevice::WriteOnly)) return;
    file.write(getJsonQueue().toJson());
    file.close();
}
```

### Код загрузки с валидацией сессий
```cpp
void DapTransactionQueueController::queueFromJson(const QJsonDocument& document) {
    auto* sessionRegistry = SessionRegistry::instance();
    
    for (const QJsonValue& opValue : opsArray) {
        QueuedOperation op = QueuedOperation::fromJson(opValue.toObject());
        
        // Validate Web3 sessions
        if (!op.sessionId.isEmpty() && 
            op.sessionId != SessionRegistry::UI_SESSION_ID) {
            
            if (!sessionRegistry->isSessionActive(op.sessionId)) {
                // Session closed - cancel operation
                recordRemovedOperation(walletAddr, op, RemovalReason::SessionClosed);
                continue;
            }
        }
        
        ops.append(op);
    }
}
```

---

## 2. История удалённых операций

### Файл: `{dataPath}/DapTrQueueRemoved.bin`

**Формат**: JSON array

**Структура**:
```json
[
  {
    "walletAddress": "mJUDC...",
    "removed": [
      {
        "commandName": "DapTxCreate",
        "queueHash": "a1b2c3d4-...",
        "sessionId": "ui-session",
        "txHash": "0xabc123...",
        "walletAddress": "mJUDC...",
        "createdAt": 1703520000,
        "removedAt": 1703523600,
        "reason": "mempool_left"
      }
    ]
  }
]
```

### Причины удаления (RemovalReason)
| Код | Строка | Описание |
|-----|--------|----------|
| 0 | `unknown` | Неизвестная причина |
| 1 | `no_hash` | Операция не получила txHash |
| 2 | `invalid_hash` | Некорректный формат hash |
| 3 | `creation_failed` | Ошибка создания транзакции |
| 4 | `manual_request` | Ручное удаление |
| 5 | `insufficient_funds` | Недостаточно средств |
| 6 | `ledger_cleanup` | Очистка ledger |
| 7 | `timeout` | Таймаут (1 час в mempool) |
| 8 | `mempool_left` | Транзакция покинула mempool |
| 9 | `session_closed` | Web3 сессия закрыта |

### Автоочистка
```cpp
// Удаление записей старше 7 дней
const qint64 REMOVED_HISTORY_RETENTION_SECS = 7 * 24 * 3600;

bool DapTransactionQueueController::pruneRemovedHistory() {
    const qint64 now = QDateTime::currentSecsSinceEpoch();
    
    for (auto& items : m_removedHistory) {
        for (int i = items.size() - 1; i >= 0; --i) {
            qint64 refTime = items[i].removedAt > 0 ? items[i].removedAt : items[i].createdAt;
            if (refTime > 0 && now - refTime > REMOVED_HISTORY_RETENTION_SECS) {
                items.remove(i);
            }
        }
    }
}
```

---

## 3. Web3 сессии

### WalletConnect сессии

**Файл**: Protocol-specific (определяется `WcProtocol`)

**Структура**:
```json
{
  "sessions": [
    {
      "sessionId": "wc-session-abc123",
      "protocolId": "walletconnect",
      "topic": "abc123...",
      "pairingTopic": "def456...",
      "peerMetadata": {
        "name": "My DApp",
        "url": "https://mydapp.com",
        "description": "DApp description",
        "icons": ["https://mydapp.com/icon.png"]
      },
      "allowedChains": [
        "cellframe:backbone",
        "cellframe:kelvpn"
      ],
      "allowedMethods": [
        "cellframe_sendTransaction",
        "cellframe_getBalance",
        "cellframe_getWallets"
      ],
      "allowedAccounts": [
        "cellframe:backbone:mJUDC..."
      ],
      "expiresAt": 1704124800,
      "state": "Active",
      "quotas": [
        {"type": "ReadOnlyAutoApprove"},
        {"type": "TrustedMethods", "methods": ["cellframe_getBalance"]}
      ]
    }
  ]
}
```

### HTTP сессии

HTTP сессии обычно **не персистятся** — они создаются по факту подключения и живут до закрытия соединения.

---

## 4. Квоты сессий

Квоты сохраняются в составе Web3 сессий:

```json
{
  "quotas": [
    {
      "type": "ReadOnlyAutoApprove"
    },
    {
      "type": "TrustedMethods",
      "methods": ["cellframe_getBalance", "cellframe_getNetworks"]
    }
  ]
}
```

### Восстановление квот
```cpp
bool ExecutionSessionBase::restoreFromJson(const QJsonObject& json) {
    if (json.contains("quotas")) {
        clearQuotas();
        QJsonArray quotasArray = json["quotas"].toArray();
        auto restoredQuotas = QuotaFactory::instance()->createFromJsonArray(quotasArray);
        for (auto& quota : restoredQuotas) {
            addQuota(quota);
        }
    }
    return true;
}
```

---

## 5. История команд (опционально)

### Файл: `{dataPath}/command_history.json`

**Формат**: JSON array (ring buffer)

**Структура**:
```json
{
  "entries": [
    {
      "requestId": "req-1-1703520000000",
      "commandName": "DapTxCreate",
      "params": {"wallet_name": "MyWallet", "...": "..."},
      "sessionId": "ui-session",
      "sessionSource": "UI",
      "sessionName": "Wallet UI",
      "startTime": "2024-12-25T10:00:00.000Z",
      "endTime": "2024-12-25T10:00:01.234Z",
      "success": true,
      "response": {"txHash": "0x...", "queueHash": "..."},
      "errorCode": 0,
      "errorMessage": "",
      "txHash": "0xabc123...",
      "trackingIndex": 42
    }
  ],
  "maxSize": 100
}
```

### CommandHistoryService API
```cpp
bool CommandHistoryService::saveToFile(const QString& filePath) const;
bool CommandHistoryService::loadFromFile(const QString& filePath);
```

---

## Порядок загрузки при старте

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  1. Application Start                                                        │
│     • Core Qt initialization                                                 │
│     • Create singletons (SessionRegistry, CommandRegistry, etc.)             │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  2. SessionRegistry Initialization                                           │
│     • Create UISession (always available)                                    │
│     • Create SystemSession (always available)                                │
│     • Both registered in m_sessions                                          │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  3. DataManager Initialization                                               │
│     • Load node configuration                                                │
│     • Set data paths                                                         │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  4. Web3 Protocols Initialization                                            │
│     • HttpProtocol::start() - start HTTP server                              │
│     • WcProtocol initialization                                              │
│     • Load persisted WalletConnect sessions from disk                        │
│     • For each loaded session:                                               │
│       → Create Web3ExecutionSession                                          │
│       → Register in SessionRegistry                                          │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  5. CommandRouter Initialization                                             │
│     • CommandRouter::initialize(dataManager)                                 │
│     • Set handlers in AppCommandDispatcher                                   │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  6. Transaction Queue Initialization                                         │
│     • setPathToSaves(path, deferLoading=true)                                │
│       ↳ Path set, but NO loading yet                                         │
│     • setDataManager(dataManager)                                            │
│       ↳ For node config access during execution                              │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  7. Load Queue (AFTER Web3 sessions are ready)                               │
│     • loadQueue()                                                            │
│       ↳ loadFromFile() → queueFromJson()                                     │
│       ↳ Session validation during restoration                                │
│       ↳ loadRemovedHistory()                                                 │
│       ↳ pruneRemovedHistory() → remove old entries                           │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  8. Queue Controller Start                                                   │
│     • onInit()                                                               │
│       ↳ tryStartTransactions() → check operations without hash               │
│       ↳ tryUpdateInfo() → emit signals                                       │
│       ↳ m_requestTimer->start(5000) → mempool monitoring                     │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  9. Application Ready                                                        │
│     • UI displayed                                                           │
│     • Ready to process commands                                              │
│     • Queued operations will be executed                                     │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Важные моменты

### 1. Порядок загрузки критичен

**Правильно**:
```
SessionRegistry (UI/System) → Web3 Sessions → Transaction Queue
```

**Неправильно**:
```
Transaction Queue → Web3 Sessions  // ❌ Сессии не найдены!
```

### 2. deferLoading в setPathToSaves

```cpp
// При инициализации
controller->setPathToSaves(path, deferLoading=true);  // Не загружать сразу

// После инициализации Web3
controller->loadQueue();  // Теперь загружаем
```

### 3. Валидация сессий при загрузке

При загрузке очереди проверяется активность сессии:
- `ui-session` — всегда активна
- `system-session` — всегда активна
- Web3 сессии — проверяется через `SessionRegistry::isSessionActive()`

Если сессия не найдена → операция отменяется с причиной `SessionClosed`.

### 4. Backward Compatibility

`OperationContext::fromJson()` поддерживает старые форматы:
- `userParams` / `enrichedParams` (старый)
- `operationBootstrapParams` (промежуточный)
- `bootstrapParams` / `effectiveParams` (текущий)

---

## Диагностика проблем

### Операции не восстанавливаются

1. Проверить порядок загрузки
2. Проверить, что Web3 сессии загружены до очереди
3. Проверить `SessionRegistry::registeredSessionIds()`

### Сессия не найдена при восстановлении

1. WalletConnect сессия могла истечь
2. HTTP сессии не персистятся
3. Проверить логи: `"Session ... closed, cancelling operation"`

### Файлы очереди пустые

1. Проверить `m_pathToSave` не пустой
2. Проверить права на запись в директорию
3. Проверить логи: `"Cannot create queue file"`

