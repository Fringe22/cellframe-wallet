# Web3 Module Architecture - Cellframe Wallet

> **📋 Смотри также:** [ARCHITECTURE.md](./ARCHITECTURE.md) - краткое руководство разработчика с примерами кода

## Обзор

Web3 модуль обеспечивает интеграцию с dApps через два протокола:
- **WalletConnect v2** - через WebSocket relay
- **HTTP API** - через локальный TCP сервер (legacy)

---

## 1. Архитектура компонентов

```mermaid
flowchart TB
    subgraph QML["QML Layer (UI)"]
        direction TB
        MainWindow["DapMainApplicationWindow.qml"]
        WCPopup["DapWalletConnectPopup.qml"]
        WCScreen["DapWalletConnectScreen.qml"]
        WCBlock["DapWalletConnectBlock.qml"]
        SessionProposal["Session Proposal Popup"]
        RequestApproval["Request Approval Popup"]
        DisconnectConfirm["Disconnect Confirmation"]
    end

    subgraph Core["Web3 Core Layer"]
        direction TB
        DapModuleWeb3["DapModuleWeb3<br/>(QML Facade)"]
        Web3Dispatcher["Web3Dispatcher<br/>(Request Router)"]
        MethodRegistry["Web3MethodRegistry<br/>(Singleton)"]
    end

    subgraph Methods["Web3 Methods"]
        direction TB
        Web3Method["Web3Method<br/>(Base Class)"]
        WalletMethods["Wallet Methods<br/>GetWallets, GetWalletData"]
        TxMethods["Transaction Methods<br/>SendTransaction ⚠️"]
        NetworkMethods["Network Methods<br/>GetNetworks, GetFee"]
        StakingMethods["Staking Methods<br/>Stake, Unstake ⚠️"]
        DexMethods["DEX Methods<br/>GetDexPairs, OrderPurchase"]
    end

    subgraph Protocols["Protocol Layer"]
        direction TB
        IWeb3Protocol["IWeb3Protocol<br/>(Interface)"]
        WcProtocol["WcProtocol<br/>(WalletConnect v2)"]
        HttpProtocol["HttpProtocol<br/>(Legacy HTTP)"]
    end

    subgraph Sessions["Session Layer"]
        direction TB
        IWeb3Session["IWeb3Session<br/>(Interface)"]
        WcSession["WcSession<br/>(WC Session)"]
        HttpSession["HttpSession<br/>(HTTP Session)"]
    end

    subgraph Transport["Transport Layer"]
        direction TB
        WcTransport["WcTransport<br/>(WebSocket Client)"]
        DapWsClient["DapWsClient<br/>(Base WS Client)"]
        TcpServer["DapWebServerController<br/>(TCP Server)"]
    end

    subgraph Crypto["Cryptography"]
        direction TB
        WcCrypto["WcCrypto"]
        X25519["X25519 Key Exchange"]
        ChaCha["ChaCha20-Poly1305"]
        Ed25519["Ed25519 JWT Signing"]
        HKDF["HKDF-SHA256"]
    end

    subgraph CommandExec["Command Execution"]
        direction TB
        TaskRunner["DapTaskRunner"]
        WorkerFactory["DapWorkerFactory"]
        AbstractCmd["DapAbstractCommand"]
        TxCreate["DapTxCreate"]
        GetWalletInfo["DapGetWalletInfoCommand"]
    end

    subgraph DataLayer["Data Layer"]
        direction TB
        DataManager["DapDataManager"]
        WalletsManager["DapWalletsManager"]
        NetworkManager["NetworkManager"]
    end

    subgraph External["External Services"]
        direction TB
        WCRelay["WalletConnect Relay<br/>wss://relay.walletconnect.org"]
        dApp["dApp / Browser"]
        CellframeNode["Cellframe Node"]
    end

    %% QML Connections
    MainWindow --> WCPopup
    MainWindow --> WCScreen
    WCPopup --> SessionProposal
    WCPopup --> RequestApproval
    WCPopup --> DisconnectConfirm
    WCBlock --> DapModuleWeb3

    %% Core connections
    QML --> DapModuleWeb3
    DapModuleWeb3 --> Web3Dispatcher
    DapModuleWeb3 --> WcProtocol
    DapModuleWeb3 --> HttpProtocol
    Web3Dispatcher --> MethodRegistry
    MethodRegistry --> Web3Method
    Web3Method --> WalletMethods
    Web3Method --> TxMethods
    Web3Method --> NetworkMethods
    Web3Method --> StakingMethods
    Web3Method --> DexMethods

    %% Protocol connections
    IWeb3Protocol --> WcProtocol
    IWeb3Protocol --> HttpProtocol
    WcProtocol --> WcSession
    HttpProtocol --> HttpSession
    IWeb3Session --> WcSession
    IWeb3Session --> HttpSession

    %% Transport connections
    WcProtocol --> WcTransport
    WcTransport --> DapWsClient
    HttpProtocol --> TcpServer
    WcTransport --> WCRelay
    TcpServer --> dApp

    %% Crypto connections
    WcSession --> WcCrypto
    WcTransport --> WcCrypto
    WcCrypto --> X25519
    WcCrypto --> ChaCha
    WcCrypto --> Ed25519
    WcCrypto --> HKDF

    %% Command execution
    Web3Method --> TaskRunner
    TaskRunner --> WorkerFactory
    WorkerFactory --> AbstractCmd
    AbstractCmd --> TxCreate
    AbstractCmd --> GetWalletInfo
    TxCreate --> CellframeNode
    GetWalletInfo --> DataManager

    %% Data layer
    DataManager --> WalletsManager
    DataManager --> NetworkManager
```

