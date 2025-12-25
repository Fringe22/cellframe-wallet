# Web3 Module Architecture - Cellframe Wallet

## 1. Обзор

Web3 модуль обеспечивает интеграцию Cellframe Wallet с децентрализованными приложениями (dApps) через два протокола:
- **WalletConnect v2** - через WebSocket relay сервер
- **HTTP API** - через локальный TCP сервер (legacy + iOS bridge)

Модуль следует принципам:
- **Protocol Abstraction** - единый интерфейс для разных транспортов
- **Declarative Method Definition** - методы определяются декларативно через систему ParamDef
- **Unified Execution** - общий путь исполнения через AppCommandDispatcher
- **Session Persistence** - сессии сохраняются и восстанавливаются при перезапуске

---

## 2. Архитектура высокого уровня

```
+==============================================================================+
|                              EXTERNAL WORLD                                   |
+==============================================================================+
|                                                                              |
|   +----------------+     +----------------------+     +-------------------+  |
|   |    dApp        |     |  WalletConnect       |     |   Cellframe      |  |
|   |  (Browser)     |     |  Relay Server        |     |     Node         |  |
|   +-------+--------+     +----------+-----------+     +--------+----------+  |
|           |                         |                          |             |
|           | HTTP                    | WebSocket                | CLI/RPC    |
|           | localhost:8045          | wss://relay...           |            |
+===========|=========================|==========================|=============+
            |                         |                          |
            v                         v                          v
+==============================================================================+
|                           TRANSPORT LAYER                                    |
+==============================================================================+
|                                                                              |
|   +-------------------+     +---------------------+                          |
|   | DapWebServer      |     |    WcTransport      |                          |
|   | Controller        |     |  (DapWsClient)      |                          |
|   | (TCP Server)      |     |                     |                          |
|   +--------+----------+     +----------+----------+                          |
|            |                           |                                     |
|            | onTcpClientRequest        | onTransportMessage                  |
|            v                           v                                     |
+==============================================================================+
|                           PROTOCOL LAYER                                     |
+==============================================================================+
|                                                                              |
|   +-------------------+     +---------------------+                          |
|   |   HttpProtocol    |     |    WcProtocol       |                          |
|   |                   |     |                     |                          |
|   | - Token sessions  |     | - Crypto (X25519,   |                          |
|   | - Blocklist       |     |   ChaCha20)         |                          |
|   | - iOS Bridge      |     | - JWT Auth          |                          |
|   +--------+----------+     +----------+----------+                          |
|            |                           |                                     |
|            |   IWeb3Protocol           |                                     |
|            +-------------+-------------+                                     |
|                          |                                                   |
|                          v                                                   |
+==============================================================================+
|                            CORE LAYER                                        |
+==============================================================================+
|                                                                              |
|   +----------------------------------------------------------------------+   |
|   |                        DapModuleWeb3                                 |   |
|   |                      (QML Facade)                                    |   |
|   |                                                                      |   |
|   |  - Protocol lifecycle management                                     |   |
|   |  - Session management                                                |   |
|   |  - Proposal handling                                                 |   |
|   |  - QML property/signal bindings                                      |   |
|   +-----------------------------------+----------------------------------+   |
|                                       |                                      |
|                                       v                                      |
|   +----------------------------------------------------------------------+   |
|   |                        Web3Dispatcher                                |   |
|   |                                                                      |   |
|   |  - Request routing                                                   |   |
|   |  - Direct method execution                                           |   |
|   |  - Command method delegation                                         |   |
|   |  - Quota checking                                                    |   |
|   +-----------------------------------+----------------------------------+   |
|                                       |                                      |
|                 +---------------------+---------------------+                 |
|                 |                                           |                 |
|                 v                                           v                 |
|   +---------------------------+           +----------------------------------+|
|   |   Direct Methods          |           |   Command-based Methods          ||
|   |   (execute() inline)      |           |   (via AppCommandDispatcher)     ||
|   |                           |           |                                  ||
|   | - ping                    |           | - cellframe_getWallets           ||
|   | - getMethods              |           | - cellframe_sendTransaction      ||
|   | - connect/disconnect      |           | - cellframe_stake                ||
|   | - checkMethodPermission   |           | - ... (40+ методов)              ||
|   +---------------------------+           +----------------------------------+|
|                                                                              |
+==============================================================================+
|                          EXECUTION LAYER                                     |
+==============================================================================+
|                                                                              |
|   +----------------------------------------------------------------------+   |
|   |                     AppCommandDispatcher                             |   |
|   |                                                                      |   |
|   | - Command routing                                                    |   |
|   | - Session permissions                                                |   |
|   | - Quota enforcement                                                  |   |
|   | - Transaction queue                                                  |   |
|   +-----------------------------------+----------------------------------+   |
|                                       |                                      |
|                                       v                                      |
|   +----------------------------------------------------------------------+   |
|   |                        DapTaskRunner                                 |   |
|   |                                                                      |   |
|   | - Async command execution                                            |   |
|   | - Worker management                                                  |   |
|   +-----------------------------------+----------------------------------+   |
|                                       |                                      |
|                                       v                                      |
|   +----------------------------------------------------------------------+   |
|   |                     DapAbstractCommand                               |   |
|   |                                                                      |   |
|   | - DapGetListWalletManager                                            |   |
|   | - DapTxCreate                                                        |   |
|   | - DapStakeCommand                                                    |   |
|   | - ...                                                                |   |
|   +----------------------------------------------------------------------+   |
|                                                                              |
+==============================================================================+
|                            DATA LAYER                                        |
+==============================================================================+
|                                                                              |
|   +-------------------+     +---------------------+     +------------------+ |
|   |  DapDataManager   |     |  DapWalletsManager  |     |  NetworkManager  | |
|   +-------------------+     +---------------------+     +------------------+ |
|                                                                              |
+==============================================================================+
```

---

## 3. Иерархия классов

