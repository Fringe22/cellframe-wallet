# 03 - Транспортный слой

## Обзор

Транспортный слой обеспечивает абстрактный двунаправленный канал связи между процессами Сервиса и GUI. Начальная реализация может быть внутрипроцессной (для тестирования), с последующими реализациями через QLocalSocket, WebSocket или TCP.

## Структура файлов

```
cellframe-ui-sdk/transport/
    IServiceTransport.h        // Абстрактный интерфейс транспорта
    ServiceMessage.h           // Структура сообщения и типы
    ServiceMessageSerializer.h // JSON-сериализация/десериализация
    InProcessTransport.h/.cpp  // Внутрипроцессная реализация (для тестирования/переходного периода)
```

## ServiceMessage - Протокол сообщений

### Структура сообщения

```cpp
struct ServiceMessage
{
    // --- Заголовок ---
    Type type;                 // Тип сообщения (enum)
    QString requestId;         // Уникальный ID для корреляции запрос-ответ
    QString target;            // Целевая сущность (имя менеджера, команды и т.д.)
    quint64 sequenceNumber;    // Монотонный счётчик для упорядочивания нотификаций
    qint64 timestamp;          // Unix timestamp мс (QDateTime::currentMSecsSinceEpoch)

    // --- Полезная нагрузка ---
    QJsonObject payload;       // Данные, зависящие от типа

    // --- Метаданные ---
    QString sessionId;         // ID сессии (для Web3, отслеживания UI-сессий)
    int priority;              // Приоритет сообщения (0 = обычный, 1 = высокий для подтверждений)
};
```

### Типы сообщений

```cpp
enum class Type
{
    // ===== GUI -> Сервис (Запросы) =====

    CommandRequest,              // Выполнить команду
    DataSyncRequest,             // Запросить полный снимок данных (при подключении/переподключении)
    NotificationHistoryRequest,  // Запросить пропущенные нотификации по sequenceNumber
    Web3ApprovalResponse,        // Ответ пользователя на попап подтверждения Web3

    // ===== Сервис -> GUI (Ответы) =====

    CommandResponse,             // Результат выполнения команды (успех или ошибка)
    CommandError,                // Ошибка выполнения команды

    // ===== Сервис -> GUI (Push-сообщения) =====

    DataUpdate,                  // Данные менеджера изменились (инкрементально)
    DataSnapshot,                // Полный снимок состояния менеджеров (ответ на DataSyncRequest)
    Notification,                // Системная/нодовая нотификация
    Web3ApprovalRequest,         // Запрос подтверждения пользователем Web3-операции
    Web3Notification,            // Уведомление о Web3-событии (новая сессия, отключение и т.д.)

    // ===== Двунаправленные =====

    Ping,                        // Keepalive-пинг
    Pong,                        // Ответ на keepalive
    Handshake,                   // Начальное рукопожатие при подключении
    HandshakeAck,                // Подтверждение рукопожатия
};
```

### Спецификации полезной нагрузки по типам сообщений

#### CommandRequest (GUI -> Сервис)

```json
{
    "commandName": "DapGetListTokensCommand",
    "params": {
        "network": "Backbone",
        "wallet": "my_wallet"
    },
    "sessionType": "UI",
    "sessionConfig": { }
}
```

- `requestId` - уникальный ID для сопоставления ответа
- `target` - не используется (commandName находится в payload)
- `sessionType` - "UI", "System", "Web3"
- `sessionConfig` - сериализованная конфигурация сессии (квоты, разрешённые сети и т.д.)

#### CommandResponse (Сервис -> GUI)

```json
{
    "success": true,
    "result": { },
    "commandName": "DapGetListTokensCommand"
}
```

- `requestId` - совпадает с исходным запросом
- `result` - QVariant, сериализованный в JSON (аналогично аргументу `dataGetedSignal`)

#### CommandError (Сервис -> GUI)

```json
{
    "errorCode": 1001,
    "errorMessage": "Network not found",
    "commandName": "DapGetListTokensCommand"
}
```

#### DataUpdate (Сервис -> GUI, push)

```json
{
    "manager": "networks",
    "updateType": "incremental",
    "data": {
        "networkList": ["Backbone", "KelVPN"],
        "changedNetworks": [
            {
                "networkName": "Backbone",
                "networkState": "NET_STATE_ONLINE",
                "targetState": "NET_STATE_ONLINE",
                "address": "...",
                "activeLinksCount": "3",
                "linksCount": "5",
                "syncPercent": "100"
            }
        ]
    }
}
```

