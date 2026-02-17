# Web3 Module

## Обзор

Web3 модуль обеспечивает подключение внешних dApps к кошельку через:
- **HTTP Protocol** — локальный HTTP API на порту 8045
- **WalletConnect Protocol** — WalletConnect v2 через relay server

Все Web3 запросы проходят через унифицированный `AppCommandDispatcher`, используя те же механизмы сессий, квот и подтверждений, что и UI.

---

## Архитектура

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              dApp (Browser/Mobile)                           │
└──────────────────┬─────────────────────────────────┬────────────────────────┘
                   │                                 │
           HTTP Request                       WalletConnect
           localhost:8045                     Relay Server
                   │                                 │
                   ▼                                 ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                         Protocol Layer                                       │
├─────────────────────────────┬───────────────────────────────────────────────┤
│      HttpProtocol           │            WcProtocol                          │
│  • JSON-RPC over HTTP       │  • WalletConnect v2                            │
│  • HttpSession per client   │  • WcSession per pairing                       │
└─────────────────────────────┴───────────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                          Web3Dispatcher                                      │
│  ─────────────────────────────────────────────────────────────────────────  │
│  • Wraps IWeb3Session as Web3ExecutionSession                                │
│  • Finds Web3Method by name                                                  │
│  • Routes to AppCommandDispatcher or handles directly                        │
└─────────────────────────────────────────────────────────────────────────────┘
                                   │
                   ┌───────────────┴───────────────┐
                   │                               │
            handlesExecutionDirectly()      commandClass() mapped
                   │                               │
                   ▼                               ▼
┌────────────────────────────────┐  ┌──────────────────────────────────────────┐
│   Direct Methods               │  │        AppCommandDispatcher               │
│   (session, info)              │  │        (unified flow)                     │
│   • method->execute()          │  │        • permission check                 │
│                                │  │        • quota check                      │
│                                │  │        • CommandRouter → Processor        │
└────────────────────────────────┘  └──────────────────────────────────────────┘
```

---

## Protocols (Протоколы)

### IWeb3Protocol Interface

```cpp
class IWeb3Protocol {
public:
    virtual ~IWeb3Protocol() = default;
    
    virtual QString protocolId() const = 0;    // "http" / "walletconnect"
    virtual QString displayName() const = 0;   // Human-readable
    
    virtual bool isEnabled() const = 0;
    virtual void setEnabled(bool enabled) = 0;
    
    virtual void start() = 0;
    virtual void stop() = 0;
    
    virtual QList<IWeb3Session*> activeSessions() const = 0;
    
signals:
    void sessionConnected(IWeb3Session* session);
    void sessionDisconnected(const QString& sessionId);
    void requestReceived(const QString& sessionId, const QJsonObject& request);
};
```

### HttpProtocol

**Назначение**: Локальный HTTP API для веб-приложений.

```cpp
class HttpProtocol : public QObject, public IWeb3Protocol {
public:
    QString protocolId() const override { return "http"; }
    QString displayName() const override { return "HTTP API"; }
    
    void start() override {
        m_server = new QHttpServer(this);
        m_server->route("/", QHttpServerRequest::Method::Post,
            [this](const QHttpServerRequest& req) {
                return handleRequest(req);
            });
        m_server->listen(QHostAddress::LocalHost, 8045);
    }
};
```

**Особенности**:
- Слушает на `localhost:8045`
- Одна `HttpSession` на клиента
- Без аутентификации (локальный доступ)

### WcProtocol (WalletConnect)

**Назначение**: Подключение через WalletConnect v2.

```cpp
class WcProtocol : public QObject, public IWeb3Protocol {
public:
    QString protocolId() const override { return "walletconnect"; }
    QString displayName() const override { return "WalletConnect"; }
    
    void pair(const QString& uri);      // Scan QR / paste URI
    void approve(const QString& sessionId, const QJsonObject& namespaces);
    void reject(const QString& sessionId, const QString& reason);
};
```

**Особенности**:
- Использует relay server (Reown/WalletConnect)
- Требует pairing flow с подтверждением
- Шифрование через `WcCrypto`

---

## Sessions (Сессии)

### IWeb3Session Interface

```cpp
class IWeb3Session {
public:
    virtual ~IWeb3Session() = default;
    
    virtual QString sessionId() const = 0;
    virtual QString protocolId() const = 0;     // "http" / "walletconnect"
    virtual SessionState state() const = 0;
    
    virtual QJsonObject peerMetadata() const = 0;  // dApp info
    virtual QStringList allowedChains() const = 0; // CAIP-2 chains
    virtual QStringList allowedMethods() const = 0;
    virtual QStringList allowedAccounts() const = 0;
    
