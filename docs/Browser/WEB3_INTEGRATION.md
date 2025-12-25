# Browser <-> Web3 Integration

## Обзор

Browser модуль интегрирован с Web3 модулем для обеспечения полноценного 
взаимодействия dApps с блокчейном Cellframe.

## Архитектура интеграции

```
+-------------------------------------------------------------------+
|                          Cellframe Wallet                         |
+-------------------------------------------------------------------+
|                                                                   |
|  +---------------------+         +-----------------------------+  |
|  |   DapModuleBrowser  |         |      DapModuleWeb3          |  |
|  +---------------------+         +-----------------------------+  |
|  | - Controls WebView  |         | - Manages protocols         |  |
|  | - Handles UI state  |         | - Routes requests           |  |
|  +---------------------+         | - Session management        |  |
|           |                      +-----------------------------+  |
|           |                                  |                    |
|           v                                  v                    |
|  +---------------------+         +-----------------------------+  |
|  |     QML WebView     |         |      Web3Dispatcher         |  |
|  +---------------------+         +-----------------------------+  |
|           |                      |   - Method lookup           |  |
|           | HTTP Requests        |   - Quota checking          |  |
|           | to localhost:8045    |   - Approval flow           |  |
|           |                      +-----------------------------+  |
|           |                                  |                    |
|           |                                  v                    |
|           |                      +-----------------------------+  |
|           |                      |      Web3MethodRegistry     |  |
|           |                      +-----------------------------+  |
|           |                      | - GetWallets, SendTx, etc.  |  |
|           v                      +-----------------------------+  |
|  +---------------------+                     |                    |
|  |    HttpProtocol     |<--------------------+                    |
|  +---------------------+                                          |
|  | - TCP Server :8045  |                                          |
|  | - Session mgmt      |                                          |
|  | - iOS Bridge        |                                          |
|  +---------------------+                                          |
|                                                                   |
+-------------------------------------------------------------------+
```

## Протоколы взаимодействия

### 1. HTTP Protocol (localhost:8045)

**Используется для:**
- Web dApps в браузере
- Встроенный Browser модуль
- Desktop приложения

**Формат запроса (Legacy):**
```
GET /?method=GetWallets&id=SESSION_TOKEN&param1=value1 HTTP/1.1
Origin: https://dapp.example.com
```

**Формат ответа:**
```json
{
    "status": "ok",
    "data": { ... }
}
```

```json
{
    "status": "bad",
    "errorMsg": "Error description"
}
```

### 2. WalletConnect Protocol

**Используется для:**
- Мобильные dApps
- Deep linking (wc: URI)
- QR-code pairing

**Не связан напрямую с Browser модулем**, но является альтернативным 
способом подключения dApps к кошельку.

## Connect Flow через Browser

```
+---------------+                     +---------------+
|     dApp      |                     |    Wallet     |
| (in Browser)  |                     |               |
+---------------+                     +---------------+
       |                                     |
       | 1. GET /?method=Connect             |
       |     Origin: https://dapp.com        |
       |------------------------------------>|
       |                                     |
       |                        2. Check existing session
       |                        3. If exists, return token
       |                                     |
       |                        4. If new, create proposal
       |                                     |
       |                              +-------------+
       |                              | Show UI     |
       |                              | Approval    |
       |                              | Dialog      |
       |                              +-------------+
       |                                     |
       |                        5. User approves
       |                                     |
       |                        6. Create session
       |                        7. Generate token
       |                                     |
       | <-----------------------------------|
       |     {"status":"ok",                 |
       |      "data":{"id":"TOKEN"}}         |
       |                                     |
       | 8. Store token                      |
       |                                     |
       | 9. GET /?method=GetWallets          |
       |         &id=TOKEN                   |
       |------------------------------------>|
       |                                     |
       |                        10. Validate token
       |                        11. Execute method
       |                                     |
       | <-----------------------------------|
       |     {"status":"ok",                 |
       |      "data":["wallet1","wallet2"]}  |
       |                                     |
```

## Session Management

### HTTP Session

```
+------------------------+
|      HttpSession       |
+------------------------+
| - sessionId (token)    |
| - peerName (dApp name) |
| - peerUrl (origin)     |
| - peerIcon             |
| - connectedWallets[]   |
| - connectedAt          |
| - expiresAt            |
| - isActive             |
+------------------------+
        |
        | implements
        v
+------------------------+
|     IWeb3Session       |
+------------------------+
```

### Session Lifecycle

```
                     Connect Request
                           |
                           v
+------------------+       +------------------+
| Check Existing   |------>| Session Exists?  |
| Session          |  NO   | Return Token     |
+------------------+       +------------------+
        |                          |
        | YES                      |
        v                          |
+------------------+               |
| Create Proposal  |               |
+------------------+               |
        |                          |
        v                          |
+------------------+               |
| UI Approval      |               |
+------------------+               |
        |                          |
        |  User Approves           |
        v                          |
+------------------+               |
| Create Session   |               |
| Generate Token   |               |
| Save to Disk     |               |
+------------------+               |
        |                          |
        v                          |
+------------------+               |
| Session Active   |<--------------+
+------------------+
        |
        | Token in Requests
        v
+------------------+
| Handle Methods   |
+------------------+
        |
        | Manual Disconnect / Timeout
        v
+------------------+
| Session Closed   |
| Remove from Disk |
+------------------+
```