---

## 2. Иерархия классов

```mermaid
classDiagram
    class DapAbstractModule {
        <<abstract>>
        +s_serviceCtrl: DapServiceController*
    }

    class DapModuleWeb3 {
        -m_dispatcher: Web3Dispatcher*
        -m_wcProtocol: WcProtocol*
        -m_httpProtocol: HttpProtocol*
        -m_protocols: QList~IWeb3Protocol*~
        -m_pendingProposals: QMap
        -m_requestContexts: QMap
        +activeSessions() QVariantList
        +availableMethods() QStringList
        +approveRequest(requestId)
        +rejectRequest(requestId, reason)
        +wcPair(uri) bool
        +wcApproveProposal(id, wallets)
        +wcRejectProposal(id, reason)
        +wcDisconnect()
        +httpRespondToConnect(accept, socketId)
    }

    class IWeb3Protocol {
        <<interface>>
        +protocolId() QString
        +protocolName() QString
        +start()
        +stop()
        +isRunning() bool
        +sendResponse(sessionId, requestId, result)
        +sendError(sessionId, requestId, code, msg)
        +activeSessions() QList~IWeb3Session*~
        +findSession(sessionId) IWeb3Session*
        +disconnectSession(sessionId)
        +pendingProposals() QVariantList
        +approveProposal(id, params)
        +rejectProposal(id, reason)
    }

    class IWeb3Session {
        <<interface>>
        +sessionId() QString
        +protocolId() QString
        +peerName() QString
        +peerUrl() QString
        +peerIcon() QString
        +isActive() bool
        +connectedAt() QDateTime
        +expiresAt() QDateTime
        +toVariantMap() QVariantMap
    }

    class WcProtocol {
        -m_projectId: QString
        -m_transport: WcTransport*
        -m_session: WcSession*
        -m_pendingProposals: QMap~qint64, Proposal~
        -m_availableWallets: QStringList
        -m_availableNetworks: QStringList
        +isRelayConnected() bool
        +currentSession() WcSession*
        +initiatePairing(uri) bool
    }

    class HttpProtocol {
        -m_tcpServer: DapWebServerController*
        -m_port: int
        -m_sessions: QMap~QString, HttpSession*~
        -m_validTokens: QSet~QString~
        -m_blockList: QStringList
        -m_disabledCommands: QSet~QString~
        +handleLegacyRequest(request, socketId)
        +setBlockList(blockList)
        +setDisabledCommands(commands)
    }

    class WcSession {
        -m_topic: QString
        -m_pairingTopic: QString
        -m_keyPair: X25519KeyPair
        -m_pairingKeys: QHash
        -m_sessionSymKey: QByteArray
        -m_peerMetadata: PeerMetadata
        -m_namespaces: QHash
        -m_expiry: QDateTime
        +generateKeyPair()
        +deriveSessionKey(peerPubKey) QString
        +encrypt(topic, plaintext) QByteArray
        +decrypt(topic, ciphertext) QByteArray
        +toJson() QJsonObject
        +fromJson(json) bool
    }

    class HttpSession {
        -m_clientId: QString
        -m_peerName: QString
        -m_peerUrl: QString
        -m_active: bool
        -m_connectedAt: QDateTime
        -m_expiresAt: QDateTime
        +touch()
        +toJson() QJsonObject
        +fromJson(json) bool
    }

    class Web3Dispatcher {
        -m_nodeUrl: QString
        -m_nodeMode: QString
        -m_pendingApprovals: QMap
        +dispatch(ctx: RequestContext)
        +availableMethods() QStringList
        +methodRequiresApproval(method) bool
        +approveRequest(requestId)
        +rejectRequest(requestId, reason)
    }

    class Web3Method {
        <<abstract>>
        +s_dataManager: QObject*$
        +methodName() QString*
        +methodAliases() QStringList
        +description() QString
        +category() QString
        +requiresApproval() bool
        +commandClass() QString*
        +parameters() ParamList
        +execute(params, nodeUrl, nodeMode, onResult, onError)
    }

    class Web3MethodRegistry {
        <<singleton>>
        -m_methods: map~QString, Web3Method~
        -m_aliases: map~QString, QString~
        +instance() Web3MethodRegistry*$
        +registerMethod(method)
        +findMethod(name) Web3Method*
        +getMethodNames() QStringList
    }

    DapAbstractModule <|-- DapModuleWeb3
    IWeb3Protocol <|-- WcProtocol
    IWeb3Protocol <|-- HttpProtocol
    IWeb3Session <|-- WcSession
    IWeb3Session <|-- HttpSession
    DapModuleWeb3 *-- Web3Dispatcher
    DapModuleWeb3 *-- WcProtocol
    DapModuleWeb3 *-- HttpProtocol
    WcProtocol *-- WcSession
    HttpProtocol *-- HttpSession
    Web3Dispatcher --> Web3MethodRegistry
    Web3MethodRegistry *-- Web3Method
```