    virtual void sendResponse(const QString& requestId, const QJsonValue& result) = 0;
    virtual void sendError(const QString& requestId, int code, const QString& message) = 0;
    
signals:
    void stateChanged(SessionState newState);
    void requestReceived(const QJsonObject& request);
};
```

### Web3ExecutionSession — Адаптер

Оборачивает `IWeb3Session` для использования в `AppCommandDispatcher`:

```cpp
class Web3ExecutionSession : public ExecutionSessionBase {
public:
    explicit Web3ExecutionSession(IWeb3Session* web3Session, QObject* parent = nullptr);
    
    // === IExecutionSession overrides ===
    SessionSource source() const override { return SessionSource::Web3; }
    QString protocolId() const override { return m_web3Session->protocolId(); }
    SessionState state() const override;
    
    QJsonObject peerMetadata() const override;
    QStringList allowedNetworks() const override;
    QStringList allowedWallets() const override;
    
    // Maps CAIP-2 chains to network names
    QStringList extractNetworksFromChains(const QStringList& chains) const;
    
    // Underlying Web3 session
    IWeb3Session* web3Session() const { return m_web3Session; }
};
```

---

## Web3Methods

### Web3Method Base Class

```cpp
class Web3Method {
public:
    // === Metadata ===
    virtual QString methodName() const = 0;        // "cellframe_sendTransaction"
    virtual QStringList methodAliases() const;     // ["SendTransaction"]
    virtual QString description() const;
    virtual QString category() const;              // "transaction", "wallet", etc.
    
    // === Approval ===
    virtual bool requiresApproval() const { return false; }
    
    // === Execution style ===
    virtual bool handlesExecutionDirectly() const { return false; }
    virtual QString commandClass() const = 0;      // "DapTxCreate"
    
    // === Parameters ===
    virtual ParamList parameters() const;          // Declarative params
    virtual QJsonObject paramsSchema() const;      // Auto-generated JSON Schema
    
    // === Processing ===
    virtual QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const;
    virtual QJsonValue postprocessResponse(const QVariant& result) const;
    
    // === Direct execution (only if handlesExecutionDirectly() == true) ===
    virtual void execute(const QJsonObject& params,
                        IWeb3Session* session,
                        ResultCallback onResult,
                        ErrorCallback onError) const;
};
```

### Пример метода с командой

```cpp
// Methods/wallet/WalletMethods.h
class GetWalletsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWallets"; }
    QStringList methodAliases() const override { return {"GetWallets"}; }
    QString category() const override { return "wallet"; }
    
    QString commandClass() const override { return "DapGetListWalletManager"; }
    
    ParamList parameters() const override {
        return {}; // No params
    }
    
    QJsonValue postprocessResponse(const QVariant& result) const override {
        // Transform to Web3 format
        QJsonDocument doc = QJsonDocument::fromJson(result.toByteArray());
        return doc.object()["result"];
    }
};

REGISTER_WEB3_METHOD(GetWalletsMethod)
```

### Пример direct method

```cpp
// Methods/session/SessionMethods.h
class GetSessionInfoMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getSessionInfo"; }
    QString category() const override { return "session"; }
    
    bool handlesExecutionDirectly() const override { return true; }
    QString commandClass() const override { return ""; } // Not used
    
    void execute(const QJsonObject& params,
                IWeb3Session* session,
                ResultCallback onResult,
                ErrorCallback onError) const override 
    {
        Q_UNUSED(params)
        
        QJsonObject result;
        result["sessionId"] = session->sessionId();
        result["protocol"] = session->protocolId();
        result["peer"] = session->peerMetadata();
        result["state"] = (session->state() == SessionState::Active) ? "active" : "inactive";
        
        onResult(result);
    }
};

REGISTER_WEB3_METHOD(GetSessionInfoMethod)
```

---

## Web3MethodRegistry

```cpp
class Web3MethodRegistry {
public:
    static Web3MethodRegistry* instance();
    
    void registerMethod(std::unique_ptr<Web3Method> method);
    Web3Method* findMethod(const QString& name) const;
    QStringList getMethodNames() const;
    QList<Web3Method*> getAllMethods() const;
    QList<Web3Method*> getMethodsByCategory(const QString& category) const;
    