```
                          +-------------------+
                          | DapAbstractModule |
                          +---------+---------+
                                    |
                                    | inherits
                                    v
                          +-------------------+
                          |   DapModuleWeb3   |
                          |   (QML Facade)    |
                          +---------+---------+
                                    |
           +------------------------+------------------------+
           |                        |                        |
           | owns                   | owns                   | owns
           v                        v                        v
+-------------------+    +-------------------+    +-------------------+
|  Web3Dispatcher   |    |  HttpProtocol     |    |   WcProtocol      |
+-------------------+    +--------+----------+    +--------+----------+
                                  |                        |
                                  | implements             | implements
                                  v                        v
                         +--------------------+
                         |   IWeb3Protocol    |
                         |    (interface)     |
                         +--------------------+
                         | + protocolId()     |
                         | + start()/stop()   |
                         | + sendResponse()   |
                         | + activeSessions() |
                         | + approveProposal()|
                         +--------------------+

+-------------------+    +-------------------+    +-------------------+
|   HttpSession     |    |    WcSession      |    | Web3Execution     |
|                   |    |                   |    | Session           |
+--------+----------+    +--------+----------+    +--------+----------+
         |                        |                        |
         | implements             | implements             | implements
         v                        v                        v
+--------------------+   +--------------------+   +--------------------+
|   IWeb3Session     |   |  IExecutionSession |   |  (adapter pattern) |
|    (interface)     |   |    (interface)     |   +--------------------+
+--------------------+   +--------------------+
| + sessionId()      |   | + source()         |
| + peerName()       |   | + canExecuteCmd()  |
| + isActive()       |   | + allowedNetworks()|
| + toVariantMap()   |   | + checkQuotas()    |
+--------------------+   +--------------------+
```

---

## 4. Компоненты Core Layer

### 4.1 DapModuleWeb3 (QML Facade)

**Файлы:** `Core/DapModuleWeb3.h`, `Core/DapModuleWeb3.cpp`

**Назначение:** Единая точка входа для QML, управление протоколами и сессиями.

```
+------------------------------------------------------------------+
|                        DapModuleWeb3                             |
+------------------------------------------------------------------+
|                                                                  |
| QML Properties (read-only):                                      |
|   - activeSessions: QVariantList                                 |
|   - activeSessionCount: int                                      |
|   - availableMethods: QStringList                                |
|   - registeredProtocols: QStringList                             |
|   - protocolsStatus: QVariantMap                                 |
|                                                                  |
| Q_INVOKABLE Methods:                                             |
|   - initiatePairing(protocolId, data) -> bool                    |
|   - reconnectProtocol(protocolId)                                |
|   - disconnectSession(sessionId)                                 |
|   - approveProposal(proposalId, userParams)                      |
|   - rejectProposal(proposalId, reason)                           |
|   - approveDirectMethod(requestId)                               |
|   - rejectDirectMethod(requestId, reason)                        |
|   - handleDeepLinkUri(uri)                                       |
|   - getAvailableWallets() -> QStringList                         |
|   - getAvailableNetworks() -> QStringList                        |
|                                                                  |
| Signals (to QML):                                                |
|   - sessionsChanged()                                            |
|   - protocolsStatusChanged()                                     |
|   - proposalReceived(proposalInfo)                               |
|   - sessionEstablished(sessionInfo)                              |
|   - sessionDisconnected(sessionId, reason)                       |
|   - directMethodApprovalRequired(requestId)                      |
|   - requestCompleted(requestId, success, result)                 |
|   - errorOccurred(error)                                         |
|   - deepLinkReceived(uri)                                        |
|                                                                  |
+------------------------------------------------------------------+
| Private Members:                                                 |
|   - m_dispatcher: Web3Dispatcher*                                |
|   - m_protocolsMap: QMap<QString, IWeb3Protocol*>                |
|   - m_pendingProposals: QMap<QString, QVariantMap>               |
|   - m_requestContexts: QMap<QString, RequestContext>             |
+------------------------------------------------------------------+
```

**Особенности:**
- Работает ТОЛЬКО через интерфейсы IWeb3Protocol и IWeb3Session
- Не знает о конкретных реализациях протоколов
- Новые протоколы добавляются без изменения этого класса

### 4.2 Web3Dispatcher

**Файлы:** `Core/Web3Dispatcher.h`, `Core/Web3Dispatcher.cpp`

**Назначение:** Маршрутизация запросов к методам, проверка квот, управление approvals.

```
                         +-------------------+
                         |  Web3Dispatcher   |
                         +-------------------+
                                  |
                                  | dispatch(ctx)
                                  v
                    +-------------+-------------+
                    |                           |
          +---------v---------+      +----------v----------+
          | Direct Methods?   |      | Command Methods     |
          | handlesExecution  |      | (via AppCommand     |
          | Directly() = true |      |  Dispatcher)        |
          +-------------------+      +---------------------+
                    |                           |
       +------------+------------+              |
       |            |            |              |
       v            v            v              v
   +------+    +--------+  +--------+    +-------------+
   | ping |    |getMeth.|  |connect |    |DapGetList   |
   +------+    +--------+  +--------+    |WalletManager|
                                         +-------------+
```

**Flow для Direct Methods:**
```
1. dispatch(ctx) called
2. findMethod(name) in Web3MethodRegistry
3. Check handlesExecutionDirectly() == true
4. checkMethodPermission() via quota system
5. If AutoApproved -> execute() immediately
6. If ApprovalRequired -> store in m_pendingDirectApprovals
                       -> emit directMethodApprovalRequired
7. User approves -> approveDirectMethod(requestId)
8. execute() called
```

**Flow для Command Methods:**
```
1. dispatch(ctx) called
2. findMethod(name) in Web3MethodRegistry
3. Check handlesExecutionDirectly() == false
4. method->preprocessRequest(params)
5. Get/Create Web3ExecutionSession adapter
6. Create CommandRequest for AppCommandDispatcher
7. AppCommandDispatcher->dispatch(request)
8. Result -> method->postprocessResponse(result)
9. ctx.onResponse(jsonResult)
```

### 4.3 Web3Method

**Файлы:** `Core/Web3Method.h`, `Core/Web3Method.cpp`