---

## 3. Data Flow - WalletConnect Pairing

```mermaid
sequenceDiagram
    participant User
    participant QML as QML UI
    participant Module as DapModuleWeb3
    participant WcProto as WcProtocol
    participant Session as WcSession
    participant Transport as WcTransport
    participant Relay as WC Relay
    participant dApp

    Note over dApp,Relay: 1. dApp генерирует WC URI
    dApp->>Relay: Подключается к relay
    dApp->>User: Показывает QR код с URI

    Note over User,QML: 2. Пользователь сканирует QR
    User->>QML: Сканирует QR / вводит URI
    QML->>Module: wcPair(uri)
    
    Note over Module,Transport: 3. Инициализация pairing
    Module->>WcProto: initiatePairing(uri)
    WcProto->>Session: setPairingKey(topic, symKey)
    WcProto->>Transport: subscribe(pairingTopic)
    Transport->>Relay: irn_subscribe
    Relay-->>Transport: subscribed

    Note over dApp,Session: 4. Получение proposal
    dApp->>Relay: wc_sessionPropose
    Relay->>Transport: messageReceived
    Transport->>WcProto: onTransportMessage
    WcProto->>Session: decrypt(pairingTopic, data)
    WcProto->>WcProto: handleSessionPropose
    WcProto->>Module: proposalReceived(info)
    Module->>QML: wcProposalReceived(info)

    Note over User,QML: 5. Пользователь подтверждает
    QML->>QML: Показывает SessionProposalPopup
    User->>QML: Нажимает "Connect"
    QML->>Module: approveProposal(proposalId)

    Note over Module,Relay: 6. Установка сессии
    Module->>WcProto: approveProposal(id, params)
    WcProto->>Session: deriveSessionKey(peerPubKey)
    Session->>Session: X25519 DH → sharedSecret
    Session->>Session: HKDF → symKey
    Session->>Session: SHA256 → sessionTopic
    WcProto->>Transport: subscribe(sessionTopic)
    WcProto->>WcProto: sendProposeResponse
    WcProto->>WcProto: sendSessionSettle
    WcProto->>Session: encrypt + publish
    Transport->>Relay: irn_publish
    WcProto->>WcProto: saveSession()

    Note over Module,QML: 7. Сессия установлена
    WcProto->>Module: sessionEstablished(session)
    Module->>QML: wcSessionEstablished(info)
    QML->>QML: Показывает активную сессию
```

