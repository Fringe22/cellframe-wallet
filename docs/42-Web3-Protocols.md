# Web3 Protocols

> Document: 42-Web3-Protocols.md

## Overview

The wallet supports multiple communication protocols for dApp interaction:

| Protocol | Type | Use Case |
|----------|------|----------|
| HTTP | Local | Browser extensions, local dApps |
| WalletConnect | Remote | Mobile dApps, remote connections |

## IWeb3Protocol Interface

```cpp
class IWeb3Protocol : public QObject {
    Q_OBJECT
public:
    // Lifecycle
    virtual bool start() = 0;
    virtual void stop() = 0;
    virtual bool isRunning() const = 0;
    
    // Session management
    virtual QList<IWeb3Session*> activeSessions() const = 0;
    virtual IWeb3Session* findSession(const QString& sessionId) const = 0;
    
    // Connection proposals
    virtual QList<ConnectionProposal*> pendingProposals() const = 0;
    virtual void approveProposal(const QString& proposalId,
                                 const QStringList& chains,
                                 const QStringList& accounts) = 0;
    virtual void rejectProposal(const QString& proposalId,
                                const QString& reason) = 0;
    
signals:
    void sessionCreated(IWeb3Session* session);
    void sessionDestroyed(const QString& sessionId);
    void proposalReceived(ConnectionProposal* proposal);
    void requestReceived(const QString& sessionId, 
                        const QString& method,
                        const QVariantMap& params);
};
```

## HTTP Protocol

### Purpose

- Local communication with dApps running in browser
- Legacy API compatibility
- Simple request-response model
- Site origin tracking

### Configuration

```cpp
class HttpProtocol : public IWeb3Protocol {
public:
    // Default port
    static const int DEFAULT_PORT = 8045;
    
    HttpProtocol(QObject* parent = nullptr);
    
    void setPort(int port);
    void setAllowedOrigins(const QStringList& origins);
    void setBlockedSites(const QStringList& sites);
};
```

### Server Implementation

```cpp
bool HttpProtocol::start()
{
    m_server = new QHttpServer(this);
    
    // CORS headers
    m_server->afterRequest([](QHttpServerResponse&& resp) {
        resp.setHeader("Access-Control-Allow-Origin", "*");
        resp.setHeader("Access-Control-Allow-Methods", "POST, OPTIONS");
        resp.setHeader("Access-Control-Allow-Headers", "Content-Type");
        return std::move(resp);
    });
    
    // JSON-RPC endpoint
    m_server->route("/", QHttpServerRequest::Method::Post,
        [this](const QHttpServerRequest& request) {
            return handleRequest(request);
        });
    
    // OPTIONS for CORS preflight
    m_server->route("/", QHttpServerRequest::Method::Options,
        [](const QHttpServerRequest&) {
            return QHttpServerResponse(QHttpServerResponder::StatusCode::Ok);
        });
    
    return m_server->listen(QHostAddress::LocalHost, m_port);
}
```

### Request Handling