    QString resolveAlias(const QString& alias) const;
    QStringList validateCommandReferences() const;
    
private:
    std::map<QString, std::unique_ptr<Web3Method>> m_methods;
    std::map<QString, QString> m_aliases;  // alias → canonical name
};
```

---

## Web3Dispatcher

### Обработка запроса

```cpp
void Web3Dispatcher::dispatch(const RequestContext& ctx) {
    // 1. Find method
    Web3Method* method = Web3MethodRegistry::instance()->findMethod(ctx.method);
    if (!method) {
        ctx.onError(-32601, "Method not found: " + ctx.method);
        return;
    }
    
    // 2. Preprocess params
    QString error;
    QVariantMap processedParams = method->preprocessRequest(ctx.params, error);
    if (!error.isEmpty()) {
        ctx.onError(-32602, "Invalid params: " + error);
        return;
    }
    
    // 3. Route based on method type
    if (method->handlesExecutionDirectly()) {
        dispatchDirectMethod(ctx, method);
    } else {
        dispatchCommandMethod(ctx, method);
    }
}
```

### Direct methods

```cpp
void Web3Dispatcher::dispatchDirectMethod(const RequestContext& ctx, Web3Method* method) {
    // Get execution session for quota check
    Web3ExecutionSession* execSession = getExecutionSession(ctx.session);
    
    // Check quotas even for direct methods
    auto descriptor = CommandRegistry::instance()->findCommand(method->methodName());
    QuotaCheckResult quotaResult = execSession->checkQuotas(descriptor, ctx.params.toVariantMap());
    
    if (quotaResult.decision == QuotaDecision::Denied) {
        ctx.onError(-32000, quotaResult.message);
        return;
    }
    
    if (quotaResult.decision == QuotaDecision::ApprovalRequired && method->requiresApproval()) {
        // Store for approval
        m_pendingDirectApprovals[ctx.requestId] = ctx;
        emit directMethodApprovalRequired(ctx.requestId);
        return;
    }
    
    // Execute directly
    method->execute(ctx.params, ctx.session,
        [ctx, method](const QJsonValue& result) {
            ctx.onResponse(result);
        },
        [ctx](int code, const QString& msg) {
            ctx.onError(code, msg);
        });
}
```

### Command methods (через AppCommandDispatcher)

```cpp
void Web3Dispatcher::dispatchCommandMethod(const RequestContext& ctx, Web3Method* method) {
    // Get or create execution session
    Web3ExecutionSession* execSession = getExecutionSession(ctx.session);
    
    // Preprocess params
    QString error;
    QVariantMap processedParams = method->preprocessRequest(ctx.params, error);
    
    // Create command request with Web3 session
    CommandRequest request = CommandRequest::forSession(
        method->commandClass(),
        processedParams,
        execSession,
        [ctx, method](const QVariant& result) {
            // Postprocess and respond
            QJsonValue response = method->postprocessResponse(result);
            ctx.onResponse(response);
        },
        [ctx](int code, const QString& msg) {
            ctx.onError(code, msg);
        }
    );
    
    // Dispatch through unified flow
    AppCommandDispatcher::instance()->dispatch(request);
}
```

---

## Регистрация сессий

### При подключении Web3

```cpp
void Web3Dispatcher::registerSessionInRegistry(IWeb3Session* session) {
    Web3ExecutionSession* execSession = getExecutionSession(session);
    SessionRegistry::instance()->registerSession(execSession);
}
```

### При восстановлении из disk

```cpp
// В HttpProtocol или WcProtocol при загрузке сохранённых сессий
void restoreSessions() {
    for (const auto& savedSession : loadSessionsFromDisk()) {
        auto* web3Session = createSession(savedSession);
        m_sessions.append(web3Session);
        
        // Register in SessionRegistry so transaction queue can find it
        Web3Dispatcher::instance()->registerSessionInRegistry(web3Session);
    }
}
```

---

## Категории методов

```
Methods/
├── certificate/      cellframe_getCertificates, cellframe_createCertificate, ...
├── dex/             cellframe_createDexOrder, cellframe_getDexOrders, ...
├── info/            cellframe_getVersion, cellframe_getChainInfo, ...
├── mempool/         cellframe_getMempoolStatus, ...
├── network/         cellframe_getNetworks, cellframe_getNetworkInfo, ...
├── node/            cellframe_getNodeStatus, ...
├── orders/          cellframe_getOrders, cellframe_createOrder, ...
├── queue/           cellframe_getQueueStatus, cellframe_getQueueOperation, ...
├── session/         cellframe_getSessionInfo, cellframe_disconnect, ...
├── staking/         cellframe_stake, cellframe_unstake, ...
├── transaction/     cellframe_sendTransaction, cellframe_getTransactionStatus, ...
├── voting/          cellframe_createVote, cellframe_vote, ...
├── vpn/             cellframe_getVpnServers, ...
├── wallet/          cellframe_getWallets, cellframe_getBalance, ...
└── walletshared/    cellframe_signMessage, ...
```

---

## Declarative Parameters

### ParamDef — Определение параметра

```cpp
class ParamDef {
public:
    ParamDef(const QString& name, ParamType type, bool required = true);
    
