# iOS WebView Bridge - Детальная документация

## Проблема

WKWebView на iOS имеет строгую изоляцию процессов. JavaScript код, запущенный 
в WKWebView, не может напрямую обращаться к localhost, даже если это тот же 
процесс приложения.

```
+------------------+          +------------------+
|   WKWebView      |    X     | HTTP Server      |
|   (WebContent    |--------->| localhost:8045   |
|    Process)      |  BLOCKED | (App Process)    |
+------------------+          +------------------+
```

## Решение

Реализован JavaScript-to-Native bridge через WKScriptMessageHandler:

```
+------------------+          +------------------+
|   WKWebView      |          | Native App       |
|   JavaScript     |          | (HttpProtocol)   |
|                  |          |                  |
|  fetch() -----+  |          |                  |
|               |  |          |                  |
|               v  |          |                  |
|  CellframeBridge |          |                  |
|  (polyfill)      |          |                  |
|       |          |          |                  |
|       | postMsg  |          |                  |
|       v          |          |                  |
+------------------+          |                  |
        |                     |                  |
        | WKScriptMessage     |                  |
        v                     |                  |
+------------------+          |                  |
| WKScriptMessage  |          |                  |
| Handler          |--------->| handleBridge     |
| (cellframeBridge)|          | Request()        |
+------------------+          +------------------+
                                      |
                                      v
                              +------------------+
                              | Process as       |
                              | normal HTTP req  |
                              +------------------+
                                      |
                              response|
                                      v
                              +------------------+
                              | ios_sendBridge   |
                              | Response()       |
                              +------------------+
                                      |
                              evaluate|JavaScript
                                      v
+------------------+          +------------------+
|   WKWebView      |<---------| __cellframeBridge|
|   resolve()      |          | Callback(json)   |
+------------------+          +------------------+
```

## Компоненты

### 1. CellframeBridge.js (JavaScript Polyfill)

**Расположение:** `Browser/os/ios/CellframeBridge.js`

**Функции:**
- Перехватывает `fetch()` для URL localhost:8045
- Перехватывает `XMLHttpRequest` для localhost:8045
- Преобразует HTTP запросы в bridge messages
- Обрабатывает ответы из native кода

**Структура запроса:**
```javascript
{
    id: 1,                          // Уникальный ID запроса
    method: "GET",                  // HTTP метод
    path: "/",                      // Путь
    query: "?method=GetWallets&id=xxx",  // Query string
    headers: {},                    // HTTP заголовки
    body: null,                     // Тело запроса (для POST)
    pageUrl: "https://dapp.com",    // URL страницы dApp
    pageOrigin: "https://dapp.com", // Origin для идентификации
    pageHost: "dapp.com"            // Host
}
```

**Ключевые функции:**
```javascript
// Проверка наличия bridge
function hasBridge() {
    return window.webkit && 
           window.webkit.messageHandlers && 
           window.webkit.messageHandlers['cellframeBridge'];
}

// Проверка URL для перехвата
function shouldIntercept(url) {
    return /^https?:\/\/(localhost|127\.0\.0\.1):8045/i.test(url);
}

// Отправка через bridge
function sendBridgeRequest(method, url, headers, body) {
    return new Promise((resolve, reject) => {
        const id = ++requestId;
        pendingRequests.set(id, { resolve, reject });
        
        const message = {
            id, method, path, query, headers, body,
            pageUrl, pageOrigin, pageHost
        };
        
        window.webkit.messageHandlers['cellframeBridge']
            .postMessage(JSON.stringify(message));
    });
}
```

### 2. IOSWebViewBridge (Objective-C++)

**Файлы:** 
- `Browser/os/ios/IOSWebViewBridge.h`
- `Browser/os/ios/IOSWebViewBridge.mm`

**Интерфейс:**
```c
// Инициализация bridge
void ios_initWebViewBridge(void);

// Конфигурация всех WKWebView в приложении
void ios_configureWebViews(void);

// Инъекция bridge скрипта
void ios_injectBridgeScript(void);

// Установка callback для обработки запросов
typedef void (*WebViewBridgeCallback)(const char* requestJson, int requestId);
void ios_setWebViewBridgeCallback(WebViewBridgeCallback callback);

// Отправка ответа в JavaScript
void ios_sendBridgeResponse(int requestId, const char* responseJson);
```