**Назначение:** Базовый класс для всех Web3 методов с декларативным определением параметров.

```
+------------------------------------------------------------------+
|                         Web3Method                               |
+------------------------------------------------------------------+
|                                                                  |
| Metadata (abstract):                                             |
|   + methodName() -> QString         // "cellframe_getWallets"    |
|   + methodAliases() -> QStringList  // ["GetWallets"]            |
|   + description() -> QString        // Human-readable            |
|   + category() -> QString           // "wallet", "transaction"   |
|   + requiresApproval() -> bool      // User confirmation needed? |
|   + handlesExecutionDirectly() -> bool // Direct or via command? |
|   + commandClass() -> QString       // "DapGetListWalletManager" |
|                                                                  |
| Declarative API:                                                 |
|   + parameters() -> ParamList       // Declare params            |
|   + paramsSchema() -> QJsonObject   // Auto-generated JSON Schema|
|                                                                  |
| Processing:                                                      |
|   + preprocessRequest(params, &error) -> QVariantMap             |
|   + postprocessResponse(result) -> QJsonValue                    |
|   + execute(params, session, onResult, onError)                  |
|                                                                  |
| Static Access:                                                   |
|   + setWeb3Module(module) / web3Module()                         |
|   + setWeb3Dispatcher(dispatcher) / web3Dispatcher()             |
|                                                                  |
+------------------------------------------------------------------+
```

**Пример декларации метода:**
```cpp
class GetWalletDataMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWalletData"; }
    QStringList methodAliases() const override { return {"GetDataWallet"}; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetWalletInfoCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .internalKey(Dap::KeysParam::WALLET_NAME)
                .description("Wallet name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetWalletDataMethod)
```

### 4.4 Web3MethodRegistry

**Назначение:** Singleton для регистрации и поиска методов.

```
+---------------------------------------------------------------+
|                    Web3MethodRegistry                         |
|                      (Singleton)                              |
+---------------------------------------------------------------+
|                                                               |
| Storage:                                                      |
|   - m_methods: map<QString, unique_ptr<Web3Method>>           |
|   - m_aliases: map<QString, QString>  // alias -> canonical   |
|                                                               |
| Methods:                                                      |
|   + instance() -> Web3MethodRegistry* (static)                |
|   + registerMethod(unique_ptr<Web3Method>)                    |
|   + findMethod(name) -> Web3Method*                           |
|   + resolveAlias(alias) -> QString                            |
|   + getMethodNames() -> QStringList                           |
|   + getAllMethods() -> QList<Web3Method*>                     |
|   + getMethodsByCategory(category) -> QList<Web3Method*>      |
|                                                               |
+---------------------------------------------------------------+

Auto-registration via macro:
  REGISTER_WEB3_METHOD(ClassName)
  -> Creates static Web3MethodRegistrar<ClassName>
  -> Calls registry->registerMethod() at program startup
```

---

## 5. Protocol Layer

### 5.1 IWeb3Protocol Interface

**Файл:** `Core/IWeb3Protocol.h`

```
+------------------------------------------------------------------+
|                       IWeb3Protocol                              |
|                       (Interface)                                |
+------------------------------------------------------------------+
|                                                                  |
| Identity:                                                        |
|   + protocolId() -> QString        // "walletconnect", "http"    |
|   + protocolName() -> QString      // "WalletConnect", "HTTP API"|
|                                                                  |
| Lifecycle:                                                       |
|   + start()                                                      |
|   + stop()                                                       |
|   + isRunning() -> bool                                          |
|                                                                  |
| Capabilities:                                                    |
|   + hasRelayConnection() -> bool   // WC=true, HTTP=false        |
|   + isRelayConnected() -> bool                                   |
|   + supportsMultipleSessions() -> bool                           |
|   + canInitiatePairing() -> bool   // WC=true (QR), HTTP=false   |
|                                                                  |
| Configuration:                                                   |
|   + setProtocolConfig(config)                                    |
|   + setAvailableNetworks(networks)                               |
|   + setAvailableWallets(wallets)                                 |
|   + setAddressGetter(getter)                                     |
|                                                                  |
| Response:                                                        |
|   + sendResponse(sessionId, requestId, result)                   |
|   + sendError(sessionId, requestId, code, message)               |
|                                                                  |
| Session Management:                                              |
|   + activeSessions() -> QList<IWeb3Session*>                     |
|   + findSession(sessionId) -> IWeb3Session*                      |
|   + disconnectSession(sessionId)                                 |
|   + anonymousSession() -> IWeb3Session*                          |
|                                                                  |
| Pairing:                                                         |
|   + initiatePairing(data) -> bool                                |
|   + pendingProposals() -> QVariantList                           |
|   + approveProposal(proposalId, params)                          |
|   + rejectProposal(proposalId, reason)                           |
|                                                                  |
| Signals:                                                         |
|   ~ sessionEstablished(IWeb3Session*)                            |
|   ~ sessionClosed(sessionId, reason)                             |
|   ~ requestReceived(session, requestId, method, params)          |
|   ~ proposalReceived(proposalInfo)                               |
|   ~ error(errorMessage)                                          |
|   ~ statusChanged()                                              |
|   ~ relayStatusChanged()                                         |
|                                                                  |
+------------------------------------------------------------------+
```

### 5.2 HttpProtocol

**Файлы:** `Protocol/HTTP/HttpProtocol.h`, `Protocol/HTTP/HttpProtocol.cpp`