- `target` = "networks" | "wallets" | "fees"
- `updateType` = "incremental" | "full"
- `data` - специфично для менеджера, см. раздел Сериализация ниже

#### DataSnapshot (Сервис -> GUI)

Та же структура, что и DataUpdate, но с `updateType` = "full" и содержит полное состояние всех менеджеров:

```json
{
    "managers": {
        "networks": { "networkList": [...], "netsInfo": [...], "loadProgress": {...} },
        "wallets": { "walletList": [...], "currentWallet": {...}, "currentNetwork": "..." },
        "fees": { "feeInfo": {...} }
    },
    "nodeConfig": {
        "mode": "LOCAL",
        "url": "127.0.0.1:8079"
    },
    "lastSequenceNumber": 1542
}
```

#### Notification (Сервис -> GUI, push)

```json
{
    "notificationType": "NewTransaction",
    "data": {
        "network": "Backbone",
        "hash": "0x...",
        "address": "...",
        "amount": "100.5",
        "token": "CELL"
    }
}
```

- `sequenceNumber` - монотонный, используется для запроса истории
- Типы нотификаций определены в `ServiceMessageTypes.h`

#### NotificationHistoryRequest (GUI -> Сервис)

```json
{
    "lastSequenceNumber": 1500,
    "maxCount": 100
}
```

#### Web3ApprovalRequest (Сервис -> GUI)

```json
{
    "operationType": "transaction",
    "commandName": "DapTxCreate",
    "sessionId": "wc-session-abc123",
    "sessionInfo": {
        "peerName": "MyDApp",
        "peerUrl": "https://mydapp.com",
        "peerIcon": "https://mydapp.com/icon.png"
    },
    "operationData": {
        "headParams": { "wallet": "main_wallet", "network": "Backbone" },
        "bodyParams": { "to": "...", "amount": "10", "token": "CELL" },
        "feeInfo": { "netFee": "0.01", "validatorFee": "0.001" }
    }
}
```

- `requestId` - для корреляции ответа на подтверждение

#### Web3ApprovalResponse (GUI -> Сервис)

```json
{
    "approved": true,
    "modifiedParams": { }
}
```

- `requestId` - совпадает с запросом подтверждения

#### Web3Notification (Сервис -> GUI)

```json
{
    "eventType": "SessionConnected",
    "sessionId": "wc-session-abc123",
    "data": {
        "peerName": "MyDApp",
        "peerUrl": "https://mydapp.com"
    }
}
```

Типы Web3-событий: `SessionConnected`, `SessionDisconnected`, `SessionExpired`, `RequestReceived`, `RequestCompleted`.

#### Handshake (GUI -> Сервис)

```json
{
    "protocolVersion": 1,
    "clientType": "gui",
    "clientVersion": "5.3.200"
}
```

#### HandshakeAck (Сервис -> GUI)

```json
{
    "protocolVersion": 1,
    "serverVersion": "5.3.200",
    "lastSequenceNumber": 1542,
    "nodeMode": "LOCAL",
    "nodeUrl": "127.0.0.1:8079"
}
```

После HandshakeAck GUI должен отправить `DataSyncRequest` для получения полного состояния.

## IServiceTransport - Абстрактный интерфейс

```cpp
class IServiceTransport : public QObject
{
    Q_OBJECT
public:
    virtual ~IServiceTransport() = default;

    // Connection lifecycle
    virtual bool start() = 0;          // Start listening (server) or connect (client)
    virtual void stop() = 0;           // Disconnect / stop listening
    virtual bool isConnected() const = 0;

    // Message sending
    virtual bool sendMessage(const ServiceMessage& message) = 0;

    // Connection info
    virtual QString transportType() const = 0;  // "inprocess", "localsocket", "websocket"

signals:
    void connected();
    void disconnected();
    void messageReceived(const ServiceMessage& message);
    void errorOccurred(const QString& errorDescription);
};
```

Интерфейс симметричен: и Сервис, и GUI используют один и тот же `IServiceTransport`. Одна сторона создаёт "серверный" транспорт, другая - "клиентский". Для InProcess-реализации обе стороны - один и тот же объект.