---

## 4. Data Flow - HTTP Connection

```mermaid
sequenceDiagram
    participant Browser as dApp (Browser)
    participant TCP as TCP Server
    participant HttpProto as HttpProtocol
    participant HttpSess as HttpSession
    participant QML as QML UI
    participant User

    Note over Browser,TCP: 1. dApp отправляет Connect запрос
    Browser->>TCP: GET /?method=Connect
    TCP->>HttpProto: onTcpClientRequest(request, socketId)
    HttpProto->>HttpProto: parseLegacyRequest()
    HttpProto->>HttpProto: handleConnectCommand()

    Note over HttpProto,QML: 2. Создание proposal
    HttpProto->>HttpProto: Создает ConnectionProposal
    HttpProto->>QML: proposalReceived(info)
    QML->>QML: Показывает popup подтверждения

    Note over User,HttpProto: 3. Пользователь подтверждает
    User->>QML: Нажимает "Allow"
    QML->>HttpProto: approveProposal(proposalId)

    Note over HttpProto,Browser: 4. Создание сессии
    HttpProto->>HttpProto: generateSessionToken()
    HttpProto->>HttpSess: new HttpSession(token)
    HttpProto->>HttpProto: m_validTokens.insert(token)
    HttpProto->>HttpProto: saveSessions()
    HttpProto->>TCP: sendLegacySuccess({id: token})
    TCP->>Browser: {"status":"ok","data":{"id":"abc..."}}

    Note over Browser,HttpProto: 5. Последующие запросы
    Browser->>TCP: GET /?method=GetWallets&id=abc...
    TCP->>HttpProto: onTcpClientRequest()
    HttpProto->>HttpProto: isValidSessionToken(token) ✓
    HttpProto->>HttpProto: handleMethodCommand()
```

---

## 5. Data Flow - Request Execution

