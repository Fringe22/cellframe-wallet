# 02 - Целевая архитектура

## Обзор

Кошелёк разделяется на два независимых процесса, связанных абстрактным транспортным слоем:

- **Сервисный процесс** - работает в `cellframe-ui-sdk`. Содержит все обработчики команд, менеджеры, Web3-модуль, взаимодействие с нодой, очередь транзакций. Не имеет зависимости от GUI.
- **GUI-процесс** - работает в `CellframeWallet`. Содержит QML, зеркальные менеджеры, GUI-мост. Получает данные от Сервиса и отправляет команды обратно.

## Диаграмма архитектуры

```mermaid
graph TB
    subgraph serviceProc [Сервисный процесс]
        Node[Cellframe Node]
        NC[DapNotifyController]
        DM[DapDataManager]
        NM[NetworksManager]
        WM[WalletsManager]
        FM[FeeManager]
        CMD[AppCommandDispatcher]
        TQ[TransactionQueue]
        W3[Web3Module]
        W3DM[Web3DataManager]
        OUIM[OperationUIManager]
        NQ[NotificationQueue]
        SB[ServiceBridge]
        
        Node --> NC
        NC --> NM
        DM --> NM
        DM --> WM
        DM --> FM
        W3 --> W3DM
        W3DM -.->|"читает кэшированные данные"| DM
        CMD --> DM
        CMD --> TQ
        NM -->|"networkListChanged"| SB
        WM -->|"walletInfoChanged"| SB
        FM -->|"feeUpdated"| SB
        NC -->|"уведомление от ноды"| NQ
        NQ --> SB
        W3 -->|"запрос подтверждения"| SB
        OUIM -->|"подтверждение операции"| SB
    end

    subgraph transportLayer [Абстрактный транспортный слой]
        IT[IServiceTransport]
    end

    SB <-->|ServiceMessage| IT

    subgraph guiProc [GUI-процесс]
        GB[GuiBridge]
        MNM[MirrorNetworksManager]
        MWM[MirrorWalletsManager]
        MFM[MirrorFeeManager]
        MDM[MirrorDataManager]
        SCG[ServiceControllerGUI]
        QML[QML UI]
        
        IT <-->|ServiceMessage| GB
        GB -->|DataUpdate| MNM
        GB -->|DataUpdate| MWM
        GB -->|DataUpdate| MFM
        MNM --> MDM
        MWM --> MDM
        MFM --> MDM
        MDM --> SCG
        GB -->|CommandResponse| SCG
        GB -->|Notification| QML
        GB -->|Web3ApprovalRequest| QML
        SCG --> QML
    end
```

## Принадлежность компонентов к процессам

### Сервисный процесс (cellframe-ui-sdk)

Все нижеперечисленные компоненты остаются в сервисе и не перемещаются:

| Компонент | Статус | Примечания |
|-----------|--------|------------|
| `DapDataManager` | Остаётся | Центральный хаб, без изменений владения |
| `DapNetworksManagerBase/Local/Remote` | Остаётся | Продолжает опрос/notify |
| `DapWalletsManager/App/Node` | Остаётся | Продолжает опрос |
| `DapFeeManager` | Остаётся | Продолжает опрос |
| `DapNotifyController` | Остаётся | Получает уведомления от ноды |
| `AppCommandDispatcher` | Остаётся | Маршрутизация команд |
| `CommandRouter` | Остаётся | Регистрация обработчиков Read/Write |
| `DapCommandRegistrar` | Остаётся | Регистрация всех команд, включая Web3 |
| `DapTaskRunner` | Остаётся | Выполнение команд |
| `DapTransactionQueueController` | Остаётся | Очередь транзакций с персистентностью |
| `DapAbstractCommand` + все обработчики | Остаётся | Все реализации команд |
| `DapWebServerController` | Остаётся | Web3 HTTP API сервер |
| Все Web3Commands | Остаётся | Уже находятся в cellframe-ui-sdk |
| **ServiceBridge** (НОВЫЙ) | Новый | Подписывается на менеджеры, пушит обновления в GUI |
| **NotificationQueue** (НОВЫЙ) | Новый | Буферизованная история нотификаций |
| **Web3DataManager** (НОВЫЙ) | Новый | Прокси-менеджер для доступа Web3 |

### GUI-процесс (CellframeWallet)

