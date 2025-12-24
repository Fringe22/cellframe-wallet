# Session Persistence

## Overview

Session persistence allows Web3 sessions to survive application restarts. This is critical for:
- Maintaining dApp connections
- Preserving quota state (usage counters)
- Recovering queued operations with correct session context

## Architecture

```
┌───────────────────────────────────────────────────────────────────┐
│                        SessionRegistry                             │
│                                                                    │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────┐   │
│  │  UISession  │  │SystemSession│  │ Web3ExecutionSessions   │   │
│  │ (singleton) │  │ (singleton) │  │ (from persistence)      │   │
│  └─────────────┘  └─────────────┘  └───────────┬─────────────┘   │
│                                                 │                  │
└─────────────────────────────────────────────────┼──────────────────┘
                                                  │
                                                  ▼
┌──────────────────────────────────────────────────────────────────┐
│                      SessionPersistence                           │
│                                                                   │
│  ┌─────────────────────────────────────────────────────────────┐ │
│  │                    DapSessions.bin                           │ │
│  │  [                                                           │ │
│  │    {                                                         │ │
│  │      "sessionId": "http-abc123...",                         │ │
│  │      "source": "Web3Http",                                  │ │
│  │      "state": "Active",                                     │ │
│  │      "peerMetadata": {...},                                 │ │
│  │      "allowedNetworks": ["Backbone"],                       │ │
│  │      "quotas": [...]                                        │ │
│  │    },                                                        │ │
│  │    ...                                                       │ │
│  │  ]                                                           │ │
│  └─────────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────────┘
```

## SessionPersistence Class

```cpp
class SessionPersistence : public QObject {
    Q_OBJECT
public:
    static SessionPersistence* instance();
    
    // Configuration
    void setStorageDirectory(const QString& path);
    QString storageDirectory() const;
    void setSessionFactory(SessionFactory factory);
    
    // Operations
    void saveSession(const IExecutionSession* session);
    void removeSession(const QString& sessionId);
    bool hasSession(const QString& sessionId) const;
    QList<std::shared_ptr<ExecutionSessionBase>> loadSessions();
    QJsonObject getSessionJson(const QString& sessionId) const;
    void clearAllSessions();
    int sessionCount() const;
    
signals:
    void sessionSaved(const QString& sessionId);
    void sessionRemoved(const QString& sessionId);
    void sessionsLoaded(int count);
};
```

## File Format

Sessions are stored in `DapSessions.bin` as a JSON array:

```json
[
  {
    "sessionId": "http-abc123-def456",
    "displayName": "MyDApp",
    "source": "Web3Http",
    "state": "Active",
    "peerMetadata": {
      "name": "MyDApp",
      "url": "https://mydapp.example.com",
      "icon": "https://mydapp.example.com/icon.png"
    },
    "allowedNetworks": ["Backbone"],
    "allowedWallets": [],
    "allowedCategories": [],
    "quotas": [
      {
        "type": "ReadOnlyAutoApprove"
      },
      {
        "type": "TransactionLimit",
        "maxTransactions": 10,
        "periodHours": 24,
        "currentCount": 3,
        "periodStart": "2024-12-20T10:30:00"
      },
      {
        "type": "AmountLimit",
        "maxAmount": "100000000000000",
        "token": "CELL"
      }
    ]
  }
]
```

## SessionFactory

The factory creates appropriate session subclasses from JSON:

```cpp
using SessionFactory = std::function<std::shared_ptr<ExecutionSessionBase>(const QJsonObject& json)>;

// Example factory
SessionPersistence::instance()->setSessionFactory(
    [](const QJsonObject& json) -> std::shared_ptr<ExecutionSessionBase> {
        QString source = json["source"].toString();
        QString sessionId = json["sessionId"].toString();
        
        if (source == "Web3Http") {
            // Restore HTTP session
            auto httpSession = std::make_shared<HttpSession>(sessionId, ...);
            return std::make_shared<Web3ExecutionSession>(httpSession.get());
        }
        else if (source == "WalletConnect") {
            // Restore WC session
            auto wcSession = std::make_shared<WcSession>(sessionId, ...);
            return std::make_shared<Web3ExecutionSession>(wcSession.get());
        }
        
        return nullptr;
    }
);
```

## Persistence Flow

### Saving Sessions

```cpp
// Automatic save on register (if auto-persistence enabled)
void SessionRegistry::registerSession(IExecutionSession* session) {
    QMutexLocker locker(&m_mutex);
    m_sessions[session->sessionId()] = session;
    
    if (m_autoPersistenceEnabled && session->supportsPersistence()) {
        SessionPersistence::instance()->saveSession(session);
    }
    
    emit sessionRegistered(session->sessionId());
}

// Manual save (e.g., after quota changes)
void SessionRegistry::persistSession(const QString& sessionId) {
    QMutexLocker locker(&m_mutex);
    auto it = m_sessions.find(sessionId);
    if (it != m_sessions.end() && it.value()->supportsPersistence()) {
        SessionPersistence::instance()->saveSession(it.value());
    }
}
```

