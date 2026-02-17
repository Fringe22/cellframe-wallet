# Browser Module - Архитектура

## Обзор

Модуль Browser предоставляет встроенный браузер для запуска dApps внутри кошелька Cellframe Wallet. 
Он тесно интегрирован с модулем Web3 для обеспечения взаимодействия dApps с блокчейном.

## Общая архитектура системы

```
+-----------------------------------------------------------------------+
|                        Cellframe Wallet                               |
+-----------------------------------------------------------------------+
|                                                                       |
|  +-------------------------+     +--------------------------------+   |
|  |     Browser Module      |     |        Web3 Module             |   |
|  +-------------------------+     +--------------------------------+   |
|  |  DapModuleBrowser       |     |  DapModuleWeb3                 |   |
|  |    - browserVisible     |     |    - activeSessions            |   |
|  |    - currentUrl         |     |    - availableMethods          |   |
|  |    - pageTitle          |     |    - protocolsStatus           |   |
|  |    - loading            |     +--------------------------------+   |
|  +-------------------------+     |  Web3Dispatcher                |   |
|            |                     |    - dispatch()                |   |
|            v                     |    - availableMethods()        |   |
|  +-------------------------+     +--------------------------------+   |
|  |    QML WebView          |     |  Protocols:                    |   |
|  |   (Platform-specific)   |     |    - HttpProtocol (8045)       |   |
|  +-------------------------+     |    - WcProtocol (WalletConnect)|   |
|            |                     +--------------------------------+   |
|            |                                    |                     |
+------------|------------------------------------|-----------------+   |
             |                                    |                     |
             v                                    v                     |
+-------------------------+     +--------------------------------+      |
|   Platform WebView      |     |    DapWebServerController      |      |
|   - Android: WebView    |     |    (TCP Server :8045)          |      |
|   - iOS: WKWebView      |     +--------------------------------+      |
+-------------------------+                                             |
                                                                        |
+-----------------------------------------------------------------------+
```

## Компоненты

### 1. DapModuleBrowser (C++)

**Файлы:**
- `CellframeWallet/Modules/Browser/DapModuleBrowser.h`
- `CellframeWallet/Modules/Browser/DapModuleBrowser.cpp`

**Назначение:** QML-фасад для управления встроенным браузером.

**Основные свойства:**
```cpp
Q_PROPERTY(bool browserVisible ...)    // Видимость браузера
Q_PROPERTY(QString currentUrl ...)     // Текущий URL
Q_PROPERTY(QString homeUrl ...)        // Начальный URL
Q_PROPERTY(QString pageTitle ...)      // Заголовок страницы
Q_PROPERTY(bool loading ...)           // Статус загрузки
Q_PROPERTY(int loadProgress ...)       // Прогресс загрузки (0-100)
```

**Методы управления:**
```cpp
Q_INVOKABLE void openUrl(url)      // Открыть URL
Q_INVOKABLE void closeBrowser()    // Закрыть браузер
Q_INVOKABLE void goHome()          // Вернуться на начальную страницу
Q_INVOKABLE void goBack()          // Назад в истории
Q_INVOKABLE void goForward()       // Вперед в истории
Q_INVOKABLE void reload()          // Перезагрузить
```

### 2. QML WebView (UI)

**Файлы:**
- `GUI/horizontalMode/forms/Browser/DapBrowserOverlay.qml`
- `GUI/horizontalMode/forms/Browser/WebViewComponent.qml`

**Архитектура overlay:**
```
+-----------------------------------------------+
|           DapMainApplicationWindow            |
|  +------------------------------------------+ |
|  |         DapBrowserOverlay                | |
|  | +--------------------------------------+ | |
|  | |           Header                     | | |
|  | | [X Close] [====URL====] [⟳ Reload] | | |
|  | +--------------------------------------+ | |
|  | | Progress Bar                         | | |
|  | +--------------------------------------+ | |
|  | |                                      | | |
|  | |          WebView (Loader)            | | |
|  | |                                      | | |
|  | |   - Lazy loading (active only        | | |
|  | |     when browserVisible=true)        | | |
|  | |   - Uses QtWebView                   | | |
|  | |   - Native platform WebView          | | |
|  | |                                      | | |
|  | +--------------------------------------+ | |
|  +------------------------------------------+ |
+-----------------------------------------------+
```