```cpp
QHttpServerResponse HttpProtocol::handleRequest(
    const QHttpServerRequest& request)
{
    // Parse JSON-RPC
    QJsonDocument doc = QJsonDocument::fromJson(request.body());
    QJsonObject json = doc.object();
    
    // Extract origin
    QString origin = request.value("Origin");
    QString host = QUrl(origin).host();
    
    // Check blocklist
    if (m_blockedSites.contains(host)) {
        return createErrorResponse(json["id"], 
            Web3Errors::UNAUTHORIZED, "Site blocked");
    }
    
    // Get or create session
    HttpSession* session = getOrCreateSession(origin);
    
    // Check session state
    if (session->state() != SessionState::Active) {
        // Need approval first
        if (!session->isApproved()) {
            return createErrorResponse(json["id"],
                Web3Errors::UNAUTHORIZED, "Connection not approved");
        }
    }
    
    // Dispatch to Web3Dispatcher
    QPromise<QVariant> promise;
    QFuture<QVariant> future = promise.future();
    
    Web3Dispatcher::RequestContext ctx;
    ctx.requestId = json["id"].toString();
    ctx.methodName = json["method"].toString();
    ctx.params = json["params"].toObject().toVariantMap();
    ctx.session = session;
    ctx.onSuccess = [&promise](const QVariant& result) {
        promise.addResult(result);
        promise.finish();
    };
    ctx.onError = [&promise](const QString& error) {
        promise.addResult(QVariant::fromValue(error));
        promise.finish();
    };
    
    Web3Dispatcher::getInstance().dispatch(ctx);
    
    // Wait for result (with timeout)
    if (future.waitFor(std::chrono::seconds(30))) {
        return createSuccessResponse(json["id"], future.result());
    }
    
    return createErrorResponse(json["id"],
        Web3Errors::INTERNAL_ERROR, "Request timeout");
}
```

### HttpSession

```cpp
class HttpSession : public IWeb3Session {
public:
    HttpSession(const QString& origin, QObject* parent = nullptr);
    
    // IWeb3Session implementation
    QString sessionId() const override;
    QString peerHost() const override { return m_host; }
    QString peerOrigin() const override { return m_origin; }
    
    SessionState state() const override { return m_state; }
    
    QStringList approvedChains() const override { return m_chains; }
    QStringList approvedAccounts() const override { return m_accounts; }
    QStringList approvedMethods() const override { return m_methods; }
    
    // HTTP-specific
    bool isApproved() const { return m_state == SessionState::Active; }
    void approve(const QStringList& chains, 
                const QStringList& accounts);
    
private:
    QString m_origin;
    QString m_host;
    SessionState m_state = SessionState::Pending;
    QStringList m_chains;
    QStringList m_accounts;
    QStringList m_methods;
};
```

### Site Blocklist

```cpp
void HttpProtocol::loadBlocklist()
{
    // Load from settings
    QSettings settings;
    m_blockedSites = settings.value("web3/blockedSites")
        .toStringList();
    
    // Add default malicious sites
    m_blockedSites.append(getKnownMaliciousSites());
}

bool HttpProtocol::isBlocked(const QString& host) const
{
    for (const QString& pattern : m_blockedSites) {
        QRegularExpression re(pattern);
        if (re.match(host).hasMatch()) {
            return true;
        }
    }
    return false;
}

void HttpProtocol::blockSite(const QString& host)
{
    if (!m_blockedSites.contains(host)) {
        m_blockedSites.append(host);
        saveBlocklist();
        
        // Disconnect any active sessions from this site
        for (HttpSession* session : m_sessions.values()) {
            if (session->peerHost() == host) {
                session->disconnect();
            }
        }
    }
}
```

## WalletConnect Protocol

### Purpose

- Remote dApp communication
- Mobile and cross-device support
- End-to-end encryption
- Session persistence across restarts

### Architecture

```
┌─────────────┐         ┌─────────────┐         ┌─────────────┐
│    dApp     │◀───────▶│   Relay     │◀───────▶│   Wallet    │
│             │  E2E    │   Server    │  E2E    │             │
└─────────────┘ encrypted└─────────────┘encrypted└─────────────┘
```

### Implementation

```cpp
class WcProtocol : public IWeb3Protocol {
public:
    WcProtocol(QObject* parent = nullptr);
    
    // Connection
    void setRelayUrl(const QString& url);
    void setProjectId(const QString& projectId);
    
    // Pairing
    QString generatePairingUri();
    void pair(const QString& uri);
    
    // IWeb3Protocol
    bool start() override;
    void stop() override;
    
private:
    SignClient* m_signClient;
    QMap<QString, WcSession*> m_sessions;
    QMap<QString, ConnectionProposal*> m_proposals;
};
```

### Pairing Flow

