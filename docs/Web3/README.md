# Web3 Module Documentation

Документация модуля Web3 для Cellframe Wallet.

---

## 📖 Содержание

| Документ | Описание |
|----------|----------|
| [HTTP_API.md](./HTTP_API.md) | Client documentation: HTTP API, sessions, signed requests |
| [ARCHITECTURE.md](./ARCHITECTURE.md) | Полная архитектурная схема модуля с ASCII диаграммами |
| [DATA_FLOWS.md](./DATA_FLOWS.md) | Детальные потоки данных (pairing, execution, approval) |
| [COMPONENTS.md](./COMPONENTS.md) | Краткий справочник всех компонентов |

---

## 🏗️ Обзор архитектуры

```
+===========================================================================+
|                           WEB3 MODULE                                     |
+===========================================================================+
|                                                                           |
|  +-----------------+                           +----------------------+   |
|  |   QML Layer     |                           |   External World     |   |
|  |                 |                           |                      |   |
|  | - Session UI    |                           | - dApps (browsers)   |   |
|  | - Approval      |                           | - WalletConnect      |   |
|  |   popups        |                           |   Relay              |   |
|  +-----------------+                           | - Cellframe Node     |   |
|          |                                     +----------------------+   |
|          v                                               |               |
|  +-------------------------------------------------------v-----------+   |
|  |                       CORE LAYER                                  |   |
|  |  +-------------------+     +-------------------+                  |   |
|  |  |  DapModuleWeb3    |     |  Web3Dispatcher   |                  |   |
|  |  |  (QML Facade)     |---->|  (Request Router) |                  |   |
|  |  +-------------------+     +-------------------+                  |   |
|  +-------------------------------------------------------------------+   |
|          |                               |                               |
|          v                               v                               |
|  +-------------------------------------------------------+               |
|  |                    PROTOCOL LAYER                     |               |
|  |  +-------------------+     +-------------------+      |               |
|  |  |  HttpProtocol     |     |   WcProtocol      |      |               |
|  |  |  (TCP :8045)      |     |  (WebSocket)      |      |               |
|  |  +-------------------+     +-------------------+      |               |
|  +-------------------------------------------------------+               |
|          |                               |                               |
|          v                               v                               |
|  +-------------------------------------------------------+               |
|  |                    SESSION LAYER                      |               |
|  |  +-------------------+     +-------------------+      |               |
|  |  |  HttpSession      |     |   WcSession       |      |               |
|  |  +-------------------+     | (with crypto)     |      |               |
|  |                            +-------------------+      |               |
|  +-------------------------------------------------------+               |
|                                                                           |
+===========================================================================+
```

---

## 🔑 Ключевые концепции

### 1. Protocol Abstraction
Все протоколы реализуют единый интерфейс `IWeb3Protocol`, что позволяет:
- Единообразную обработку в `DapModuleWeb3`
- Добавление новых протоколов без изменения core
- Унифицированный API для QML

### 2. Declarative Method System
Методы определяются декларативно:
```cpp
ParamList parameters() const override {
    return {
        Param::Required("wallet").aliases({"walletName"}),
        Param::Optional("network").defaultValue("Backbone"),
    };
}
```

### 3. Dual Execution Path
- **Direct methods** - ping, getMethods (inline execution)
- **Command methods** - через AppCommandDispatcher с quota checking

### 4. Session Persistence
Сессии сохраняются в JSON и восстанавливаются при перезапуске приложения.

---

## 📁 Файловая структура

```
CellframeWallet/Modules/Web3/
├── Core/                      # Ядро модуля
│   ├── DapModuleWeb3.*        # QML Facade
│   ├── Web3Dispatcher.*       # Request router
│   ├── Web3Method.*           # Base class + registry
│   ├── IWeb3Protocol.h        # Protocol interface
│   └── IWeb3Session.h         # Session interface
│
├── Protocol/                  # Реализации протоколов
│   ├── Web3ProtocolFactory.*  # Protocol factory
│   ├── HTTP/                  # HTTP API протокол
│   │   ├── HttpProtocol.*
│   │   ├── HttpSession.*
│   │   └── IOSBridgeIntegration.cpp
│   └── WalletConnect/         # WalletConnect v2
│       ├── WcProtocol.*
│       ├── WcSession.*
│       ├── WcTransport.*
│       └── WcCrypto.*
│
├── Methods/                   # Web3 методы
│   ├── AllMethods.h           # Include all
│   ├── wallet/                # Wallet methods
│   ├── transaction/           # Transaction methods
│   ├── network/               # Network methods
│   └── ...                    # Other categories
│
└── Transport/                 # Platform-specific
    └── os/
        ├── android/
        └── ios/
```

---

## 🚀 Quick Start

### Добавление нового метода

```cpp
// 1. Создать класс в соответствующей категории
class MyMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_myMethod"; }
    QString commandClass() const override { return "DapMyCommand"; }
    QString category() const override { return "wallet"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("wallet"),
            Param::Optional("network").defaultValue("Backbone"),
        };
    }
};
REGISTER_WEB3_METHOD(MyMethod)

// 2. Include в AllMethods.h (если новый файл)
// 3. Готово! Метод автоматически зарегистрирован
```

### Добавление нового протокола

```cpp
// 1. Реализовать IWeb3Protocol
class MyProtocol : public IWeb3Protocol { ... };

// 2. Зарегистрировать в .cpp
REGISTER_WEB3_PROTOCOL(MyProtocol, "myprotocol")

// 3. Создать в DapModuleWeb3::initializeProtocols()
if (auto* proto = factory.createProtocol("myprotocol", config, this)) {
    setupProtocol(proto);
}
```

---

## 📊 Протоколы

### WalletConnect v2
- WebSocket к relay серверу
- X25519 key exchange + ChaCha20 encryption
- QR code / deep link pairing
- Session persistence

### HTTP API
- TCP сервер на порту 8045
- Token-based sessions
- Legacy URL format: `GET /?method=...&id=...`
- Site blocklist
- iOS WebView bridge support

---

## 🔒 Безопасность

| Feature | WalletConnect | HTTP |
|---------|---------------|------|
| Encryption | ChaCha20-Poly1305 | None (localhost only) |
| Authentication | X25519 key exchange | Token-based |
| Pairing | QR code / deep link | Connect request |
| Session expiry | Yes (configurable) | Yes (24h default) |
| Approval flow | Yes | Yes |
| Blocklist | No | Yes |

---

## 📱 Платформы

| Platform | HTTP | WalletConnect | Notes |
|----------|------|---------------|-------|
| Desktop | ✅ | ✅ | Full support |
| Android | ✅ | ✅ | Deep link handling |
| iOS | ✅* | ✅ | *Via iOS Bridge (WKWebView limitation) |

---

## 📚 Дополнительные ресурсы

- **WalletConnect v2 Spec:** https://docs.walletconnect.com/2.0/specs
- **CAIP Standards:** https://github.com/ChainAgnostic/CAIPs
- **Cellframe SDK:** Internal documentation