## ServiceMessageSerializer

Обрабатывает преобразование между `ServiceMessage` и `QByteArray` (JSON):

```cpp
class ServiceMessageSerializer
{
public:
    static QByteArray serialize(const ServiceMessage& message);
    static ServiceMessage deserialize(const QByteArray& data);
    static bool isValid(const QByteArray& data);
};
```

Формат сериализации - JSON. Каждое сообщение - это один JSON-объект, отправляемый как один фрейм (для WebSocket) или с префиксом длины (для TCP/LocalSocket).

Проводной формат для TCP/LocalSocket:
```
[4 байта: длина полезной нагрузки (uint32 big-endian)] [байты JSON-полезной нагрузки]
```

## InProcessTransport - Тестовая реализация

На переходный период `InProcessTransport` реализует `IServiceTransport`, используя прямые Qt signal-slot соединения внутри одного процесса:

```cpp
class InProcessTransport : public IServiceTransport
{
    Q_OBJECT
public:
    // Create a linked pair
    static QPair<InProcessTransport*, InProcessTransport*> createPair(QObject* parent = nullptr);

    bool start() override;
    void stop() override;
    bool isConnected() const override;
    bool sendMessage(const ServiceMessage& message) override;
    QString transportType() const override { return "inprocess"; }

private:
    InProcessTransport* m_peer = nullptr;
    bool m_connected = false;
};
```

`sendMessage()` напрямую вызывает `m_peer->messageReceived(message)` через `QMetaObject::invokeMethod` с `Qt::QueuedConnection` для имитации асинхронного поведения.

## Форматы сериализации данных менеджеров

### Сериализация менеджера сетей

```json
{
    "networkList": ["Backbone", "KelVPN", "Minkowski"],
    "netsInfo": [
        {
            "networkName": "Backbone",
            "networkState": "NET_STATE_ONLINE",
            "targetState": "NET_STATE_ONLINE",
            "address": "abc123...",
            "activeLinksCount": "3",
            "linksCount": "5",
            "syncPercent": "100",
            "errorMessage": "",
            "displayNetworkState": "Online",
            "displayTargetState": "Online"
        }
    ],
    "loadProgress": {
        "Backbone": { "name": "Backbone", "state": "synced", "percent": "100" },
        "KelVPN": { "name": "KelVPN", "state": "syncing", "percent": "45" }
    }
}
```

### Сериализация менеджера кошельков

```json
{
    "currentWallet": { "index": 0, "name": "main_wallet" },
    "currentNetwork": "Backbone",
    "wallets": {
        "main_wallet": {
            "walletName": "main_wallet",
            "status": "active",
            "path": "/home/user/.cellframe/wallets",
            "publicKeyHash": "0x...",
            "walletSign": "sig_dil",
            "isSignDeprecated": false,
            "isNodeWallet": false,
            "isMigrate": false,
            "isLoad": true,
            "networks": {
                "Backbone": {
                    "network": "Backbone",
                    "address": "abc...",
                    "isLoad": true,
                    "lastUpdated": 1708012345678,
                    "tokens": [
                        {
                            "isLoad": true,
                            "tokenName": "CELL",
                            "value": "100.5",
                            "datoshi": "1005000000000",
                            "ticker": "CELL",
                            "network": "Backbone",
                            "availableDatoshi": "1005000000000",
                            "availableCoins": "100.5"
                        }
                    ]
                }
            }
        }
    },
    "duplicateWallets": []
}
```

### Сериализация менеджера комиссий

```json
{
    "fees": {
        "Backbone": {
            "netFee": { "CELL": "0.01" },
            "validatorFee": { "CELL": "0.001" }
        },
        "KelVPN": {
            "netFee": { "KEL": "0.05" },
            "validatorFee": { "KEL": "0.002" }
        }
    }
}
```

## Обработка ошибок

Ошибки транспорта сообщаются через сигнал `errorOccurred`. `GuiBridge` должен реализовать:

1. **Логику переподключения** - экспоненциальный backoff при разрыве соединения
2. **Таймаут запросов** - если `CommandResponse` не получен в течение N секунд, вызывается error callback
3. **Обнаружение дубликатов** - игнорировать DataUpdate с меньшим sequence, чем уже применённый
4. **Валидацию рукопожатия** - проверять совместимость версии протокола при подключении
