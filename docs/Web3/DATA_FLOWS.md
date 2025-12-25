# Web3 Module - Data Flows

Этот документ описывает основные потоки данных в модуле Web3.

---

## 1. WalletConnect Pairing Flow

```
+=========================================================================+
|                    WALLETCONNECT PAIRING FLOW                          |
+=========================================================================+

Участники:
  [dApp]  - Децентрализованное приложение (browser, mobile app)
  [Relay] - WalletConnect relay server (wss://relay.walletconnect.org)
  [QML]   - QML/UI layer в кошельке
  [Mod]   - DapModuleWeb3
  [Proto] - WcProtocol
  [Trans] - WcTransport (WebSocket)
  [Sess]  - WcSession

Step 1: dApp generates WC URI
+---------+
|  dApp   |  1. Generate X25519 key pair
|         |  2. Generate random pairing topic
|         |  3. Generate random symmetric key
|         |  4. Build URI: wc:<topic>@2?symKey=<key>&relay-protocol=irn
|         |  5. Show QR code to user
+---------+

Step 2: User scans QR in wallet
+------+      +------+      +-------+      +-------+      +-------+
| User | ---> | QML  | ---> |  Mod  | ---> | Proto | ---> | Trans |
+------+      +------+      +-------+      +-------+      +-------+
  |             |              |              |              |
  | Scan QR     |              |              |              |
  |------------>|              |              |              |
  |             | wcPair(uri)  |              |              |
  |             |------------->|              |              |
  |             |              | initiate     |              |
  |             |              | Pairing(uri) |              |
  |             |              |------------->|              |
  |             |              |              | parse URI    |
  |             |              |              | store pairing|
  |             |              |              | key          |
  |             |              |              |              |
  |             |              |              | subscribe    |
  |             |              |              | (topic)      |
  |             |              |              |------------->|
  |             |              |              |              | WS: irn_subscribe

Step 3: Receive session proposal
+-------+      +-------+      +-------+      +-------+      +-------+
| Relay | ---> | Trans | ---> | Proto | ---> |  Mod  | ---> |  QML  |
+-------+      +-------+      +-------+      +-------+      +-------+
  |              |              |              |              |
  | WS message   |              |              |              |
  | (encrypted)  |              |              |              |
  |------------->|              |              |              |
  |              | message      |              |              |
  |              | Received()   |              |              |
  |              |------------->|              |              |
  |              |              | decrypt with |              |
  |              |              | pairing key  |              |
  |              |              | parse JSON   |              |
  |              |              | handle       |              |
  |              |              | SessionPropose|             |
  |              |              |              |              |
  |              |              | proposal     |              |
  |              |              | Received()   |              |
  |              |              |------------->|              |
  |              |              |              | store in     |
  |              |              |              | pending      |
  |              |              |              |              |
  |              |              |              | proposal     |
  |              |              |              | Received()   |
  |              |              |              |------------->|
  |              |              |              |              | Show popup:
  |              |              |              |              | "dApp wants
  |              |              |              |              |  to connect"

Step 4: User approves proposal
+------+      +------+      +-------+      +-------+      +------+
| User | ---> | QML  | ---> |  Mod  | ---> | Proto | ---> | Sess |
+------+      +------+      +-------+      +-------+      +------+
  |             |              |              |              |
  | Click       |              |              |              |
  | "Connect"   |              |              |              |
  |------------>|              |              |              |
  |             | approve      |              |              |
  |             | Proposal()   |              |              |
  |             |------------->|              |              |
  |             |              | approve      |              |
  |             |              | Proposal()   |              |
  |             |              |------------->|              |
  |             |              |              | build        |
  |             |              |              | namespaces   |
  |             |              |              |              |
  |             |              |              | derive       |
  |             |              |              | SessionKey() |
  |             |              |              |------------->|
  |             |              |              |              | X25519 DH
  |             |              |              |              | HKDF -> symKey
  |             |              |              |              | SHA256 -> topic
  |             |              |              |<-------------|
  |             |              |              | subscribe    |
  |             |              |              | (session     |
  |             |              |              |  topic)      |

Step 5: Send session response and settle
+-------+      +-------+      +-------+      +-------+
| Proto | ---> | Trans | ---> | Relay | ---> | dApp  |
+-------+      +-------+      +-------+      +-------+
  |              |              |              |
  | send         |              |              |
  | Propose      |              |              |
  | Response     |              |              |
  |------------->|              |              |
  |              | publish      |              |
  |              | (encrypted)  |              |
  |              |------------->|              |
  |              |              |------------->|
  |              |              |              | Proposal accepted
  | send         |              |              |
  | Session      |              |              |
  | Settle       |              |              |
  |------------->|              |              |
  |              | publish      |              |
  |              | (encrypted)  |              |
  |              |------------->|              |
  |              |              |------------->|
  |              |              |              | Session established!
  |              |              |              |
  | saveSession()|              |              |
  | (persist to  |              |              |
  |  disk)       |              |              |
  |              |              |              |
  | session      |              |              |
  | Established()|              |              |
  |    [back to DapModuleWeb3 and QML]        |
```