```
+------------------------------------------------------------------+
|                        HttpProtocol                              |
|                    implements IWeb3Protocol                      |
+------------------------------------------------------------------+
|                                                                  |
| Configuration:                                                   |
|   - m_port: int (default 8045)                                   |
|   - m_blockList: QStringList                                     |
|   - m_disabledCommands: QSet<QString>                            |
|   - m_nodeMode: QString                                          |
|                                                                  |
| Sessions:                                                        |
|   - m_sessions: QMap<QString, HttpSession*>                      |
|   - m_validTokens: QSet<QString>                                 |
|   - m_anonymousSession: HttpSession*                             |
|                                                                  |
| Proposals:                                                       |
|   - m_pendingProposals: QMap<QString, ConnectionProposal>        |
|                                                                  |
| Transport:                                                       |
|   - m_tcpServer: DapWebServerController*                         |
|                                                                  |
| iOS Bridge:                                                      |
|   - m_bridgeRequestMap: QMap<int, int>  // socketId -> bridgeId  |
|                                                                  |
+------------------------------------------------------------------+
|                                                                  |
| Request Flow:                                                    |
|                                                                  |
|   1. TCP Server receives: GET /?method=Connect&...               |
|   2. parseHttpRequest() -> HttpRequest struct                    |
|   3. Check blocklist (isBlocked())                               |
|   4. Route:                                                      |
|      - "Connect" -> handleConnectCommand() -> proposal           |
|      - Other -> handleMethodCommand() -> emit requestReceived    |
|   5. Response via sendHttpResponse()                             |
|                                                                  |
+------------------------------------------------------------------+
```

**Legacy HTTP Format:**
```
Request:
  GET /?method=GetWallets&id=abc123&param1=value1 HTTP/1.1
  Host: localhost:8045
  Origin: http://mydapp.com

Response:
  {"status": "ok", "data": {...}}
  или
  {"status": "bad", "errorMsg": "..."}
```

**Connect Flow:**
```
+--------+          +-------------+         +-----------+
|  dApp  |          | HttpProtocol|         |    QML    |
+---+----+          +------+------+         +-----+-----+
    |                      |                      |
    | GET /?method=Connect |                      |
    |--------------------->|                      |
    |                      |                      |
    |                      | Create proposal      |
    |                      |                      |
    |                      | proposalReceived()   |
    |                      |--------------------->|
    |                      |                      |
    |                      |  Show popup to user  |
    |                      |                      |
    |                      | approveProposal()    |
    |                      |<---------------------|
    |                      |                      |
    | {"status":"ok",      |                      |
    |  "data":{"id":"..."}}|                      |
    |<---------------------|                      |
    |                      |                      |
    |  sessionEstablished()|                      |
    |                      |--------------------->|
    |                      |                      |
```

### 5.3 WcProtocol (WalletConnect v2)

**Файлы:** `Protocol/WalletConnect/WcProtocol.h`, `Protocol/WalletConnect/WcProtocol.cpp`

```
+------------------------------------------------------------------+
|                         WcProtocol                               |
|                    implements IWeb3Protocol                      |
+------------------------------------------------------------------+
|                                                                  |
| Configuration:                                                   |
|   - m_projectId: QString (WalletConnect project ID)              |
|                                                                  |
| Transport:                                                       |
|   - m_transport: WcTransport* (WebSocket client)                 |
|                                                                  |
| Sessions:                                                        |
|   - m_session: WcSession* (current active session)               |
|   - m_anonymousSession: WcSession*                               |
|                                                                  |
| Proposals:                                                       |
|   - m_pendingProposals: QMap<qint64, Proposal>                   |
|                                                                  |
| Constants:                                                       |
|   - CELLFRAME_NAMESPACE = "cellframe"                            |
|   - RELAY_PROTOCOL = "irn"                                       |
|   - PAIRING_TIMEOUT_MS = 10000                                   |
|                                                                  |
+------------------------------------------------------------------+
```

**WalletConnect Flow:**
```
+------+     +---------+    +----------+    +-------+     +------+
| dApp |     | WC Relay|    |WcTransport|   |WcProto|     | QML  |
+--+---+     +----+----+    +----+-----+    +---+---+     +--+---+
   |              |              |              |            |
   | Generate URI |              |              |            |
   |              |              |              |            |
   | Show QR code |              |              |            |
   |              |              |              |            |
   |              |              |              | User scans |
   |              |              |              |<-----------|
   |              |              |              |            |
   |              |              | subscribe()  |            |
   |              |<-------------|<-------------|            |
   |              |              |              |            |
   | session_propose             |              |            |
   |------------->|------------->|------------->|            |
   |              |              |              |            |
   |              |              |              | proposalReceived()
   |              |              |              |----------->|
   |              |              |              |            |
   |              |              |              | User approves
   |              |              |              |<-----------|
   |              |              |              |            |
   |              |              |              | deriveSessionKey()
   |              |              |              | (X25519 DH)
   |              |              |              |            |
   |              | session_settle             |            |
   |<-------------|<-------------|<------------|            |
   |              |              |              |            |
   |              |              |              | sessionEstablished()
   |              |              |              |----------->|
   |              |              |              |            |
```

### 5.4 WcSession

**Файлы:** `Protocol/WalletConnect/WcSession.h`, `Protocol/WalletConnect/WcSession.cpp`

```
+------------------------------------------------------------------+
|                          WcSession                               |
|                    implements IWeb3Session                       |
+------------------------------------------------------------------+
|                                                                  |
| Topics:                                                          |
|   - m_topic: QString          // Session topic (64 hex chars)    |
|   - m_pairingTopic: QString   // Pairing topic (from URI)        |
|                                                                  |
| Cryptography:                                                    |
|   - m_keyPair: X25519KeyPair  // Our key pair                    |
|   - m_pairingKeys: QHash<topic, symKey>                          |
|   - m_sessionSymKey: QByteArray (32 bytes)                       |
|                                                                  |
| Peer Info:                                                       |
|   - m_peerMetadata: PeerMetadata                                 |
|     + name: QString                                              |
|     + description: QString                                       |
|     + url: QString                                               |
|     + icons: QStringList                                         |
|   - m_controller: QString                                        |
|                                                                  |
| Namespaces:                                                      |
|   - m_namespaces: QHash<QString, Namespace>                      |
|     + chains: QStringList      // ["cellframe:Backbone"]         |
|     + methods: QStringList     // ["cellframe_getWallets", ...]  |
|     + events: QStringList                                        |
|     + accounts: QStringList    // CAIP-10 format                 |
|                                                                  |
| Timing:                                                          |
|   - m_connectedAt: QDateTime                                     |
|   - m_expiry: QDateTime                                          |
|                                                                  |
| Crypto Methods:                                                  |
|   + generateKeyPair()                                            |
|   + publicKeyHex() -> QString                                    |
|   + deriveSessionKey(peerPubKey) -> QString (sessionTopic)       |
|   + setPairingKey(topic, symKey)                                 |
|   + symKeyForTopic(topic) -> QByteArray                          |
|   + encrypt(topic, plaintext) -> QByteArray                      |
|   + decrypt(topic, ciphertext) -> QByteArray                     |
|                                                                  |
+------------------------------------------------------------------+
```