```cpp
void WcProtocol::pair(const QString& uri)
{
    // Parse WalletConnect URI
    // Format: wc:topic@version?relay-protocol=irn&symKey=...
    
    QUrl url(uri);
    QString topic = url.path();
    QUrlQuery query(url);
    
    QString symKey = query.queryItemValue("symKey");
    QString relay = query.queryItemValue("relay-protocol");
    
    // Start pairing
    m_signClient->pair(topic, symKey, relay)
        .then([this](const PairingResult& result) {
            qInfo() << "Pairing successful:" << result.topic;
        })
        .onError([](const WcError& error) {
            qWarning() << "Pairing failed:" << error.message;
        });
}
```

### Session Proposal Handling

```cpp
void WcProtocol::onSessionProposal(const SessionProposalEvent& event)
{
    // Create proposal object
    auto proposal = new ConnectionProposal;
    proposal->proposalId = event.id;
    proposal->peerHost = event.proposer.metadata.url;
    proposal->peerName = event.proposer.metadata.name;
    proposal->peerIcon = event.proposer.metadata.icons.first();
    proposal->requestedChains = event.requiredNamespaces["cellframe"].chains;
    proposal->requestedMethods = event.requiredNamespaces["cellframe"].methods;
    proposal->expiresAt = QDateTime::fromSecsSinceEpoch(event.expiryTimestamp);
    
    m_proposals[proposal->proposalId] = proposal;
    
    emit proposalReceived(proposal);
}

void WcProtocol::approveProposal(
    const QString& proposalId,
    const QStringList& chains,
    const QStringList& accounts)
{
    auto proposal = m_proposals.take(proposalId);
    if (!proposal) return;
    
    // Build namespaces
    SessionNamespace ns;
    ns.chains = chains;
    ns.accounts = accounts;
    ns.methods = proposal->requestedMethods;
    ns.events = {"accountsChanged", "chainChanged"};
    
    QMap<QString, SessionNamespace> namespaces;
    namespaces["cellframe"] = ns;
    
    // Approve with Sign Client
    m_signClient->approveSession(proposalId, namespaces)
        .then([this](const WcSession* session) {
            m_sessions[session->topic()] = session;
            emit sessionCreated(session);
        });
    
    delete proposal;
}
```

### Request Handling

```cpp
void WcProtocol::onSessionRequest(const SessionRequestEvent& event)
{
    // Find session
    WcSession* session = m_sessions.value(event.topic);
    if (!session) {
        sendError(event.topic, event.id, 
            Web3Errors::UNAUTHORIZED, "Session not found");
        return;
    }
    
    // Dispatch to Web3Dispatcher
    Web3Dispatcher::RequestContext ctx;
    ctx.requestId = QString::number(event.id);
    ctx.methodName = event.request.method;
    ctx.params = event.request.params;
    ctx.session = session;
    ctx.onSuccess = [this, topic = event.topic, id = event.id]
        (const QVariant& result) {
            sendResult(topic, id, result);
        };
    ctx.onError = [this, topic = event.topic, id = event.id]
        (const QString& error) {
            sendError(topic, id, Web3Errors::USER_REJECTED, error);
        };
    
    Web3Dispatcher::getInstance().dispatch(ctx);
}
```

### WcSession

```cpp
class WcSession : public IWeb3Session {
public:
    WcSession(const SignClientSession& wcSession, 
             QObject* parent = nullptr);
    
    // IWeb3Session implementation
    QString sessionId() const override { return m_topic; }
    QString peerHost() const override { return m_peerMetadata.url; }
    QString peerOrigin() const override { return m_peerMetadata.url; }
    
    SessionState state() const override { return m_state; }
    QDateTime connectedAt() const override { return m_connectedAt; }
    
    QStringList approvedChains() const override {
        return m_namespaces["cellframe"].chains;
    }
    QStringList approvedAccounts() const override {
        return m_namespaces["cellframe"].accounts;
    }
    QStringList approvedMethods() const override {
        return m_namespaces["cellframe"].methods;
    }
    
    // WalletConnect specific
    QString topic() const { return m_topic; }
    void disconnect();
    void updateNamespaces(const QMap<QString, SessionNamespace>& ns);
    
private:
    QString m_topic;
    PeerMetadata m_peerMetadata;
    SessionState m_state;
    QDateTime m_connectedAt;
    QMap<QString, SessionNamespace> m_namespaces;
};
```

