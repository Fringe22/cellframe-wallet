# 06 - Мост на стороне GUI (GuiBridge)

## Обзор

`GuiBridge` - это GUI-сторонний аналог `ServiceBridge`. Он получает сообщения из транспортного слоя и маршрутизирует их в соответствующие зеркальные менеджеры, обрабатывает корреляцию ответов на команды и управляет жизненным циклом GUI-подключения.

## Расположение файлов

```
CellframeWallet/Bridge/GuiBridge.h
CellframeWallet/Bridge/GuiBridge.cpp
```

## Интерфейс класса

```cpp
class GuiBridge : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool isConnected READ isConnected NOTIFY connectionStateChanged)
    Q_PROPERTY(bool isDataReady READ isDataReady NOTIFY dataReady)

public:
    explicit GuiBridge(QObject* parent = nullptr);
    ~GuiBridge();

    // --- Конфигурация ---

    void setTransport(IServiceTransport* transport);
    void setMirrorDataManager(MirrorDataManager* mirrorManager);

    // --- Подключение ---

    void connectToService();
    void disconnectFromService();
    bool isConnected() const { return m_connected; }
    bool isDataReady() const { return m_dataReady; }

    // --- Выполнение команд (заменяет прямые вызовы AppCommandRunner) ---

    // Execute a command on the service side and get result via callback
    void executeCommand(const QString& commandName,
                        const QVariantMap& params,
                        std::function<void(const QVariant&)> onSuccess,
                        std::function<void(int, const QString&)> onError = nullptr);

    // --- Ответ на подтверждение Web3 ---

    void respondToWeb3Approval(const QString& requestId, bool approved,
                               const QVariantMap& modifiedParams = {});

signals:
    // Подключение
    void connectionStateChanged(bool connected);
    void dataReady();

    // Нотификации для QML
    void notificationReceived(const QString& type, const QJsonObject& data);

    // Web3-события для QML
    void web3ApprovalRequired(const QString& requestId, const QVariantMap& operationData);
    void web3NotificationReceived(const QString& eventType, const QVariantMap& data);

    // Ошибка
    void connectionError(const QString& error);

private slots:
    void onMessageReceived(const ServiceMessage& message);
    void onTransportConnected();
    void onTransportDisconnected();

private:
    // --- Обработчики сообщений по типам ---
    void handleCommandResponse(const ServiceMessage& message);
    void handleCommandError(const ServiceMessage& message);
    void handleDataUpdate(const ServiceMessage& message);
    void handleDataSnapshot(const ServiceMessage& message);
    void handleNotification(const ServiceMessage& message);
    void handleWeb3ApprovalRequest(const ServiceMessage& message);
    void handleWeb3Notification(const ServiceMessage& message);
    void handleHandshakeAck(const ServiceMessage& message);

    // --- Жизненный цикл подключения ---
    void sendHandshake();
    void requestFullSync();
    void requestNotificationHistory();
    void startPingTimer();
    void stopPingTimer();
    void checkPendingRequestTimeouts();

    // --- Члены класса ---
    IServiceTransport* m_transport = nullptr;
    MirrorDataManager* m_mirrorManager = nullptr;

    // Ожидающие запросы команд (requestId -> callbacks)
    struct PendingRequest
    {
        std::function<void(const QVariant&)> onSuccess;
        std::function<void(int, const QString&)> onError;
        QDateTime createdAt;
        QString commandName;
    };
    QMap<QString, PendingRequest> m_pendingRequests;

    // Состояние подключения
    bool m_connected = false;
    bool m_dataReady = false;
    quint64 m_lastReceivedSequence = 0;

    // Таймеры
    QTimer* m_pingTimer = nullptr;
    QTimer* m_timeoutCheckTimer = nullptr;
    static constexpr int PING_INTERVAL_MS = 5000;
    static constexpr int REQUEST_TIMEOUT_MS = 30000;
    static constexpr int RECONNECT_DELAY_MS = 1000;
    static constexpr int MAX_RECONNECT_DELAY_MS = 30000;

    int m_currentReconnectDelay = RECONNECT_DELAY_MS;
};
```

## Детальное поведение

### Поток подключения

```
1. GUI запускается
2. GuiBridge::connectToService()
     -> m_transport->start()
3. onTransportConnected()
     -> sendHandshake()
4. handleHandshakeAck()
     -> Сохранить информацию о протоколе, lastSequenceNumber
     -> requestFullSync()
5. handleDataSnapshot()
     -> m_mirrorManager->applySnapshot(data)
     -> requestNotificationHistory()
6. handleNotification() (элементы истории)
     -> Обработать каждую пропущенную нотификацию
7. m_dataReady = true
     -> emit dataReady()
     -> QML может начать рендеринг
```

### Поток выполнения команд

```cpp
void GuiBridge::executeCommand(const QString& commandName,
                               const QVariantMap& params,
                               std::function<void(const QVariant&)> onSuccess,
                               std::function<void(int, const QString&)> onError)
{
    if(!m_connected)
    {
        if(onError)
            onError(-1, "Not connected to service");
        return;
    }

    QString requestId = QUuid::createUuid().toString(QUuid::WithoutBraces);

    // Store callbacks
    m_pendingRequests[requestId] = {onSuccess, onError, QDateTime::currentDateTime(), commandName};

    // Build and send message
    ServiceMessage msg;
    msg.type = ServiceMessage::Type::CommandRequest;
    msg.requestId = requestId;
    msg.payload["commandName"] = commandName;
    msg.payload["params"] = QJsonObject::fromVariantMap(params);
    msg.payload["sessionType"] = "UI";
    msg.timestamp = QDateTime::currentMSecsSinceEpoch();

    m_transport->sendMessage(msg);
}
```

### Корреляция ответов