```mermaid
sequenceDiagram
    participant dApp
    participant Protocol as IWeb3Protocol
    participant Module as DapModuleWeb3
    participant Dispatcher as Web3Dispatcher
    participant Registry as Web3MethodRegistry
    participant Method as Web3Method
    participant TaskRunner as DapTaskRunner
    participant Factory as DapWorkerFactory
    participant Command as DapAbstractCommand
    participant Node as Cellframe Node

    Note over dApp,Protocol: 1. Запрос от dApp
    dApp->>Protocol: request (encrypted for WC)
    Protocol->>Protocol: decrypt (if WC)
    Protocol->>Module: requestReceived(session, requestId, method, params)

    Note over Module,Registry: 2. Роутинг запроса
    Module->>Dispatcher: dispatch(ctx)
    Dispatcher->>Registry: findMethod(methodName)
    Registry-->>Dispatcher: Web3Method*

    alt Требует подтверждения
        Note over Dispatcher,Module: 3a. Approval flow
        Dispatcher->>Dispatcher: m_pendingApprovals[requestId] = ctx
        Dispatcher->>Module: approvalRequired(requestId, method, params)
        Module->>dApp: QML показывает popup
        Note over dApp: Пользователь подтверждает
        dApp->>Module: approveRequest(requestId)
        Module->>Dispatcher: approveRequest(requestId)
        Dispatcher->>Dispatcher: ctx = m_pendingApprovals.take(requestId)
    end

    Note over Dispatcher,Node: 4. Выполнение метода
    Dispatcher->>Method: execute(params, nodeUrl, nodeMode, onResult, onError)
    Method->>Method: preprocessRequest(params)
    Method->>Method: addCommonParams()
    Method->>TaskRunner: run(commandClass, cmdParams, callback)
    TaskRunner->>Factory: createWorker(className)
    Factory-->>TaskRunner: DapAbstractCommand*
    TaskRunner->>Command: replyToClient(params)
    Command->>Node: requestToNode() / RPC call
    Node-->>Command: response
    Command-->>TaskRunner: dataGetedSignal(reply)

    Note over Method,Protocol: 5. Обработка ответа
    TaskRunner-->>Method: callback(result)
    Method->>Method: postprocessResponse(result)
    Method-->>Dispatcher: onResult(jsonResult)
    Dispatcher-->>Module: via callback
    Module->>Protocol: sendResponse(sessionId, requestId, result)
    Protocol->>Protocol: encrypt (if WC)
    Protocol->>dApp: response
```

---

## 6. WalletConnect Криптография

```mermaid
flowchart TB
    subgraph Pairing["Pairing Phase"]
        URI["wc:topic@2?symKey=..."]
        PairingKey["Pairing SymKey<br/>(32 bytes from URI)"]
        PairingTopic["Pairing Topic<br/>(from URI)"]
        URI --> PairingKey
        URI --> PairingTopic
    end

    subgraph KeyExchange["Key Exchange"]
        WalletKeys["Wallet X25519<br/>KeyPair"]
        dAppPubKey["dApp Public Key<br/>(from proposal)"]
        DH["X25519 DH"]
        SharedSecret["Shared Secret<br/>(32 bytes)"]
        WalletKeys --> DH
        dAppPubKey --> DH
        DH --> SharedSecret
    end

    subgraph KeyDerivation["Key Derivation"]
        HKDF["HKDF-SHA256"]
        SessionKey["Session SymKey<br/>(32 bytes)"]
        SHA256["SHA256"]
        SessionTopic["Session Topic<br/>(64 hex chars)"]
        SharedSecret --> HKDF
        HKDF --> SessionKey
        SessionKey --> SHA256
        SHA256 --> SessionTopic
    end

    subgraph Encryption["Message Encryption"]
        Plaintext["Plaintext JSON"]
        Nonce["Random Nonce<br/>(12 bytes)"]
        ChaCha["ChaCha20-Poly1305"]
        Ciphertext["Ciphertext"]
        Tag["Auth Tag<br/>(16 bytes)"]
        Envelope["Envelope<br/>(nonce + ciphertext + tag)"]
        Base64["Base64 Encode"]
        Plaintext --> ChaCha
        Nonce --> ChaCha
        SessionKey --> ChaCha
        ChaCha --> Ciphertext
        ChaCha --> Tag
        Nonce --> Envelope
        Ciphertext --> Envelope
        Tag --> Envelope
        Envelope --> Base64
    end

    subgraph JWTAuth["Relay JWT Auth"]
        Ed25519["Ed25519 KeyPair"]
        JWTHeader["Header<br/>{alg:EdDSA,typ:JWT}"]
        JWTPayload["Payload<br/>{iss:did:key:...,aud:relay,iat,exp}"]
        JWTSign["Ed25519 Sign"]
        JWT["JWT Token"]
        RelayURL["Relay URL<br/>?auth=JWT&projectId=..."]
        Ed25519 --> JWTSign
        JWTHeader --> JWTSign
        JWTPayload --> JWTSign
        JWTSign --> JWT
        JWT --> RelayURL
    end
```

