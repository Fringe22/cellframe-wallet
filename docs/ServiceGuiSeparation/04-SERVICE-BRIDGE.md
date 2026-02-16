# 04 - Мост на стороне сервиса (ServiceBridge)

## Обзор

`ServiceBridge` - это новый компонент в `cellframe-ui-sdk/transport/`, который выступает конечной точкой транспортного слоя на стороне сервиса. Он подписывается на все сигналы менеджеров, сериализует данные и пушит обновления в GUI. Также принимает входящие команды от GUI и маршрутизирует их в `AppCommandDispatcher`.

## Расположение файлов

```
cellframe-ui-sdk/transport/ServiceBridge.h
cellframe-ui-sdk/transport/ServiceBridge.cpp
```

## Интерфейс класса

```cpp
class ServiceBridge : public QObject
{
    Q_OBJECT
public:
    explicit ServiceBridge(QObject* parent = nullptr);
    ~ServiceBridge();

    // --- Инициализация ---

    // Set the transport to use for sending messages to GUI
    void setTransport(IServiceTransport* transport);

    // Set managers to subscribe to their update signals
    void setDataManager(DapDataManager* dataManager);

    // Set notify controller for node notifications
    void setNotifyController(DapNotifyController* notifyController);

    // Set notification queue for buffered history
    void setNotificationQueue(NotificationQueue* queue);

    // Start listening: subscribe to all signals, begin handling incoming messages
    void start();

    // Stop listening
    void stop();

    // --- Состояние ---

    bool isGuiConnected() const;

signals:
    void guiConnected();
    void guiDisconnected();

private slots:
    // --- Обработчики входящих сообщений ---
    void onMessageReceived(const ServiceMessage& message);
    void onTransportConnected();
    void onTransportDisconnected();

    // --- Обработчики сигналов менеджеров ---
    void onNetworkListChanged();
    void onNetworkInfoUpdated(const NetworkInfo& info);
    void onNetworkLoadProgressChanged();
    void onWalletListChanged();
    void onWalletInfoChanged(const QString& walletName);
    void onCurrentWalletChanged();
    void onCurrentNetworkChanged();
    void onFeeUpdated(const QString& network);

    // --- Обработчики нотификаций ---
    void onNotifyNetStates(QVariantMap netState);
    void onNotifyRcvNetList(const QJsonDocument& doc);
    void onNotifyRcvWalletInfo(const QJsonDocument& doc);
    void onNotifySocketStateChanged(bool connected);

private:
    // --- Обработка команд ---
    void handleCommandRequest(const ServiceMessage& message);
    void handleDataSyncRequest(const ServiceMessage& message);
    void handleNotificationHistoryRequest(const ServiceMessage& message);
    void handleWeb3ApprovalResponse(const ServiceMessage& message);
    void handleHandshake(const ServiceMessage& message);

    // --- Сериализация данных ---
    QJsonObject serializeNetworksSnapshot() const;
    QJsonObject serializeWalletsSnapshot() const;
    QJsonObject serializeFeesSnapshot() const;
    QJsonObject serializeFullSnapshot() const;

    // --- Хелперы отправки ---
    void sendDataUpdate(const QString& managerName, const QJsonObject& data);
    void sendNotification(const QString& type, const QJsonObject& data);
    void sendCommandResponse(const QString& requestId, const QVariant& result);
    void sendCommandError(const QString& requestId, int code, const QString& message);
    void sendWeb3ApprovalRequest(const QVariantMap& operationData);

    // --- Члены класса ---
    IServiceTransport* m_transport = nullptr;
    DapDataManager* m_dataManager = nullptr;
    DapNotifyController* m_notifyController = nullptr;
    NotificationQueue* m_notificationQueue = nullptr;

    bool m_guiConnected = false;
    quint64 m_currentSequenceNumber = 0;
};
```

## Детализация ответственностей

### 1. Подписка на сигналы менеджеров

При вызове `start()` ServiceBridge подключается ко всем релевантным сигналам менеджеров:

```cpp
void ServiceBridge::start()
{
    auto* netMgr = m_dataManager->getNetworkManager();
    auto* walMgr = m_dataManager->getWalletManager();
    auto* feeMgr = m_dataManager->getFeeManager();

    // Network signals
    connect(m_dataManager, &DapDataManager::networkListChanged,
            this, &ServiceBridge::onNetworkListChanged);
    connect(m_dataManager, &DapDataManager::updateNetworkInfoSignal,
            this, &ServiceBridge::onNetworkInfoUpdated);

    // Wallet signals - from DapWalletsManager
    // walletListChanged, walletInfoChanged, currentWalletChanged, etc.

    // Fee signals - from DapFeeManagerBase
    // feeUpdated(network)

    // Notify controller
    connect(m_notifyController, &DapNotifyController::notifySocketStateChanged,
            this, &ServiceBridge::onNotifySocketStateChanged);
    connect(m_notifyController, &DapNotifyController::netStates,
            this, &ServiceBridge::onNotifyNetStates);

    // Incoming messages from transport
    connect(m_transport, &IServiceTransport::messageReceived,
            this, &ServiceBridge::onMessageReceived);
    connect(m_transport, &IServiceTransport::connected,
            this, &ServiceBridge::onTransportConnected);
    connect(m_transport, &IServiceTransport::disconnected,
            this, &ServiceBridge::onTransportDisconnected);
}
```

### 2. Отправка обновлений данных

При срабатывании сигнала менеджера ServiceBridge сериализует релевантные данные и отправляет `DataUpdate` сообщение:

```cpp
void ServiceBridge::onNetworkListChanged()
{
    if(!m_guiConnected) return;

    QJsonObject data;
    data["networkList"] = QJsonArray::fromStringList(m_dataManager->getNetworkList());
    // Also include updated netsInfo
    sendDataUpdate("networks", data);
}

void ServiceBridge::onWalletInfoChanged(const QString& walletName)
{
    if(!m_guiConnected) return;

    QJsonObject data;
    data["updateType"] = "single";
    data["walletName"] = walletName;
    // Serialize the specific wallet info
    sendDataUpdate("wallets", data);
}
```

### 3. Обработка запросов команд

Когда GUI отправляет `CommandRequest`, ServiceBridge десериализует его и передаёт в существующую систему команд:

```cpp
void ServiceBridge::handleCommandRequest(const ServiceMessage& message)
{
    QString commandName = message.payload["commandName"].toString();
    QVariantMap params = message.payload["params"].toObject().toVariantMap();
    QString requestId = message.requestId;

    // Create a session based on sessionType from the message
    // For now, use UISession or SystemSession

    auto onSuccess = [this, requestId](const QVariant& result)
    {
        sendCommandResponse(requestId, result);
    };

    auto onError = [this, requestId](int code, const QString& msg)
    {
        sendCommandError(requestId, code, msg);
    };

    auto request = CommandExecution::CommandRequest::forUI(
        commandName, params, onSuccess, onError);

    CommandExecution::AppCommandDispatcher::instance()->dispatch(request);
}
```

### 4. Обработка DataSyncRequest

При подключении или переподключении GUI отправляет полный снимок всех состояний менеджеров:

```cpp
void ServiceBridge::handleDataSyncRequest(const ServiceMessage& message)
{
    ServiceMessage response;
    response.type = ServiceMessage::Type::DataSnapshot;
    response.requestId = message.requestId;
    response.payload = serializeFullSnapshot();
    response.sequenceNumber = m_currentSequenceNumber;

    m_transport->sendMessage(response);
}
```

### 5. Перенаправление нотификаций в очередь

При поступлении нотификаций от ноды ServiceBridge оборачивает их и отправляет как в `NotificationQueue`, так и в транспорт:

```cpp
void ServiceBridge::onNotifyNetStates(QVariantMap netState)
{
    QJsonObject data = QJsonObject::fromVariantMap(netState);

    // Push to notification queue
    auto seqNum = m_notificationQueue->push("NetworkStateChanged", data);

    // Push to GUI if connected
    if(m_guiConnected)
    {
        ServiceMessage msg;
        msg.type = ServiceMessage::Type::Notification;
        msg.sequenceNumber = seqNum;
        msg.payload["notificationType"] = "NetworkStateChanged";
        msg.payload["data"] = data;
        msg.timestamp = QDateTime::currentMSecsSinceEpoch();
        m_transport->sendMessage(msg);
    }
}
```

### 6. Перенаправление подтверждений Web3

Когда `DapOperationUIManager` запрашивает подтверждение пользователя, ServiceBridge перехватывает и пересылает в GUI:

```cpp
void ServiceBridge::sendWeb3ApprovalRequest(const QVariantMap& operationData)
{
    ServiceMessage msg;
    msg.type = ServiceMessage::Type::Web3ApprovalRequest;
    msg.requestId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    msg.payload = QJsonObject::fromVariantMap(operationData);
    msg.timestamp = QDateTime::currentMSecsSinceEpoch();
    msg.priority = 1; // High priority

    m_transport->sendMessage(msg);
}
```

### 7. Обработка запроса истории нотификаций

Когда GUI переподключается и запрашивает пропущенные нотификации:

```cpp
void ServiceBridge::handleNotificationHistoryRequest(const ServiceMessage& message)
{
    quint64 lastSeq = message.payload["lastSequenceNumber"].toVariant().toULongLong();
    int maxCount = message.payload["maxCount"].toInt(100);

    QVector<NotificationEntry> missed = m_notificationQueue->getAfter(lastSeq, maxCount);

    for(const auto& entry : missed)
    {
        ServiceMessage msg;
        msg.type = ServiceMessage::Type::Notification;
        msg.sequenceNumber = entry.sequenceNumber;
        msg.payload["notificationType"] = entry.type;
        msg.payload["data"] = entry.data;
        msg.timestamp = entry.timestamp;
        m_transport->sendMessage(msg);
    }
}
```

## Интеграция с существующим кодом

### Где создаётся ServiceBridge

В коде инициализации сервиса (в настоящее время в `DapServiceController::run()`):

```cpp
// Existing code creates these:
m_notifyController = new DapNotifyController(this);
m_managerController = new DapDataManager();
m_managerController->setNotifyController(m_notifyController);

// NEW: Create transport and bridge
auto transportPair = InProcessTransport::createPair(this);
m_serviceBridge = new ServiceBridge(this);
m_serviceBridge->setTransport(transportPair.first);
m_serviceBridge->setDataManager(m_managerController);
m_serviceBridge->setNotifyController(m_notifyController);
m_serviceBridge->setNotificationQueue(m_notificationQueue);
m_serviceBridge->start();

// GUI side gets transportPair.second
```

### Модификация DapOperationUIManager

`DapOperationUIManager` в настоящее время эмитит `sendOperationData(QVariantMap)` напрямую в QML. После разделения:

- Добавляется флаг режима или callback, маршрутизирующий через `ServiceBridge` вместо прямого QML
- Результат подтверждения приходит через `ServiceBridge::handleWeb3ApprovalResponse()`
- `DapOperationUIManager::userOperationApproved(bool)` вызывается из `ServiceBridge`