### 5.5 WcTransport

**Файлы:** `Protocol/WalletConnect/WcTransport.h`, `Protocol/WalletConnect/WcTransport.cpp`

```
+------------------------------------------------------------------+
|                         WcTransport                              |
|                   extends DapWsClient                            |
+------------------------------------------------------------------+
|                                                                  |
| Configuration:                                                   |
|   - m_projectId: QString                                         |
|   - RELAY_URL = "wss://relay.walletconnect.org"                  |
|                                                                  |
| Authentication:                                                  |
|   - m_authKeyPair: Ed25519KeyPair  // For JWT signing            |
|                                                                  |
| Subscriptions:                                                   |
|   - m_subscriptions: QSet<QString>                               |
|   - m_pendingSubscriptions: QHash<requestId, topic>              |
|                                                                  |
| Methods:                                                         |
|   + subscribe(topic)                                             |
|   + unsubscribe(topic)                                           |
|   + publish(topic, message, tag)                                 |
|                                                                  |
| Signals:                                                         |
|   ~ topicSubscribed(topic)                                       |
|   ~ messageReceived(topic, message)                              |
|   ~ error(errorMessage)                                          |
|                                                                  |
+------------------------------------------------------------------+

Connection URL with JWT:
  wss://relay.walletconnect.org?auth=<JWT>&projectId=<projectId>

JWT Header: {"alg": "EdDSA", "typ": "JWT"}
JWT Payload: {
  "iss": "did:key:z6Mk...",  // Ed25519 public key
  "aud": "wss://relay.walletconnect.org",
  "iat": <timestamp>,
  "exp": <timestamp + 1 day>
}
```

---

## 6. Криптография WalletConnect

```
+========================================================================+
|                    WalletConnect Cryptography Flow                     |
+========================================================================+

1. PAIRING (from URI)
   +------------------+
   | wc:topic@2?      |     +------------------+
   | symKey=abc...    | --> | Pairing SymKey   |  (32 bytes from URI)
   | relay-protocol=  |     +------------------+
   | irn              |     | Pairing Topic    |  (from URI path)
   +------------------+     +------------------+

2. KEY EXCHANGE (X25519)
   +------------------+     +------------------+
   | Wallet KeyPair   |     | dApp Public Key  |
   | (X25519)         |     | (from proposal)  |
   +--------+---------+     +--------+---------+
            |                        |
            +----------+-------------+
                       |
                       v
              +------------------+
              | X25519 DH        |
              +--------+---------+
                       |
                       v
              +------------------+
              | Shared Secret    |  (32 bytes)
              +--------+---------+
                       |
                       v
              +------------------+
              | HKDF-SHA256      |
              +--------+---------+
                       |
                       v
              +------------------+
              | Session SymKey   |  (32 bytes)
              +--------+---------+
                       |
                       v
              +------------------+
              | SHA256           |
              +--------+---------+
                       |
                       v
              +------------------+
              | Session Topic    |  (64 hex chars)
              +------------------+

3. MESSAGE ENCRYPTION (ChaCha20-Poly1305)
   +------------------+
   | Plaintext JSON   |
   +--------+---------+
            |
            v
   +------------------+     +------------------+
   | Random Nonce     |     | Session SymKey   |
   | (12 bytes)       |     | (32 bytes)       |
   +--------+---------+     +--------+---------+
            |                        |
            +----------+-------------+
                       |
                       v
              +------------------+
              | ChaCha20-Poly1305|
              +--------+---------+
                       |
                       v
   +------------------+------------------+------------------+
   |    Nonce         |    Ciphertext    |    Auth Tag      |
   |   (12 bytes)     |    (variable)    |   (16 bytes)     |
   +------------------+------------------+------------------+
                       |
                       v
              +------------------+
              | Base64 Encode    |
              +--------+---------+
                       |
                       v
              +------------------+
              | Envelope         |  (sent to relay)
              +------------------+

4. JWT AUTHENTICATION (Ed25519)
   +------------------+
   | Ed25519 KeyPair  |
   +--------+---------+
            |
            v
   +------------------+     +------------------+
   | JWT Header       |     | JWT Payload      |
   | {alg:EdDSA,      |     | {iss:did:key:,   |
   |  typ:JWT}        |     |  aud:relay,      |
   +--------+---------+     |  iat:...,exp:..} |
            |               +--------+---------+
            +----------+-------------+
                       |
                       v
              +------------------+
              | Ed25519 Sign     |
              +--------+---------+
                       |
                       v
              +------------------+
              | JWT Token        |  (Header.Payload.Signature)
              +------------------+
```

---

## 7. Система методов

### 7.1 Категории методов

