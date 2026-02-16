# 08 - Очередь нотификаций

## Обзор

`NotificationQueue` - это ограниченный FIFO-буфер на стороне сервиса, который хранит недавние нотификации с монотонно возрастающими порядковыми номерами. Он позволяет GUI восстановить пропущенные нотификации после временного отключения.

## Расположение файлов

```
cellframe-ui-sdk/transport/NotificationQueue.h
cellframe-ui-sdk/transport/NotificationQueue.cpp
```

## Структуры данных

### NotificationEntry

```cpp
struct NotificationEntry
{
    quint64 sequenceNumber;     // Monotonically increasing, never resets
    QString type;               // Notification type (e.g. "NewTransaction")
    QJsonObject data;           // Notification payload
    qint64 timestamp;           // QDateTime::currentMSecsSinceEpoch()
};
```

### Типы нотификаций

```cpp
enum class NotificationType
{
    // Подключение к ноде
    NodeConnectionLost,         // Потеряно соединение с cellframe-нодой
    NodeConnectionRestored,     // Соединение с нодой восстановлено

    // Состояние сети
    NetworkStateChanged,        // Сеть стала online/offline/syncing
    NetworkListChanged,         // Сети добавлены или удалены

    // Кошелёк
    WalletBalanceChanged,       // Изменился баланс кошелька в сети
    WalletListChanged,          // Кошельки добавлены или удалены
    NewTransaction,             // Обнаружена новая входящая/исходящая транзакция

    // Очередь транзакций
    TransactionQueued,          // Транзакция добавлена в очередь
    TransactionSent,            // Транзакция отправлена в сеть
    TransactionConfirmed,       // Транзакция подтверждена в леджере
    TransactionFailed,          // Транзакция не удалась
    TransactionRemoved,         // Транзакция удалена из очереди

    // Комиссия
    FeeUpdated,                 // Изменилась комиссия для сети

    // Web3 (пересылается отдельно через Web3Notification, но также хранится здесь)
    Web3SessionConnected,       // Новая Web3-сессия
    Web3SessionDisconnected,    // Web3-сессия завершена
    Web3RequestReceived,        // Новый Web3-запрос от dApp

    // Система
    NodeVersionAvailable,       // Доступна новая версия ноды для обновления
    ServiceStarted,             // Инициализация сервиса завершена
    ServiceStopping,            // Сервис завершает работу
};
```

## Интерфейс класса

```cpp
class NotificationQueue
{
public:
    explicit NotificationQueue(int maxSize = 500);

    // --- Добавление ---

    // Add a notification to the queue. Returns assigned sequenceNumber.
    quint64 push(const QString& type, const QJsonObject& data);

    // --- Запросы ---

    // Get all notifications after the given sequence number, up to maxCount
    QVector<NotificationEntry> getAfter(quint64 afterSequence, int maxCount = 100) const;

    // Get the last N notifications
    QVector<NotificationEntry> getLast(int count) const;

    // Get current (latest) sequence number
    quint64 currentSequenceNumber() const { return m_sequenceCounter; }

    // Check if a given sequence number is still in the buffer
    bool isSequenceAvailable(quint64 sequenceNumber) const;

    // --- Управление ---

    // Get current queue size
    int size() const { return m_buffer.size(); }

    // Get maximum queue capacity
    int capacity() const { return m_maxSize; }

    // Clear all entries (sequence counter is NOT reset)
    void clear();

private:
    int m_maxSize;
    quint64 m_sequenceCounter = 0;

    // Circular buffer implemented as QList with removal of oldest
    QList<NotificationEntry> m_buffer;
};
```

## Детали реализации

### Операция добавления (push)

```cpp
quint64 NotificationQueue::push(const QString& type, const QJsonObject& data)
{
    ++m_sequenceCounter;

    NotificationEntry entry;
    entry.sequenceNumber = m_sequenceCounter;
    entry.type = type;
    entry.data = data;
    entry.timestamp = QDateTime::currentMSecsSinceEpoch();

    m_buffer.append(entry);

    // Remove oldest if over capacity
    while(m_buffer.size() > m_maxSize)
        m_buffer.removeFirst();

    return m_sequenceCounter;
}
```

### getAfter - Получение истории

Это ключевой метод для переподключения GUI. GUI отправляет свой `lastReceivedSequence`, и очередь возвращает всё более новое.

```cpp
QVector<NotificationEntry> NotificationQueue::getAfter(quint64 afterSequence, int maxCount) const
{
    QVector<NotificationEntry> result;

    for(const auto& entry : m_buffer)
    {
        if(entry.sequenceNumber > afterSequence)
        {
            result.append(entry);
            if(result.size() >= maxCount)
                break;
        }
    }

    return result;
}
```

### Проверка доступности последовательности

Если GUI был офлайн слишком долго и запрошенная последовательность была вытеснена из буфера, GUI должен выполнить полную синхронизацию:

```cpp
bool NotificationQueue::isSequenceAvailable(quint64 sequenceNumber) const
{
    if(m_buffer.isEmpty())
        return sequenceNumber == 0;

    return sequenceNumber >= m_buffer.first().sequenceNumber;
}
```

