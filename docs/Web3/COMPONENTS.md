# Web3 Module - Components Reference

Краткий справочник всех компонентов модуля Web3.

---

## 1. Core Components

### DapModuleWeb3

**Путь:** `Core/DapModuleWeb3.h/cpp`

**Роль:** QML Facade - единая точка входа для UI.

**Ключевые обязанности:**
- Инициализация и управление протоколами
- Агрегация сессий со всех протоколов
- Маршрутизация proposals к протоколам
- Обработка deep links (wc:, cfw:)
- Предоставление данных для QML bindings

**QML Properties:**
| Property | Type | Description |
|----------|------|-------------|
| activeSessions | QVariantList | Все активные сессии |
| activeSessionCount | int | Количество сессий |
| availableMethods | QStringList | Список методов |
| registeredProtocols | QStringList | Список протоколов |
| protocolsStatus | QVariantMap | Статус протоколов |

**Q_INVOKABLE Methods:**
| Method | Description |
|--------|-------------|
| initiatePairing(protocolId, data) | Начать pairing |
| reconnectProtocol(protocolId) | Переподключить протокол |
| disconnectSession(sessionId) | Отключить сессию |
| approveProposal(proposalId, userParams) | Одобрить proposal |
| rejectProposal(proposalId, reason) | Отклонить proposal |
| approveDirectMethod(requestId) | Одобрить direct method |
| rejectDirectMethod(requestId, reason) | Отклонить direct method |
| handleDeepLinkUri(uri) | Обработать deep link |

---

### Web3Dispatcher

**Путь:** `Core/Web3Dispatcher.h/cpp`

**Роль:** Маршрутизатор запросов к методам.

**Ключевые обязанности:**
- Поиск методов в Web3MethodRegistry
- Проверка квот через checkMethodPermission()
- Dispatch direct methods (execute inline)
- Dispatch command methods (через AppCommandDispatcher)
- Управление pending approvals

**Типы методов:**
- **Direct** - `handlesExecutionDirectly() == true` - выполняются inline
- **Command** - `handlesExecutionDirectly() == false` - через DapTaskRunner

---

### Web3Method

**Путь:** `Core/Web3Method.h/cpp`

**Роль:** Базовый класс для всех Web3 методов.

**Virtual методы:**
| Method | Required | Description |
|--------|----------|-------------|
| methodName() | Yes | Имя метода (cellframe_xxx) |
| commandClass() | Yes | Класс DapCommand |
| methodAliases() | No | Альтернативные имена |
| description() | No | Описание |
| category() | No | Категория (wallet, transaction, ...) |
| requiresApproval() | No | Требует подтверждения? |
| handlesExecutionDirectly() | No | Inline execution? |
| parameters() | No | Декларация параметров |

**ParamDef System:**
```cpp
ParamList parameters() const override {
    return {
        Param::Required("wallet", ParamType::String)
            .aliases({"walletName"})
            .internalKey(Dap::KeysParam::WALLET_NAME)
            .description("Wallet name"),
    };
}
```

---

### Web3MethodRegistry

**Путь:** `Core/Web3Method.h/cpp` (часть)

**Роль:** Singleton реестр методов.

**Методы:**
| Method | Description |
|--------|-------------|
| instance() | Получить singleton |
| registerMethod(method) | Зарегистрировать метод |
| findMethod(name) | Найти по имени или alias |
| resolveAlias(alias) | Alias -> canonical name |
| getMethodNames() | Список имён |
| getMethodsByCategory(cat) | Методы категории |

**Авторегистрация:**
```cpp
REGISTER_WEB3_METHOD(MyMethod)
```

---

## 2. Protocol Layer

### IWeb3Protocol

**Путь:** `Core/IWeb3Protocol.h`

**Роль:** Интерфейс для всех протоколов.

**Ключевые методы:**
| Method | Description |
|--------|-------------|
| protocolId() | "walletconnect", "http" |
| start() / stop() | Lifecycle |
| isRunning() | Статус |
| hasRelayConnection() | Использует relay? |
| canInitiatePairing() | Может начать pairing? |
| sendResponse() / sendError() | Отправка ответа |
| activeSessions() | Список сессий |
| approveProposal() / rejectProposal() | Proposals |

**Signals:**
- sessionEstablished(IWeb3Session*)
- sessionClosed(sessionId, reason)
- requestReceived(session, requestId, method, params)
- proposalReceived(proposalInfo)
- error(errorMessage)

---

### HttpProtocol

**Путь:** `Protocol/HTTP/HttpProtocol.h/cpp`

**Роль:** Legacy HTTP API протокол.

**Особенности:**
- TCP сервер на порту 8045
- Token-based sessions (Connect -> получить id)
- Blocklist сайтов
- Disabled commands
- iOS WebView bridge integration
- Session persistence в JSON

