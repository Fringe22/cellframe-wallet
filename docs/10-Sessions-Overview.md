# Sessions Overview

## Concept

A **Session** represents an execution context with specific identity, permissions, and quotas. Every command execution occurs within a session context.

## Session Types Hierarchy

```
IExecutionSession (interface)
    │
    ├── ExecutionSessionBase (base implementation)
    │       │
    │       ├── UISession (direct user interaction)
    │       │
    │       ├── SystemSession (internal operations)
    │       │
    │       └── Web3ExecutionSession (adapter for Web3 sessions)
```

## IExecutionSession Interface

```cpp
class IExecutionSession {
public:
    // === Identification ===
    virtual QString sessionId() const = 0;
    virtual SessionSource source() const = 0;
    virtual QString displayName() const;
    virtual SessionState state() const = 0;
    
    // === Peer Information (for Web3) ===
    virtual QJsonObject peerMetadata() const;
    
    // === Capabilities ===
    virtual QStringList allowedNetworks() const;
    virtual QStringList allowedWallets() const;
    virtual QStringList allowedCategories() const;
    
    // === Permission Checking ===
    virtual bool canExecuteCommand(const ICommandDescriptor* descriptor) const;
    virtual bool canAccessNetwork(const QString& network) const;
    virtual bool canAccessWallet(const QString& walletName) const;
    
    // === Approval Management ===
    virtual bool needsApproval(const ICommandDescriptor* descriptor,
                               const QVariantMap& params) const;
    virtual void recordExecution(const ICommandDescriptor* descriptor,
                                 const QVariantMap& params);
    
    // === Quota Management ===
    virtual QList<std::shared_ptr<ISessionQuota>> quotas() const;
    virtual void addQuota(std::shared_ptr<ISessionQuota> quota);
    virtual void removeQuota(const QString& quotaType);
    virtual void clearQuotas();
    
    // === Context for Commands ===
    virtual QVariantMap executionContext() const;
    
    // === Serialization ===
    virtual QVariantMap toVariantMap() const;
    virtual QJsonObject toJson() const;
    virtual bool supportsPersistence() const;
};
```

## Session Source

```cpp
enum class SessionSource {
    UI,         // Direct user interaction via main UI
    Web3Http,   // Web3 HTTP protocol (dApp via HTTP)
    Web3WC,     // WalletConnect protocol
    Internal,   // Internal system commands
    Script      // Scripted/automated commands
};
```

## Session State

```cpp
enum class SessionState {
    Active,     // Session is active and can execute commands
    Suspended,  // Session is temporarily suspended
    Terminated  // Session has ended
};
```

## Session Types

### UISession

**Purpose**: Represents direct user interaction through the wallet UI.

**Characteristics**:
- SessionId: `"ui-session"` (singleton)
- Source: `SessionSource::UI`
- Fully trusted
- No network/wallet restrictions
- Auto-approves read operations
- Write operations require user confirmation (transaction popup)
- Does NOT support persistence (always available)

```cpp
class UISession : public ExecutionSessionBase {
public:
    UISession(QObject* parent = nullptr);
    
    bool needsApproval(const ICommandDescriptor* descriptor,
                       const QVariantMap& params) const override {
        // Read operations don't need confirmation
        if (descriptor->type() == CommandType::Read) {
            return false;
        }
        
        // Write operations ALWAYS need confirmation popup
        if (descriptor->type() == CommandType::Write) {
            return true;
        }
        
        return ExecutionSessionBase::needsApproval(descriptor, params);
    }
};
```

### SystemSession

**Purpose**: For internal wallet operations not triggered by user.

**Characteristics**:
- SessionId: `"system-session"` (singleton)
- Source: `SessionSource::Internal`
- Fully trusted
- NEVER needs user approval
- Used for: timers, background tasks, startup initialization
- Does NOT support persistence (always available)

```cpp
class SystemSession : public ExecutionSessionBase {
public:
    SystemSession(QObject* parent = nullptr);
    
    bool needsApproval(const ICommandDescriptor* descriptor,
                       const QVariantMap& params) const override {
        return false;  // System operations never need approval
    }
    
    bool supportsPersistence() const override { return false; }
};
```

### Web3ExecutionSession

**Purpose**: Adapter that wraps `IWeb3Session` as `IExecutionSession`.

**Characteristics**:
- SessionId: From wrapped Web3 session
- Source: `SessionSource::Web3Http` or `SessionSource::Web3WC`
- Trust level based on connection approval
- May have restrictions (networks, wallets, methods)
- May have quotas (rate limits, amount limits)
- Supports persistence for cross-restart recovery

```cpp
class Web3ExecutionSession : public ExecutionSessionBase {
public:
    Web3ExecutionSession(IWeb3Session* web3Session, QObject* parent = nullptr);
    
    QString sessionId() const override;
    SessionSource source() const override;
    QString displayName() const override;
    SessionState state() const override;
    QJsonObject peerMetadata() const override;
    QStringList allowedNetworks() const override;
    QStringList allowedWallets() const override;
    
    // Access underlying Web3 session
    IWeb3Session* web3Session() const;
    
    // Sync changes from Web3 session
    void syncFromWeb3Session();
    
    // Apply Web3 quotas
    void applyWeb3Quotas();
};
```