    // Builder pattern
    ParamDef& aliases(const QStringList& aliases);
    ParamDef& internalKey(const QString& key);  // Map to Dap::KeysParam::*
    ParamDef& description(const QString& desc);
    ParamDef& defaultValue(const QJsonValue& val);
};

// Helpers
namespace Param {
    inline ParamDef Required(const QString& name, ParamType type = ParamType::String);
    inline ParamDef Optional(const QString& name, ParamType type = ParamType::String);
}
```

### Пример использования

```cpp
class SendTransactionMethod : public Web3Method {
    ParamList parameters() const override {
        return {
            Param::Required("wallet")
                .aliases({"wallet_name", "from"})
                .internalKey(Dap::KeysParam::WALLET_NAME)
                .description("Sender wallet name"),
            
            Param::Required("network")
                .aliases({"net", "chain"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            
            Param::Required("to")
                .aliases({"to_addr", "recipient"})
                .internalKey(Dap::KeysParam::ADDRESS_TO)
                .description("Recipient address"),
            
            Param::Required("amount", ParamType::Number)
                .internalKey(Dap::KeysParam::AMOUNT)
                .description("Amount to send"),
            
            Param::Required("token")
                .aliases({"ticker"})
                .internalKey(Dap::KeysParam::TOKEN_NAME)
                .description("Token ticker"),
            
            Param::Optional("fee", ParamType::Number)
                .internalKey(Dap::KeysParam::FEE)
                .description("Validator fee (optional)")
        };
    }
};
```

### Auto-generated preprocessRequest()

```cpp
QVariantMap Web3Method::preprocessRequest(const QJsonObject& params, QString& error) const {
    ParamList paramDefs = parameters();
    if (paramDefs.empty()) {
        return params.toVariantMap();
    }
    
    QVariantMap result;
    
    for (const ParamDef& def : paramDefs) {
        QJsonValue value;
        
        // Try all names (primary + aliases)
        for (const QString& name : def.allNames()) {
            if (params.contains(name)) {
                value = params[name];
                break;
            }
        }
        
        // Check required
        if (value.isNull() || value.isUndefined()) {
            if (def.isRequired()) {
                if (def.hasDefault()) {
                    value = def.defaultValue();
                } else {
                    error = QString("Missing required parameter: %1").arg(def.name());
                    return {};
                }
            } else {
                continue;
            }
        }
        
        // Store with internal key
        result[def.internalKey()] = value.toVariant();
    }
    
    return result;
}
```

---

## JSON-RPC Format

### Request

```json
{
  "jsonrpc": "2.0",
  "id": "1",
  "method": "cellframe_sendTransaction",
  "params": {
    "wallet": "MyWallet",
    "network": "Backbone",
    "to": "mJUDC...",
    "amount": 10.5,
    "token": "CELL"
  }
}
```

### Response (success)

```json
{
  "jsonrpc": "2.0",
  "id": "1",
  "result": {
    "queueHash": "abc123...",
    "status": "queued"
  }
}
```

### Response (error)

```json
{
  "jsonrpc": "2.0",
  "id": "1",
  "error": {
    "code": -32602,
    "message": "Invalid params: Missing required parameter: wallet"
  }
}
```

---

## Персистентность Web3 сессий

Web3 сессии (особенно WalletConnect) сохраняются для восстановления после перезапуска:

```json
// Saved session state
{
  "sessionId": "wc-session-abc123",
  "protocolId": "walletconnect",
  "peerMetadata": {
    "name": "MyDApp",
    "url": "https://mydapp.com",
    "icons": ["https://..."]
  },
  "allowedChains": ["cellframe:backbone", "cellframe:kelvpn"],
  "allowedAccounts": ["cellframe:backbone:mJUDC..."],
  "allowedMethods": ["cellframe_sendTransaction", "cellframe_getBalance"],
  "quotas": [
    {"type": "ReadOnlyAutoApprove"}
  ]
}
```

При восстановлении:
1. Protocol загружает сохранённые сессии
2. Создаёт `Web3ExecutionSession` для каждой
3. Регистрирует в `SessionRegistry`
4. Transaction queue может найти сессии при восстановлении операций

