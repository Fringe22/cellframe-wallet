# Архитектура выполнения команд и транзакций в Cellframe Wallet

> **Статус:** ✅ Архитектура реализована (Декабрь 2024)  
> **Детальная документация:** [COMMAND_EXECUTION_DETAILED_ARCHITECTURE.md](./COMMAND_EXECUTION_DETAILED_ARCHITECTURE.md)  
> **Статус реализации:** [COMMAND_EXECUTION_STATUS.md](./COMMAND_EXECUTION_STATUS.md)

---

## 📋 Оглавление

1. [Текущая архитектура](#1-текущая-архитектура) ✅ РЕАЛИЗОВАНО
2. [Компоненты системы](#2-компоненты-системы) ✅ РЕАЛИЗОВАНО
3. [Потоки выполнения](#3-потоки-выполнения) ✅ РЕАЛИЗОВАНО
4. [Web3 модуль](#4-web3-модуль) ✅ ИНТЕГРИРОВАН
5. [Система сессий и квот](#5-система-сессий-и-квот) ✅ РЕАЛИЗОВАНО
6. [Известные проблемы](#6-известные-проблемы)

---

## 1. Текущая архитектура

### 1.1 Общая схема выполнения команд

> ✅ **Статус:** Архитектура унифицирована. Все источники команд проходят через `AppCommandDispatcher`.

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                              CELLFRAME WALLET                                    │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                  │
│  ┌──────────────┐     ┌──────────────────────┐     ┌────────────────────────┐   │
│  │    QML UI    │────▶│                      │────▶│  TransactionDispatcher │   │
│  │              │     │                      │     │    Integration         │   │
│  │ ─ TokenSend  │     │  AppCommandDispatcher│     │                        │   │
│  │ ─ Staking    │     │                      │     │ ─ DapTransactionProc.  │   │
│  │ ─ DEX        │     │  (ЕДИНАЯ ТОЧКА ВХОДА)│     │ ─ DapTransactionUIMan. │   │
│  └──────────────┘     │                      │     │ ─ QueueTransactionCh.  │   │
│                       │ 1. CommandRegistry   │     └───────────┬────────────┘   │
│  ┌──────────────┐     │ 2. Session perms     │                 │                │
│  │   Web3 API   │────▶│ 3. Quota checks      │                 │                │
│  │              │     │ 4. needsApproval     │                 │                │
│  │ ─ HTTP       │     │ 5. Handler routing   │                 │                │
│  │ ─ WC v2      │     │                      │                 │                │
│  └──────────────┘     └──────────────────────┘                 │                │
│                                                                 │                │
│  ┌──────────────┐                                              │                │
│  │  Console UI  │──────────────────────────────────────────────┤                │
│  │              │                                              │                │
│  └──────────────┘                                              │                │
│                                                                 ▼                │
│                                                     ┌────────────────────────┐   │
│                                                     │    DapTaskRunner       │   │
│                                                     │                        │   │
│                                                     │ ─ QtConcurrent::run()  │   │
│                                                     └───────────┬────────────┘   │
│                                                                 │                │
│                                                                 ▼                │
│                                                     ┌────────────────────────┐   │
│                                                     │    DapWorkerFactory    │   │
│                                                     │                        │   │
│                                                     │ ─ Создает Commands     │   │
│                                                     │ ─ DapTxCreate, etc.    │   │
│                                                     └───────────┬────────────┘   │
│                                                                 │                │
│                                                                 ▼                │
│                                                     ┌────────────────────────┐   │
│                                                     │   Cellframe Node       │   │
│                                                     └────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────────┘
```

### 1.2 Унифицированный поток выполнения

> ✅ **Реализовано:** Все источники (UI, Web3, Console) используют единый путь.

**UI Flow:**
```
QML → DapTransactionRunner.run() → DapTransactionProcessorFactory 
    → DapTransactionProcessor → DapTransactionUIManager 
    → QML Popup подтверждения → handleUserConfirmation() 
    → DapQueueTransactionChooser → DapTaskRunner → DapWorkerFactory → Node
```

**Web3 Flow:**
```
HTTP/WC → DapModuleWeb3 → Web3Dispatcher → AppCommandDispatcher
    → TransactionDispatcherIntegration → DapTransactionProcessor
    → (approval if needed) → DapQueueTransactionChooser → DapTaskRunner → Node
```

---

## 2. Компоненты системы

### 2.1 DapTaskRunner ✅

**Файл:** `cellframe-ui-sdk/wallet/handlers/Factory/DapTaskRunner.h`

**Назначение:** Базовый раннер для асинхронного выполнения команд.

```cpp
class DapTaskRunner : public QObject {
    // Статические методы запуска
    static void run(const QString& className, const QVariant& param,
                    std::function<void(const QVariant&)> callback = nullptr,
                    QObject* helper = nullptr);
                    
    // С явной сессией (НОВОЕ)
    static void runWithSession(const QString& className, const QVariant& param,
                               IExecutionSession* session,
                               std::function<void(const QVariant&)> callback,
                    QObject* helper = nullptr);
};
```

### 2.2 DapTransactionRunner ✅

**Файл:** `cellframe-ui-sdk/wallet/TransactionModule/DapTransactionRunner.h`

**Назначение:** Раннер для транзакций с UI подтверждением.

```cpp
class DapTransactionRunner {
    template<typename T>
    static void run(const QString& command,
                    const QVariantMap& params,
                    T* resultReceiver,
                    void (T::*resultMethod)(const QVariant&), 
                    bool isNoQueue = false);
    
    // С явной сессией (НОВОЕ)
    static void runWithSession(const QString& command,
                              const QVariantMap& params,
                              IExecutionSession* session,
                              std::function<void(const QVariant&)> callback,
                    bool isNoQueue = false);
};
```

### 2.3 DapTransactionProcessor ✅

**Файл:** `cellframe-ui-sdk/wallet/TransactionModule/DapTransactionProcessor.h`

**Назначение:** Базовый класс процессора транзакций.

```cpp
class DapTransactionProcessor : public QObject {
    enum class ProcessingType { DIRECT, QUEUED };
    
    // Абстрактный метод форматирования UI данных
    virtual QVariantMap formatTransactionInfo() = 0;
    
    // Обогащение данных транзакции (fee, адреса, etc.)
    virtual bool updateTransactionData(DapDataManager* dataManager);
    
    // Обработка подтверждения пользователя
    void handleUserConfirmation(bool approved);
    
    // Сессия выполнения (НОВОЕ)
    void setSession(IExecutionSession* session);
    IExecutionSession* session() const;
    
signals:
    void finished();
};
```

**Обогащение в updateTransactionData():**

| Параметр | Источник | Описание |
|----------|----------|----------|
| `wallet_address` | WalletManager | Адрес кошелька для сети |
| `fee` | FeeManager | Median fee (если не передан) |
| `fee_net` | FeeManager | Сетевая комиссия |
| `fee_net_addr` | FeeManager | Адрес для комиссии |
| `token_native` | FeeManager | Нативный токен сети |
| `wallet_path` | WalletInfo | Путь к файлу (локальные) |
| `need_sign_key` | WalletInfo | Нужна ли подпись |

### 2.4 DapTransactionProcessorFactory ✅

**Файл:** `cellframe-ui-sdk/wallet/TransactionModule/DapTransactionProcessorFactory.h`

**Назначение:** Фабрика процессоров транзакций с авторегистрацией.

**Зарегистрированные процессоры (19):**

| Категория | Процессор | Команда |
|-----------|-----------|---------|
| **Переводы** | DapTxCreateProcessor | DapTxCreate |
| | DapTxJsonProcessor | DapTxJson |
| **Условные TX** | DapTxCondProcessor | DapTxCond |
| | DapTxCondRefillProcessor | DapTxCondRefill |
| | DapTxCondRemoveProcessor | DapTxCondRemove |
| **Стейкинг** | DapTxStakeLockProcessor | DapTxStakeLock |
| | DapTxStakeTakeProcessor | DapTxStakeTake |
| | DapTxStakeDelegateProcessor | DapTxStakeDelegate |
| | DapTxStakeInvalidateProcessor | DapTxStakeInvalidate |
| | DapTxOrderStakerProcessor | DapTxOrderStaker |
| **DEX** | DapTxDexOrderCreateProcessor | DapTxDexOrderCreate |
| | DapTxDexOrderRemoveProcessor | DapTxDexOrderRemove |
| | DapTxDexPurchaseProcessor | DapTxDexPurchase |
| **Голосование** | DapTxVotingProcessor | DapTxVoting |
| | DapTxVoteProcessor | DapTxVote |
| **Shared wallets** | DapTxSharedHoldProcessor | DapTxSharedHold |
| | DapTxSharedRefillProcessor | DapTxSharedRefill |
| | DapTxSharedSignProcessor | DapTxSharedSign |
| | DapTxSharedTakeProcessor | DapTxSharedTake |

### 2.5 DapTransactionUIManager ✅

**Файл:** `cellframe-ui-sdk/wallet/TransactionModule/DapTransactionUIManager.h`

**Назначение:** Singleton для управления UI подтверждения транзакций.

```cpp
class DapTransactionUIManager : public QObject {
    static DapTransactionUIManager* instance();
    
    bool isWaitOtherTransaction() { return m_transactionProcessor; }
    void setProcessor(DapTransactionProcessor* processor);
    
public slots:
    void userTransactionApproved(bool approved);
    
signals:
    void sendTransactionData(const QVariantMap& data);
};
```

### 2.6 DapQueueTransactionChooser ✅

**Файл:** `cellframe-ui-sdk/wallet/TransactionQueue/DapQueueTransactionChooser.h`

**Назначение:** Выбор между очередью и прямым выполнением.

```cpp
class DapQueueTransactionChooser {
    static void sendTx(const QString& commandTx, 
                       const QVariantMap& request,
                       const WalletInfo& walletInfo,
                       std::function<void(const QVariant&)> callback);
};
```

### 2.7 DapTransactionQueueController ✅

**Файл:** `cellframe-ui-sdk/wallet/TransactionQueue/DapTransactionQueueController.h`

**Назначение:** Управление очередью транзакций по кошелькам.

- Одна транзакция на кошелек одновременно
- Предотвращение конфликтов UTxO
- Сохранение состояния в файл (`DapTrQueue.bin`)
- Таймаут транзакций (1 час)

### 2.8 AppCommandDispatcher ✅ НОВОЕ

**Файл:** `cellframe-ui-sdk/wallet/handlers/Dispatcher/AppCommandDispatcher.h`

**Назначение:** Центральный диспетчер команд - единая точка входа.

```cpp
class AppCommandDispatcher : public QObject {
    static AppCommandDispatcher* instance();
    
    void dispatch(const CommandRequest& request);
    
    void setWriteCommandHandler(CommandHandler handler);
    void setReadCommandHandler(CommandHandler handler);
    
    UISession* uiSession() const;
};
```

**Pipeline:**
1. CommandRegistry lookup
2. Session permissions check
3. Quota checks
4. needsApproval determination
5. Handler routing (read/write)
6. recordExecution in session

### 2.9 Локализация файлов

```
cellframe-ui-sdk/wallet/
├── handlers/
│   ├── Core/
│   │   ├── IExecutionSession.h/.cpp      ✅ Интерфейс сессии
│   │   ├── ISessionQuota.h               ✅ Интерфейс квот
│   │   ├── ICommandDescriptor.h          ✅ Метаданные команд
│   │   └── CommandRegistry.h/.cpp        ✅ Реестр команд
│   ├── Dispatcher/
│   │   └── AppCommandDispatcher.h/.cpp   ✅ Центральный диспетчер
│   └── Factory/
│       ├── DapTaskRunner.h/.cpp          ✅ Базовый раннер
│       ├── DapWorkerFactory.h/.cpp       ✅ Фабрика команд
│       └── CommandRegistration.h         ✅ Макросы регистрации
├── TransactionModule/
│   ├── DapTransactionRunner.h            ✅ Header-only раннер UI
│   ├── DapTransactionProcessor.h/.cpp    ✅ Базовый процессор
│   ├── DapTransactionProcessorFactory.h  ✅ Фабрика процессоров
│   ├── DapTransactionUIManager.h/.cpp    ✅ Singleton UI manager
│   ├── TransactionDispatcherIntegration.h/.cpp ✅ Интеграция
│   └── Processors/                       ✅ 19 процессоров
└── TransactionQueue/
    ├── DapQueueTransactionChooser.h/.cpp ✅ Выбор очередь/прямой
    └── DapTransactionQueueController.h   ✅ Управление очередью

CellframeWallet/Modules/Web3/
├── Core/
│   ├── DapModuleWeb3.h/.cpp              ✅ QML facade
│   ├── Web3Dispatcher.h/.cpp             ✅ Делегирует в AppCommandDispatcher
│   └── Web3ExecutionSession.h            ✅ Адаптер сессии
├── Protocol/
│   ├── IWeb3Protocol.h                   ✅ Интерфейс протокола
│   ├── IWeb3Session.h                    ✅ Интерфейс сессии
│   ├── WalletConnect/                    ✅ WC v2 протокол
│   └── HTTP/                             ✅ Legacy HTTP API
└── Methods/                              ✅ 40+ методов
```

---

## 3. Потоки выполнения

### 3.1 UI Flow ✅

```mermaid
sequenceDiagram
    participant QML as QML UI
    participant TR as TransactionRunner
    participant PF as ProcessorFactory
    participant TP as Processor
    participant UM as UIManager
    participant QC as QueueChooser
    participant DR as TaskRunner
    participant Node

    QML->>TR: run(command, params)
    TR->>PF: createProcessor()
    PF->>TP: new Processor()
    TR->>UM: setProcessor(processor)
    UM->>TP: updateTransactionData()
        UM->>TP: formatTransactionInfo()
    UM-->>QML: sendTransactionData()
    QML->>QML: Show popup
    QML->>UM: userTransactionApproved(true)
            UM->>TP: handleUserConfirmation(true)
    TP->>QC: sendTx(cmd, params, walletInfo)
    QC->>DR: run(cmd, params)
    DR->>Node: execute
                    Node-->>DR: response
    DR-->>QC: callback
    QC-->>TP: result
```

### 3.2 Web3 Flow ✅

```mermaid
sequenceDiagram
    participant dApp
    participant Protocol as WcProtocol/HttpProtocol
    participant Module as DapModuleWeb3
    participant W3D as Web3Dispatcher
    participant ACD as AppCommandDispatcher
    participant TDI as TransactionDispatcherIntegration
    participant TP as Processor
    participant QC as QueueChooser
    participant Node

    dApp->>Protocol: request
    Protocol->>Module: requestReceived()
    Module->>W3D: dispatch(ctx)
    W3D->>ACD: dispatch(CommandRequest)
    ACD->>ACD: checkPermissions(session)
    ACD->>ACD: checkQuotas()
    ACD->>TDI: writeHandler(request)
    TDI->>TP: createProcessor()
    TDI->>TP: updateTransactionData()
    
    alt needsApproval
        TDI->>Module: approvalRequired
        Module->>dApp: Show approval
        dApp->>Module: approve
    end
    
    TDI->>TP: handleUserConfirmation(true)
    TP->>QC: sendTx()
    QC->>Node: execute
    Node-->>Protocol: response
    Protocol->>dApp: result
```

---

## 4. Web3 модуль

> ✅ **Статус:** Полностью интегрирован с AppCommandDispatcher

### 4.1 Архитектура Web3

```
┌─────────────────────────────────────────────────────────────────┐
│                        DapModuleWeb3                             │
│  (QML Facade - управляет протоколами и диспетчером)             │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────────┐     ┌─────────────────────────────────────┐│
│  │  IWeb3Protocol  │     │         Web3Dispatcher              ││
│  ├─────────────────┤     │                                     ││
│  │ ─ WcProtocol    │     │  ─ Роутинг → AppCommandDispatcher  ││
│  │ ─ HttpProtocol  │     │  ─ Web3ExecutionSession adapter    ││
│  └────────┬────────┘     └──────────────┬──────────────────────┘│
│           │                              │                       │
│           ▼                              ▼                       │
│  ┌─────────────────┐     ┌─────────────────────────────────────┐│
│  │  IWeb3Session   │     │       Web3MethodRegistry            ││
│  ├─────────────────┤     │                                     ││
│  │ ─ WcSession     │     │  ─ 40+ методов                      ││
│  │ ─ HttpSession   │     │  ─ Категории: wallet, tx, staking  ││
│  └─────────────────┘     └──────────────────────────────────────┘│
└─────────────────────────────────────────────────────────────────┘
```

### 4.2 Web3 → AppCommandDispatcher интеграция

Web3Dispatcher теперь делегирует в AppCommandDispatcher:

```cpp
void Web3Dispatcher::dispatch(const RequestContext& ctx) {
    // 1. Найти Web3Method
    Web3Method* method = Web3MethodRegistry::instance()->findMethod(ctx.method);
    
    // 2. Получить/создать Web3ExecutionSession (адаптер)
    Web3ExecutionSession* session = getExecutionSession(ctx.session);
    
    // 3. Создать CommandRequest
    CommandRequest request;
    request.commandName = method->commandClass();
    request.params = method->preprocessRequest(ctx.params);
    request.session = session;
    
    // 4. Делегировать в AppCommandDispatcher
    AppCommandDispatcher::instance()->dispatch(request);
}
```

### 4.3 Что Web3 теперь делает (vs. раньше)

| Функция | Раньше | Сейчас |
|---------|--------|--------|
| Обогащение данных (fee) | ❌ Обходил | ✅ Через DapTransactionProcessor |
| Очередь транзакций | ❌ Обходил | ✅ Через DapQueueTransactionChooser |
| Session permissions | ❌ Нет | ✅ Через IExecutionSession |
| Квоты | ❌ Заглушки | ✅ Реальная система квот |
| UI подтверждение | ⚠️ Свой flow | ✅ Через DapTransactionUIManager |

---

## 5. Система сессий и квот

> ✅ **Статус:** Полностью реализована

### 5.1 IExecutionSession

```cpp
class IExecutionSession {
public:
    virtual QString sessionId() const = 0;
    virtual SessionSource source() const = 0;   // UI, Web3Http, Web3WC, Internal
    virtual SessionState state() const = 0;     // Active, Suspended, Terminated
    
    virtual QStringList allowedNetworks() const;   // [] = все
    virtual QStringList allowedWallets() const;    // [] = все
    
    virtual bool canExecuteCommand(const ICommandDescriptor*) const;
    virtual bool needsApproval(const ICommandDescriptor*, const QVariantMap&) const;
    
    virtual QList<shared_ptr<ISessionQuota>> quotas() const;
    virtual void recordExecution(const ICommandDescriptor*, const QVariantMap&);
};
```

**Реализации:**
- `UISession` - полностью доверенная, без ограничений
- `ExecutionSessionBase` - базовый класс с общей логикой
- `Web3ExecutionSession` - адаптер для IWeb3Session

### 5.2 ISessionQuota

```cpp
class ISessionQuota {
public:
    virtual QString quotaType() const = 0;
    virtual QuotaCheckResult check(const ICommandDescriptor*, const QVariantMap&) const = 0;
    virtual void recordExecution(const ICommandDescriptor*, const QVariantMap&);
};

struct QuotaCheckResult {
    bool allowed;       // Разрешена ли операция
    bool skipApproval;  // Можно ли пропустить подтверждение
    QString message;
};
```

**Реализованные квоты:**

| Квота | Назначение |
|-------|-----------|
| `ReadOnlyAutoApproveQuota` | Auto-approve для read операций |
| `TrustedMethodsQuota` | Whitelist методов без подтверждения |
| `AmountLimitQuota` | Auto-approve для сумм ниже порога |
| `TransactionLimitQuota` | Лимит транзакций за период |
| `CategoryRestrictionQuota` | Запрет категорий команд |

---

## 6. Известные проблемы

### 6.1 🐛 setWalletInfo не вызывается для auto-approve

**Файл:** `TransactionDispatcherIntegration.cpp`

При auto-approve path не вызывается `setWalletInfo()`.

**Исправление:**
```cpp
    } else {
    if (processor->updateTransactionData(m_dataManager)) {
        // ДОБАВИТЬ:
        QString walletName = request.params.value(Dap::KeysParam::WALLET_NAME).toString();
        auto walletInfo = m_dataManager->getWalletManager()->getWalletInfo(walletName);
        processor->setWalletInfo(walletInfo);
        
        processor->handleUserConfirmation(true);
    }
}
```

### 6.2 ⚠️ resolveWalletAddress отсутствует в некоторых Web3 методах

Методы без `resolveWalletAddress()`:
- Все методы в `StakingMethods.h`
- `DexOrderPurchaseMethod`
- `TxCreateJsonMethod`, `CondTxCreateMethod`

Менее критично после интеграции с `DapTransactionProcessor`, но рекомендуется добавить для раннего обнаружения ошибок.

---

## Итоги

### ✅ Реализовано:

- **AppCommandDispatcher** - единая точка входа для всех команд
- **IExecutionSession** - интерфейс сессий с квотами
- **ISessionQuota** - система квот (5 типов)
- **Web3 интеграция** - через AppCommandDispatcher
- **TransactionDispatcherIntegration** - обработчик write команд
- **DapTransactionProcessor** - обогащение всех транзакций
- **DapQueueTransactionChooser** - очередь для всех источников

### 📊 Статистика:

| Компонент | Количество |
|-----------|------------|
| Transaction Processors | 19 |
| Web3 Methods | 40+ |
| Session Quota Types | 5 |
| Registered Commands | 100+ |

---

*Документ обновлён: Декабрь 2024*
