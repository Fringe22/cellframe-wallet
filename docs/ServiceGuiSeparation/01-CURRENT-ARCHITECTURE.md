# 01 - Анализ текущей архитектуры

## Обзор

В настоящее время Cellframe Wallet работает как **единый монолитный процесс**, в котором все компоненты разделяют одно адресное пространство. Границы между сервисной логикой и GUI не существует.

## Поток запуска процесса

```
main.cpp
  -> DapGuiApplication (QML-движок, окно)
  -> DapApplication (главный контроллер)
       -> DapServiceController::run()
            -> DapNotifyController (уведомления от ноды)
            -> DapDataManager (центральный хаб данных)
                 -> DapNetworksManagerLocal/Remote
                 -> DapWalletsManager
                      -> DapWalletsManagerApp
                      -> DapWalletsManagerNode
                 -> DapFeeManager
            -> DapCommandRegistrar::registerAllCommands()
            -> CommandRouter::initialize(DapDataManager*)
       -> DapModulesController (QML-модули)
       -> CellframeNodeQmlWrapper (экспортируется в QML)
```

## Ключевые компоненты и их расположение

### Компоненты сервисного слоя (cellframe-ui-sdk)

| Компонент | Путь | Ответственность |
|-----------|------|-----------------|
| `DapDataManager` | `cellframe-ui-sdk/wallet/DataManager/DapDataManager.h` | Центральный хаб данных. Реализует `IManagerProvider` и `INodeConfigProvider`. Владеет всеми менеджерами. |
| `DapNetworksManagerBase` | `cellframe-ui-sdk/wallet/DataManager/NetworkManager/DapNetworksManagerBase.h` | Базовый класс менеджера сетей. Хранит список сетей, прогресс загрузки, информацию о сетях. |
| `DapNetworksManagerLocal` | `cellframe-ui-sdk/wallet/DataManager/NetworkManager/DapNetworksManagerLocal.h` | Вариант для локальной ноды. Использует `DapNotifyController` для получения обновлений состояния сетей в реальном времени. |
| `DapNetworksManagerRemote` | `cellframe-ui-sdk/wallet/DataManager/NetworkManager/DapNetworksManagerRemote.h` | Вариант для удалённой ноды. Выполняет периодический опрос через команды. |
| `DapWalletsManager` | `cellframe-ui-sdk/wallet/DataManager/WalletsManager/DapWalletsManager.h` | Управление кошельками. Владеет менеджерами App и Node кошельков. |
| `DapWalletsManagerBase` | `cellframe-ui-sdk/wallet/DataManager/WalletsManager/DapWalletsManagerBase.h` | Базовый класс менеджера кошельков со списком кошельков и периодическим опросом. |
| `DapWalletsManagerApp` | `cellframe-ui-sdk/wallet/DataManager/WalletsManager/DapWalletsManagerApp.h` | Локальные кошельки приложения. Читает с диска. |
| `DapWalletsManagerNode` | `cellframe-ui-sdk/wallet/DataManager/WalletsManager/DapWalletsManagerNode.h` | Кошельки ноды. Использует команды ноды. |
| `DapFeeManagerBase` | `cellframe-ui-sdk/wallet/DataManager/FeeManager/DapFeeManagerBase.h` | Базовый класс управления комиссиями. |
| `DapFeeManager` | `cellframe-ui-sdk/wallet/DataManager/FeeManager/DapFeeManager.h` | Конкретный менеджер комиссий с периодическим опросом. |
| `DapNotifyController` | `cellframe-ui-sdk/wallet/NotifyController/DapNotifyController.h` | Слушатель уведомлений ноды через `CellframeNotificationChannel`. |
| `AppCommandDispatcher` | `cellframe-ui-sdk/wallet/handlers/Dispatcher/AppCommandDispatcher.h` | Центральная точка диспетчеризации команд. |
| `AppCommandRunner` | `cellframe-ui-sdk/wallet/handlers/Dispatcher/AppCommandRunner.h` | Статические хелперы для выполнения команд. |
| `DapTaskRunner` | `cellframe-ui-sdk/wallet/handlers/Factory/DapTaskRunner.h` | Выполняет команды в `QtConcurrent::run()`. |
| `CommandRouter` | `cellframe-ui-sdk/wallet/TransactionModule/CommandRouter.h` | Регистрирует обработчики чтения/записи в диспетчере. Хранит `DapDataManager*`. |
| `DapCommandRegistrar` | `cellframe-ui-sdk/wallet/handlers/Factory/DapCommandRegistrar.h` | Регистрирует все команды, включая Web3-команды. |
| `DapOperationUIManager` | `cellframe-ui-sdk/wallet/TransactionModule/DapOperationUIManager.h` | UI-подтверждение операций. |
| `DapTransactionQueueController` | `cellframe-ui-sdk/wallet/TransactionQueue/DapTransactionQueueController.h` | Очередь транзакций с персистентностью. |
| `DapWebServerController` | `cellframe-ui-sdk/web3_api/DapWebServerController.h` | TCP-сервер (порт 8045) для Web3 HTTP API. |

### Компоненты GUI-слоя (CellframeWallet)