---

## 2. HTTP Connect Flow

```
+=========================================================================+
|                         HTTP CONNECT FLOW                              |
+=========================================================================+

Участники:
  [dApp]  - Web application in browser
  [TCP]   - DapWebServerController (TCP server on port 8045)
  [HTTP]  - HttpProtocol
  [QML]   - QML/UI layer
  [User]  - Human user

Step 1: dApp sends Connect request
+------+                     +------+
| dApp |                     | TCP  |
+------+                     +------+
   |                            |
   | GET /?method=Connect       |
   |     &dappName=MyApp        |
   | HTTP/1.1                   |
   | Host: localhost:8045       |
   | Origin: http://mydapp.com  |
   |--------------------------->|
   |                            |
   |                            |

Step 2: Parse and create proposal
+------+      +-------+      +------+
| TCP  | ---> | HTTP  | ---> | QML  |
+------+      +-------+      +------+
   |             |              |
   | onTcp       |              |
   | Client      |              |
   | Request()   |              |
   |------------>|              |
   |             | parse        |
   |             | HttpRequest  |
   |             |              |
   |             | Check        |
   |             | blocklist    |
   |             |              |
   |             | Check        |
   |             | existing     |
   |             | session      |
   |             |              |
   |             | [No existing |
   |             |  session]    |
   |             |              |
   |             | Create       |
   |             | Connection   |
   |             | Proposal     |
   |             |              |
   |             | store in     |
   |             | pending      |
   |             |              |
   |             | proposal     |
   |             | Received()   |
   |             |------------->|
   |             |              | Show popup:
   |             |              | "MyApp from
   |             |              |  mydapp.com
   |             |              |  wants access"

Step 3: User approves
+------+      +------+      +-------+      +------+
| User | ---> | QML  | ---> | HTTP  | ---> | TCP  |
+------+      +------+      +-------+      +------+
   |             |              |             |
   | Click       |              |             |
   | "Allow"     |              |             |
   |------------>|              |             |
   |             | approve      |             |
   |             | Proposal()   |             |
   |             |------------->|             |
   |             |              | generate    |
   |             |              | SessionToken|
   |             |              | (hash)      |
   |             |              |             |
   |             |              | Create      |
   |             |              | HttpSession |
   |             |              |             |
   |             |              | m_valid     |
   |             |              | Tokens      |
   |             |              | .insert()   |
   |             |              |             |
   |             |              | save        |
   |             |              | Sessions()  |
   |             |              |             |
   |             |              | send        |
   |             |              | HttpSuccess |
   |             |              |------------>|
   |             |              |             | Response:
   |             |              |             | {"status":"ok",
   |             |              |             |  "data":{"id":"abc..."}}
   |             |              |             |
   |             |              | session     |
   |             |              | Established |
   |             |              |   [back to DapModuleWeb3 and QML]

Step 4: Subsequent requests
+------+      +------+      +-------+
| dApp | ---> | TCP  | ---> | HTTP  |
+------+      +------+      +-------+
   |             |              |
   | GET /?method=GetWallets    |
   |     &id=abc123...          |
   |------------>|              |
   |             |------------->|
   |             |              | Check token:
   |             |              | isValidSession
   |             |              | Token()
   |             |              |
   |             |              | [Valid]
   |             |              | handleMethod
   |             |              | Command()
   |             |              |
   |             |              | emit request
   |             |              | Received()
   |             |              |    [to DapModuleWeb3]
```