---

## 7. Session Storage и Persistence

```mermaid
flowchart TB
    subgraph WCSessions["WalletConnect Sessions"]
        WCFile["~/.config/cellframe-wallet/wc_session.json"]
        WCData["Session Data:<br/>- topic<br/>- pairingTopic<br/>- sessionSymKey<br/>- privateKey / publicKey<br/>- controller<br/>- expiry<br/>- peer metadata<br/>- namespaces<br/>- pairingKeys"]
        WCSession["WcSession"]
    end

    subgraph HTTPSessions["HTTP Sessions"]
        HTTPFile["~/.config/cellframe-wallet/http_sessions.json"]
        HTTPData["Sessions Array:<br/>- clientId (token)<br/>- peerName<br/>- peerUrl<br/>- active<br/>- connectedAt<br/>- expiresAt"]
        ValidTokens["validTokens Array"]
        HttpSession["HttpSession"]
    end

    subgraph Lifecycle["Session Lifecycle"]
        Create["Session Created"]
        Save["Save to File"]
        AppStart["App Starts"]
        Load["Load from File"]
        Restore["Restore Session"]
        Expiry["Expiry Check"]
        Cleanup["Cleanup Expired"]
    end

    WCSession --> |toJson| WCFile
    WCFile --> |fromJson| WCSession
    HttpSession --> |toJson| HTTPFile
    HTTPFile --> |fromJson| HttpSession

    Create --> Save
    AppStart --> Load
    Load --> Restore
    Expiry --> Cleanup
```

---

## 8. QML Components и Signals

```mermaid
flowchart TB
    subgraph DapModuleWeb3Signals["DapModuleWeb3 Signals"]
        sessionsChanged["sessionsChanged()"]
        approvalRequired["approvalRequired(requestId, method, params, sessionInfo)"]
        requestCompleted["requestCompleted(requestId, success, result)"]
        errorOccurred["errorOccurred(error)"]
        wcStatusChanged["wcStatusChanged()"]
        wcSessionChanged["wcSessionChanged()"]
        wcProposalReceived["wcProposalReceived(proposalInfo)"]
        wcSessionEstablished["wcSessionEstablished(sessionInfo)"]
        wcSessionDisconnected["wcSessionDisconnected(reason)"]
        httpConnectRequest["httpConnectRequest(site, socketId)"]
    end

    subgraph QMLHandlers["QML Signal Handlers"]
        onProposal["onWcProposalReceived<br/>→ Show proposal popup"]
        onEstablished["onWcSessionEstablished<br/>→ Update UI"]
        onDisconnected["onWcSessionDisconnected<br/>→ Clear session UI"]
        onApproval["onApprovalRequired<br/>→ Show request popup"]
        onComplete["onRequestCompleted<br/>→ Close popup"]
        onError["onErrorOccurred<br/>→ Show error message"]
    end

    subgraph QMLMethods["QML Invokable Methods"]
        wcPair["wcPair(uri)"]
        wcApprove["wcApproveProposal(id, wallets)"]
        wcReject["wcRejectProposal(id, reason)"]
        wcDisconnect["wcDisconnect()"]
        approveReq["approveRequest(requestId)"]
        rejectReq["rejectRequest(requestId, reason)"]
        disconnectSess["disconnectSession(sessionId)"]
    end

    subgraph QMLProperties["QML Properties"]
        activeSessions["activeSessions: QVariantList"]
        activeSessionCount["activeSessionCount: int"]
        availableMethods["availableMethods: QStringList"]
        wcRelayConnected["wcRelayConnected: bool"]
        wcSessionActive["wcSessionActive: bool"]
        wcPeerName["wcPeerName: QString"]
        wcPeerUrl["wcPeerUrl: QString"]
        wcPeerIcon["wcPeerIcon: QString"]
    end

    wcProposalReceived --> onProposal
    wcSessionEstablished --> onEstablished
    wcSessionDisconnected --> onDisconnected
    approvalRequired --> onApproval
    requestCompleted --> onComplete
    errorOccurred --> onError
```