### 3. iOS WebView Bridge

**Проблема:** WKWebView на iOS не может напрямую подключаться к localhost:8045 
из-за изоляции процессов и ограничений Apple.

**Решение:** JavaScript Polyfill + WKScriptMessageHandler Bridge

**Файлы:**
- `Browser/os/ios/CellframeBridge.js` - JavaScript полифилл
- `Browser/os/ios/IOSWebViewBridge.h` - C заголовок bridge
- `Browser/os/ios/IOSWebViewBridge.mm` - Objective-C++ реализация
- `Web3/Protocol/HTTP/IOSBridgeIntegration.cpp` - интеграция с HttpProtocol

**Архитектура iOS Bridge:**
```
+------------------+          +----------------------+
|     dApp         |          |   Cellframe Wallet   |
|   (JavaScript)   |          |      (Native)        |
+------------------+          +----------------------+
        |                              |
        | fetch('localhost:8045')      |
        v                              |
+------------------+                   |
| CellframeBridge  |                   |
| (JS Polyfill)    |                   |
|                  |                   |
| - Intercepts     |                   |
|   fetch()        |                   |
| - Intercepts     |                   |
|   XMLHttpRequest |                   |
+------------------+                   |
        |                              |
        | postMessage({method, path,   |
        |              query, body})   |
        v                              |
+------------------+                   |
| WKScriptMessage  |                   |
| Handler          |-----+             |
| (cellframeBridge)|     |             |
+------------------+     |             |
                         v             |
              +------------------+     |
              | IOSWebViewBridge |     |
              | (Objective-C++)  |     |
              +------------------+     |
                         |             |
                         | C callback  |
                         v             |
              +------------------+     |
              | HttpProtocol     |<----+
              | handleBridgeReq  |
              +------------------+
                         |
                         v
              +------------------+
              | Web3Dispatcher   |
              | (method exec)    |
              +------------------+
                         |
                         | response
                         v
              +------------------+
              | ios_sendBridge   |
              | Response()       |
              +------------------+
                         |
                         | evaluateJavaScript
                         v
              +------------------+
              | __cellframeBridge|
              | Callback()       |
              +------------------+
                         |
                         v
              +------------------+
              |   dApp receives  |
              |   response       |
              +------------------+
```

### 4. Android WebView Helper

**Файл:** `Browser/os/android/WebViewHelper.java`

**Назначение:** Конфигурация Android WebView для mixed content и необходимых настроек.

**Основные функции:**
```java
configureMixedContent(Activity)  // Разрешить HTTP с HTTPS
configureWebView(WebView)        // Настройки JS, DOM Storage
onWebViewCreated(Activity)       // Вызывается при создании WebView
```

**Настройки:**
```java
settings.setMixedContentMode(MIXED_CONTENT_ALWAYS_ALLOW)
settings.setJavaScriptEnabled(true)
settings.setDomStorageEnabled(true)
settings.setDatabaseEnabled(true)
```

## Взаимодействие Browser и Web3

### Поток данных dApp -> Wallet

```
+-------------+    HTTP Request     +-------------+    Parse & Route    +-------------+
|   dApp      | -----------------> | HttpProtocol | -----------------> |   Web3      |
| (Browser)   |    localhost:8045  | (TCP Server) |                    | Dispatcher  |
+-------------+                    +-------------+                     +-------------+
                                                                              |
                                                                              v
                                                                       +-------------+
                                                                       | Web3Method  |
                                                                       | Registry    |
                                                                       +-------------+
                                                                              |
                                                                              v
                                                                       +-------------+
                                                                       | DapCommand  |
                                                                       | (Execute)   |
                                                                       +-------------+
```

