# Web3 Module Overview

> Document: 40-Web3-Overview.md

## Purpose

The Web3 module provides an API for decentralized applications (dApps) to interact with the Cellframe wallet. It supports:

- Multiple communication protocols (HTTP, WalletConnect)
- Standardized method interface
- Session-based access control
- Quota and rate limiting
- Unified routing through AppCommandDispatcher

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        dApp Request                              │
│                 (HTTP localhost:8045 / WalletConnect)            │
└───────────────────────────┬─────────────────────────────────────┘
                            │
┌───────────────────────────▼─────────────────────────────────────┐
│                      IWeb3Protocol                               │
│                   (HttpProtocol / WcProtocol)                    │
│                                                                  │
│  • Parse request                                                 │
│  • Manage sessions (IWeb3Session)                                │
│  • Block suspicious sites                                        │
└───────────────────────────┬─────────────────────────────────────┘
                            │
┌───────────────────────────▼─────────────────────────────────────┐
│                     Web3Dispatcher                               │
│                                                                  │
│  • Find Web3Method by name                                       │
│  • Create Web3ExecutionSession adapter                           │
│  • Preprocess request parameters                                 │
│  • Delegate to AppCommandDispatcher                              │
│  • Postprocess response                                          │
└───────────────────────────┬─────────────────────────────────────┘
                            │
┌───────────────────────────▼─────────────────────────────────────┐
│                   AppCommandDispatcher                           │
│                                                                  │
│  • Permission checks                                             │
│  • Quota evaluation                                              │
│  • Approval routing                                              │
│  • Handler invocation                                            │
└───────────────────────────┬─────────────────────────────────────┘
                            │
            ┌───────────────┴───────────────┐
            ▼                               ▼
     Read Handler                    Write Handler
 (direct execution)              (OperationRouter)
```

## Core Components

### Web3Dispatcher

Central entry point for Web3 requests:

```cpp
class Web3Dispatcher : public QObject {
public:
    static Web3Dispatcher& getInstance();
    
    // Main dispatch method
    void dispatch(const RequestContext& ctx);
    
    // Register all Web3 methods with CommandRegistry
    void registerWeb3Methods();
    
private:
    // Session adapter cache
    QMap<QString, Web3ExecutionSession*> m_sessionAdapters;
    
    // Pending request tracking
    QMap<QString, RequestContext> m_pendingRequests;
};
```

### RequestContext

```cpp
struct RequestContext {
    QString requestId;       // Unique request ID
    QString methodName;      // Web3 method name
    QVariantMap params;      // Request parameters
    IWeb3Session* session;   // Protocol session
    
    std::function<void(const QVariant&)> onSuccess;
    std::function<void(const QString&)> onError;
};
```

### Web3ExecutionSession

Adapter from IWeb3Session to IExecutionSession:

```cpp
class Web3ExecutionSession : public ExecutionSessionBase {
public:
    explicit Web3ExecutionSession(IWeb3Session* web3Session);
    
    // IExecutionSession interface
    SessionSource source() const override;
    QString peerOrigin() const override;
    QString peerHost() const override;
    
    QStringList allowedNetworks() const override;
    QStringList allowedWallets() const override;
    
    bool canExecuteCommand(const ICommandDescriptor* desc) override;
    
private:
    IWeb3Session* m_web3Session;
};
```

## Dispatch Flow

### 1. Request Reception

Protocol receives request and creates context:

```cpp
// In HttpProtocol
void HttpProtocol::handleRequest(QHttpServerRequest& request)
{
    // Parse JSON-RPC request
    QJsonObject json = parseRequest(request);
    
    // Get or create session
    IWeb3Session* session = getOrCreateSession(request);
    
    // Check site blocklist
    if (isBlocked(session->peerHost())) {
        sendError(response, "Blocked site");
        return;
    }
    
    // Create context
    Web3Dispatcher::RequestContext ctx;
    ctx.requestId = json["id"].toString();
    ctx.methodName = json["method"].toString();
    ctx.params = json["params"].toObject().toVariantMap();
    ctx.session = session;
    ctx.onSuccess = [response](const QVariant& result) {
        sendSuccess(response, result);
    };
    ctx.onError = [response](const QString& error) {
        sendError(response, error);
    };
    
    // Dispatch
    Web3Dispatcher::getInstance().dispatch(ctx);
}
```

### 2. Method Resolution

```cpp
void Web3Dispatcher::dispatch(const RequestContext& ctx)
{
    // Find Web3Method
    Web3Method* method = Web3MethodRegistry::getInstance()
        .findMethod(ctx.methodName);
    
    if (!method) {
        ctx.onError("Method not found: " + ctx.methodName);
        return;
    }
    
    // Validate parameters
    QString validationError = method->validateParams(ctx.params);
    if (!validationError.isEmpty()) {
        ctx.onError(validationError);
        return;
    }
    
    // Preprocess parameters
    QVariantMap processedParams = method->preprocessRequest(ctx.params);
    
    // Get or create session adapter
    Web3ExecutionSession* execSession = getOrCreateAdapter(ctx.session);
    
    // Create dispatcher request
    AppCommandDispatcher::CommandRequest cmdRequest;
    cmdRequest.commandName = method->commandClass();
    cmdRequest.params = processedParams;
    cmdRequest.session = execSession;
    cmdRequest.callback = [this, ctx, method](const QVariant& result) {
        // Postprocess response
        QVariant processed = method->postprocessResponse(result);
        ctx.onSuccess(processed);
    };
    cmdRequest.errorCallback = ctx.onError;
    
    // Store pending request
    m_pendingRequests[ctx.requestId] = ctx;
    
    // Delegate to unified dispatcher
    AppCommandDispatcher::getInstance().dispatch(cmdRequest);
}
```

### 3. Session Adapter

```cpp
Web3ExecutionSession* Web3Dispatcher::getOrCreateAdapter(
    IWeb3Session* web3Session)
{
    QString sessionId = web3Session->sessionId();
    
    if (!m_sessionAdapters.contains(sessionId)) {
        auto adapter = new Web3ExecutionSession(web3Session);
        m_sessionAdapters[sessionId] = adapter;
        
        // Connect for cleanup
        connect(web3Session, &IWeb3Session::destroyed,
                this, [this, sessionId]() {
            delete m_sessionAdapters.take(sessionId);
        });
    }
    
    return m_sessionAdapters[sessionId];
}
```

## Session Management

### IWeb3Session

Protocol-specific session interface:

```cpp
class IWeb3Session : public QObject {
public:
    // Identification
    virtual QString sessionId() const = 0;
    virtual QString peerHost() const = 0;
    virtual QString peerOrigin() const = 0;
    