```
+===========================================================================+
|                          WEB3 METHODS                                     |
+===========================================================================+
|                                                                           |
|  +----------------+  +----------------+  +----------------+               |
|  | WALLET         |  | TRANSACTION    |  | NETWORK        |               |
|  | (4 methods)    |  | (5 methods)    |  | (4 methods)    |               |
|  +----------------+  +----------------+  +----------------+               |
|  | getWallets     |  | sendTx      ⚠️ |  | getNetworks    |               |
|  | getWalletData  |  | txCreateJson⚠️ |  | getFee         |               |
|  | getWalletsData |  | condTxCreate⚠️ |  | getNetId       |               |
|  | getWalletOuts  |  | getHistory     |  | getState       |               |
|  +----------------+  | condTxClose ⚠️ |  +----------------+               |
|                      +----------------+                                   |
|                                                                           |
|  +----------------+  +----------------+  +----------------+               |
|  | STAKING        |  | DEX            |  | NODE           |               |
|  | (5 methods)    |  | (5 methods)    |  | (4 methods)    |               |
|  +----------------+  +----------------+  +----------------+               |
|  | stake       ⚠️ |  | getDexPairs    |  | getStatus      |               |
|  | unstake     ⚠️ |  | getDexPairRate |  | getIP          |               |
|  | delegate    ⚠️ |  | orderPurchase⚠️|  | getNodesList   |               |
|  | undelegate  ⚠️ |  | getSellHistory |  | nodeAdd        |               |
|  | getStakeKeys   |  | getBalance     |  +----------------+               |
|  +----------------+  +----------------+                                   |
|                                                                           |
|  +----------------+  +----------------+  +----------------+               |
|  | CERTIFICATE    |  | MEMPOOL        |  | QUEUE          |               |
|  | (2 methods)    |  | (2 methods)    |  | (4 methods)    |               |
|  +----------------+  +----------------+  +----------------+               |
|  | getCertificates|  | getMempoolTxs  |  | queueList      |               |
|  | createCert  ⚠️ |  | getMempoolInfo |  | queueRemove    |               |
|  +----------------+  +----------------+  | queueRetry     |               |
|                                         | queueClear     |               |
|  +----------------+  +----------------+  +----------------+               |
|  | SESSION        |  | INFO           |                                   |
|  | (3 methods)    |  | (3 methods)    |                                   |
|  +----------------+  +----------------+                                   |
|  | connect     ⚠️ |  | ping           |                                   |
|  | disconnect     |  | getMethods     |                                   |
|  | checkPermission|  | getVersions    |                                   |
|  +----------------+  +----------------+                                   |
|                                                                           |
|  +----------------+  +----------------+  +----------------+               |
|  | VOTING         |  | VPN            |  | WALLET_SHARED  |               |
|  | (4 methods)    |  | (1 method)     |  | (3 methods)    |               |
|  +----------------+  +----------------+  +----------------+               |
|  | getPollsList   |  | getServers     |  | getSharedFunds |               |
|  | getPollInfo    |  +----------------+  | signSharedTx⚠️ |               |
|  | createPoll  ⚠️ |                      | rejectSharedTx |               |
|  | vote        ⚠️ |                      +----------------+               |
|  +----------------+                                                       |
|                                                                           |
|  ⚠️ = requiresApproval() == true (требует подтверждения пользователя)     |
|                                                                           |
+===========================================================================+
```

### 7.2 ParamDef System

```
+------------------------------------------------------------------+
|                      ParamDef Builder Pattern                    |
+------------------------------------------------------------------+

Usage:
  ParamList parameters() const override {
      return {
          Param::Required("network", ParamType::String)
              .aliases({"net"})
              .internalKey(Dap::KeysParam::NETWORK_NAME)
              .description("Network name"),
              
          Param::Optional("format", ParamType::String)
              .defaultValue("json")
              .description("Output format"),
      };
  }

ParamDef Structure:
  +-------------------+
  | ParamDef          |
  +-------------------+
  | - m_name          |  External param name ("network")
  | - m_type          |  ParamType enum (String, Number, Boolean, Array, Object)
  | - m_required      |  true/false
  | - m_aliases       |  ["net", "networkName"]
  | - m_internalKey   |  Internal key for command ("net_name")
  | - m_description   |  Human-readable description
  | - m_defaultValue  |  Default value if not provided
  | - m_hasDefault    |  Has default value?
  +-------------------+

Automatic Processing:
  1. paramsSchema() auto-generates JSON Schema
  2. preprocessRequest() handles:
     - Alias resolution (net -> network)
     - Required validation
     - Default value injection
     - Internal key mapping
```

---

## 8. Session Layer

### 8.1 IWeb3Session Interface

```
+------------------------------------------------------------------+
|                        IWeb3Session                              |
|                        (Interface)                               |
+------------------------------------------------------------------+
|                                                                  |
| Identity:                                                        |
|   + sessionId() -> QString                                       |
|   + protocolId() -> QString                                      |
|   + ownerProtocol() -> IWeb3Protocol*                            |
|                                                                  |
| Peer Info:                                                       |
|   + peerName() -> QString                                        |
|   + peerUrl() -> QString                                         |
|   + peerIcon() -> QString                                        |
|   + peerDescription() -> QString                                 |
|                                                                  |
| State:                                                           |
|   + isActive() -> bool                                           |
|   + connectedAt() -> QDateTime                                   |
|   + expiresAt() -> QDateTime                                     |
|   + isExpired() -> bool                                          |
|                                                                  |
| Capabilities:                                                    |
|   + connectedChains() -> QStringList                             |
|   + connectedAccounts() -> QStringList                           |
|   + connectedWallets() -> QStringList                            |
|                                                                  |
| Serialization:                                                   |
|   + toVariantMap() -> QVariantMap  // For QML                    |
|                                                                  |
| Signals:                                                         |
|   ~ stateChanged()                                               |
|                                                                  |
+------------------------------------------------------------------+
```

### 8.2 Web3ExecutionSession (Adapter)

**Назначение:** Адаптирует IWeb3Session к IExecutionSession для использования в AppCommandDispatcher.

```
+------------------------------------------------------------------+
|                    Web3ExecutionSession                          |
|            implements IExecutionSession (adapter)                |
+------------------------------------------------------------------+
|                                                                  |
| Wraps:                                                           |
|   - m_web3Session: IWeb3Session*                                 |
|                                                                  |
| IExecutionSession Implementation:                                |
|   + source() -> SessionSource::Web3                              |
|   + protocolId() -> from m_web3Session                           |
|   + displayName() -> peerName or "Web3 Session"                  |
|   + state() -> maps to SessionState                              |
|   + peerMetadata() -> builds from session info                   |
|   + allowedNetworks() -> extracts from connectedChains()         |
|   + allowedWallets() -> from connectedWallets()                  |
|   + canExecuteCommand(descriptor) -> checks permissions          |
|   + recordExecution(descriptor, params) -> tracks usage          |
|   + executionContext() -> builds context map                     |
|   + checkQuotas(descriptor, params) -> QuotaCheckResult          |
|                                                                  |
| Web3-specific:                                                   |
|   + web3Session() -> IWeb3Session*                               |
|   + syncFromWeb3Session() -> updates from source                 |
|                                                                  |
+------------------------------------------------------------------+
```