### Типы запросов

1. **Info запросы** (без сессии):
   - `ping` - проверка доступности
   - `GetVersions` - версии компонентов
   - `GetMethods` - доступные методы

2. **Session-based запросы** (требуют Connect):
   - `GetWallets` - список кошельков
   - `GetBalance` - баланс
   - `SendTransaction` - отправка транзакции
   - И другие Web3 методы

### Connect Flow

```
dApp                       HttpProtocol              DapModuleWeb3              UI
 |                              |                          |                    |
 |-- Connect(origin) --------->|                          |                    |
 |                              |-- proposalReceived() -->|                    |
 |                              |                          |-- show approval -->|
 |                              |                          |                    |
 |                              |                          |<-- user approves --|
 |                              |                          |                    |
 |                              |<-- approveProposal() ---|                    |
 |<-- {id: sessionToken} ------|                          |                    |
 |                              |                          |                    |
 |-- Method(id=token) -------->|                          |                    |
 |                              |-- requestReceived() --->|                    |
 |                              |                          |-- dispatch ------->|
 |                              |                          |                    |
 |                              |<-------- response ------|                    |
 |<-- {status: ok, data} ------|                          |                    |
```

## Платформо-специфичные особенности

### Desktop (macOS/Windows/Linux)

```
Browser Module Behavior:
+------------------------+
| openUrl(url)           |
|          |             |
|          v             |
| QDesktopServices::     |
| openUrl(url)           |
|          |             |
|          v             |
| [System Browser Opens] |
+------------------------+
```

На десктопе встроенный браузер не используется - URL открывается в системном браузере.
dApp взаимодействует с кошельком через HTTP API (localhost:8045).

### Mobile (Android/iOS)

```
Browser Module Behavior:
+------------------------+
| openUrl(url)           |
|          |             |
|          v             |
| setBrowserVisible(true)|
|          |             |
|          v             |
| emit navigateToUrl()   |
|          |             |
|          v             |
| QML WebView loads URL  |
|          |             |
|          v             |
| [In-App Browser Opens] |
+------------------------+
```

На мобильных устройствах используется встроенный WebView.

## Session Management

### HttpSession Lifecycle

```
+------------------+
|    CREATED       |
| (via Connect)    |
+------------------+
         |
         v
+------------------+       +------------------+
|     ACTIVE       |------>|    EXPIRED       |
| (token valid)    |       | (timeout 24h)    |
+------------------+       +------------------+
         |
         v
+------------------+
|   DISCONNECTED   |
| (manual close)   |
+------------------+
```

### Session Persistence

Сессии сохраняются в файл и восстанавливаются при перезапуске:
- **Путь:** `AppData/http_sessions.json`
- **Содержимое:** sessionId, peerUrl, peerName, connectedWallets, timestamps

## Безопасность

### Blocklist
```cpp
void setBlockList(const QStringList& sites);
bool isBlocked(const QString& site) const;
```
Блокировка запросов с определенных origin.

### Command Filtering
```cpp
void setDisabledCommands(const QSet<QString>& commands);
bool isCommandDisabled(const QString& command) const;
```
Отключение определенных команд для безопасности.

### Session Validation
```cpp
bool isValidSessionToken(const QString& token) const;
```
Проверка токена сессии перед выполнением команд.

## Конфигурация

### HTTP Protocol Config
```cpp
QVariantMap config;
config["port"] = 8045;              // Порт сервера
config["blockList"] = "site1;site2"; // Заблокированные сайты
config["disabledCommands"] = {...}; // Отключенные команды
```

### Browser Module
- Автоматическое добавление `https://` для URL без схемы
- Home URL сохраняется при первом открытии
- Состояние загрузки транслируется в QML

## Интеграция с dApps Module

