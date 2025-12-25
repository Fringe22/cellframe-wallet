# Browser Module Documentation

Документация для встроенного браузера Cellframe Wallet.

## Содержание

| Документ | Описание |
|----------|----------|
| [ARCHITECTURE.md](./ARCHITECTURE.md) | Общая архитектура модуля Browser |
| [IOS_BRIDGE.md](./IOS_BRIDGE.md) | Детальное описание iOS WebView Bridge |
| [WEB3_INTEGRATION.md](./WEB3_INTEGRATION.md) | Интеграция Browser с Web3 модулем |

## Краткий обзор

### Назначение

Browser модуль предоставляет встроенный браузер для запуска dApps внутри 
Cellframe Wallet на мобильных платформах (Android/iOS). На десктопе 
используется системный браузер.

### Основные компоненты

```
Browser Module
├── DapModuleBrowser (C++)     - QML facade, управление состоянием
├── QML WebView                - UI компоненты браузера
└── Platform-specific
    ├── Android WebViewHelper  - Настройки WebView для Android
    └── iOS Bridge             - JavaScript bridge для WKWebView
```

### Взаимодействие с Web3

```
+------------+          +-------------+          +-------------+
|   dApp     |  HTTP    | HttpProtocol|          | Web3        |
| (Browser)  |--------->| :8045       |--------->| Dispatcher  |
+------------+          +-------------+          +-------------+
                                                       |
                                                       v
                                                +-------------+
                                                | DapCommand  |
                                                | (Execute)   |
                                                +-------------+
```

### Платформы

| Платформа | Реализация |
|-----------|------------|
| Android | QtWebView (native WebView) + Mixed Content settings |
| iOS | QtWebView (WKWebView) + JavaScript Bridge |
| Desktop | Системный браузер (QDesktopServices::openUrl) |

### iOS Особенности

WKWebView на iOS не может обращаться к localhost. Реализован JavaScript 
bridge через WKScriptMessageHandler:

```
fetch('localhost:8045') → CellframeBridge.js → Native Handler → HttpProtocol
```

## Быстрый старт для разработчиков dApp

### 1. Подключение к кошельку

```javascript
const response = await fetch('http://localhost:8045/?method=Connect');
const { data: { id: token } } = await response.json();
```

### 2. Получение данных

```javascript
// Список кошельков
const wallets = await fetch(`http://localhost:8045/?method=GetWallets&id=${token}`)
    .then(r => r.json())
    .then(d => d.data);

// Баланс
const balance = await fetch(
    `http://localhost:8045/?method=GetBalance&id=${token}&wallet=${wallet}&network=Backbone`
).then(r => r.json()).then(d => d.data);
```

### 3. Транзакции

```javascript
const result = await fetch(
    `http://localhost:8045/?method=SendTransaction&id=${token}` +
    `&wallet=MyWallet&network=Backbone&to=ADDRESS&amount=100&token=CELL`
).then(r => r.json());
```

## Структура файлов

```
CellframeWallet/
├── Modules/
│   ├── Browser/
│   │   ├── DapModuleBrowser.h/cpp
│   │   └── os/
│   │       ├── android/
│   │       │   └── WebViewHelper.java
│   │       └── ios/
│   │           ├── CellframeBridge.js
│   │           ├── IOSWebViewBridge.h
│   │           └── IOSWebViewBridge.mm
│   └── Web3/
│       └── Protocol/HTTP/
│           └── IOSBridgeIntegration.cpp
└── GUI/
    └── horizontalMode/forms/Browser/
        ├── DapBrowserOverlay.qml
        ├── DapBrowserPopup.qml
        └── WebViewComponent.qml
```

## См. также

- [Web3 Module ARCHITECTURE.md](../Web3/ARCHITECTURE.md) - архитектура Web3 модуля
- [WEB3_ARCHITECTURE.md](../Web3/WEB3_ARCHITECTURE.md) - визуальные диаграммы