---

## 9. iOS WebView Bridge

**Проблема:** На iOS WKWebView не может подключиться к localhost:8045 из-за изоляции процессов и ограничений Apple.

**Решение:** JavaScript Polyfill + WKScriptMessageHandler.

```
+===========================================================================+
|                         iOS WebView Bridge Architecture                   |
+===========================================================================+

    +----------------+                 +------------------------+
    |   WKWebView    |                 |   Native (Qt/Obj-C++)  |
    |   (WebContent) |                 |                        |
    +-------+--------+                 +------------+-----------+
            |                                       |
            |  CellframeBridge.js injected          |
            |  at page load                         |
            |                                       |
            v                                       |
    +----------------+                              |
    | JavaScript     |                              |
    | Polyfill       |                              |
    +-------+--------+                              |
            |                                       |
            | Intercepts fetch() and               |
            | XMLHttpRequest to localhost:8045      |
            |                                       |
            v                                       v
    +-----------------+     postMessage     +-------------------+
    | window.webkit.  |-------------------->| WKScriptMessage   |
    | messageHandlers.|                     | Handler           |
    | cellframeBridge |                     | (IOSWebViewBridge)|
    +-----------------+                     +--------+----------+
                                                     |
                                                     v
                                            +-------------------+
                                            | HttpProtocol::    |
                                            | handleBridge      |
                                            | Request()         |
                                            +--------+----------+
                                                     |
                                                     | Process as
                                                     | normal HTTP
                                                     v
                                            +-------------------+
                                            | Web3Dispatcher    |
                                            +--------+----------+
                                                     |
                                                     | Response
                                                     v
                                            +-------------------+
                                            | ios_sendBridge    |
                                            | Response()        |
                                            +--------+----------+
                                                     |
                                     evaluateJavaScript
                                                     v
                                            +-------------------+
                                            | Resolve Promise   |
                                            | in JavaScript     |
                                            +-------------------+

Files:
  - os/ios/CellframeBridge.js  - JavaScript polyfill
  - os/ios/IOSWebViewBridge.mm - Objective-C++ bridge handler
  - Protocol/HTTP/IOSBridgeIntegration.cpp - Integration with HttpProtocol
```

---

## 10. Session Persistence

```
+===========================================================================+
|                        Session Persistence                                |
+===========================================================================+

WalletConnect Session:
  File: ~/.config/cellframe-wallet/wc_session.json
  
  +----------------------------------+
  | {                                |
  |   "topic": "abc123...",          |
  |   "pairingTopic": "def456...",   |
  |   "sessionSymKey": "base64...",  |
  |   "privateKey": "hex...",        |
  |   "publicKey": "hex...",         |
  |   "controller": "did:key:...",   |
  |   "expiry": 1735123456,          |
  |   "peer": {                      |
  |     "name": "My dApp",           |
  |     "url": "https://...",        |
  |     "icons": [...]               |
  |   },                             |
  |   "namespaces": {                |
  |     "cellframe": {               |
  |       "chains": [...],           |
  |       "methods": [...],          |
  |       "accounts": [...]          |
  |     }                            |
  |   },                             |
  |   "pairingKeys": {...}           |
  | }                                |
  +----------------------------------+

HTTP Sessions:
  File: ~/.config/cellframe-wallet/http_sessions.json
  
  +----------------------------------+
  | {                                |
  |   "sessions": [                  |
  |     {                            |
  |       "clientId": "hash...",     |
  |       "peerName": "dApp Name",   |
  |       "peerUrl": "http://...",   |
  |       "active": true,            |
  |       "connectedAt": 1735...,    |
  |       "expiresAt": 1735...,      |
  |       "connectedWallets": [...]  |
  |     }                            |
  |   ],                             |
  |   "validTokens": ["hash1", ...], |
  |   "savedAt": 1735123456          |
  | }                                |
  +----------------------------------+

Lifecycle:
  +----------+      +----------+      +----------+
  |  Create  |----->|   Save   |----->|  File    |
  |  Session |      | Session  |      | on Disk  |
  +----------+      +----------+      +----+-----+
                                           |
  +----------+      +----------+           |
  |  Restore |<-----|   Load   |<----------+
  |  Session |      | Session  |      (on app start)
  +----------+      +----------+
```

---

## 11. Protocol Factory

**Файлы:** `Protocol/Web3ProtocolFactory.h`, `Protocol/Web3ProtocolFactory.cpp`

```
+------------------------------------------------------------------+
|                     Web3ProtocolFactory                          |
|                       (Singleton)                                |
+------------------------------------------------------------------+
|                                                                  |
| Storage:                                                         |
|   - m_creators: QMap<protocolId, CreateFunc>                     |
|   - m_defaultConfigs: QMap<protocolId, QVariantMap>              |
|                                                                  |
| Methods:                                                         |
|   + instance() -> Web3ProtocolFactory&                           |
|   + registerProtocol(protocolId, creator)                        |
|   + unregisterProtocol(protocolId)                               |
|   + hasProtocol(protocolId) -> bool                              |
|   + createProtocol(id, config, parent) -> IWeb3Protocol*         |
|   + availableProtocols() -> QStringList                          |
|   + setDefaultConfig(id, config)                                 |
|   + defaultConfig(id) -> QVariantMap                             |
|                                                                  |
+------------------------------------------------------------------+

Auto-registration macro:
  REGISTER_WEB3_PROTOCOL(ClassName, ProtocolId)
  
Example in HttpProtocol.cpp:
  REGISTER_WEB3_PROTOCOL(HttpProtocol, "http")
  
Example in WcProtocol.cpp:
  REGISTER_WEB3_PROTOCOL(WcProtocol, "walletconnect")
```