**CellframeBridgeHandler:**
```objc
@interface CellframeBridgeHandler : NSObject <WKScriptMessageHandler>
@end

@implementation CellframeBridgeHandler

- (void)userContentController:(WKUserContentController *)controller
      didReceiveScriptMessage:(WKScriptMessage *)message {
    
    // Парсинг JSON запроса
    NSDictionary* request = [NSJSONSerialization ...];
    int requestId = [request[@"id"] intValue];
    
    // Сохранение WebView для ответа
    s_pendingRequests[requestId] = message.webView;
    
    // Вызов C++ callback
    s_bridgeCallback([jsonString UTF8String], requestId);
}

@end
```

### 3. IOSBridgeIntegration (C++)

**Файл:** `Web3/Protocol/HTTP/IOSBridgeIntegration.cpp`

**Функции:**
- Преобразует bridge запросы в формат legacy HTTP
- Маршрутизирует ответы обратно через bridge

**Callback handler:**
```cpp
static void bridgeCallbackHandler(const char* requestJson, int requestId) {
    // Парсинг JSON
    QJsonObject request = QJsonDocument::fromJson(...).object();
    
    // Преобразование в формат HTTP запроса
    QString fakeHttpRequest = buildLegacyFormat(request);
    
    // Негативный socket ID для идентификации bridge запросов
    int bridgeSocketId = -(requestId + 1000000);
    
    // Обработка на main thread
    QMetaObject::invokeMethod(s_httpProtocol, [=]() {
        s_httpProtocol->handleBridgeRequest(
            fakeHttpRequest, bridgeSocketId, requestId);
    });
}
```

**Формат ответа:**
```cpp
void HttpProtocol::sendBridgeResponse(int socketId, const QJsonValue& data, 
                                       const QString& status, ...) {
    QJsonObject response;
    response["id"] = bridgeRequestId;
    response["status"] = 200;
    response["statusText"] = "OK";
    response["headers"] = {{"Content-Type", "application/json"}};
    
    QJsonObject body;
    body["status"] = status;
    body["data"] = data;
    response["body"] = QJsonDocument(body).toJson();
    
    ios_sendBridgeResponse(bridgeRequestId, response.toJson());
}
```

## Поток выполнения запроса

```
                                    Time
                                      |
+------------------+                  |
| dApp: fetch()    |------------------+
+------------------+                  |
        |                             |
        v                             v
+------------------+
| CellframeBridge  |
| shouldIntercept? |
| YES              |
+------------------+
        |
        v
+------------------+
| postMessage()    |
| to native        |
+------------------+
        |
        | (Objective-C boundary)
        v
+------------------+
| didReceiveScript |
| Message()        |
+------------------+
        |
        v
+------------------+
| bridgeCallback   |
| Handler()        |
+------------------+
        |
        | (C++ boundary)
        v
+------------------+
| HttpProtocol::   |
| handleBridgeReq  |
+------------------+
        |
        v
+------------------+
| handleHttpRequest|
| (normal flow)    |
+------------------+
        |
        v
+------------------+
| Web3Dispatcher   |
| dispatch()       |
+------------------+
        |
        v
+------------------+
| Execute method   |
+------------------+
        |
        v
+------------------+
| sendHttpResponse |
| (detects bridge) |
+------------------+
        |
        v
+------------------+
| sendBridgeResp   |
+------------------+
        |
        v
+------------------+
| ios_sendBridge   |
| Response()       |
+------------------+
        |
        | (Objective-C boundary)
        v
+------------------+
| evaluateJS:      |
| __cellframeBridge|
| Callback(json)   |
+------------------+
        |
        | (JavaScript boundary)
        v
+------------------+
| Promise.resolve  |
| (fetch returns)  |
+------------------+
        |
        v
+------------------+
| dApp receives    |
| response         |------------------+
+------------------+                  |
                                      v
                                    End
```

## Идентификация Bridge запросов

Bridge запросы отличаются от обычных TCP запросов по отрицательному socketId:

```cpp
// Присвоение ID при получении запроса
int bridgeSocketId = -(requestId + 1000000);

// Проверка в sendHttpResponse
bool HttpProtocol::isBridgeRequest(int socketId) const {
    return socketId < -999999;
}

// Маршрутизация ответа
void HttpProtocol::sendHttpResponse(...) {
    if (isBridgeRequest(socketId)) {
        sendBridgeResponse(socketId, data, status, errorMsg);
        return;
    }
    // Normal TCP response
    m_tcpServer->sendResponce(...);
}
```