## SessionRegistry

Central registry for all execution sessions:

```cpp
class SessionRegistry : public QObject {
public:
    static SessionRegistry* instance();
    
    // === Lookup ===
    IExecutionSession* findSession(const QString& sessionId);
    bool isSessionActive(const QString& sessionId);
    QStringList registeredSessionIds() const;
    
    // === Built-in Sessions ===
    UISession* uiSession();           // Always available
    SystemSession* systemSession();   // Always available
    
    // === Session IDs ===
    static const QString UI_SESSION_ID;      // "ui-session"
    static const QString SYSTEM_SESSION_ID;  // "system-session"
    
    // === Registration ===
    void registerSession(IExecutionSession* session);
    void unregisterSession(const QString& sessionId);
    void unregisterAllSessions();
    
    // === Persistence ===
    void setAutoPersistenceEnabled(bool enabled);
    void setSessionFactory(SessionFactory factory);
    int loadPersistedSessions();
    void persistSession(const QString& sessionId);
    
signals:
    void sessionRegistered(const QString& sessionId);
    void sessionUnregistered(const QString& sessionId);
};
```

## Permission Model

### Capability Restrictions

Empty lists mean "all allowed":

```cpp
// Allow all networks
QStringList allowedNetworks() const override { return {}; }

// Restrict to specific networks
QStringList allowedNetworks() const override { 
    return {"Backbone", "TestNet"}; 
}
```

### Permission Check Flow

```cpp
bool canExecuteCommand(const ICommandDescriptor* descriptor) const {
    // 1. Check session state
    if (state() != SessionState::Active) {
        return false;
    }
    
    // 2. Check category restrictions
    QStringList categories = allowedCategories();
    if (!categories.isEmpty() && !categories.contains(descriptor->category())) {
        return false;
    }
    
    // 3. Check all quotas
    for (const auto& quota : quotas()) {
        QuotaCheckResult result = quota->check(descriptor, QVariantMap{});
        if (!result.allowed) {
            return false;
        }
    }
    
    return true;
}
```

### Approval Determination

```cpp
bool needsApproval(const ICommandDescriptor* descriptor,
                   const QVariantMap& params) const {
    // Check descriptor's default requirement
    ApprovalRequirement req = descriptor->approvalRequirement();
    
    if (req == ApprovalRequirement::None) {
        return false;
    }
    
    if (req == ApprovalRequirement::Required) {
        return true;  // Cannot be overridden
    }
    
    // Optional - check quotas for auto-approve
    for (const auto& quota : quotas()) {
        QuotaCheckResult result = quota->check(descriptor, params);
        if (result.skipApproval) {
            return false;  // Quota allows auto-approve
        }
    }
    
    return true;  // Default to requiring approval
}
```

## Session Lifecycle

### Creation

```cpp
// UI and System sessions are created automatically by SessionRegistry
UISession* ui = SessionRegistry::instance()->uiSession();
SystemSession* sys = SessionRegistry::instance()->systemSession();

// Web3 sessions are created by protocol handlers
void HttpProtocol::handleConnectCommand(const HttpRequest& req) {
    HttpSession* session = new HttpSession(generateToken(), req.origin, ...);
    m_sessions[session->sessionId()] = session;
    
    // Create adapter and register
    auto* execSession = new Web3ExecutionSession(session, this);
    SessionRegistry::instance()->registerSession(execSession);
}
```

### Usage

```cpp
// Get session for command execution
IExecutionSession* session = SessionRegistry::instance()->findSession(sessionId);
if (!session || session->state() != SessionState::Active) {
    return error("Session not found or inactive");
}

// Build operation context
auto [ctx, _] = OperationContextBuilder::create("MyCommand")
    .withSession(session)
    .withParams(params)
    .build();

// Execute
DapTaskRunner::runWithContext(cmd, params, ctx, session, callback);
```

### Termination

```cpp
// When Web3 session disconnects
void HttpProtocol::disconnectSession(const QString& sessionId) {
    SessionRegistry::instance()->unregisterSession(sessionId);
    
    // Pending operations for this session will be cancelled
    // by DapTransactionQueueController on next restore
}
```

## Default Quotas

UISession automatically adds:
```cpp
addQuota(std::make_shared<ReadOnlyAutoApproveQuota>());
```

Web3 sessions may add:
```cpp
// Rate limiting
addQuota(std::make_shared<TransactionLimitQuota>(10, 24)); // 10 tx/day

// Auto-approve trusted methods
addQuota(std::make_shared<TrustedMethodsQuota>(
    QStringList{"cellframe_getWallets", "cellframe_getNetworks"}
));

// Auto-approve small amounts
addQuota(std::make_shared<AmountLimitQuota>("100000000000000", "CELL")); // 0.01 CELL
```

## ExecutionContext

Sessions provide context that's merged with command parameters:

```cpp
QVariantMap ExecutionSessionBase::executionContext() const {
    QVariantMap ctx;
    ctx["sessionId"] = m_sessionId;
    ctx["sessionSource"] = static_cast<int>(m_source);
    ctx["sessionName"] = displayName();
    return ctx;
}
```

This context is available in commands for:
- Logging/audit
- Source-specific logic
- Response customization