---

## 12. Файловая структура

```
CellframeWallet/Modules/Web3/
├── Core/
│   ├── DapModuleWeb3.h/cpp        # QML Facade
│   ├── Web3Dispatcher.h/cpp        # Request router
│   ├── Web3ExecutionSession.h/cpp  # Session adapter
│   ├── Web3Method.h/cpp            # Base class + ParamDef
│   ├── IWeb3Protocol.h             # Protocol interface
│   └── IWeb3Session.h              # Session interface
│
├── Protocol/
│   ├── Web3ProtocolFactory.h/cpp   # Protocol factory
│   │
│   ├── HTTP/
│   │   ├── HttpProtocol.h/cpp      # HTTP protocol implementation
│   │   ├── HttpSession.h/cpp       # HTTP session
│   │   └── IOSBridgeIntegration.cpp # iOS WebView bridge
│   │
│   └── WalletConnect/
│       ├── WcProtocol.h/cpp        # WalletConnect v2 protocol
│       ├── WcSession.h/cpp         # WC session with crypto
│       ├── WcTransport.h/cpp       # WebSocket transport
│       └── WcCrypto.h/cpp          # X25519, ChaCha20, JWT
│
├── Methods/
│   ├── AllMethods.h                # Includes all method files
│   ├── wallet/
│   │   └── WalletMethods.h         # GetWallets, GetWalletData, etc.
│   ├── transaction/
│   │   └── TransactionMethods.h    # SendTransaction, GetHistory, etc.
│   ├── network/
│   │   └── NetworkMethods.h        # GetNetworks, GetFee, etc.
│   ├── staking/
│   │   └── StakingMethods.h        # Stake, Unstake, Delegate, etc.
│   ├── dex/
│   │   └── DexMethods.h            # GetDexPairs, OrderPurchase, etc.
│   ├── node/
│   │   └── NodeMethods.h           # GetStatus, GetIP, etc.
│   ├── certificate/
│   │   └── CertificateMethods.h    # GetCertificates, CreateCert
│   ├── mempool/
│   │   └── MempoolMethods.h        # GetMempoolTxs, GetMempoolInfo
│   ├── queue/
│   │   └── QueueMethods.h          # QueueList, QueueRemove, etc.
│   ├── voting/
│   │   └── VotingMethods.h         # GetPollsList, CreatePoll, Vote
│   ├── vpn/
│   │   └── VpnMethods.h            # GetServers
│   ├── walletshared/
│   │   └── WalletSharedMethods.h   # GetSharedFunds, SignSharedTx
│   ├── info/
│   │   └── InfoMethods.h           # Ping, GetMethods, GetVersions
│   └── session/
│       └── SessionMethods.h        # Connect, Disconnect
│
├── Transport/
│   └── os/
│       ├── android/
│       │   ├── AndroidWalletConnect.cpp/h
│       │   └── WalletConnectNotifier.java
│       └── ios/
│           ├── IOSWalletConnect.h/mm
│           └── (bridge files in os/ios/)
│
├── ARCHITECTURE.md                 # Quick reference
└── WEB3_ARCHITECTURE.md            # Detailed docs (with Mermaid)
```

---

## 13. Ключевые особенности

### 13.1 Unified Protocol Interface
- `IWeb3Protocol` абстрагирует различия между WalletConnect и HTTP
- Новые протоколы добавляются без изменения `DapModuleWeb3`
- Фабрика протоколов с авторегистрацией

### 13.2 Declarative Method System
- Параметры объявляются через `ParamDef` builder pattern
- Автогенерация JSON Schema из объявлений
- Автоматическая обработка алиасов и маппинга ключей

### 13.3 Dual Execution Path
- **Direct methods** - выполняются inline (ping, getMethods)
- **Command methods** - через AppCommandDispatcher с полным quota checking

### 13.4 Security Features
- WalletConnect: X25519 key exchange, ChaCha20-Poly1305 encryption
- HTTP: Token-based sessions, site blocklist, command filtering
- Approval flow для опасных операций

### 13.5 Session Persistence
- Сессии сохраняются в JSON и восстанавливаются при перезапуске
- Автоматическая очистка истёкших сессий

### 13.6 iOS Compatibility
- JavaScript bridge для обхода ограничений WKWebView
- Прозрачная интеграция с HttpProtocol

---

## 14. Добавление нового метода

```cpp
// 1. Create method class in appropriate category file
class MyNewMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_myMethod"; }
    QStringList methodAliases() const override { return {"MyMethod", "my_method"}; }
    QString description() const override { return "Does something useful"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }  // or true for dangerous ops
    QString commandClass() const override { return "DapMyCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .internalKey(Dap::KeysParam::WALLET_NAME)
                .description("Wallet to use"),
            Param::Optional("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .defaultValue("Backbone")
                .description("Network name"),
        };
    }
    
    // Optional: custom response processing
    QJsonValue postprocessResponse(const QVariant& result) const override {
        QJsonValue base = Web3Method::postprocessResponse(result);
        // Transform response if needed
        return base;
    }
};
REGISTER_WEB3_METHOD(MyNewMethod)

// 2. Include in AllMethods.h (if new file)
#include "myCategory/MyMethods.h"

// 3. That's it! Method is auto-registered and available
```

---

## 15. Добавление нового протокола

```cpp
// 1. Create protocol class implementing IWeb3Protocol
class MyProtocol : public IWeb3Protocol {
    Q_OBJECT
public:
    explicit MyProtocol(const QVariantMap& config, QObject* parent = nullptr);
    
    QString protocolId() const override { return "myprotocol"; }
    QString protocolName() const override { return "My Protocol"; }
    
    // Implement all pure virtual methods...
};

// 2. Register in .cpp file
REGISTER_WEB3_PROTOCOL(MyProtocol, "myprotocol")

// 3. Add creation in DapModuleWeb3::initializeProtocols()
QVariantMap myConfig;
myConfig["option"] = "value";
if (auto* proto = factory.createProtocol("myprotocol", myConfig, this)) {
    setupProtocol(proto);
}
```

