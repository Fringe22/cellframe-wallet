# 07 - Адаптация модуля Web3

## Проблема

После разделения Web3-модуль работает на **стороне Сервиса** (ему нужны `AppCommandDispatcher`, `DapWebServerController`, WalletConnect-соединения). Однако:

1. **Web3-команды** (например, `DapGetListNetworkManager`, `DapGetWalletInfoManager`) используют `IManagerProvider` для прямого чтения данных из менеджеров. Это по-прежнему работает, поскольку менеджеры остаются на стороне сервиса.

2. **Поток подтверждения** в настоящее время проходит через `DapOperationUIManager`, который эмитит сигналы напрямую в QML-попапы. Это ломается, потому что QML находится в другом процессе.

3. **Web3-нотификации** (новые сессии, запросы, отключения) должны достигать GUI для отображения.

4. **UI управления сессиями** (подтверждение/отклонение сессий, просмотр активных сессий) находится в QML и должен общаться с `Web3Dispatcher` на стороне сервиса.

## Решение: Web3DataManager

Новый прокси-менеджер, который располагается между Web3 и транспортным слоем, обеспечивая:
- Кэшированный доступ к данным для Web3-команд (на случай если прямой доступ к менеджерам потребуется развязать в будущем)
- Маршрутизацию запросов подтверждения через `ServiceBridge`
- Отправку нотификаций в GUI

### Расположение файлов

```
cellframe-ui-sdk/wallet/handlers/Web3Commands/Web3DataManager.h
cellframe-ui-sdk/wallet/handlers/Web3Commands/Web3DataManager.cpp
```

### Интерфейс класса

```cpp
class Web3DataManager : public QObject, public IManagerProvider
{
    Q_OBJECT
public:
    explicit Web3DataManager(QObject* parent = nullptr);

    // --- Настройка ---

    // Set the real DapDataManager to read from (service-side)
    void setDataManager(DapDataManager* dataManager);

    // Set the bridge for sending approval requests and notifications to GUI
    void setServiceBridge(ServiceBridge* bridge);

    // --- Реализация IManagerProvider ---
    // Delegates to real DapDataManager (both live in service process)

    DapNetworksManagerBase* getNetworkManager() const override;
    DapWalletsManager* getWalletManager() const override;
    DapFeeManagerBase* getFeeManager() const override;
    const QStringList& getNetworkList() const override;
    const CommonWallet::FeeInfo& getFee(const QString& network) override;
    bool isFeeEmpty() override;
    bool isFeeNetEmpty(const QString& net) override;
    const QPair<int, QString>& getCurrentWallet() const override;
    const QString& getCurrentNetwork() const override;

    // --- Поток подтверждения ---

    // Request user approval for a Web3 operation via GUI
    // Returns a requestId. Result comes asynchronously via approvalReceived signal.
    QString requestApproval(const QVariantMap& operationData);

    // Called by ServiceBridge when GUI responds to approval
    void onApprovalResponse(const QString& requestId, bool approved,
                            const QVariantMap& modifiedParams);

    // --- Нотификации Web3-событий ---

    // Send notification about Web3 events to GUI
    void notifyWeb3Event(const QString& eventType, const QVariantMap& data);

signals:
    // Approval result - listened to by DapOperationUIManager
    void approvalReceived(const QString& requestId, bool approved,
                          const QVariantMap& modifiedParams);

private:
    DapDataManager* m_dataManager = nullptr;
    ServiceBridge* m_serviceBridge = nullptr;

    // Pending approval requests
    QMap<QString, QVariantMap> m_pendingApprovals;
};
```

### Детали реализации

#### Доступ к данным

Поскольку Web3DataManager и DapDataManager находятся в одном сервисном процессе, доступ к данным - прямое делегирование:

```cpp
DapNetworksManagerBase* Web3DataManager::getNetworkManager() const
{
    return m_dataManager->getNetworkManager();
}

const QStringList& Web3DataManager::getNetworkList() const
{
    return m_dataManager->getNetworkList();
}

// ... all other IManagerProvider methods delegate directly
```

Ценность этой косвенности:
- Единая точка, где доступ Web3 к данным может быть перехвачен/кэширован/залогирован
- Если в будущем Web3 потребуется запустить в отдельном процессе, изменять нужно только этот класс
- Чистое разделение ответственностей: Web3 не знает о `DapDataManager` напрямую

#### Поток подтверждения

Текущий поток в `DapOperationUIManager`:

```
[Текущий поток - один процесс]
Web3Dispatcher
  -> AppCommandDispatcher -> CommandRouter -> требуется подтверждение
  -> DapOperationUIManager::setOperation()
  -> emit sendOperationData(formatted) -> QML-попап
  -> пользователь подтверждает/отклоняет
  -> DapOperationUIManager::userOperationApproved(bool)
  -> операция продолжается
```

Новый поток с Web3DataManager:

```
[Новый поток - два процесса]
Web3Dispatcher (Сервис)
  -> AppCommandDispatcher -> CommandRouter -> требуется подтверждение
  -> DapOperationUIManager::setOperation()
  -> Web3DataManager::requestApproval(operationData)
  -> ServiceBridge -> IServiceTransport -> GuiBridge (GUI)
  -> QML-попап
  -> пользователь подтверждает/отклоняет
  -> GuiBridge -> IServiceTransport -> ServiceBridge (Сервис)
  -> Web3DataManager::onApprovalResponse()
  -> emit approvalReceived()
  -> DapOperationUIManager::userOperationApproved(bool)
  -> операция продолжается
```