---

## 3. Request Execution Flow

```
+=========================================================================+
|                      REQUEST EXECUTION FLOW                            |
+=========================================================================+

Участники:
  [Proto]  - IWeb3Protocol (WcProtocol or HttpProtocol)
  [Mod]    - DapModuleWeb3
  [Disp]   - Web3Dispatcher
  [Reg]    - Web3MethodRegistry
  [Method] - Web3Method implementation
  [AppCmd] - AppCommandDispatcher
  [Task]   - DapTaskRunner
  [Cmd]    - DapAbstractCommand (e.g., DapGetListWalletManager)
  [Node]   - Cellframe Node

PART A: Receive request
+-------+      +-------+      +-------+
| Proto | ---> |  Mod  | ---> | Disp  |
+-------+      +-------+      +-------+
   |              |              |
   | request      |              |
   | Received()   |              |
   | (session,    |              |
   |  requestId,  |              |
   |  method,     |              |
   |  params)     |              |
   |------------->|              |
   |              | Store        |
   |              | request      |
   |              | context      |
   |              |              |
   |              | Create       |
   |              | Dispatcher   |
   |              | Context      |
   |              |              |
   |              | dispatch()   |
   |              |------------->|

PART B: Route to method
+-------+      +-------+      +--------+
| Disp  | ---> |  Reg  | ---> | Method |
+-------+      +-------+      +--------+
   |              |               |
   | find         |               |
   | Method()     |               |
   |------------->|               |
   |              | lookup by     |
   |              | name or       |
   |              | alias         |
   |              |               |
   |<-------------|               |
   | Web3Method*  |               |
   |              |               |
   | Check        |               |
   | handlesExec  |               |
   | Directly()   |               |
   |              |               |

BRANCH 1: Direct Method (e.g., ping)
+-------+      +--------+
| Disp  | ---> | Method |
+-------+      +--------+
   |              |
   | Check quotas |
   |              |
   | [Auto        |
   |  Approved]   |
   |              |
   | execute()    |
   |------------->|
   |              | Process
   |              | locally
   |              |
   |<-------------|
   | Result       |

BRANCH 2: Command Method (e.g., getWallets)
+-------+      +--------+      +--------+      +------+      +------+
| Disp  | ---> | Method | ---> | AppCmd | ---> | Task | ---> | Cmd  |
+-------+      +--------+      +--------+      +------+      +------+
   |              |               |              |             |
   | preprocess   |               |              |             |
   | Request()    |               |              |             |
   |------------->|               |              |             |
   |              | Map params    |              |             |
   |              | to internal   |              |             |
   |              | keys          |              |             |
   |<-------------|               |              |             |
   | QVariantMap  |               |              |             |
   |              |               |              |             |
   | Get/Create   |               |              |             |
   | Execution    |               |              |             |
   | Session      |               |              |             |
   |              |               |              |             |
   | Create       |               |              |             |
   | Command      |               |              |             |
   | Request      |               |              |             |
   |              |               |              |             |
   | dispatch()   |               |              |             |
   |-------------------------->   |              |             |
   |              |               | Check        |             |
   |              |               | permissions  |             |
   |              |               |              |             |
   |              |               | Check quotas |             |
   |              |               |              |             |
   |              |               | [Needs       |             |
   |              |               |  Approval?]  |             |
   |              |               |              |             |
   |              |               | run()        |             |
   |              |               |------------->|             |
   |              |               |              | create      |
   |              |               |              | Worker      |
   |              |               |              |------------>|
   |              |               |              |             | execute()

PART C: Command execution
+------+      +------+      +------+
| Cmd  | ---> | Node | ---> | Cmd  |
+------+      +------+      +------+
   |             |              |
   | request     |              |
   | ToNode()    |              |
   |------------>|              |
   |             | Process      |
   |             | CLI/RPC      |
   |             |              |
   |<------------|              |
   | Response    |              |
   |             |              |
   | dataGeted   |              |
   | Signal()    |              |
   |---------------------------->|
   |             |              |
   |             |              | Callback
   |             |              | to TaskRunner

PART D: Response flow
+------+      +--------+      +-------+      +-------+      +-------+
| Task | ---> | Method | ---> | Disp  | ---> |  Mod  | ---> | Proto |
+------+      +--------+      +-------+      +-------+      +-------+
   |              |              |              |              |
   | Callback     |              |              |              |
   | with result  |              |              |              |
   |------------->|              |              |              |
   |              | postprocess  |              |              |
   |              | Response()   |              |              |
   |              |              |              |              |
   |              |------------->|              |              |
   |              | QJsonValue   |              |              |
   |              |              |              |              |
   |              |              | ctx.on       |              |
   |              |              | Response()   |              |
   |              |              |------------->|              |
   |              |              |              | send         |
   |              |              |              | Response()   |
   |              |              |              |------------->|
   |              |              |              |              | Encrypt
   |              |              |              |              | (if WC)
   |              |              |              |              | Send to
   |              |              |              |              | dApp
```

