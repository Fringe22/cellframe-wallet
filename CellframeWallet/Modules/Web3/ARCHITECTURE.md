# Web3 Module Architecture

> **📊 Визуальная архитектура:** [WEB3_ARCHITECTURE.md](./WEB3_ARCHITECTURE.md) - подробные Mermaid диаграммы для презентаций

## Overview

Web3 модуль обеспечивает взаимодействие dApp с кошельком через различные протоколы.
Архитектура построена на принципе разделения ответственностей:

- **DapModuleWeb3** - QML facade, ничего не знает о деталях протоколов
- **IWeb3Protocol** - интерфейс протокола (WalletConnect, HTTP)
- **IWeb3Session** - интерфейс сессии (унифицированный для всех протоколов)
- **Web3Dispatcher** - роутинг запросов к методам
- **Web3Method** - базовый класс для всех web3 методов

## Directory Structure

```
Web3/
├── Core/
│   ├── DapModuleWeb3.h/cpp      # QML Facade - только UI API
│   ├── Web3Dispatcher.h/cpp      # Request routing
│   └── Web3Types.h               # Common types
├── Protocol/
│   ├── IWeb3Protocol.h           # Protocol interface
│   ├── IWeb3Session.h            # Session interface  
│   ├── WalletConnect/
│   │   ├── WcProtocol.h/cpp      # ALL WalletConnect logic
│   │   ├── WcSession.h/cpp       # WC session (keys, encryption)
│   │   ├── WcTransport.h/cpp     # WebSocket to relay
│   │   └── WcCrypto.h/cpp        # X25519, ChaCha20 (OpenSSL)
│   └── HTTP/
│       ├── HttpProtocol.h/cpp    # HTTP protocol
│       └── HttpSession.h/cpp     # HTTP session
├── Methods/
│   ├── Web3Method.h/cpp          # Base class + Registry
│   ├── GetWalletsMethod.h        # cellframe_getWallets
│   ├── GetNetworksMethod.h       # cellframe_getNetworks
│   ├── SendTransactionMethod.h   # cellframe_sendTransaction
│   └── ...                       # Other methods
└── CMakeLists.txt
```

## Key Interfaces

### IWeb3Protocol

```cpp
class IWeb3Protocol : public QObject {
    Q_OBJECT
public:
    virtual QString protocolId() const = 0;  // "walletconnect" | "http"
    
    // Lifecycle
    virtual void start() = 0;
    virtual void stop() = 0;
    virtual bool isRunning() const = 0;
    
    // Response (called by module after request processing)
    virtual void sendResponse(const QString& sessionId, const QString& requestId, 
                              const QJsonValue& result) = 0;
    virtual void sendError(const QString& sessionId, const QString& requestId, 
                           int code, const QString& message) = 0;
    
    // Session management
    virtual QList<IWeb3Session*> activeSessions() const = 0;
    virtual void disconnectSession(const QString& sessionId) = 0;
    
    // Pairing (WC: QR scan, HTTP: client calls connect)
    virtual bool canInitiatePairing() const { return false; }
    virtual bool initiatePairing(const QString& data) { return false; }
    
    // Pending approvals
    virtual QVariantList pendingProposals() const { return {}; }
    virtual void approveProposal(const QString& proposalId, const QVariantMap& params) {}
    virtual void rejectProposal(const QString& proposalId, const QString& reason) {}
    
signals:
    void sessionEstablished(IWeb3Session* session);
    void sessionClosed(const QString& sessionId, const QString& reason);
    void requestReceived(IWeb3Session* session, const QString& requestId,
                         const QString& method, const QJsonObject& params);
    void proposalReceived(const QVariantMap& info);
    void error(const QString& error);
};
```

### IWeb3Session

```cpp
class IWeb3Session : public QObject {
    Q_OBJECT
public:
    virtual QString sessionId() const = 0;
    virtual QString protocolId() const = 0;  // which protocol owns this
    virtual QString peerName() const = 0;
    virtual QString peerUrl() const = 0;
    virtual QString peerIcon() const = 0;
    virtual bool isActive() const = 0;
    virtual QDateTime connectedAt() const = 0;
    virtual QVariantMap toVariantMap() const = 0;
};
```

### DapModuleWeb3 (QML Facade)