```cpp
void GuiBridge::handleCommandResponse(const ServiceMessage& message)
{
    QString requestId = message.requestId;

    auto it = m_pendingRequests.find(requestId);
    if(it == m_pendingRequests.end())
    {
        qWarning() << "Received response for unknown request:" << requestId;
        return;
    }

    PendingRequest pending = it.value();
    m_pendingRequests.erase(it);

    if(pending.onSuccess)
    {
        QVariant result = message.payload["result"].toVariant();
        // Invoke on main thread
        QMetaObject::invokeMethod(this, [pending, result]()
        {
            pending.onSuccess(result);
        }, Qt::QueuedConnection);
    }
}

void GuiBridge::handleCommandError(const ServiceMessage& message)
{
    QString requestId = message.requestId;

    auto it = m_pendingRequests.find(requestId);
    if(it == m_pendingRequests.end()) return;

    PendingRequest pending = it.value();
    m_pendingRequests.erase(it);

    if(pending.onError)
    {
        int code = message.payload["errorCode"].toInt();
        QString errorMsg = message.payload["errorMessage"].toString();
        QMetaObject::invokeMethod(this, [pending, code, errorMsg]()
        {
            pending.onError(code, errorMsg);
        }, Qt::QueuedConnection);
    }
}
```

### Маршрутизация обновлений данных

```cpp
void GuiBridge::handleDataUpdate(const ServiceMessage& message)
{
    QString manager = message.payload["manager"].toString();
    QJsonObject data = message.payload["data"].toObject();

    m_mirrorManager->applyManagerUpdate(manager, data);
}

void GuiBridge::handleDataSnapshot(const ServiceMessage& message)
{
    QJsonObject managers = message.payload["managers"].toObject();

    m_mirrorManager->applySnapshot(managers);

    if(!m_dataReady)
    {
        m_dataReady = true;
        emit dataReady();
    }
}
```

### Обработка нотификаций

```cpp
void GuiBridge::handleNotification(const ServiceMessage& message)
{
    // Track sequence number for history requests
    if(message.sequenceNumber > m_lastReceivedSequence)
        m_lastReceivedSequence = message.sequenceNumber;

    QString type = message.payload["notificationType"].toString();
    QJsonObject data = message.payload["data"].toObject();

    emit notificationReceived(type, data);
}
```

### Поток подтверждения Web3

```cpp
void GuiBridge::handleWeb3ApprovalRequest(const ServiceMessage& message)
{
    QString requestId = message.requestId;
    QVariantMap opData = message.payload.toVariantMap();

    emit web3ApprovalRequired(requestId, opData);
}

void GuiBridge::respondToWeb3Approval(const QString& requestId, bool approved,
                                      const QVariantMap& modifiedParams)
{
    ServiceMessage msg;
    msg.type = ServiceMessage::Type::Web3ApprovalResponse;
    msg.requestId = requestId;
    msg.payload["approved"] = approved;
    if(!modifiedParams.isEmpty())
        msg.payload["modifiedParams"] = QJsonObject::fromVariantMap(modifiedParams);
    msg.timestamp = QDateTime::currentMSecsSinceEpoch();

    m_transport->sendMessage(msg);
}
```

### Логика переподключения

```cpp
void GuiBridge::onTransportDisconnected()
{
    m_connected = false;
    m_dataReady = false;
    stopPingTimer();
    emit connectionStateChanged(false);

    // Fail all pending requests
    for(auto it = m_pendingRequests.begin(); it != m_pendingRequests.end(); ++it)
    {
        if(it.value().onError)
            it.value().onError(-1, "Connection lost");
    }
    m_pendingRequests.clear();

    // Schedule reconnect with exponential backoff
    QTimer::singleShot(m_currentReconnectDelay, this, [this]()
    {
        if(!m_connected)
        {
            m_transport->start();
            m_currentReconnectDelay = qMin(m_currentReconnectDelay * 2, MAX_RECONNECT_DELAY_MS);
        }
    });
}

void GuiBridge::onTransportConnected()
{
    m_connected = true;
    m_currentReconnectDelay = RECONNECT_DELAY_MS; // Reset backoff
    startPingTimer();
    sendHandshake();
    emit connectionStateChanged(true);
}
```

### Проверка таймаутов запросов

```cpp
void GuiBridge::checkPendingRequestTimeouts()
{
    QDateTime now = QDateTime::currentDateTime();
    QStringList timedOut;

    for(auto it = m_pendingRequests.begin(); it != m_pendingRequests.end(); ++it)
    {
        if(it.value().createdAt.msecsTo(now) > REQUEST_TIMEOUT_MS)
            timedOut.append(it.key());
    }

    for(const auto& requestId : timedOut)
    {
        auto pending = m_pendingRequests.take(requestId);
        if(pending.onError)
            pending.onError(-2, "Request timeout");
    }
}
```

## Интеграция с DapServiceController

`DapServiceController::requestToService()` меняется с:

```cpp
// До: прямой внутрипроцессный вызов
AppCommandRunner::runUI(asServiceName, args, callback);
```

На:

```cpp
// После: маршрутизация через GuiBridge
void DapServiceController::requestToService(const QString& asServiceName, const QVariant& args)
{
    QVariantMap params;
    if(args.isValid())
        params = args.toMap();

    m_guiBridge->executeCommand(asServiceName, params,
        [this, asServiceName](const QVariant& result)
        {
            // Route result to the same signal as before
            auto* cmd = m_transceivers.value(asServiceName, nullptr);
            if(cmd)
                emit cmd->dataGetedSignal(result);
        },
        [asServiceName](int code, const QString& msg)
        {
            qWarning() << "Command failed:" << asServiceName << code << msg;
        }
    );
}
```

Это сохраняет существующую доставку через сигналы в QML-модули.