## Инъекция скрипта

Bridge скрипт автоматически инжектируется в каждую страницу:

```objc
// При конфигурации WebView
static void configureWebView(WKWebView* webView) {
    WKUserContentController* controller = 
        webView.configuration.userContentController;
    
    // Добавляем message handler
    [controller addScriptMessageHandler:s_messageHandler 
                                   name:BRIDGE_NAME];
    
    // Добавляем user script для автоматической инъекции
    WKUserScript* userScript = [[WKUserScript alloc] 
        initWithSource:s_bridgeScript
        injectionTime:WKUserScriptInjectionTimeAtDocumentEnd
        forMainFrameOnly:NO];
    
    [controller addUserScript:userScript];
}
```

## Обнаружение WebView

Bridge автоматически обнаруживает и конфигурирует WebView:

```objc
// При инициализации - наблюдатели
[[NSNotificationCenter defaultCenter] 
    addObserverForName:UIWindowDidBecomeKeyNotification
    object:nil
    queue:[NSOperationQueue mainQueue]
    usingBlock:^(NSNotification* note) {
        ios_configureWebViews();
    }];

// Рекурсивный поиск WebView
static void findAndConfigureWebViews(UIView* view) {
    if ([view isKindOfClass:[WKWebView class]]) {
        configureWebView((WKWebView*)view);
    }
    for (UIView* subview in view.subviews) {
        findAndConfigureWebViews(subview);
    }
}
```

## XMLHttpRequest Полифилл

Помимо fetch(), полифилл также перехватывает XMLHttpRequest:

```javascript
function PatchedXHR() {
    const xhr = new OriginalXHR();
    const self = this;
    
    let intercepted = false;
    let method = 'GET';
    let url = '';
    
    this.open = function(m, u, async) {
        method = m;
        url = u;
        
        if (shouldIntercept(u)) {
            intercepted = true;
        } else {
            xhr.open.apply(xhr, arguments);
        }
    };
    
    this.send = function(body) {
        if (!intercepted) {
            xhr.send(body);
            return;
        }
        
        // Use bridge
        sendBridgeRequest(method, url, requestHeaders, body)
            .then(result => {
                responseText = result.body;
                readyState = 4;
                if (self.onreadystatechange) 
                    self.onreadystatechange();
                if (self.onload) 
                    self.onload({});
            })
            .catch(error => {
                if (self.onerror) 
                    self.onerror({ error: error.message });
            });
    };
}

window.XMLHttpRequest = PatchedXHR;
```

## Безопасность

### Origin Tracking

Каждый запрос содержит информацию об источнике:
```javascript
pageUrl: window.location.href,
pageOrigin: window.location.origin,
pageHost: window.location.host
```

Это позволяет:
- Правильно идентифицировать dApp
- Применять blocklist
- Ассоциировать сессию с сайтом

### Timeout

Запросы имеют 30-секундный timeout:
```javascript
setTimeout(() => {
    if (pendingRequests.has(id)) {
        pendingRequests.delete(id);
        reject(new Error('Bridge request timeout'));
    }
}, 30000);
```

## Диагностика

### Логирование

Bridge имеет подробное логирование с тегом `[IOSWebViewBridge]`:
```objc
NSLog(@"%@ Received message from JS", LOG_TAG);
NSLog(@"%@ Request %d: %@ %@%@", LOG_TAG, requestId, method, path, query);
NSLog(@"%@ Response sent for request %d", LOG_TAG, requestId);
```

### Проверка в консоли браузера

```javascript
// Проверка инъекции
console.log('[CellframeBridge] Bridge available:', hasBridge());

// При каждом запросе
console.log('[CellframeBridge] Intercepting fetch:', url);
console.log('[CellframeBridge] Sending request:', id, method, path);
```

## Ограничения

1. **Только для iOS:** Этот bridge специфичен для WKWebView
2. **Асинхронность:** Все запросы асинхронны (Promise-based)
3. **Только HTTP:** Не поддерживает WebSocket через bridge
4. **Память:** Pending requests хранятся в памяти до ответа/timeout