```cpp
class DapModuleWeb3 : public DapAbstractModule {
    // Protocols
    QList<IWeb3Protocol*> m_protocols;
    WcProtocol* m_wcProtocol;  // for WC-specific QML API
    
    // Dispatcher
    Web3Dispatcher* m_dispatcher;
    
    // ==================== Unified API ====================
    Q_PROPERTY(QVariantList activeSessions READ activeSessions NOTIFY sessionsChanged)
    Q_PROPERTY(QStringList availableMethods READ availableMethods CONSTANT)
    
    Q_INVOKABLE void approveRequest(const QString& requestId);
    Q_INVOKABLE void rejectRequest(const QString& requestId, const QString& reason);
    Q_INVOKABLE void disconnectSession(const QString& sessionId);
    
    // ==================== WalletConnect-specific (delegates) ====================
    Q_INVOKABLE bool wcPair(const QString& uri);
    Q_INVOKABLE void wcApproveProposal(qint64 id, const QStringList& wallets);
    Q_INVOKABLE void wcRejectProposal(qint64 id, const QString& reason);
    Q_INVOKABLE QVariantList wcPendingProposals();
    
signals:
    void sessionsChanged();
    void approvalRequired(const QString& requestId, const QString& method,
                          const QJsonObject& params, const QString& sessionInfo);
    void requestCompleted(const QString& requestId, bool success, const QVariant& result);
    void wcProposalReceived(const QVariantMap& info);
    void wcSessionEstablished(const QVariantMap& info);
    void wcSessionDisconnected(const QString& reason);
    void errorOccurred(const QString& error);
};
```

## Data Flow

### 1. WalletConnect Pairing

```
User scans QR
    │
    ▼
DapModuleWeb3.wcPair(uri)
    │
    ▼
WcProtocol.initiatePairing(uri)
    │ - парсит URI
    │ - сохраняет pairing key
    │ - подписывается на topic
    │
    ▼
WcProtocol receives wc_sessionPropose
    │ - парсит proposer metadata
    │ - сохраняет proposal
    │
    ▼
emit proposalReceived(info)
    │
    ▼
DapModuleWeb3 -> GUI показывает approval dialog
    │
    ▼
User approves -> DapModuleWeb3.wcApproveProposal(id, wallets)
    │
    ▼
WcProtocol.approveProposal()
    │ - derive session key (X25519 DH)
    │ - build namespaces
    │ - send propose response
    │ - send session settle
    │
    ▼
emit sessionEstablished(session)
    │
    ▼
DapModuleWeb3 добавляет в список активных сессий
```

### 2. Request Processing (unified for all protocols)

```
Protocol receives request
    │
    ▼
emit requestReceived(session, requestId, method, params)
    │
    ▼
DapModuleWeb3.onRequestReceived()
    │
    ▼
Web3Dispatcher.dispatch(context)
    │
    ├─── [requiresApproval?] ──► emit approvalRequired() ──► GUI
    │                                                          │
    │                                    User approves ◄───────┘
    │                                         │
    │◄────────────────────────────────────────┘
    │
    ▼
Web3MethodRegistry.findMethod(name)
    │
    ▼
method->execute(params, callbacks)
    │
    ▼
Protocol.sendResponse(sessionId, requestId, result)
```

### 3. HTTP Protocol Flow

```
Client connects to HTTP server
    │
    ▼
HttpProtocol receives /connect request
    │
    ├─── [requiresApproval?] ──► emit proposalReceived()
    │                                  │
    │          User approves ◄─────────┘
    │                │
    │◄───────────────┘
    │
    ▼
emit sessionEstablished(httpSession)
    │
    ▼
Client sends method request
    │
    ▼
HttpProtocol.onRequest()
    │
    ▼
emit requestReceived(session, requestId, method, params)
    │
    ▼
... same as WalletConnect from here ...
```

## Protocol Responsibilities

### WcProtocol

- WebSocket connection to WalletConnect relay
- WC protocol messages: wc_sessionPropose, wc_sessionSettle, wc_sessionRequest, wc_sessionDelete
- Key exchange (X25519), encryption (ChaCha20-Poly1305)
- Session persistence (save/load)
- Manages WcSession and WcTransport internally

### HttpProtocol

- HTTP server for legacy web3 API
- Simple token-based sessions
- No encryption (local only)
- Manages HttpSession internally

## Adding New Protocol

1. Implement `IWeb3Protocol` interface
2. Implement `IWeb3Session` for your session type
3. Register protocol in `DapModuleWeb3` constructor
4. Connect signals to unified handlers

## Adding New Method

1. Create header in `Methods/` extending `Web3Method`
2. Override: `methodName()`, `commandClass()`, `requiresApproval()`, etc.
3. Add `REGISTER_WEB3_METHOD(ClassName)` macro
4. Method auto-registers at startup

Example:
```cpp
class GetBalanceMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getBalance"; }
    QString commandClass() const override { return "DapGetBalanceWalletsCommand"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
};
REGISTER_WEB3_METHOD(GetBalanceMethod)
```
