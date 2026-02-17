# Система сессий (Sessions)

## Обзор

Сессия (`IExecutionSession`) — это контекст выполнения команд, определяющий:
- **Источник запроса**: UI, Web3, System
- **Разрешения**: какие сети, кошельки, категории команд доступны
- **Квоты**: правила auto-approve и ограничения
- **Метаданные**: информация о подключённом dApp (для Web3)

---

## Иерархия классов

```
IExecutionSession (interface)
      │
      ▼
ExecutionSessionBase (QObject-based base class)
      │
      ├── UISession              ← UI взаимодействие
      ├── SystemSession          ← Внутренние операции
      └── Web3ExecutionSession   ← Web3 протоколы (адаптер)
```

### IExecutionSession Interface

```cpp
class IExecutionSession {
public:
    // === Идентификация ===
    virtual QString sessionId() const = 0;           // Уникальный ID
    virtual SessionSource source() const = 0;        // UI/Web3/Internal/Script
    virtual QString protocolId() const = 0;          // "ui"/"system"/"walletconnect"/"http"
    virtual SessionState state() const = 0;          // Active/Suspended/Terminated
    
    // === Метаданные (для Web3) ===
    virtual QJsonObject peerMetadata() const;        // dApp name, url, icon
    virtual QString displayName() const;             // Для UI отображения
    
    // === Разрешения ===
    virtual QStringList allowedNetworks() const;     // Пустой = все разрешены
    virtual QStringList allowedWallets() const;
    virtual QStringList allowedCategories() const;
    
    // === Проверки ===
    virtual bool canExecuteCommand(const ICommandDescriptor*) const;
    virtual bool canAccessNetwork(const QString&) const;
    virtual bool canAccessWallet(const QString&) const;
    
    // === Квоты ===
    virtual QuotaCheckResult checkQuotas(descriptor, params) const;
    virtual void recordExecution(descriptor, params);
    virtual QList<shared_ptr<ISessionQuota>> quotas() const;
    
    // === Персистентность ===
    virtual QJsonObject toJson() const;
    virtual bool supportsPersistence() const;
};
```

---

## Типы сессий

### 1. UISession

**Назначение**: Прямое взаимодействие пользователя через UI кошелька.

```cpp
class UISession : public ExecutionSessionBase {
    SessionSource source() const override { return SessionSource::UI; }
    QString protocolId() const override { return "ui"; }
};
```

**Характеристики**:
- `sessionId`: `"ui-session"` (константа)
- Всегда активна, не может быть unregistered
- **Не персистится** (синглтон, создаётся при старте)
- По умолчанию имеет `ReadOnlyAutoApproveQuota`
- Write операции требуют подтверждения (по умолчанию)

**Квоты по умолчанию**:
```cpp
UISession::UISession(QObject* parent)
    : ExecutionSessionBase("ui-session", parent)
{
    setDisplayName("Wallet UI");
    addQuota(std::make_shared<ReadOnlyAutoApproveQuota>());
}
```

### 2. SystemSession

**Назначение**: Внутренние операции кошелька — таймеры, polling, инициализация.

```cpp
class SystemSession : public ExecutionSessionBase {
    SessionSource source() const override { return SessionSource::Internal; }
    QString protocolId() const override { return "system"; }
    
    QuotaCheckResult checkQuotas(...) const override {
        // ВСЁ auto-approve для системных операций
        return QuotaCheckResult::autoApprove("System session: auto-approved");
    }
};
```

**Характеристики**:
- `sessionId`: `"system-session"` (константа)
- Всегда активна, не может быть unregistered
- **Не персистится** (синглтон)
- **Всё auto-approve** — никогда не показывает UI-подтверждение

**Применение**:
- `DapHistoryCommand` (polling истории)
- `DapGetNetworkListCommand` (обновление списка сетей)
- Мониторинг mempool в `DapTransactionQueueController`

### 3. Web3ExecutionSession

**Назначение**: Адаптер для Web3 сессий (HTTP/WalletConnect).

```cpp
class Web3ExecutionSession : public ExecutionSessionBase {
    SessionSource source() const override { return SessionSource::Web3; }
    QString protocolId() const override { return m_web3Session->protocolId(); }
};
```

**Характеристики**:
- `sessionId`: генерируется при подключении (UUID)
- **Персистится** — сохраняется на диск для восстановления
- Имеет ограниченные права: `allowedNetworks`, `allowedWallets`
- Квоты настраиваются при подключении dApp
- Содержит `peerMetadata` с информацией о dApp

**Структура**:
```cpp
Web3ExecutionSession ────wraps──── IWeb3Session
                                       │
                          ┌────────────┴────────────┐
                     HttpSession             WcSession
                     (HTTP API)           (WalletConnect)
```

---

## SessionRegistry — Центральный реестр

```cpp
class SessionRegistry : public QObject {
    static const QString UI_SESSION_ID;      // "ui-session"
    static const QString SYSTEM_SESSION_ID;  // "system-session"
    
    // === Lookup ===
    IExecutionSession* findSession(const QString& sessionId);
    bool isSessionActive(const QString& sessionId);
    
    // === Built-in sessions ===
    UISession* uiSession();           // Всегда доступна
    SystemSession* systemSession();   // Всегда доступна
    
    // === Dynamic registration ===
    void registerSession(IExecutionSession* session);
    void unregisterSession(const QString& sessionId);
    
signals:
    void sessionRegistered(const QString& sessionId);
    void sessionUnregistered(const QString& sessionId);
};
```