---

## 9. Web3 Methods Registry

```mermaid
flowchart LR
    subgraph Categories["Method Categories"]
        wallet["wallet"]
        transaction["transaction"]
        network["network"]
        staking["staking"]
        dex["dex"]
        node["node"]
        info["info"]
    end

    subgraph WalletMethods["Wallet Methods"]
        getWallets["cellframe_getWallets"]
        getWalletData["cellframe_getWalletData"]
        getWalletsWithData["cellframe_getWalletsWithData"]
    end

    subgraph TxMethods["Transaction Methods ⚠️"]
        sendTx["cellframe_sendTransaction ⚠️"]
        txCreateJson["cellframe_txCreateJson ⚠️"]
        condTxCreate["cellframe_condTxCreate ⚠️"]
    end

    subgraph NetworkMethods["Network Methods"]
        getNetworks["cellframe_getNetworks"]
        getFee["cellframe_getFee"]
        getNetId["cellframe_getNetId"]
    end

    subgraph StakingMethods["Staking Methods ⚠️"]
        stake["cellframe_stake ⚠️"]
        unstake["cellframe_unstake ⚠️"]
        delegate["cellframe_delegate ⚠️"]
        getStakeKeys["cellframe_getStakeKeys"]
    end

    subgraph DexMethods["DEX Methods"]
        getDexPairs["cellframe_getDexPairs"]
        getDexPairRate["cellframe_getDexPairRate"]
        dexOrderPurchase["cellframe_dexOrderPurchase ⚠️"]
    end

    subgraph InfoMethods["Info Methods"]
        getMethods["cellframe_getMethods"]
        getVersions["cellframe_getVersions"]
    end

    wallet --> WalletMethods
    transaction --> TxMethods
    network --> NetworkMethods
    staking --> StakingMethods
    dex --> DexMethods
    info --> InfoMethods

    style sendTx fill:#ff6b6b
    style txCreateJson fill:#ff6b6b
    style condTxCreate fill:#ff6b6b
    style stake fill:#ff6b6b
    style unstake fill:#ff6b6b
    style delegate fill:#ff6b6b
    style dexOrderPurchase fill:#ff6b6b
```

**Примечание:** Методы отмеченные ⚠️ требуют подтверждения пользователя (`requiresApproval() = true`)

---

## 10. Полная диаграмма взаимодействия