### Session Persistence

WalletConnect sessions persist via Sign Client:

```cpp
void WcProtocol::restoreSessions()
{
    // Sign Client stores sessions internally
    auto sessions = m_signClient->getActiveSessions();
    
    for (const auto& wcSession : sessions) {
        auto session = new WcSession(wcSession, this);
        m_sessions[session->topic()] = session;
        emit sessionCreated(session);
    }
}
```

## iOS Bridge (Special Case)

For iOS WKWebView, direct localhost access is blocked. A native bridge is used:

### Architecture

```
┌─────────────────┐
│    WKWebView    │
│  (JavaScript)   │
└────────┬────────┘
         │ WKScriptMessageHandler
         ▼
┌─────────────────┐
│   iOS Bridge    │
│   (Native ObjC) │
└────────┬────────┘
         │ Direct call
         ▼
┌─────────────────┐
│  HttpProtocol   │
│   (in-memory)   │
└─────────────────┘
```

### JavaScript Polyfill

```javascript
// CellframeBridge.js - Injected into WKWebView
window.cellframeBridge = {
    requestId: 0,
    pendingRequests: {},
    
    fetch: async function(url, options) {
        if (url.includes('localhost:8045')) {
            return this.nativeFetch(options);
        }
        return window.originalFetch(url, options);
    },
    
    nativeFetch: function(options) {
        return new Promise((resolve, reject) => {
            const id = ++this.requestId;
            this.pendingRequests[id] = {resolve, reject};
            
            window.webkit.messageHandlers.cellframe.postMessage({
                id: id,
                body: options.body
            });
        });
    },
    
    handleResponse: function(id, response) {
        const pending = this.pendingRequests[id];
        if (pending) {
            delete this.pendingRequests[id];
            pending.resolve(new Response(JSON.stringify(response)));
        }
    }
};

// Override fetch
window.originalFetch = window.fetch;
window.fetch = cellframeBridge.fetch.bind(cellframeBridge);
```

### Native Bridge Handler

```objc
// IOSWebViewBridge.mm
@interface CellframeBridgeHandler : NSObject <WKScriptMessageHandler>
@end

@implementation CellframeBridgeHandler

- (void)userContentController:(WKUserContentController*)controller
      didReceiveScriptMessage:(WKScriptMessage*)message
{
    NSDictionary* data = message.body;
    NSNumber* requestId = data[@"id"];
    NSString* body = data[@"body"];
    
    // Route to HttpProtocol
    QVariant result = IOSBridgeIntegration::processRequest(
        QString::fromNSString(body));
    
    // Send response back to JavaScript
    NSString* js = [NSString stringWithFormat:
        @"cellframeBridge.handleResponse(%@, %@)",
        requestId, resultToJson(result)];
    
    [message.webView evaluateJavaScript:js completionHandler:nil];
}

@end
```

## Protocol Comparison

| Feature | HTTP | WalletConnect |
|---------|------|---------------|
| Connection | Local only | Remote |
| Encryption | None (localhost) | E2E |
| Session persistence | Per origin | Full |
| Mobile support | No | Yes |
| QR pairing | No | Yes |
| Multiple devices | No | Yes |
| Latency | Low | Higher |

## See Also

- [40-Web3-Overview.md](40-Web3-Overview.md) - Web3 architecture
- [41-Web3-Methods.md](41-Web3-Methods.md) - Method definition
- [12-Session-Persistence.md](12-Session-Persistence.md) - Session storage