**Legacy формат:**
```
GET /?method=GetWallets&id=abc123 HTTP/1.1
```

**Response:**
```json
{"status": "ok", "data": {...}}
```

---

### WcProtocol

**Путь:** `Protocol/WalletConnect/WcProtocol.h/cpp`

**Роль:** WalletConnect v2 протокол.

**Особенности:**
- WebSocket соединение с relay сервером
- X25519 key exchange
- ChaCha20-Poly1305 encryption
- JWT authentication (Ed25519)
- Session persistence в JSON
- QR code / deep link pairing

**Константы:**
- RELAY_URL: wss://relay.walletconnect.org
- CELLFRAME_NAMESPACE: "cellframe"
- PAIRING_TIMEOUT: 10 seconds

---

### WcSession

**Путь:** `Protocol/WalletConnect/WcSession.h/cpp`

**Роль:** WalletConnect сессия с криптографией.

**Данные:**
- Topics (session, pairing)
- X25519 key pair
- Symmetric keys (pairing, session)
- Peer metadata (name, url, icon)
- Namespaces (chains, methods, accounts)
- Expiry

**Crypto методы:**
| Method | Description |
|--------|-------------|
| generateKeyPair() | New X25519 pair |
| deriveSessionKey(peerPubKey) | DH -> HKDF -> topic |
| encrypt(topic, plaintext) | ChaCha20 encrypt |
| decrypt(topic, ciphertext) | ChaCha20 decrypt |

---

### WcTransport

**Путь:** `Protocol/WalletConnect/WcTransport.h/cpp`

**Роль:** WebSocket клиент к WalletConnect relay.

**Наследует:** DapWsClient (auto reconnect, keepalive)

**Особенности:**
- JWT authentication при подключении
- IRN protocol (subscribe/publish)
- Topic management

**Signals:**
- topicSubscribed(topic)
- messageReceived(topic, message)
- error(errorMessage)

---

### WcCrypto

**Путь:** `Protocol/WalletConnect/WcCrypto.h/cpp`

**Роль:** Криптографические функции для WalletConnect.

**Функции:**
| Function | Description |
|----------|-------------|
| generateX25519KeyPair() | Generate key pair |
| x25519DH(privKey, pubKey) | Diffie-Hellman |
| deriveSymmetricKey(sharedSecret) | HKDF-SHA256 |
| chachaEncrypt(key, plaintext) | ChaCha20-Poly1305 |
| chachaDecrypt(key, ciphertext) | ChaCha20-Poly1305 |
| generateEd25519KeyPair() | For JWT signing |
| signEd25519(privKey, message) | Sign |
| createRelayJwt(keyPair, aud) | Create JWT |

---

### HttpSession

**Путь:** `Protocol/HTTP/HttpSession.h/cpp`

**Роль:** Простая HTTP сессия.

**Данные:**
- clientId (token)
- peerName, peerUrl
- connectedWallets
- connectedAt, expiresAt

**Методы:**
- touch() - продлить expiry
- toJson() / fromJson() - persistence

---

## 3. Session Layer

### IWeb3Session

**Путь:** `Core/IWeb3Session.h`

**Роль:** Интерфейс сессии.

**Свойства:**
| Property | Description |
|----------|-------------|
| sessionId() | Уникальный ID |
| protocolId() | Протокол |
| peerName() | Имя dApp |
| peerUrl() | URL dApp |
| peerIcon() | Иконка |
| isActive() | Активна? |
| connectedAt() | Время соединения |
| expiresAt() | Время истечения |
| connectedWallets() | Подключённые кошельки |

---

### Web3ExecutionSession

**Путь:** `Core/Web3ExecutionSession.h/cpp`

**Роль:** Адаптер IWeb3Session -> IExecutionSession.

**Назначение:** Позволяет Web3 сессиям использоваться в AppCommandDispatcher с полной системой квот.

**IExecutionSession методы:**
| Method | Description |
|--------|-------------|
| source() | SessionSource::Web3 |
| allowedNetworks() | Из connectedChains |
| allowedWallets() | Из connectedWallets |
| canExecuteCommand() | Проверка permissions |
| checkQuotas() | Проверка квот |

---

## 4. Factory

### Web3ProtocolFactory

**Путь:** `Protocol/Web3ProtocolFactory.h/cpp`

**Роль:** Фабрика протоколов.

**Методы:**
| Method | Description |
|--------|-------------|
| instance() | Singleton |
| registerProtocol(id, creator) | Зарегистрировать |
| createProtocol(id, config, parent) | Создать инстанс |
| availableProtocols() | Список протоколов |

**Авторегистрация:**
```cpp
REGISTER_WEB3_PROTOCOL(MyProtocol, "myproto")
```

---

## 5. Methods

### Категории методов