## Интеграция с ServiceBridge

ServiceBridge использует NotificationQueue двумя способами:

### 1. Хранение нотификаций

Каждый раз, когда происходит событие, достойное нотификации, ServiceBridge добавляет в очередь И отправляет в GUI (если подключён):

```cpp
void ServiceBridge::pushNotification(const QString& type, const QJsonObject& data)
{
    quint64 seqNum = m_notificationQueue->push(type, data);

    if(m_guiConnected)
    {
        ServiceMessage msg;
        msg.type = ServiceMessage::Type::Notification;
        msg.sequenceNumber = seqNum;
        msg.payload["notificationType"] = type;
        msg.payload["data"] = data;
        msg.timestamp = QDateTime::currentMSecsSinceEpoch();
        m_transport->sendMessage(msg);
    }
    // Если GUI не подключён, нотификация только хранится в очереди
}
```

### 2. Обслуживание запросов истории

Когда GUI переподключается и отправляет `NotificationHistoryRequest`:

```cpp
void ServiceBridge::handleNotificationHistoryRequest(const ServiceMessage& message)
{
    quint64 lastSeq = message.payload["lastSequenceNumber"].toVariant().toULongLong();
    int maxCount = message.payload["maxCount"].toInt(100);

    if(!m_notificationQueue->isSequenceAvailable(lastSeq))
    {
        // Sequence too old, tell GUI to do full sync
        ServiceMessage errorMsg;
        errorMsg.type = ServiceMessage::Type::CommandError;
        errorMsg.requestId = message.requestId;
        errorMsg.payload["errorCode"] = -100;
        errorMsg.payload["errorMessage"] = "Sequence expired, full sync required";
        m_transport->sendMessage(errorMsg);
        return;
    }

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

## Обработка на стороне GUI

`GuiBridge` отслеживает последний полученный порядковый номер:

```cpp
void GuiBridge::handleNotification(const ServiceMessage& message)
{
    if(message.sequenceNumber > m_lastReceivedSequence)
        m_lastReceivedSequence = message.sequenceNumber;

    // Ignore out-of-order duplicates
    // (could happen during history replay overlap)

    emit notificationReceived(
        message.payload["notificationType"].toString(),
        message.payload["data"].toObject()
    );
}

void GuiBridge::requestNotificationHistory()
{
    ServiceMessage msg;
    msg.type = ServiceMessage::Type::NotificationHistoryRequest;
    msg.requestId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    msg.payload["lastSequenceNumber"] = QString::number(m_lastReceivedSequence);
    msg.payload["maxCount"] = 200;

    m_transport->sendMessage(msg);
}
```

## Граничные случаи

### GUI офлайн слишком долго

Если GUI был офлайн настолько долго, что самая старая нотификация в буфере новее `lastReceivedSequence`, очередь не может предоставить полную историю. В этом случае:

1. ServiceBridge отвечает ошибкой "Sequence expired"
2. GuiBridge выполняет полный `DataSyncRequest` вместо этого
3. Некоторые индивидуальные нотификации между старой последовательностью и началом буфера потеряны, но полный снимок состояния обеспечивает консистентность данных

### Переполнение порядкового номера

`quint64` может хранить 18.4 квинтиллиона значений. При 1000 нотификаций в секунду это заняло бы 584 миллиона лет для переполнения. Не является практической проблемой.

### Потокобезопасность

`NotificationQueue` используется только из ServiceBridge (главный поток на стороне сервиса). Мьютекс не нужен. Если в будущем потребуется многопоточный доступ, следует добавить `QReadWriteLock`.

### Настройка размера буфера

Размер буфера по умолчанию - 500 записей. Должен быть конфигурируемым. Факторы:
- При нормальной работе ~1-5 нотификаций в секунду
- 500 записей = ~100-500 секунд истории
- Память: ~500 * ~1КБ (оценочный размер JSON) = ~500КБ
- Может быть увеличен до 2000-5000 для продакшена без проблем с памятью

## Форматы полезной нагрузки нотификаций

### NewTransaction

```json
{
    "network": "Backbone",
    "hash": "0xabc123...",
    "address": "mJUaWHf...",
    "direction": "incoming",
    "amount": "100.5",
    "token": "CELL",
    "status": "confirmed"
}
```

### NetworkStateChanged

```json
{
    "networkName": "Backbone",
    "oldState": "NET_STATE_SYNC_CHAINS",
    "newState": "NET_STATE_ONLINE",
    "syncPercent": "100"
}
```

### NodeConnectionLost

```json
{
    "reason": "timeout",
    "lastConnected": 1708012345678
}
```

### WalletBalanceChanged

```json
{
    "walletName": "main_wallet",
    "network": "Backbone",
    "token": "CELL",
    "oldBalance": "100.5",
    "newBalance": "200.5"
}
```

### TransactionQueued

```json
{
    "queueId": "...",
    "commandName": "DapTxCreate",
    "walletName": "main_wallet",
    "network": "Backbone",
    "position": 3
}
```