    // State
    virtual SessionState state() const = 0;
    virtual QDateTime connectedAt() const = 0;
    
    // Capabilities
    virtual QStringList approvedChains() const = 0;
    virtual QStringList approvedAccounts() const = 0;
    virtual QStringList approvedMethods() const = 0;
    
    // Rate limiting
    virtual bool checkRateLimit(const QString& method) = 0;
    virtual void recordRequest(const QString& method) = 0;
    
signals:
    void stateChanged(SessionState newState);
    void capabilitiesChanged();
};
```

### Web3ExecutionSession Mapping

```cpp
SessionSource Web3ExecutionSession::source() const
{
    // Determine source from protocol type
    if (qobject_cast<HttpSession*>(m_web3Session)) {
        return SessionSource::Web3Http;
    }
    if (qobject_cast<WcSession*>(m_web3Session)) {
        return SessionSource::Web3WC;
    }
    return SessionSource::Web3Http;  // Default
}

QStringList Web3ExecutionSession::allowedNetworks() const
{
    // Map chains to network names
    QStringList networks;
    for (const QString& chain : m_web3Session->approvedChains()) {
        networks.append(chainToNetwork(chain));
    }
    return networks;
}

bool Web3ExecutionSession::canExecuteCommand(
    const ICommandDescriptor* desc)
{
    // Check base permissions
    if (!ExecutionSessionBase::canExecuteCommand(desc)) {
        return false;
    }
    
    // Check method approval
    if (!m_web3Session->approvedMethods().contains(desc->name())) {
        return false;
    }
    
    // Check rate limit
    if (!m_web3Session->checkRateLimit(desc->name())) {
        return false;
    }
    
    return true;
}
```

## Web3 Method Registration

```cpp
void Web3Dispatcher::registerWeb3Methods()
{
    // Get all registered Web3 methods
    auto methods = Web3MethodRegistry::getInstance().allMethods();
    
    for (Web3Method* method : methods) {
        // Create command descriptor
        auto descriptor = new Web3CommandDescriptor(
            method->methodName(),
            method->methodAliases(),
            method->commandClass(),
            method->category(),
            method->requiresApproval(),
            method->usesQueue()
        );
        
        // Register with CommandRegistry
        CommandRegistry::getInstance().registerCommand(descriptor);
    }
}
```

## Connection Proposals

For protocols requiring explicit connection (WalletConnect):

```cpp
class ConnectionProposal {
public:
    QString proposalId;
    QString peerHost;
    QString peerName;
    QString peerIcon;
    QStringList requestedChains;
    QStringList requestedMethods;
    QDateTime expiresAt;
    
    // User decision
    void approve(const QStringList& chains,
                const QStringList& accounts);
    void reject(const QString& reason);
};
```

### Proposal Flow

```
dApp                    Wallet                      User
  │                       │                           │
  │──propose connection──▶│                           │
  │                       │──show proposal popup─────▶│
  │                       │                           │
  │                       │◀─approve/reject──────────│
  │                       │                           │
  │◀─session established─│                           │
  │   (or rejected)       │                           │
```

## Error Handling

### Standard Errors

```cpp
namespace Web3Errors {
    const int METHOD_NOT_FOUND = -32601;
    const int INVALID_PARAMS = -32602;
    const int INTERNAL_ERROR = -32603;
    const int USER_REJECTED = 4001;
    const int UNAUTHORIZED = 4100;
    const int UNSUPPORTED_METHOD = 4200;
    const int RATE_LIMITED = 4429;
}

void Web3Dispatcher::handleError(
    const RequestContext& ctx,
    int code,
    const QString& message)
{
    QVariantMap error;
    error["code"] = code;
    error["message"] = message;
    
    ctx.onError(QJsonDocument::fromVariant(error).toJson());
}
```

## Protocol Support

### HTTP Protocol (Port 8045)

- Local dApp communication
- Stateless requests with session cookies
- Site origin tracking and blocking
- Legacy API compatibility

### WalletConnect Protocol

- Remote dApp communication
- QR code / deep link pairing
- End-to-end encryption via relay
- Full session persistence

## Integration Points

- **AppCommandDispatcher** - Unified command routing
- **CommandRegistry** - Command metadata lookup
- **SessionRegistry** - Session persistence (via adapter)
- **OperationRouter** - Write operation handling
- **DapOperationUIManager** - User approval popup

## See Also

- [41-Web3-Methods.md](41-Web3-Methods.md) - Method definition
- [42-Web3-Protocols.md](42-Web3-Protocols.md) - Protocol details
- [10-Sessions-Overview.md](10-Sessions-Overview.md) - Session types