| Category | File | Methods |
|----------|------|---------|
| wallet | WalletMethods.h | getWallets, getWalletData, getWalletsWithData, getWalletOutputs |
| transaction | TransactionMethods.h | sendTransaction⚠️, txCreateJson⚠️, condTxCreate⚠️, getHistory |
| network | NetworkMethods.h | getNetworks, getFee, getNetId, getState |
| staking | StakingMethods.h | stake⚠️, unstake⚠️, delegate⚠️, undelegate⚠️, getStakeKeys |
| dex | DexMethods.h | getDexPairs, getDexPairRate, orderPurchase⚠️ |
| node | NodeMethods.h | getStatus, getIP, getNodesList, nodeAdd |
| certificate | CertificateMethods.h | getCertificates, createCert⚠️ |
| mempool | MempoolMethods.h | getMempoolTxs, getMempoolInfo |
| queue | QueueMethods.h | queueList, queueRemove, queueRetry, queueClear |
| voting | VotingMethods.h | getPollsList, getPollInfo, createPoll⚠️, vote⚠️ |
| vpn | VpnMethods.h | getServers |
| walletshared | WalletSharedMethods.h | getSharedFunds, signSharedTx⚠️, rejectSharedTx |
| info | InfoMethods.h | ping, getMethods, getVersions |
| session | SessionMethods.h | connect⚠️, disconnect, checkMethodPermission |

⚠️ = requiresApproval() == true

---

## 6. iOS Bridge

### Компоненты

| Component | Path | Description |
|-----------|------|-------------|
| CellframeBridge.js | os/ios/ | JS polyfill для fetch/XHR |
| IOSWebViewBridge.mm | os/ios/ | Obj-C++ bridge handler |
| IOSBridgeIntegration.cpp | Protocol/HTTP/ | Интеграция с HttpProtocol |

### Как работает

1. JS polyfill инжектируется в WKWebView
2. fetch() к localhost:8045 перехватывается
3. Запрос конвертируется в JSON
4. postMessage() к native bridge
5. HttpProtocol обрабатывает как обычный HTTP
6. Ответ через evaluateJavaScript() -> resolve Promise

---

## 7. Persistence

### Файлы

| Protocol | File | Content |
|----------|------|---------|
| WalletConnect | ~/.config/cellframe-wallet/wc_session.json | Session data with crypto keys |
| HTTP | ~/.config/cellframe-wallet/http_sessions.json | Sessions array + valid tokens |

### WalletConnect JSON structure

```json
{
  "topic": "session_topic_hash",
  "pairingTopic": "pairing_topic_hash",
  "sessionSymKey": "base64_encoded_key",
  "privateKey": "hex_encoded_privkey",
  "publicKey": "hex_encoded_pubkey",
  "controller": "did:key:...",
  "expiry": 1735123456,
  "peer": {
    "name": "dApp Name",
    "url": "https://dapp.com",
    "icons": ["https://..."]
  },
  "namespaces": {
    "cellframe": {
      "chains": ["cellframe:Backbone"],
      "methods": ["cellframe_getWallets", ...],
      "accounts": ["cellframe:Backbone:abc123..."]
    }
  }
}
```

### HTTP JSON structure

```json
{
  "sessions": [
    {
      "clientId": "session_token_hash",
      "peerName": "dApp Name",
      "peerUrl": "http://dapp.com",
      "active": true,
      "connectedAt": 1735123456,
      "expiresAt": 1735209856,
      "connectedWallets": ["wallet1", "wallet2"]
    }
  ],
  "validTokens": ["hash1", "hash2"],
  "savedAt": 1735123456
}
```

---

## 8. Signals Flow Summary

```
Protocol Layer           Core Layer              QML Layer
--------------           ----------              ---------
                                            
proposalReceived() ----> proposalReceived() ----> onProposalReceived()
                              |                        |
                              v                        v
                         store in             Show proposal popup
                         pending              
                                            
sessionEstablished() --> sessionEstablished() -> onSessionEstablished()
                              |                        |
                              v                        v
                         sessions              Update session list
                         Changed()
                                            
sessionClosed() -------> sessionDisconnected() -> onSessionDisconnected()
                              |                        |
                              v                        v
                         cleanup               Update session list
                         contexts              
                                            
requestReceived() -----> dispatch() ---------> [internal processing]
                              |                        
                              v                        
                         [direct or command]   
                              |
                              v (if approval needed)
                         directMethod --------> onDirectMethodApproval()
                         ApprovalRequired()           |
                                                     v
                                             Show approval popup
```

---

## 9. Error Codes

| Code | Name | Description |
|------|------|-------------|
| -32601 | Method not found | Метод не зарегистрирован |
| -32602 | Invalid params | Ошибка валидации параметров |
| -32603 | Internal error | Внутренняя ошибка |
| -32003 | User rejected | Пользователь отклонил запрос |
| -32004 | Not permitted | Метод не разрешён для сессии |