```cpp
QString Web3DataManager::requestApproval(const QVariantMap& operationData)
{
    QString requestId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    m_pendingApprovals[requestId] = operationData;

    // Send through bridge to GUI
    m_serviceBridge->sendWeb3ApprovalRequest(requestId, operationData);

    return requestId;
}

void Web3DataManager::onApprovalResponse(const QString& requestId, bool approved,
                                          const QVariantMap& modifiedParams)
{
    if(!m_pendingApprovals.contains(requestId))
    {
        qWarning() << "Unknown approval response:" << requestId;
        return;
    }

    m_pendingApprovals.remove(requestId);
    emit approvalReceived(requestId, approved, modifiedParams);
}
```

### Модификация DapOperationUIManager

`DapOperationUIManager` должен поддерживать два режима:

1. **Прямой режим** (текущий) - эмитит сигналы в QML в том же процессе
2. **Режим моста** (новый) - маршрутизирует через `Web3DataManager` -> `ServiceBridge`

```cpp
class DapOperationUIManager : public QObject
{
    // ... существующий интерфейс ...

    // NEW: Set bridge mode for remote GUI
    void setBridgeMode(Web3DataManager* web3Manager);

private:
    // Mode selection
    enum class ApprovalMode { Direct, Bridge };
    ApprovalMode m_approvalMode = ApprovalMode::Direct;
    Web3DataManager* m_web3Manager = nullptr;

    // Pending bridge approval
    QString m_pendingBridgeRequestId;
};
```

В `sendDataToUI()`:

```cpp
void DapOperationUIManager::sendDataToUI()
{
    QVariantMap formatted = formatOperation(); // existing formatting

    if(m_approvalMode == ApprovalMode::Bridge && m_web3Manager)
    {
        // Route through bridge
        m_pendingBridgeRequestId = m_web3Manager->requestApproval(formatted);
    }
    else
    {
        // Direct QML signal (existing behavior)
        emit sendOperationData(formatted);
    }
}
```

### Нотификации Web3-событий

Web3-события, которые должны достигать GUI:

| Событие | Источник | Когда |
|---------|----------|-------|
| `SessionConnected` | `WcProtocol` | Установлена новая WalletConnect-сессия |
| `SessionDisconnected` | `WcProtocol` | WalletConnect-сессия закрыта |
| `SessionExpired` | `WcProtocol` | Истёк TTL сессии |
| `RequestReceived` | `Web3Dispatcher` | Новый запрос от dApp |
| `RequestCompleted` | `Web3Dispatcher` | Запрос завершён (успех/ошибка) |
| `HttpServerStarted` | `DapWebServerController` | HTTP API сервер запущен |
| `HttpServerError` | `DapWebServerController` | HTTP API сервер не удалось запустить |

```cpp
void Web3DataManager::notifyWeb3Event(const QString& eventType, const QVariantMap& data)
{
    m_serviceBridge->sendWeb3Notification(eventType, data);
}
```

Эти нотификации принимаются `GuiBridge::handleWeb3Notification()` и эмитятся как сигнал `web3NotificationReceived()` для QML.

### Регистрация Web3-команд

Регистрация Web3-команд уже находится в `cellframe-ui-sdk/wallet/handlers/Factory/DapCommandRegistrar.cpp`:

```cpp
// Web3Commands - остаются в cellframe-ui-sdk
UnifiedCommandRegistrar<DapGetListNetworkManager>(...);
UnifiedCommandRegistrar<DapGetListWalletManager>(...);
UnifiedCommandRegistrar<DapGetWalletInfoManager>(...);
UnifiedCommandRegistrar<DapGetWalletOutputsCommand>(...);
```

Это НЕ нужно перемещать. Вся цепочка регистрации и выполнения команд остаётся в `cellframe-ui-sdk` (сторона сервиса).

### Регистрация Web3-методов

Web3-методы (в `CellframeWallet/Modules/Web3/Methods/`) в настоящее время находятся в GUI-проекте. Их нужно оценить:

- Методы, которые только маршрутизируют к командам (большинство), могут остаться на месте, поскольку `Web3Dispatcher` остаётся на стороне сервиса
- Если `Web3Dispatcher` переедет в `cellframe-ui-sdk`, определения методов тоже должны переехать
- Пока `Web3Dispatcher` может остаться в `CellframeWallet`, поскольку он запускается в сервисном процессе (изначально бинарник один, разделение на процессы будет позже)

### Интеграция с CommandRouter

`CommandRouter` в настоящее время хранит `DapDataManager*` и передаёт его командам через `IManagerProvider`. Для Web3-команд он может использовать `Web3DataManager` вместо этого:

```cpp
void CommandRouter::initialize(DapDataManager* dataManager,
                               Web3DataManager* web3DataManager /* new param */)
{
    m_dataManager = dataManager;
    m_web3DataManager = web3DataManager;

    // When setting up Web3 command handlers, use web3DataManager
    // For UI/System commands, continue using dataManager
}
```

Это позволяет Web3-командам работать через прокси, в то время как UI-команды обращаются к менеджерам напрямую (поскольку GUI-процесс отправляет команды через транспорт, а не через прямой доступ к `IManagerProvider`).