| Компонент | Статус | Примечания |
|-----------|--------|------------|
| `DapApplication` | Модифицирован | Создаёт GuiBridge + MirrorDataManager вместо DapDataManager |
| `DapGuiApplication` | Остаётся | QML-движок |
| `DapServiceController` | Модифицирован | Использует MirrorDataManager; requestToService отправляет через GuiBridge |
| `DapModulesController` | Остаётся | QML-модули продолжают работать с теми же интерфейсами |
| Все QML-компоненты | Остаётся | Без изменений - используют те же сигналы/свойства |
| `Web3Dispatcher` | Модифицирован | Отправляет запросы подтверждения через транспорт, а не напрямую в QML |
| `DapModuleWeb3` | Модифицирован | Частично перемещён или адаптирован для удалённой работы |
| **GuiBridge** (НОВЫЙ) | Новый | Получает обновления, маршрутизирует в зеркала, отправляет команды |
| **MirrorNetworksManager** (НОВЫЙ) | Новый | Read-only зеркало NetworksManager |
| **MirrorWalletsManager** (НОВЫЙ) | Новый | Read-only зеркало WalletsManager |
| **MirrorFeeManager** (НОВЫЙ) | Новый | Read-only зеркало FeeManager |
| **MirrorDataManager** (НОВЫЙ) | Новый | Реализует IManagerProvider через зеркала |

## Направления потоков данных

### GUI -> Сервис (Команды)

1. QML вызывает `dapServiceController.requestToService("CommandName", params)`
2. `DapServiceController` создаёт `ServiceMessage::CommandRequest` с `requestId`
3. `GuiBridge` отправляет сообщение через `IServiceTransport`
4. `ServiceBridge` получает, создаёт `CommandRequest`, диспетчеризирует в `AppCommandDispatcher`
5. Команда выполняется, результат сериализуется как `ServiceMessage::CommandResponse`
6. `ServiceBridge` отправляет ответ обратно
7. `GuiBridge` сопоставляет `requestId`, вызывает callback

### Сервис -> GUI (Обновления данных)

1. Состояние менеджера изменяется (например, `DapWalletsManager::walletInfoChanged`)
2. `ServiceBridge` получает сигнал, вызывает `toJson()` менеджера для изменённых данных
3. Создаёт `ServiceMessage::DataUpdate` с target = "wallets" / "networks" / "fees"
4. Отправляет через `IServiceTransport`
5. `GuiBridge` получает, маршрутизирует в соответствующий `MirrorManager::applyUpdate()`
6. Зеркало эмитит те же сигналы, что и оригинальный менеджер -> QML обновляется автоматически

### Сервис -> GUI (Нотификации)

1. `DapNotifyController` получает уведомление от ноды
2. Существующие сигналы срабатывают (менеджеры обновляются внутренне)
3. Дополнительно: `NotificationQueue::push()` сохраняет нотификацию с `sequenceNumber`
4. `ServiceBridge` создаёт `ServiceMessage::Notification` и отправляет в GUI
5. `GuiBridge` получает, эмитит сигналы для QML-компонентов нотификаций

### Сервис -> GUI (Подтверждение Web3)

1. Web3-запрос приходит в `Web3Dispatcher`
2. Команда требует подтверждения -> `DapOperationUIManager::setOperation()`
3. Вместо прямого QML-сигнала, `ServiceBridge` создаёт `ServiceMessage::Web3ApprovalRequest`
4. `GuiBridge` получает, показывает попап подтверждения в QML
5. Пользователь подтверждает/отклоняет
6. `GuiBridge` отправляет `ServiceMessage::Web3ApprovalResponse`
7. `ServiceBridge` пересылает в `DapOperationUIManager`, операция продолжается/отменяется

### Переподключение GUI (Синхронизация истории)

1. GUI запускается или переподключается после разрыва соединения
2. `GuiBridge` отправляет `ServiceMessage::DataSyncRequest` -> получает полный снимок
3. `GuiBridge` отправляет `ServiceMessage::NotificationHistoryRequest(lastSequenceNumber)`
4. `ServiceBridge` читает из `NotificationQueue` все нотификации после указанного номера
5. GUI обрабатывает пропущенные нотификации по порядку

## Сохранение существующих интерфейсов

Ключевая цель проектирования - **QML-код не меняется**. Это достигается за счёт:

1. `MirrorDataManager` реализует `IManagerProvider` - тот же интерфейс, что и `DapDataManager`
2. Зеркальные менеджеры экспортируют те же сигналы: `networkListChanged()`, `walletInfoChanged()`, `feeUpdated()` и т.д.
3. Сигнатура `DapServiceController::requestToService()` не меняется - внутренняя реализация переключается с прямого вызова на транспортное сообщение
4. Контекстное свойство `dapNotifyController` по-прежнему доступно в QML - но теперь это легковесный прокси, получающий данные от `GuiBridge`

## Позиция Web3-модуля

После разделения Web3-модуль работает на **стороне Сервиса**, потому что:
- Ему нужен прямой доступ к `AppCommandDispatcher` для выполнения команд
- `DapWebServerController` (HTTP-сервер) работает там
- Протокол WalletConnect требует постоянных соединений

Однако Web3 больше не может обращаться к менеджерам напрямую через `IManagerProvider` прежним образом, поскольку поток подтверждения должен проходить через GUI-процесс. Для этого:
- **Web3DataManager** служит кэширующим прокси, реализующим `IManagerProvider`
- **Запросы подтверждения** сериализуются и отправляются в GUI через `ServiceBridge`
- **Ответы на подтверждения** возвращаются обратно и продолжают выполнение команды