---

## 4. Approval Flow

```
+=========================================================================+
|                         APPROVAL FLOW                                  |
+=========================================================================+

Когда метод требует подтверждения (requiresApproval() == true):

+-------+      +-------+      +------+      +------+
| Disp  | ---> |  Mod  | ---> | QML  | ---> | User |
+-------+      +-------+      +------+      +------+
   |              |              |             |
   | Check quotas |              |             |
   |              |              |             |
   | [Approval    |              |             |
   |  Required]   |              |             |
   |              |              |             |
   | Store in     |              |             |
   | pending      |              |             |
   | Approvals    |              |             |
   |              |              |             |
   | emit direct  |              |             |
   | Method       |              |             |
   | Approval     |              |             |
   | Required()   |              |             |
   |------------->|              |             |
   |              | forward      |             |
   |              | signal       |             |
   |              |------------->|             |
   |              |              | Show        |
   |              |              | Approval    |
   |              |              | Popup       |
   |              |              |             |
   |              |              | Display:    |
   |              |              | - Method    |
   |              |              | - Params    |
   |              |              | - Session   |
   |              |              |   info      |
   |              |              |             |
   |              |              |<------------|
   |              |              | User clicks |
   |              |              | Approve     |
   |              |              |             |
   |              |<-------------|             |
   |              | approve      |             |
   |              | Direct       |             |
   |              | Method()     |             |
   |              |              |             |
   |<-------------|              |             |
   | approve      |              |             |
   | Direct       |              |             |
   | Method()     |              |             |
   |              |              |             |
   | Take from    |              |             |
   | pending      |              |             |
   |              |              |             |
   | execute()    |              |             |
   |   [continues normal flow]   |             |

Rejection flow:
+------+      +------+      +-------+      +-------+
| User | ---> | QML  | ---> |  Mod  | ---> | Disp  |
+------+      +------+      +-------+      +-------+
   |             |              |              |
   | Click       |              |              |
   | "Reject"    |              |              |
   |------------>|              |              |
   |             | reject       |              |
   |             | Direct       |              |
   |             | Method()     |              |
   |             |------------->|              |
   |             |              |------------->|
   |             |              |              | Take from
   |             |              |              | pending
   |             |              |              |
   |             |              |              | ctx.onError()
   |             |              |              | with code
   |             |              |              | -32003
   |             |              |              |
   |             |              |              | [Response
   |             |              |              |  to dApp:
   |             |              |              |  "User rejected"]
```

---

## 5. Session Restoration Flow