## Request Processing

### Method Categories

```
+-------------------+-------------------+-------------------+
|    Info Methods   |  Wallet Methods   | Transaction Meth. |
+-------------------+-------------------+-------------------+
| ping              | GetWallets        | SendTransaction   |
| GetVersions       | GetBalance        | SignMessage       |
| GetMethods        | GetHistory        | CreateToken       |
| GetNetworks       | GetAddress        | ...               |
+-------------------+-------------------+-------------------+
| No session needed | Session required  | Session + Approval|
+-------------------+-------------------+-------------------+
```

### Approval Flow

```
Request arrives
      |
      v
+------------------+
| Find Web3Method  |
+------------------+
      |
      v
+------------------+       +------------------+
| requiresApproval?|--NO-->| Execute directly |
+------------------+       +------------------+
      |
      | YES
      v
+------------------+
| Check quotas     |
+------------------+
      |
      +---------+---------+
      |         |         |
      v         v         v
+---------+ +--------+ +---------+
|AutoAppr.| |Approval| | Denied  |
|         | |Required| |         |
+---------+ +--------+ +---------+
      |         |         |
      v         |         v
+----------+    |    +----------+
| Execute  |    |    | Error    |
+----------+    |    +----------+
                |
                v
         +-------------+
         | Show UI     |
         | Approval    |
         +-------------+
                |
       +--------+--------+
       |                 |
       v                 v
+----------+       +----------+
| Approved |       | Rejected |
| Execute  |       | Error    |
+----------+       +----------+
```

## Web3 Methods для Browser

### Info Methods (без сессии)

```javascript
// Проверка доступности
fetch('http://localhost:8045/?method=ping')

// Версии компонентов
fetch('http://localhost:8045/?method=GetVersions')

// Доступные методы
fetch('http://localhost:8045/?method=GetMethods')

// Доступные сети
fetch('http://localhost:8045/?method=GetNetworks')
```

### Session Methods (с токеном)

```javascript
// Получить список кошельков
fetch(`http://localhost:8045/?method=GetWallets&id=${token}`)

// Получить баланс
fetch(`http://localhost:8045/?method=GetBalance&id=${token}` +
      `&wallet=MyWallet&network=Backbone`)

// Получить адрес
fetch(`http://localhost:8045/?method=GetAddress&id=${token}` +
      `&wallet=MyWallet&network=Backbone`)
```

### Transaction Methods (требуют подтверждения)

```javascript
// Отправить транзакцию
fetch(`http://localhost:8045/?method=SendTransaction&id=${token}` +
      `&wallet=MyWallet&network=Backbone` +
      `&to=ADDRESS&amount=100&token=CELL`)
```

## JavaScript SDK пример

```javascript
class CellframeWallet {
    constructor() {
        this.baseUrl = 'http://localhost:8045';
        this.sessionToken = null;
    }
    
    async connect(dappName) {
        const response = await fetch(
            `${this.baseUrl}/?method=Connect&dappName=${encodeURIComponent(dappName)}`
        );
        const data = await response.json();
        
        if (data.status === 'ok') {
            this.sessionToken = data.data.id;
            return this.sessionToken;
        }
        throw new Error(data.errorMsg);
    }
    
    async getWallets() {
        if (!this.sessionToken) throw new Error('Not connected');
        
        const response = await fetch(
            `${this.baseUrl}/?method=GetWallets&id=${this.sessionToken}`
        );
        const data = await response.json();
        
        if (data.status === 'ok') {
            return data.data;
        }
        throw new Error(data.errorMsg);
    }
    
    async getBalance(wallet, network) {
        if (!this.sessionToken) throw new Error('Not connected');
        
        const response = await fetch(
            `${this.baseUrl}/?method=GetBalance&id=${this.sessionToken}` +
            `&wallet=${wallet}&network=${network}`
        );
        const data = await response.json();
        
        if (data.status === 'ok') {
            return data.data;
        }
        throw new Error(data.errorMsg);
    }
    
    async sendTransaction(params) {
        if (!this.sessionToken) throw new Error('Not connected');
        
        const queryParams = new URLSearchParams({
            method: 'SendTransaction',
            id: this.sessionToken,
            ...params
        });
        
        const response = await fetch(`${this.baseUrl}/?${queryParams}`);
        const data = await response.json();
        
        if (data.status === 'ok') {
            return data.data;
        }
        throw new Error(data.errorMsg);
    }
}

// Использование
const wallet = new CellframeWallet();