### Жизненный цикл сессий

```
┌─────────────────────────────────────────────────────────────────────┐
│                         APPLICATION START                            │
└─────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────┐
│  SessionRegistry::instance() creates:                                │
│    • UISession("ui-session")                                         │
│    • SystemSession("system-session")                                 │
│  Both auto-registered in m_sessions                                  │
└─────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────┐
│  Web3 Protocol Initialization (HTTP/WalletConnect)                   │
│    • Load persisted sessions from disk                               │
│    • For each restored session:                                      │
│      1. Create Web3ExecutionSession(web3Session)                     │
│      2. web3Dispatcher->registerSessionInRegistry(session)           │
│      3. SessionRegistry::registerSession() called                    │
└─────────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────┐
│  Transaction Queue Restoration                                       │
│    • Load operations from DapTrQueue.bin                             │
│    • For each operation:                                             │
│      1. SessionRegistry::findSession(op.sessionId)                   │
│      2. If session not found → cancel operation (SessionClosed)      │
│      3. If session active → restore operation to queue               │
└─────────────────────────────────────────────────────────────────────┘
```

---

## Сохранение и восстановление сессий

### Что сохраняется

**UISession / SystemSession**: НЕ сохраняются (синглтоны)

**Web3ExecutionSession**: Сохраняется полностью

```json
{
  "sessionId": "a1b2c3d4-e5f6-7890-...",
  "displayName": "My DApp",
  "source": "Web3",
  "protocolId": "walletconnect",
  "state": "Active",
  "peerMetadata": {
    "name": "CellframeDex",
    "url": "https://dex.cellframe.net",
    "icon": "https://..."
  },
  "allowedNetworks": ["Backbone", "KelVPN"],
  "allowedWallets": ["MyWallet"],
  "quotas": [
    {"type": "ReadOnlyAutoApprove"},
    {"type": "TrustedMethods", "methods": ["cellframe_getBalance"]}
  ]
}
```

### Восстановление квот

```cpp
bool ExecutionSessionBase::restoreFromJson(const QJsonObject& json) {
    // ... restore basic fields ...
    
    // Restore quotas using factory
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

## Проверка разрешений

### Порядок проверок в AppCommandDispatcher

```cpp
void AppCommandDispatcher::processRequest(CommandRequest request) {
    // 1. Find command descriptor
    const ICommandDescriptor* descriptor = CommandRegistry::instance()
        ->findCommand(request.commandName);
    
    // 2. Check session permissions
    if (!checkPermissions(request, descriptor)) {
        handleError(request, -32600, "Permission denied by session");
        return;
    }
    
    // 3. Check quotas - SINGLE unified check
    QuotaCheckResult quotaResult = request.session
        ? request.session->checkQuotas(descriptor, request.params)
        : QuotaCheckResult::requireApproval("No session");
    
    // ...
}

bool AppCommandDispatcher::checkPermissions(const CommandRequest& request,
                                           const ICommandDescriptor* descriptor) {
    // Can session execute this command?
    if (!request.session->canExecuteCommand(descriptor)) {
        return false;
    }
    
    // Check network access
    QString network = request.params.value(NETWORK_NAME).toString();
    if (!network.isEmpty() && !request.session->canAccessNetwork(network)) {
        return false;
    }
    
    // Check wallet access
    QString wallet = request.params.value(WALLET_NAME).toString();
    if (!wallet.isEmpty() && !request.session->canAccessWallet(wallet)) {
        return false;
    }
    
    return true;
}
```

---

## Связь сессии с операциями

### В OperationContext

```cpp
struct OperationContext {
    QString sessionId;  // ID сессии для lookup при восстановлении
    // ...
};
```

### При восстановлении очереди

```cpp
void DapTransactionQueueController::queueFromJson(const QJsonDocument& document) {
    for (const QJsonValue& opValue : opsArray) {
        QueuedOperation op = QueuedOperation::fromJson(opValue.toObject());
        
        // Session validation on restore
        if (!op.sessionId.isEmpty() && 
            op.sessionId != SessionRegistry::UI_SESSION_ID) {
            
            // Web3 session - check if still active
            if (!sessionRegistry->isSessionActive(op.sessionId)) {
                // Session closed - cancel operation
                recordRemovedOperation(walletAddr, op, RemovalReason::SessionClosed);
                continue;  // Skip this operation
            }
        }
        
        ops.append(op);
    }
}
```

---

## SessionState — Состояния сессии

```cpp
enum class SessionState {
    Active,      // Активна, может выполнять команды
    Suspended,   // Временно приостановлена
    Terminated   // Завершена
};
```

- `Active`: Единственное состояние, позволяющее выполнение команд
- `Suspended`: Сессия существует, но команды не принимаются
- `Terminated`: Сессия завершена, будет удалена из реестра

---

## Signals для отслеживания изменений

```cpp
class SessionRegistry : public QObject {
signals:
    void sessionRegistered(const QString& sessionId);
    void sessionUnregistered(const QString& sessionId);
};

class ExecutionSessionBase : public QObject {
signals:
    void stateChanged(SessionState newState);
    void quotaExceeded(const QString& quotaType, const QString& message);
};
```

Используются в:
- `DapTransactionQueueController` — отмена операций при закрытии сессии
- UI — обновление списка подключённых dApps
- Web3Dispatcher — очистка кэшей