```
+=========================================================================+
|                     SESSION RESTORATION FLOW                           |
+=========================================================================+

При запуске приложения:

WalletConnect:
+-------+      +------+      +-------+      +-------+
| Proto | ---> | Sess | ---> |  Mod  | ---> | QML   |
+-------+      +------+      +-------+      +-------+
   |              |              |              |
   | loadSession()|              |              |
   |              |              |              |
   | Read from:   |              |              |
   | wc_session.json             |              |
   |              |              |              |
   | fromJson()   |              |              |
   |------------->|              |              |
   |              | Restore:     |              |
   |              | - topic      |              |
   |              | - keys       |              |
   |              | - peer meta  |              |
   |              | - namespaces |              |
   |<-------------|              |              |
   |              |              |              |
   | Check expiry |              |              |
   |              |              |              |
   | [Not expired]|              |              |
   |              |              |              |
   | Resubscribe  |              |              |
   | to session   |              |              |
   | topic        |              |              |
   |              |              |              |
   | session      |              |              |
   | Established()|              |              |
   |------------------------>    |              |
   |              |              | forward      |
   |              |              |------------->|
   |              |              |              | Update UI
   |              |              |              | with active
   |              |              |              | session

HTTP:
+-------+      +-------+      +-------+
| HTTP  | ---> |  Mod  | ---> | QML   |
+-------+      +-------+      +-------+
   |              |              |
   | loadSessions()|             |
   |              |              |
   | Read from:   |              |
   | http_sessions.json          |
   |              |              |
   | For each     |              |
   | session:     |              |
   |              |              |
   | Check expiry |              |
   |              |              |
   | [Not expired]|              |
   |              |              |
   | Create       |              |
   | HttpSession  |              |
   |              |              |
   | m_validTokens|              |
   | .insert()    |              |
   |              |              |
   | session      |              |
   | Established()|              |
   |------------->|              |
   |              |------------->|
   |              |              | Update
   |              |              | session
   |              |              | list
```

---

## 6. iOS Bridge Flow

```
+=========================================================================+
|                        iOS BRIDGE FLOW                                 |
+=========================================================================+

Problem:
  WKWebView cannot connect to localhost:8045 due to iOS process isolation

Solution:
  JavaScript polyfill intercepts fetch() and routes through native bridge

+------------+      +----------------+      +------------------+
| WKWebView  |      | JS Polyfill    |      | Native Bridge    |
| (dApp page)|      | (CellframeBridge.js)  | (IOSWebViewBridge)|
+-----+------+      +-------+--------+      +--------+---------+
      |                     |                        |
      | Page loads          |                        |
      |-------------------->|                        |
      |                     | Inject polyfill        |
      |                     |----------------------->|
      |                     |                        | Polyfill
      |                     |                        | overrides:
      |                     |                        | - fetch()
      |                     |                        | - XMLHttpRequest
      |                     |                        |
      | dApp calls          |                        |
      | fetch("http://      |                        |
      |   localhost:8045/   |                        |
      |   ?method=...")     |                        |
      |-------------------->|                        |
      |                     | Check URL              |
      |                     |                        |
      |                     | [Is localhost:8045]    |
      |                     |                        |
      |                     | Convert to JSON        |
      |                     | {                      |
      |                     |   path: "/",           |
      |                     |   query: "method=...", |
      |                     |   pageOrigin: "..."    |
      |                     | }                      |
      |                     |                        |
      |                     | window.webkit.         |
      |                     | messageHandlers.       |
      |                     | cellframeBridge.       |
      |                     | postMessage()          |
      |                     |----------------------->|
      |                     |                        |

+------------------+      +-------------+      +-------------+
| Native Bridge    | ---> | HttpProtocol| ---> | Dispatcher  |
| (IOSWebViewBridge)|     |             |      |             |
+--------+---------+      +------+------+      +------+------+
         |                       |                    |
         | bridgeCallback        |                    |
         | Handler()             |                    |
         |                       |                    |
         | Convert to legacy     |                    |
         | HTTP format:          |                    |
         | "GET /?method=..."    |                    |
         |                       |                    |
         | Use negative socketId |                    |
         | to identify bridge    |                    |
         | request               |                    |
         |                       |                    |
         | handleBridge          |                    |
         | Request()             |                    |
         |---------------------->|                    |
         |                       | Process as         |
         |                       | normal HTTP        |
         |                       | request            |
         |                       |------------------->|
         |                       |                    | Dispatch
         |                       |                    | to method
         |                       |                    |
         |                       |<-------------------|
         |                       | Result             |
         |                       |                    |
         | sendBridge            |                    |
         | Response()            |                    |
         |<----------------------|                    |

+------------------+      +----------------+      +------------+
| Native Bridge    | ---> | JS Polyfill    | ---> | WKWebView  |
| (IOSWebViewBridge)|     | (CellframeBridge.js)  | (dApp page)|
+--------+---------+      +-------+--------+      +-----+------+
         |                        |                     |
         | ios_sendBridge         |                     |
         | Response()             |                     |
         |                        |                     |
         | evaluateJavaScript:    |                     |
         | "window.cellframe      |                     |
         |   .__resolveRequest(   |                     |
         |     <requestId>,       |                     |
         |     <response>)"       |                     |
         |----------------------->|                     |
         |                        | Find pending        |
         |                        | Promise             |
         |                        |                     |
         |                        | resolve(response)   |
         |                        |-------------------->|
         |                        |                     | dApp receives
         |                        |                     | response as if
         |                        |                     | from localhost
```