async function main() {
    try {
        // Подключение к кошельку
        await wallet.connect('My dApp');
        
        // Получение кошельков
        const wallets = await wallet.getWallets();
        console.log('Wallets:', wallets);
        
        // Получение баланса
        const balance = await wallet.getBalance(wallets[0], 'Backbone');
        console.log('Balance:', balance);
        
        // Отправка транзакции
        const tx = await wallet.sendTransaction({
            wallet: wallets[0],
            network: 'Backbone',
            to: 'RECIPIENT_ADDRESS',
            amount: '1.5',
            token: 'CELL'
        });
        console.log('Transaction:', tx);
        
    } catch (error) {
        console.error('Error:', error.message);
    }
}
```

## Обработка ошибок

### Коды ошибок

| Код | Описание |
|-----|----------|
| -32601 | Method not found |
| -32602 | Invalid params |
| -32603 | Internal error |
| -32003 | User rejected (approval denied) |
| -32004 | Method disabled |
| -32005 | Session invalid/expired |
| -32006 | Site blocked |

### Пример обработки ошибок

```javascript
async function safeRequest(method, params) {
    try {
        const response = await fetch(buildUrl(method, params));
        const data = await response.json();
        
        if (data.status === 'bad') {
            switch (data.errorCode) {
                case -32003:
                    console.log('User rejected the request');
                    break;
                case -32005:
                    console.log('Session expired, reconnecting...');
                    await wallet.connect();
                    return safeRequest(method, params);
                default:
                    throw new Error(data.errorMsg);
            }
        }
        
        return data.data;
    } catch (error) {
        console.error('Request failed:', error);
        throw error;
    }
}
```

## Platform Differences

### Desktop

```
+------------------+         +------------------+
|  System Browser  |   HTTP  |  Cellframe Wallet|
|                  |-------->|  (background)    |
|  dApp running    |         |  HTTP Server on  |
|                  |<--------|  localhost:8045  |
+------------------+         +------------------+
```

Browser модуль не используется. dApp открывается в системном браузере,
который напрямую обращается к HTTP серверу кошелька.

### Android

```
+------------------+         +------------------+
| In-App WebView   |   HTTP  |  HttpProtocol    |
|                  |-------->|                  |
|  QtWebView wraps |         |  TCP Server on   |
|  Android WebView |<--------|  localhost:8045  |
+------------------+         +------------------+
```

Прямое HTTP соединение с localhost работает.
Требуется настройка mixed content для HTTPS dApps.

### iOS

```
+------------------+         +------------------+
| In-App WKWebView |  Bridge |  HttpProtocol    |
|                  |-------->|                  |
|  QtWebView wraps |  (JS)   |  No TCP access   |
|  WKWebView       |<--------|  from WKWebView  |
+------------------+         +------------------+
```

Localhost недоступен из WKWebView. Используется JavaScript bridge
для маршрутизации запросов через WKScriptMessageHandler.

## Notifications

При требовании подтверждения транзакции показывается уведомление:

```cpp
// В DapModuleWeb3
void onRequestReceived(...) {
    if (method->requiresApproval()) {
        // Показать системное уведомление
        DapPlatformNotifier::instance()->showApprovalRequired(
            session->peerName(),
            method->displayName(),
            requestId
        );
    }
}
```

На Android это вызывает переключение на вкладку Wallet для показа диалога,
так как WebView (SurfaceView) рендерится поверх QML элементов.

## Session Persistence

Сессии сохраняются для восстановления после перезапуска:

```json
// http_sessions.json
{
    "sessions": [
        {
            "sessionId": "abc123...",
            "peerName": "My dApp",
            "peerUrl": "https://dapp.example.com",
            "connectedWallets": ["wallet1", "wallet2"],
            "connectedAt": 1703500000,
            "expiresAt": 1703586400
        }
    ],
    "validTokens": ["abc123..."],
    "savedAt": 1703500100
}
```

При перезапуске:
1. Загружаются сохраненные сессии
2. Проверяется срок действия
3. Активные сессии регистрируются в SessionRegistry
4. dApp может использовать сохраненный токен

## Quotas и Permissions

Для каждой сессии можно настроить квоты:

```cpp
// Web3ExecutionSession
QuotaCheckResult checkQuotas(
    const ICommandDescriptor* cmd,
    const QVariantMap& params
);
```

Типы квот:
- **Количество вызовов** - максимум N вызовов метода
- **Суммы транзакций** - лимит на сумму без подтверждения
- **Whitelist методов** - разрешенные методы для сессии

## Debugging

### Логи

```bash
# Фильтр для Browser модуля
grep "\[Browser\]" wallet.log

# Фильтр для HTTP протокола
grep "\[HttpProtocol\]" wallet.log

# Фильтр для iOS bridge
grep "\[IOSWebViewBridge\]" wallet.log
```

### Console в WebView

На Android можно подключить Chrome DevTools:
```bash
chrome://inspect/#devices
```

На iOS - Safari Web Inspector.