| Компонент | Путь | Ответственность |
|-----------|------|-----------------|
| `DapApplication` | `CellframeWallet/DapApplication.h` | Главное приложение. Владеет движком, сервис-контроллером, модулями. |
| `DapGuiApplication` | `CellframeWallet/DapGuiApplication.h` | QML-движок и управление окнами. |
| `DapServiceController` | `CellframeWallet/DapServiceController.h` | Фасад между QML и сервисной логикой. Расширяет `DapServiceControllerBase`. |
| `DapModulesController` | `CellframeWallet/Modules/DapModulesController.h` | Координация QML-модулей. |
| `DapModuleWeb3` | `CellframeWallet/Modules/Web3/Core/DapModuleWeb3.h` | Фасад Web3-модуля для QML. |
| `Web3Dispatcher` | `CellframeWallet/Modules/Web3/Core/Web3Dispatcher.h` | Маршрутизация Web3-запросов. |
| `ShutdownManager` | `CellframeWallet/ShutdownManager.h` | Поэтапное завершение работы. |

## Структуры данных, подлежащие сериализации

### NetworkInfo (cellframe-ui-sdk/wallet/DataManager/NetworkManager/DapNetworksTypes.h)

```cpp
struct NetworkLoadProgress
{
    QString name;
    QString state;
    QString percent;
};

struct NetworkInfo
{
    QString networkName;
    QString networkState;
    QString targetState;
    QString address;
    QString activeLinksCount;
    QString linksCount;
    QString syncPercent;
    QString errorMessage;
    QString displayNetworkState;
    QString displayTargetState;
};
```

### WalletInfo (cellframe-ui-sdk/wallet/DataManager/WalletInfo.h)

```cpp
namespace CommonWallet
{
    struct WalletTokensInfo
    {
        bool isLoad;
        QString tokenName;
        QString value;
        QString datoshi;
        QString ticker;
        QString network;
        QString availableDatoshi;
        QString availableCoins;
    };

    struct WalletNetworkInfo
    {
        QString network;
        QString address;
        bool isLoad;
        qint64 lastUpdated;
        QList<WalletTokensInfo> networkInfo;
    };

    struct WalletInfo
    {
        QString walletName;
        QString status;
        QString path;
        QString publicKeyHash;
        QString walletSign;
        bool isSignDeprecated;
        bool isNodeWallet;
        bool isMigrate;
        bool isLoad;
        QMap<QString, WalletNetworkInfo> walletInfo;
    };

    struct FeeInfo
    {
        QMap<QString, QString> netFee;
        QMap<QString, QString> validatorFee;
    };
}
```

### Сводка данных менеджеров

| Менеджер | Внутреннее состояние | Поля |
|----------|---------------------|------|
| `DapNetworksManagerBase` | `m_netList` | `QStringList` |
| | `m_netsLoadProgress` | `QMap<QString, NetworkLoadProgress>` |
| | `m_netsInfo` | `QList<NetworkInfo>` |
| `DapWalletsManager` | `m_walletsInfo` | `QMap<QString, CommonWallet::WalletInfo>` |
| | `m_currentWallet` | `QPair<int, QString>` |
| | `m_currentNetwork` | `QString` |
| | `m_duplicateWallets` | `QVariantList` |
| `DapFeeManagerBase` | `m_feeInfo` | `QMap<QString, CommonWallet::FeeInfo>` |

## Текущие паттерны коммуникации

### GUI -> Сервис (выполнение команд)

```
QML
  -> dapServiceController.requestToService("CommandName", params)
  -> AppCommandRunner::runUI(commandName, params, onSuccess, onError)
  -> AppCommandDispatcher::dispatch(CommandRequest)
  -> CommandRouter handler (Read или Write)
  -> DapTaskRunner::runWithContext() [QtConcurrent]
  -> DapAbstractCommand::respondToClient()
  -> dataGetedSignal(result)
  -> callback -> QML
```

### Нода -> GUI (уведомления)

```
Cellframe Node
  -> CellframeNotificationChannel (C SDK)
  -> DapNotifyController::rcvData()
  -> сигналы: sigNotifyRcvNetList, sigNotifyRcvNetInfo и т.д.
  -> DapNetworksManagerLocal (обновляет состояние сетей)
  -> QML через экспортированные контекстные свойства
```

### Web3 -> Сервис (внешние запросы)

```
dApp (HTTP/WalletConnect)
  -> IWeb3Protocol (HttpProtocol / WcProtocol)
  -> DapModuleWeb3 -> Web3Dispatcher::dispatch()
  -> Web3MethodRegistry::findMethod()
  -> Web3Method (прямой или через команду)
  -> Web3ExecutionSession адаптер
  -> AppCommandRunner::dispatch(CommandRequest)
  -> Тот же конвейер команд, что и для GUI
```

## Интерфейсы, уже абстрагирующие доступ к данным

- **`IManagerProvider`** - абстрактный доступ к менеджерам (NetworkManager, WalletsManager, FeeManager). Реализуется `DapDataManager`. Используется Web3-командами через `CommandRouter`.
- **`INodeConfigProvider`** - абстрактная конфигурация ноды. Реализуется `DapDataManager`.
- **`IExecutionSession`** - абстрактная сессия с типами `UISession`, `SystemSession`, `Web3ExecutionSession`. Уже имеет `toJson()`/`restoreFromJson()` для сериализации.
- **`DapServiceControllerBase`** - абстрактная база сервис-контроллера с `requestToService()`, `getDataManager()`, `getNotifyController()`.

## Что необходимо изменить

1. **Нет границы процессов** - всё разделяет память напрямую
2. **DapServiceController** напрямую владеет `DapDataManager` - необходимо развязать
3. **QML обращается к менеджерам синхронно** через указатели - необходимо работать через зеркала
4. **Web3-команды** используют `IManagerProvider`, возвращающий сырые указатели на менеджеры внутри процесса
5. **DapOperationUIManager** напрямую эмитит Qt-сигналы для показа QML-попапов - необходимо отправлять через транспорт
6. **DapNotifyController** напрямую эмитит сигналы, потребляемые менеджерами и QML - необходим мост через транспорт