---

## 7. Quota Check Flow

```
+=========================================================================+
|                        QUOTA CHECK FLOW                                |
+=========================================================================+

+-------+      +-------+      +--------+      +--------+
| Disp  | ---> | ExecS | ---> | Quota  | ---> | Result |
+-------+      +-------+      +--------+      +--------+
   |              |              |              |
   | checkMethod  |              |              |
   | Permission() |              |              |
   |              |              |              |
   | Get          |              |              |
   | Execution    |              |              |
   | Session      |              |              |
   |------------->|              |              |
   |              |              |              |
   | check        |              |              |
   | Quotas()     |              |              |
   |------------->|              |              |
   |              | Evaluate     |              |
   |              | quotas:      |              |
   |              |              |              |
   |              | 1. Session   |              |
   |              |    allowed   |              |
   |              |    methods?  |              |
   |              |              |              |
   |              | 2. Rate      |              |
   |              |    limit?    |              |
   |              |              |              |
   |              | 3. Amount    |              |
   |              |    limits?   |              |
   |              |              |              |
   |              | 4. Command   |              |
   |              |    specific  |              |
   |              |    rules?    |              |
   |              |              |              |
   |              |------------->|              |
   |              |              | Determine:   |
   |              |              |              |
   |              |              | AutoApproved |
   |              |              | - Safe read  |
   |              |              |   operation  |
   |              |              | - Within     |
   |              |              |   limits     |
   |              |              |              |
   |              |              | Approval     |
   |              |              | Required     |
   |              |              | - Write      |
   |              |              |   operation  |
   |              |              | - Over limit |
   |              |              |              |
   |              |              | Denied       |
   |              |              | - Not        |
   |              |              |   allowed    |
   |              |              | - Blocked    |
   |              |              |              |
   |<-----------------------------|              |
   | QuotaCheck   |              |              |
   | Result       |              |              |

QuotaCheckResult structure:
+------------------+
| QuotaCheckResult |
+------------------+
| decision:        |
|   - AutoApproved |
|   - Approval     |
|     Required     |
|   - Denied       |
|                  |
| message: QString |
|   (explanation)  |
+------------------+
```

---

## 8. Method Registration Flow

```
+=========================================================================+
|                     METHOD REGISTRATION FLOW                           |
+=========================================================================+

At program startup (static initialization):

+--------+      +------------+      +----------+
| Macro  | ---> | Registrar  | ---> | Registry |
+--------+      +------------+      +----------+
   |                 |                   |
   | REGISTER_WEB3   |                   |
   | _METHOD(Class)  |                   |
   |                 |                   |
   | Creates static: |                   |
   | Web3Method      |                   |
   | Registrar<Class>|                   |
   |---------------->|                   |
   |                 | Constructor       |
   |                 | called at         |
   |                 | static init       |
   |                 |                   |
   |                 | Create instance:  |
   |                 | make_unique<Class>|
   |                 |                   |
   |                 | register          |
   |                 | Method()          |
   |                 |------------------>|
   |                 |                   | Store in
   |                 |                   | m_methods
   |                 |                   | [name -> method]
   |                 |                   |
   |                 |                   | Register
   |                 |                   | aliases in
   |                 |                   | m_aliases
   |                 |                   | [alias -> name]
   |                 |                   |
   |                 |                   | Log:
   |                 |                   | "Registering
   |                 |                   |  method: ..."

Example:
  // In WalletMethods.h:
  class GetWalletsMethod : public Web3Method { ... };
  REGISTER_WEB3_METHOD(GetWalletsMethod)
  
  // Expands to:
  static Web3::Web3MethodRegistrar<GetWalletsMethod> 
         s_GetWalletsMethod_registrar;
```