### Loading Sessions

Called at application startup, **BEFORE** loading transaction queue:

```cpp
int SessionRegistry::loadPersistedSessions() {
    if (!m_sessionFactory) {
        qWarning() << "Session factory not set";
        return 0;
    }
    
    auto sessions = SessionPersistence::instance()->loadSessions();
    
    for (auto& session : sessions) {
        m_ownedSessions.append(session);  // Keep ownership
        m_sessions[session->sessionId()] = session.get();
        emit sessionRegistered(session->sessionId());
    }
    
    return sessions.size();
}
```

### Removing Sessions

```cpp
void SessionRegistry::unregisterSession(const QString& sessionId) {
    QMutexLocker locker(&m_mutex);
    
    m_sessions.remove(sessionId);
    
    // Remove owned session
    m_ownedSessions.removeIf([&](const auto& s) {
        return s->sessionId() == sessionId;
    });
    
    if (m_autoPersistenceEnabled) {
        SessionPersistence::instance()->removeSession(sessionId);
    }
    
    emit sessionUnregistered(sessionId);
}
```

## Startup Sequence

Correct order is critical:

```cpp
void Application::initialize() {
    // 1. Initialize SessionRegistry
    auto* sessionRegistry = SessionRegistry::instance();
    
    // 2. Set session factory for restoration
    sessionRegistry->setSessionFactory(createSessionFactory());
    sessionRegistry->setAutoPersistenceEnabled(true);
    
    // 3. Load persisted sessions FIRST
    int sessionCount = sessionRegistry->loadPersistedSessions();
    qInfo() << "Loaded" << sessionCount << "sessions";
    
    // 4. NOW load transaction queue (needs sessions for restoration)
    auto* queueController = DapTransactionQueueController::getTransactionController();
    queueController->setPathToSaves(dataPath);  // Loads queue from disk
    
    // Queue validation will check session validity
    // Operations with invalid sessions will be cancelled
}
```

## Queue-Session Relationship

When restoring queued operations:

```cpp
void DapTransactionQueueController::queueFromJson(const QJsonDocument& document) {
    auto* sessionRegistry = SessionRegistry::instance();
    
    for (const QJsonValue& opValue : opsArray) {
        QueuedOperation op = QueuedOperation::fromJson(opValue.toObject());
        
        // Validate session exists
        if (!op.sessionId.isEmpty() && 
            op.sessionId != SessionRegistry::UI_SESSION_ID) {
            
            if (!sessionRegistry->isSessionActive(op.sessionId)) {
                // Session gone - cancel operation
                qInfo() << "Session" << op.sessionId << "closed, cancelling:" << op.queueHash;
                
                RemovedOperation removed;
                removed.reason = RemovalReason::SessionClosed;
                // ... record removal ...
                
                continue;  // Don't add to queue
            }
        }
        
        ops.append(op);
    }
}
```

## Which Sessions Support Persistence?

| Session Type | supportsPersistence() | Reason |
|--------------|----------------------|--------|
| UISession | false | Singleton, always available |
| SystemSession | false | Singleton, always available |
| Web3ExecutionSession | true | Needs recovery across restarts |

```cpp
bool ExecutionSessionBase::supportsPersistence() const { return true; }
bool UISession::supportsPersistence() const { return false; }  // Override
bool SystemSession::supportsPersistence() const { return false; }  // Override
```

## Session Restoration Example

```cpp
// In SessionPersistence::loadSessions()
QJsonArray sessions = loadJsonArray();

for (const QJsonValue& value : sessions) {
    QJsonObject json = value.toObject();
    QString sessionId = json["sessionId"].toString();
    
    // 1. Create session via factory
    auto session = m_sessionFactory(json);
    if (!session) {
        qWarning() << "Factory failed for:" << sessionId;
        continue;
    }
    
    // 2. Restore state including quotas
    if (!session->restoreFromJson(json)) {
        qWarning() << "Failed to restore state:" << sessionId;
        continue;
    }
    
    // 3. Quotas are restored with runtime state
    // e.g., TransactionLimitQuota keeps currentCount
    
    result.append(session);
}
```

## Thread Safety

All persistence operations are protected by mutex:

```cpp
static QMutex s_mutex;

void SessionPersistence::saveSession(const IExecutionSession* session) {
    QMutexLocker locker(&s_mutex);
    
    QJsonArray sessions = loadJsonArray();
    // ... modify array ...
    saveJsonArray(sessions);
}
```

## Best Practices

1. **Set factory before loading**: Always configure SessionFactory before calling loadPersistedSessions()

2. **Load sessions before queue**: Sessions must be available when queue validates operations

3. **Save after quota changes**: Call `persistSession()` after modifying quotas

4. **Handle factory failures gracefully**: Log and skip sessions that can't be restored

5. **Clean up terminated sessions**: Remove sessions with `state: Terminated` during load

6. **Validate expiry**: Check `expiresAt` for expired sessions during load