```mermaid
flowchart TB
    subgraph External["External World"]
        dApp["dApp / Browser"]
        WCRelay["WalletConnect Relay<br/>wss://relay.walletconnect.org"]
        Node["Cellframe Node"]
    end

    subgraph UI["User Interface (QML)"]
        MainWindow["Main Window"]
        WCPopup["WalletConnect Popup"]
        ProposalDialog["Proposal Dialog"]
        ApprovalDialog["Request Approval"]
        SessionList["Active Sessions"]
    end

    subgraph Web3Module["Web3 Module"]
        DapModuleWeb3["DapModuleWeb3<br/>(QML Facade)"]
        Dispatcher["Web3Dispatcher"]
        Registry["Web3MethodRegistry"]
    end

    subgraph Protocols["Protocols"]
        WcProtocol["WcProtocol"]
        HttpProtocol["HttpProtocol"]
    end

    subgraph Sessions["Sessions"]
        WcSession["WcSession"]
        HttpSession["HttpSession"]
    end

    subgraph Transport["Transport"]
        WcTransport["WcTransport<br/>(WebSocket)"]
        TcpServer["TCP Server<br/>:8045"]
    end

    subgraph Crypto["Cryptography"]
        WcCrypto["WcCrypto<br/>X25519 + ChaCha20"]
    end

    subgraph Methods["Methods"]
        Web3Methods["40+ Web3 Methods"]
    end

    subgraph Execution["Execution"]
        TaskRunner["DapTaskRunner"]
        Commands["Command Handlers"]
    end

    subgraph Data["Data Layer"]
        DataManager["DapDataManager"]
        WalletManager["WalletsManager"]
    end

    %% External connections
    dApp <-->|QR Scan / Deep Link| UI
    dApp <-->|"HTTP GET /?method=..."| TcpServer
    WCRelay <-->|WebSocket JSON-RPC| WcTransport
    Node <-->|"CLI / RPC"| Commands

    %% UI connections
    MainWindow --> WCPopup
    WCPopup --> ProposalDialog
    WCPopup --> ApprovalDialog
    WCPopup --> SessionList
    UI <-->|"Properties & Signals"| DapModuleWeb3

    %% Module connections
    DapModuleWeb3 --> Dispatcher
    DapModuleWeb3 --> WcProtocol
    DapModuleWeb3 --> HttpProtocol
    Dispatcher --> Registry
    Registry --> Web3Methods

    %% Protocol connections
    WcProtocol --> WcSession
    WcProtocol --> WcTransport
    HttpProtocol --> HttpSession
    HttpProtocol --> TcpServer

    %% Crypto
    WcSession --> WcCrypto
    WcTransport --> WcCrypto

    %% Execution
    Web3Methods --> TaskRunner
    TaskRunner --> Commands
    Commands --> Node
    Commands --> DataManager
    DataManager --> WalletManager
```

---

## 11. Файловая структура модуля

```
CellframeWallet/Modules/Web3/
├── Core/
│   ├── DapModuleWeb3.h/cpp      # QML Facade - главный модуль
│   ├── Web3Dispatcher.h/cpp      # Роутер запросов
│   └── Web3Types.h               # Общие типы
│
├── Protocol/
│   ├── IWeb3Protocol.h           # Интерфейс протокола
│   ├── IWeb3Session.h            # Интерфейс сессии
│   │
│   ├── WalletConnect/
│   │   ├── WcProtocol.h/cpp      # WalletConnect v2 протокол
│   │   ├── WcSession.h/cpp       # WC сессия с криптографией
│   │   ├── WcTransport.h/cpp     # WebSocket к relay
│   │   └── WcCrypto.h/cpp        # X25519, ChaCha20, JWT
│   │
│   └── HTTP/
│       ├── HttpProtocol.h/cpp    # Legacy HTTP протокол
│       └── HttpSession.h/cpp     # HTTP сессия
│
├── Methods/
│   ├── Web3Method.h/cpp          # Базовый класс + Registry
│   ├── AllMethods.h              # Включает все методы
│   │
│   ├── GetWalletsMethod.h        # cellframe_getWallets
│   ├── GetWalletDataMethod.h     # cellframe_getWalletData
│   ├── SendTransactionMethod.h   # cellframe_sendTransaction ⚠️
│   ├── GetNetworksMethod.h       # cellframe_getNetworks
│   ├── StakeMethod.h             # cellframe_stake ⚠️
│   └── ... (40+ методов)
│
└── Transport/
    └── os/
        ├── android/              # Android deep links
        └── ios/                  # iOS deep links
```

---

## Ключевые особенности

1. **Unified API** - DapModuleWeb3 предоставляет единый интерфейс для QML, абстрагируя различия между WC и HTTP

2. **Protocol Abstraction** - IWeb3Protocol позволяет легко добавлять новые транспорты

3. **Method Registry** - Автоматическая регистрация методов через макрос `REGISTER_WEB3_METHOD`

4. **Approval Flow** - Методы с `requiresApproval() = true` требуют подтверждения пользователя

5. **Session Persistence** - Сессии сохраняются в JSON файлы и восстанавливаются при перезапуске

6. **Crypto Security** - WalletConnect использует современную криптографию (X25519, ChaCha20-Poly1305, Ed25519)

7. **Legacy Support** - HTTP протокол поддерживает старый формат API (`GET /?method=...&id=...`)