```
+-------------------+
|  DapModuledApps   |
|   - webDapps      |<---- Список web dApps (Bridge, Stake, etc.)
|   - plugins       |
+-------------------+
         |
         | openUrl(dappUrl)
         v
+-------------------+
| DapModuleBrowser  |
|   - openUrl()     |
+-------------------+
         |
         v
+-------------------+
|  WebView / System |
|     Browser       |
+-------------------+
```

## Диаграмма классов

```
                            +-------------------+
                            | DapAbstractModule |
                            +-------------------+
                                     ^
                                     |
              +----------------------+---------------------+
              |                                            |
    +-------------------+                       +-------------------+
    | DapModuleBrowser  |                       |   DapModuleWeb3   |
    +-------------------+                       +-------------------+
    | - browserVisible  |                       | - m_dispatcher    |
    | - currentUrl      |                       | - m_protocolsMap  |
    | - homeUrl         |                       +-------------------+
    | - pageTitle       |                                 |
    | - loading         |                                 v
    +-------------------+                       +-------------------+
              |                                 |  Web3Dispatcher   |
              |                                 +-------------------+
              |                                           |
              |                                           v
              |                                 +-------------------+
              |                                 |   IWeb3Protocol   |
              |                                 +-------------------+
              |                                           ^
              |                                           |
              |                            +--------------+-------------+
              |                            |                            |
              |                   +----------------+            +----------------+
              |                   |  HttpProtocol  |            |   WcProtocol   |
              |                   +----------------+            +----------------+
              |                   | - m_tcpServer  |            | - m_transport  |
              |                   | - m_sessions   |            | - m_session    |
              |                   +----------------+            +----------------+
              |                            |
              |                            v
              |                   +----------------+
              +------------------>| iOS Bridge     |
                 (iOS only)       | Integration    |
                                  +----------------+
```

## Сигналы и события

### Browser -> QML
```
navigateToUrl(url)      // Команда на переход по URL
requestGoBack()         // Команда "назад"
requestGoForward()      // Команда "вперед"
requestReload()         // Команда перезагрузки
requestClose()          // Команда закрытия
browserVisibleChanged() // Изменение видимости
currentUrlChanged()     // Изменение URL
```

### QML -> Browser
```
onWebViewCreated()          // WebView создан
onUrlChanged(url)           // URL изменился в WebView
onTitleChanged(title)       // Заголовок изменился
onLoadingChanged(loading)   // Статус загрузки
onLoadProgressChanged(%)    // Прогресс загрузки
```

## Файловая структура модуля

```
CellframeWallet/
├── Modules/
│   ├── Browser/
│   │   ├── DapModuleBrowser.h          # Заголовок модуля
│   │   ├── DapModuleBrowser.cpp        # Реализация модуля
│   │   └── os/
│   │       ├── android/
│   │       │   └── WebViewHelper.java  # Android настройки WebView
│   │       └── ios/
│   │           ├── CellframeBridge.js  # JS полифилл для iOS
│   │           ├── IOSWebViewBridge.h  # C interface
│   │           └── IOSWebViewBridge.mm # Obj-C++ реализация
│   └── Web3/
│       └── Protocol/
│           └── HTTP/
│               └── IOSBridgeIntegration.cpp  # Интеграция bridge
│
└── GUI/
    └── horizontalMode/
        └── forms/
            └── Browser/
                ├── DapBrowserOverlay.qml     # UI overlay браузера
                ├── DapBrowserPopup.qml       # Popup вариант
                └── WebViewComponent.qml      # Компонент WebView
```

## Известные ограничения

1. **iOS localhost:** Требуется JavaScript bridge из-за ограничений WKWebView
2. **Android z-order:** WebView использует SurfaceView, рендерится поверх QML
3. **Desktop:** Не поддерживает встроенный браузер (только системный)
4. **Mixed content:** На Android требуется явное разрешение MIXED_CONTENT_ALWAYS_ALLOW

