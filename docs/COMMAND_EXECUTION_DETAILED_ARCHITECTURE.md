# Детальная архитектура выполнения команд Cellframe Wallet

> **Дата:** Декабрь 2024  
> **Статус:** Актуальная документация  
> **Версия:** 1.0

---

## 📋 Содержание

1. [Обзор архитектуры](#1-обзор-архитектуры)
2. [Общая схема](#2-общая-схема)
3. [Компоненты системы](#3-компоненты-системы)
   - 3.1 [Entry Points](#31-entry-points)
   - 3.2 [AppCommandDispatcher](#32-appcommanddispatcher)
   - 3.3 [Session Layer](#33-session-layer)
   - 3.4 [Quota System](#34-quota-system)
   - 3.5 [Command Registry](#35-command-registry)
   - 3.6 [Transaction Module](#36-transaction-module)
   - 3.7 [Transaction Queue](#37-transaction-queue)
   - 3.8 [Command Execution](#38-command-execution)
   - 3.9 [Web3 Module](#39-web3-module)
4. [Потоки выполнения](#4-потоки-выполнения)
5. [Transaction Processors](#5-transaction-processors)
6. [Web3 Methods](#6-web3-methods)
7. [Файловая структура](#7-файловая-структура)
8. [Известные проблемы](#8-известные-проблемы)

---

## 1. Обзор архитектуры

Архитектура выполнения команд в Cellframe Wallet **унифицирована**. Все источники команд (UI, Web3 HTTP, WalletConnect, Console) проходят через единый `AppCommandDispatcher`, который обеспечивает:

- ✅ Единую точку входа для всех команд
- ✅ Проверку прав доступа через сессии
- ✅ Систему квот и лимитов
- ✅ Определение необходимости подтверждения
- ✅ Обогащение данных транзакций
- ✅ Очередь транзакций для предотвращения конфликтов UTxO

### Ключевые принципы

1. **Единый диспетчер** - `AppCommandDispatcher` маршрутизирует все команды
2. **Сессии** - каждый источник команд имеет свою `IExecutionSession`
3. **Квоты** - ограничения настраиваются на уровне сессии
4. **Обогащение** - `DapTransactionProcessor` добавляет fee, address и др.
5. **Очередь** - одна транзакция на кошелёк одновременно

---

## 2. Общая схема

```
┌─────────────────────────────────────────────────────────────────────────────────────────┐
│                            CELLFRAME WALLET - COMMAND EXECUTION                          │
├─────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                          │
│  ┌────────────────────────────────────  ENTRY POINTS  ────────────────────────────────┐ │
│  │                                                                                     │ │
│  │  ┌──────────────┐   ┌──────────────┐   ┌──────────────┐   ┌──────────────────────┐│ │
│  │  │    QML UI    │   │  Web3 HTTP   │   │WalletConnect │   │     Console UI       ││ │
│  │  │              │   │  (port 8045) │   │    (WC v2)   │   │                      ││ │
│  │  │  TokenSend   │   │              │   │              │   │   DapModuleConsole   ││ │
│  │  │  Staking     │   │ HttpProtocol │   │  WcProtocol  │   │                      ││ │
│  │  │  DEX         │   │ HttpSession  │   │  WcSession   │   │                      ││ │
│  │  └──────┬───────┘   └──────┬───────┘   └──────┬───────┘   └──────────┬───────────┘│ │
│  │         │                  │                  │                      │            │ │
│  └─────────┼──────────────────┼──────────────────┼──────────────────────┼────────────┘ │
│            │                  │                  │                      │              │
│            │                  └──────────┬───────┘                      │              │
│            │                             │                              │              │
│            │                   ┌─────────▼──────────┐                   │              │
│            │                   │   DapModuleWeb3    │                   │              │
│            │                   │    (QML Facade)    │                   │              │
│            │                   └─────────┬──────────┘                   │              │
│            │                             │                              │              │
│            │                   ┌─────────▼──────────┐                   │              │
│            │                   │   Web3Dispatcher   │                   │              │
│            │                   └─────────┬──────────┘                   │              │
│            │                             │                              │              │
│            │  ┌──────────────────────────┼──────────────────────────┐   │              │
│            │  │                          ▼                          │   │              │
│            │  │            ┌──────────────────────────┐             │   │              │
│            │  │            │   AppCommandDispatcher   │◄────────────┼───┘              │
│            │  │            │    (ЕДИНАЯ ТОЧКА ВХОДА)  │             │                  │
│            │  │            │                          │             │                  │
│            │  │            │ 1. CommandRegistry lookup│             │                  │
│            │  │            │ 2. Session permissions   │             │                  │
│            │  │            │ 3. Quota checks          │             │                  │
│            │  │            │ 4. needsApproval check   │             │                  │
│            │  │            │ 5. Handler routing       │             │                  │
│            │  │            └───────────┬──────────────┘             │                  │
│            │  │                        │                            │                  │
│            │  │            ┌───────────┴──────────┐                 │                  │
│            │  │            │                      │                 │                  │
│            │  │            ▼                      ▼                 │                  │
│            │  │  ┌─────────────────┐    ┌──────────────────┐        │                  │
│            │  │  │  readHandler    │    │   writeHandler   │        │                  │
│            │  │  │                 │    │                  │        │                  │
│            │  │  │ → DapTaskRunner │    │ → TransactionDisp│        │                  │
│            │  │  │   (прямой)      │    │   atcherIntegr.  │        │                  │
│            │  │  └────────┬────────┘    └────────┬─────────┘        │                  │
│            │  │           │                      │                  │                  │
│            │  └───────────┼──────────────────────┼──────────────────┘                  │
│            │              │                      │                                     │
│            └──────────────┼───────┬──────────────┘                                     │
│                           │       │                                                    │
│                           │       ▼                                                    │
│                           │   ┌──────────────────────────────────┐                     │
│                           │   │  DapTransactionProcessorFactory  │                     │
│                           │   └──────────────┬───────────────────┘                     │
│                           │                  │                                         │
│                           │                  ▼                                         │
│                           │   ┌──────────────────────────────────┐                     │
│                           │   │   DapTransactionProcessor        │                     │
│                           │   │                                  │                     │
│                           │   │ ✓ updateTransactionData()        │                     │
│                           │   │ ✓ formatTransactionInfo()        │                     │
│                           │   │ ✓ handleUserConfirmation()       │                     │
│                           │   └──────────────┬───────────────────┘                     │
│                           │                  │                                         │
│                           │    ┌─────────────┼───────────────┐                         │
│                           │    │             │               │                         │
│                           │    ▼             ▼               │                         │
│                           │  ┌──────────────────────────┐    │                         │
│                           │  │ DapTransactionUIManager  │    │                         │
│                           │  │       (Singleton)        │    │                         │
│                           │  │                          │    │                         │
│                           │  │  QML Popup confirmation  │    │                         │
│                           │  └──────────────┬───────────┘    │                         │
│                           │                 │                │                         │
│                           │                 └───────┬────────┘                         │
│                           │                         │                                  │
│                           │                         ▼                                  │
│                           │   ┌────────────────────────────────┐                       │
│                           │   │ DapQueueTransactionChooser     │                       │
│                           │   │                                │                       │
│                           │   │  isReady(walletAddr)?          │                       │
│                           │   │  YES → Execute now             │                       │
│                           │   │  NO  → Add to queue            │                       │
│                           │   └────────────────┬───────────────┘                       │
│                           │                    │                                       │
│                           │   ┌────────────────┼───────────────┐                       │
│                           │   │  DapTransactionQueueController │                       │
│                           │   │  walletAddr → [tx1, tx2...]    │                       │
│                           │   └────────────────────────────────┘                       │
│                           │                                                            │
│                           ▼                                                            │
│           ┌────────────────────────────┐                                               │
│           │       DapTaskRunner        │                                               │
│           │  QtConcurrent::run()       │                                               │
│           └──────────────┬─────────────┘                                               │
│                          │                                                             │
│                          ▼                                                             │
│           ┌────────────────────────────┐                                               │
│           │     DapWorkerFactory       │                                               │
│           │  createWorker(className)   │                                               │
│           └──────────────┬─────────────┘                                               │
│                          │                                                             │
│                          ▼                                                             │
│           ┌────────────────────────────┐                                               │
│           │    DapAbstractCommand      │                                               │
│           │  replyToClient(params)     │                                               │
│           └──────────────┬─────────────┘                                               │
│                          │                                                             │
│                          ▼                                                             │
│              ┌─────────────────────────────┐                                           │
│              │       Cellframe Node        │                                           │
│              └─────────────────────────────┘                                           │
│                                                                                         │
└─────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Компоненты системы

### 3.1 Entry Points

Источники команд:

| Источник | Класс | Описание |
|----------|-------|----------|
| **QML UI** | DapModulesController | Основной интерфейс пользователя |
| **Web3 HTTP** | HttpProtocol | Legacy HTTP API на порту 8045 |
| **WalletConnect** | WcProtocol | WalletConnect v2 через relay |
| **Console** | DapModuleConsole | Консольный интерфейс |

### 3.2 AppCommandDispatcher

**Файл:** `cellframe-ui-sdk/wallet/handlers/Dispatcher/AppCommandDispatcher.h`

Центральный диспетчер команд - единая точка входа для всех источников.

```cpp
class AppCommandDispatcher : public QObject {
public:
    static AppCommandDispatcher* instance();
    
    // Главный метод диспатча
    void dispatch(const CommandRequest& request);
    
    // Простые методы для UI
    void execute(const QString& commandName,
                 const QVariantMap& params,
                 std::function<void(const QVariant&)> onResult);
    
    // С явной сессией (для Web3)
    void executeWithSession(const QString& commandName,
                           const QVariantMap& params,
                           IExecutionSession* session,
                           std::function<void(const QVariant&)> onResult,
                           std::function<void(int, const QString&)> onError);
    
    // Регистрация обработчиков
    void setWriteCommandHandler(CommandHandler handler);  // → TransactionModule
    void setReadCommandHandler(CommandHandler handler);   // → DapTaskRunner
    
    // UI сессия по умолчанию
    UISession* uiSession() const;
};

struct CommandRequest {
    QString requestId;
    QString commandName;
    QVariantMap params;
    IExecutionSession* session = nullptr;
    std::function<void(const QVariant&)> onSuccess;
    std::function<void(int, const QString&)> onError;
    QDateTime createdAt;
};
```

**Pipeline обработки:**

```
dispatch(request)
    │
    ├─── 1. CommandRegistry::findCommand(commandName)
    │         └─ Получить метаданные команды
    │
    ├─── 2. checkPermissions(session, descriptor)
    │         └─ session->canExecuteCommand()
    │
    ├─── 3. Check quotas
    │         └─ for (quota : session->quotas())
    │               quota->check()
    │
    ├─── 4. needsApproval(session, descriptor, params)
    │         └─ Определить нужно ли подтверждение
    │
    ├─── 5. Call handler
    │         ├─ Write → writeHandler (TransactionModule)
    │         └─ Read  → readHandler (DapTaskRunner)
    │
    └─── 6. session->recordExecution()
              └─ Обновить счётчики квот
```

### 3.3 Session Layer

**Файл:** `cellframe-ui-sdk/wallet/handlers/Core/IExecutionSession.h`

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              SESSION LAYER                                   │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│                        ┌───────────────────────────┐                         │
│                        │    IExecutionSession      │                         │
│                        │       (interface)         │                         │
│                        │                           │                         │
│                        │ + sessionId()             │                         │
│                        │ + source() → SessionSource│                         │
│                        │ + state() → SessionState  │                         │
│                        │ + peerMetadata()          │                         │
│                        │ + allowedNetworks()       │                         │
│                        │ + allowedWallets()        │                         │
│                        │ + canExecuteCommand()     │                         │
│                        │ + needsApproval()         │                         │
│                        │ + quotas()                │                         │
│                        │ + recordExecution()       │                         │
│                        └─────────────┬─────────────┘                         │
│                                      │                                       │
│           ┌──────────────────────────┼──────────────────────────┐            │
│           │                          │                          │            │
│           ▼                          ▼                          ▼            │
│  ┌─────────────────┐      ┌─────────────────────┐     ┌─────────────────────┐│
│  │    UISession    │      │ ExecutionSessionBase│     │Web3ExecutionSession ││
│  │                 │      │                     │     │     (adapter)       ││
│  │  source: UI     │      │  Базовая реализация │     │                     ││
│  │  Trusted        │      │  с общей логикой    │     │  Wraps IWeb3Session ││
│  │  No restrictions│      │                     │     │  Maps capabilities  ││
│  └─────────────────┘      └─────────────────────┘     └──────────┬──────────┘│
│                                                                  │           │
│                                                                  ▼           │
│                                                       ┌─────────────────────┐│
│                                                       │   IWeb3Session      ││
│                                                       │  ├── WcSession      ││
│                                                       │  └── HttpSession    ││
│                                                       └─────────────────────┘│
└─────────────────────────────────────────────────────────────────────────────┘
```

**SessionSource:**
- `UI` - основной интерфейс
- `Web3Http` - HTTP API
- `Web3WC` - WalletConnect
- `Internal` - внутренние операции

**SessionState:**
- `Active` - активная сессия
- `Suspended` - приостановлена
- `Terminated` - завершена

```cpp
class IExecutionSession {
public:
    virtual QString sessionId() const = 0;
    virtual SessionSource source() const = 0;
    virtual SessionState state() const = 0;
    
    virtual QStringList allowedNetworks() const { return {}; }   // [] = все
    virtual QStringList allowedWallets() const { return {}; }    // [] = все
    
    virtual bool canExecuteCommand(const ICommandDescriptor*) const;
    virtual bool needsApproval(const ICommandDescriptor*, const QVariantMap&) const;
    
    virtual QList<shared_ptr<ISessionQuota>> quotas() const;
    virtual void addQuota(shared_ptr<ISessionQuota> quota);
    virtual void recordExecution(const ICommandDescriptor*, const QVariantMap&);
};
```

### 3.4 Quota System

**Файл:** `cellframe-ui-sdk/wallet/handlers/Core/ISessionQuota.h`

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              QUOTA SYSTEM                                    │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│                       ┌─────────────────────────┐                            │
│                       │     ISessionQuota       │                            │
│                       │      (interface)        │                            │
│                       │                         │                            │
│                       │ + quotaType()           │                            │
│                       │ + check() → CheckResult │                            │
│                       │ + recordExecution()     │                            │
│                       └───────────┬─────────────┘                            │
│                                   │                                          │
│     ┌─────────────────────────────┼─────────────────────────────┐            │
│     │                │            │           │                 │            │
│     ▼                ▼            ▼           ▼                 ▼            │
│ ┌───────────┐ ┌───────────┐ ┌───────────┐ ┌───────────────┐ ┌─────────────┐ │
│ │ ReadOnly  │ │ Trusted   │ │ Amount    │ │ Transaction   │ │ Category    │ │
│ │ AutoAppr. │ │ Methods   │ │ Limit     │ │ Limit         │ │ Restriction │ │
│ └───────────┘ └───────────┘ └───────────┘ └───────────────┘ └─────────────┘ │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

**Реализованные квоты:**

| Квота | Назначение | skipApproval |
|-------|-----------|--------------|
| `ReadOnlyAutoApproveQuota` | Auto-approve для read операций | ✅ |
| `TrustedMethodsQuota` | Whitelist методов без подтверждения | ✅ |
| `AmountLimitQuota` | Auto-approve для сумм ниже лимита | ✅ |
| `TransactionLimitQuota` | Лимит транзакций за период | ❌ |
| `CategoryRestrictionQuota` | Блокировка категорий команд | ❌ |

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
    QString message;    // Сообщение (для ошибки)
};
```

### 3.5 Command Registry

**Файл:** `cellframe-ui-sdk/wallet/handlers/Core/CommandRegistry.h`

```cpp
class CommandRegistry {
public:
    static CommandRegistry* instance();
    
    void registerCommand(unique_ptr<ICommandDescriptor> descriptor);
    const ICommandDescriptor* findCommand(const QString& name) const;
    QList<const ICommandDescriptor*> getAllCommands() const;
    
private:
    QMap<QString, unique_ptr<ICommandDescriptor>> m_commands;
};

class ICommandDescriptor {
public:
    virtual QString commandName() const = 0;
    virtual QString workerClassName() const { return commandName(); }
    virtual CommandType type() const = 0;  // Read | Write
    virtual QString category() const = 0;
    virtual ApprovalRequirement approvalRequirement() const = 0;
    virtual QString description() const { return QString(); }
    virtual bool usesTransactionQueue() const { return true; }
};

enum class CommandType { Read, Write };
enum class ApprovalRequirement { None, Optional, Required };
```

**Регистрация через макросы:**

```cpp
// Read команда - без подтверждения
REGISTER_COMMAND_READ(DapGetWalletInfoCommand, "wallet")

// Write команда - использует очередь
REGISTER_COMMAND_WRITE(DapTxCreate, "transaction")

// Write без очереди
REGISTER_COMMAND_WRITE_NO_QUEUE(DapCertCreate, "certificate")
```

### 3.6 Transaction Module

#### DapTransactionRunner

**Файл:** `cellframe-ui-sdk/wallet/TransactionModule/DapTransactionRunner.h`

Header-only класс для запуска транзакций с UI подтверждением.

```cpp
class DapTransactionRunner {
public:
    template<typename T>
    static void run(const QString& command,
                    const QVariantMap& params,
                    T* resultReceiver,
                    void (T::*resultMethod)(const QVariant&),
                    bool isNoQueue = false);
    
    // С явной сессией
    static void runWithSession(const QString& command,
                              const QVariantMap& params,
                              IExecutionSession* session,
                              std::function<void(const QVariant&)> callback,
                              bool isNoQueue = false);
};
```

#### DapTransactionProcessor

**Файл:** `cellframe-ui-sdk/wallet/TransactionModule/DapTransactionProcessor.h`

Базовый класс для обработки транзакций.

```cpp
class DapTransactionProcessor : public QObject {
public:
    enum class ProcessingType { DIRECT, QUEUED };
    
    // Обогащение данных транзакции
    virtual bool updateTransactionData(DapDataManager* dataManager);
    
    // Форматирование для UI popup
    virtual QVariantMap formatTransactionInfo() = 0;
    
    // Обработка подтверждения пользователя
    void handleUserConfirmation(bool approved);
    
    // Сессия выполнения
    void setSession(IExecutionSession* session);
    IExecutionSession* session() const;
    
    // WalletInfo для очереди
    void setWalletInfo(const WalletInfo& info);
    
signals:
    void finished();
};
```

**updateTransactionData() добавляет:**

| Параметр | Источник | Описание |
|----------|----------|----------|
| `wallet_address` | WalletManager | Адрес кошелька для сети |
| `fee` | FeeManager | Median fee если не передан |
| `fee_net` | FeeManager | Сетевая комиссия |
| `fee_net_addr` | FeeManager | Адрес для комиссии |
| `token_native` | FeeManager | Нативный токен сети |
| `wallet_path` | WalletInfo | Путь к файлу (локальные) |
| `need_sign_key` | WalletInfo | Нужна ли подпись |

#### DapTransactionUIManager

**Файл:** `cellframe-ui-sdk/wallet/TransactionModule/DapTransactionUIManager.h`

Singleton для управления UI подтверждений.

```cpp
class DapTransactionUIManager : public QObject {
public:
    static DapTransactionUIManager* instance();
    
    void setProcessor(DapTransactionProcessor* processor);
    bool isWaitOtherTransaction();
    
public slots:
    void userTransactionApproved(bool approved);
    void sendDataToUI();
    
signals:
    void sendTransactionData(const QVariantMap& data);
};
```

**Формат данных для UI:**

```json
{
  "head": "Transfer of tokens to another wallet",
  "body": [
    {"name": "Wallet name:", "info": "MyWallet"},
    {"name": "Wallet addr.:", "info": "0x...", "copyButton": true},
    {"name": "Network:", "info": "Backbone"},
    {"name": "Send to:", "info": "0x...", "copyButton": true},
    {"name": "Amount:", "info": "100.0", "additionalInfo": "CELL"},
    {"name": "Validator fee:", "info": "0.05", "additionalInfo": "CELL"}
  ]
}
```

### 3.7 Transaction Queue

**Файл:** `cellframe-ui-sdk/wallet/TransactionQueue/DapQueueTransactionChooser.h`

Предотвращает конфликты UTxO - одна транзакция на кошелёк.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         TRANSACTION QUEUE                                    │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│  Wallet: 0xABC123...                                                         │
│                                                                              │
│  ┌─────────┐   ┌─────────┐   ┌─────────┐                                    │
│  │  TX #1  │──▶│  TX #2  │──▶│  TX #3  │                                    │
│  │ Active  │   │ Queued  │   │ Queued  │                                    │
│  └────┬────┘   └─────────┘   └─────────┘                                    │
│       │                                                                      │
│       ▼                                                                      │
│  ┌─────────────────────────────────┐                                        │
│  │  DapTaskRunner → Node           │                                        │
│  │  Ждём результат...              │                                        │
│  └─────────────────────────────────┘                                        │
│                                                                              │
│  Транзакции выполняются последовательно для одного кошелька                 │
│  Разные кошельки могут работать параллельно                                 │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

```cpp
class DapQueueTransactionChooser {
public:
    static void sendTx(const QString& commandTx,
                       const QVariantMap& request,
                       const WalletInfo& walletInfo,
                       std::function<void(const QVariant&)> callback);
    
private:
    static bool toQueueManager(const QString& transactionName,
                               QVariantMap& paramsMap,
                               QVariant& respond);
    
    static bool updateParams(const QString& commandTx,
                            QVariantMap& request,
                            const WalletInfo& walletInfo);
};
```

**DapTransactionQueueController:**

```cpp
class DapTransactionQueueController {
    using QueueStack = QMap<QString, QVector<DataTransaction>>;
    //                      ↑ walletAddress
    
    struct DataTransaction {
        QString nameCommand;
        QString hash;
        QString queueHash;
        qint64 time;
        bool isRequest;
        QVariantMap paramCommand;
    };
    
    bool isReady(const QString& walletAddr);
    void addNewTransaction(...);
    void clearCurrentTransaction(const QString& walletAddr, RemovalReason reason);
};
```

### 3.8 Command Execution

#### DapTaskRunner

**Файл:** `cellframe-ui-sdk/wallet/handlers/Factory/DapTaskRunner.h`

```cpp
class DapTaskRunner : public QObject {
public:
    // Без сессии (использует UI session)
    static void run(const QString& className,
                    const QVariant& param,
                    std::function<void(const QVariant&)> callback = nullptr,
                    QObject* helper = nullptr);
    
    // С явной сессией
    static void runWithSession(const QString& className,
                              const QVariant& param,
                              IExecutionSession* session,
                              std::function<void(const QVariant&)> callback,
                              QObject* helper = nullptr);
};
```

#### DapWorkerFactory

**Файл:** `cellframe-ui-sdk/wallet/handlers/Factory/DapWorkerFactory.h`

```cpp
class DapWorkerFactory : public QObject {
public:
    static DapWorkerFactory* instance();
    
    void registerWorker(const QString& name, Creator creator);
    DapAbstractCommand* createWorker(const QString& name, QObject* helper = nullptr) const;
    
private:
    QMap<QString, Creator> m_creators;
};

// Макрос регистрации
#define REGISTER_DAP_COMMAND(ClassName) \
    namespace { \
        static DapWorkerAutoRegistrar<ClassName> _auto_registrar_##ClassName(#ClassName); \
    }
```

### 3.9 Web3 Module

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              WEB3 MODULE                                     │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │                      DapModuleWeb3 (QML Facade)                      │    │
│  │                                                                      │    │
│  │  Properties:                           Methods:                      │    │
│  │  - activeSessions                      - initiatePairing()           │    │
│  │  - activeSessionCount                  - approveRequest()            │    │
│  │  - availableMethods                    - rejectRequest()             │    │
│  │  - registeredProtocols                 - approveProposal()           │    │
│  │  - protocolsStatus                     - disconnectSession()         │    │
│  │                                                                      │    │
│  │  Signals:                                                            │    │
│  │  - sessionsChanged                     - approvalRequired            │    │
│  │  - proposalReceived                    - requestCompleted            │    │
│  │  - sessionEstablished                  - errorOccurred               │    │
│  └───────────────────────────────┬──────────────────────────────────────┘    │
│                                  │                                           │
│             ┌────────────────────┼────────────────────┐                      │
│             │                    │                    │                      │
│             ▼                    ▼                    ▼                      │
│  ┌─────────────────┐   ┌─────────────────┐   ┌─────────────────────┐        │
│  │  IWeb3Protocol  │   │  Web3Dispatcher │   │ Web3MethodRegistry  │        │
│  │   (interface)   │   │                 │   │    (Singleton)      │        │
│  │                 │   │ Делегирует в    │   │                     │        │
│  │ ├── WcProtocol  │   │ AppCommand      │   │  40+ методов        │        │
│  │ └── HttpProtocol│   │ Dispatcher      │   │                     │        │
│  └─────────────────┘   └─────────────────┘   └─────────────────────┘        │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

#### Web3Dispatcher

**Файл:** `CellframeWallet/Modules/Web3/Core/Web3Dispatcher.h`

Делегирует обработку в `AppCommandDispatcher`.

```cpp
class Web3Dispatcher : public QObject {
public:
    struct RequestContext {
        QString requestId;
        QString method;
        QJsonObject params;
        IWeb3Session* session;
        ResponseCallback onResponse;
        ErrorCallback onError;
    };
    
    void dispatch(const RequestContext& ctx);
    void approveRequest(const QString& requestId);
    void rejectRequest(const QString& requestId, const QString& reason);
    
    QStringList availableMethods() const;
    bool methodRequiresApproval(const QString& method) const;
    
signals:
    void approvalRequired(const QString& requestId, const QString& method,
                          const QJsonObject& params, IWeb3Session* session);
};
```

#### Web3Method

**Файл:** `CellframeWallet/Modules/Web3/Methods/Web3Method.h`

```cpp
class Web3Method {
public:
    virtual QString methodName() const = 0;      // "cellframe_sendTransaction"
    virtual QStringList methodAliases() const;   // ["SendTransaction"]
    virtual QString description() const;
    virtual QString category() const;            // "transaction"
    virtual bool requiresApproval() const;       // true для write
    virtual QString commandClass() const = 0;    // "DapTxCreate"
    
    // Декларативные параметры
    virtual ParamList parameters() const;
    
    // Обработка запроса
    virtual QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const;
    virtual QJsonValue postprocessResponse(const QVariant& result) const;
    
    // Выполнение
    virtual void execute(const QJsonObject& params,
                         const QString& nodeUrl,
                         const QString& nodeMode,
                         ResultCallback onResult,
                         ErrorCallback onError) const;
};

// Макрос регистрации
#define REGISTER_WEB3_METHOD(ClassName) \
    static Web3::Web3MethodRegistrar<ClassName> s_##ClassName##_registrar;
```

---

## 4. Потоки выполнения

### 4.1 UI Flow

```
QML Button Click
      │
      ▼
DapModulesController.sendTransaction(params)
      │
      ▼
DapTransactionRunner.run(command, params, callback)
      │
      ├──► DapTransactionProcessorFactory.createProcessor()
      │
      ▼
DapTransactionUIManager.setProcessor(processor)
      │
      ├──► processor.updateTransactionData()  // Обогащение
      ├──► setWalletInfo()                    // Для очереди
      ├──► processor.formatTransactionInfo()  // Для UI
      │
      ▼
emit sendTransactionData(formattedData)  → QML Popup
      │
      ▼ (user approves)
      │
userTransactionApproved(true)
      │
      ▼
processor.handleUserConfirmation(true)
      │
      ▼
DapQueueTransactionChooser.sendTx()
      │
      ├── isReady(walletAddr)?
      │     ├── YES: DapTaskRunner.run() → Node
      │     └── NO:  Return {toQueue: true}
      │
      ▼
callback(result)
```

### 4.2 Web3 Flow

```
HTTP/WalletConnect Request
      │
      ▼
IWeb3Protocol.requestReceived()
      │
      ▼
DapModuleWeb3.onRequestReceived()
      │
      ▼
Web3Dispatcher.dispatch(RequestContext)
      │
      ├──► Web3MethodRegistry.findMethod()
      ├──► getExecutionSession(web3Session)  // Adapter
      │
      ▼
CommandRequest {commandName, params, session}
      │
      ▼
AppCommandDispatcher.dispatch(request)
      │
      ├──► 1. CommandRegistry.findCommand()
      ├──► 2. checkPermissions(session)
      ├──► 3. Check quotas
      ├──► 4. needsApproval()?
      │
      ▼
TransactionDispatcherIntegration (writeHandler)
      │
      ├──► DapTransactionProcessorFactory.createProcessor()
      │
      ├── needsApproval?
      │     ├── YES: uiManager.setProcessor() → Show UI
      │     └── NO:  processor.updateTransactionData()
      │             processor.handleUserConfirmation(true)
      │
      ▼
DapQueueTransactionChooser.sendTx()
      │
      ▼
DapTaskRunner → Node
      │
      ▼
method.postprocessResponse(result)
      │
      ▼
Protocol.sendResponse(sessionId, requestId, result)
```

---

## 5. Transaction Processors

19 процессоров транзакций:

| Категория | Процессор | Команда |
|-----------|-----------|---------|
| **Transfers** | DapTxCreateProcessor | DapTxCreate |
| | DapTxJsonProcessor | DapTxJson |
| **Conditional** | DapTxCondProcessor | DapTxCond |
| | DapTxCondRefillProcessor | DapTxCondRefill |
| | DapTxCondRemoveProcessor | DapTxCondRemove |
| **Staking** | DapTxStakeLockProcessor | DapTxStakeLock |
| | DapTxStakeTakeProcessor | DapTxStakeTake |
| | DapTxStakeDelegateProcessor | DapTxStakeDelegate |
| | DapTxStakeInvalidateProcessor | DapTxStakeInvalidate |
| | DapTxOrderStakerProcessor | DapTxOrderStaker |
| **DEX** | DapTxDexOrderCreateProcessor | DapTxDexOrderCreate |
| | DapTxDexOrderRemoveProcessor | DapTxDexOrderRemove |
| | DapTxDexPurchaseProcessor | DapTxDexPurchase |
| **Voting** | DapTxVotingProcessor | DapTxVoting |
| | DapTxVoteProcessor | DapTxVote |
| **Shared** | DapTxSharedHoldProcessor | DapTxSharedHold |
| | DapTxSharedRefillProcessor | DapTxSharedRefill |
| | DapTxSharedSignProcessor | DapTxSharedSign |
| | DapTxSharedTakeProcessor | DapTxSharedTake |

---

## 6. Web3 Methods

40+ методов по категориям:

| Категория | Методы | Approval |
|-----------|--------|----------|
| **wallet/** | GetWallets, GetWalletData, GetWalletsWithData | ❌ |
| **transaction/** | SendTransaction ⚠️, TxCreateJson ⚠️, CondTxCreate ⚠️, CondTxRefill ⚠️, CondTxRemove ⚠️ | ✅ |
| **staking/** | Stake ⚠️, Unstake ⚠️, Delegate ⚠️, GetStakeKeys, CreateOrderStaker ⚠️ | ⚠️/❌ |
| **dex/** | GetDexPairs, GetDexPairRate, DexOrderPurchase ⚠️ | ⚠️/❌ |
| **voting/** | VotingCreate ⚠️, VotingVote ⚠️, VotingList | ⚠️/❌ |
| **network/** | GetNetworks, GetFee, GetNetId, GetNodeNetState | ❌ |
| **node/** | NodeAdd, NodeDump, NodeList, GetNodeIP | ❌ |
| **certificate/** | CertCreate, CertList, CertExport | ❌ |
| **info/** | GetMethods, GetVersions | ❌ |
| **session/** | Connect, Disconnect, GetSessions | ❌ |

⚠️ = requiresApproval() == true

---

## 7. Файловая структура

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
│       ├── DapTaskRunner.h/.cpp          ✅ Асинхронное выполнение
│       ├── DapWorkerFactory.h/.cpp       ✅ Фабрика команд
│       └── CommandRegistration.h         ✅ Макросы регистрации
├── TransactionModule/
│   ├── DapTransactionProcessor.h/.cpp    ✅ Обогащение и обработка
│   ├── DapTransactionUIManager.h/.cpp    ✅ UI подтверждений
│   ├── DapTransactionProcessorFactory.h  ✅ Фабрика процессоров
│   ├── DapTransactionRunner.h            ✅ Header-only раннер
│   ├── TransactionDispatcherIntegration.h/.cpp  ✅ Интеграция
│   └── Processors/                       ✅ 19 процессоров
└── TransactionQueue/
    ├── DapQueueTransactionChooser.h/.cpp ✅ Выбор очередь/прямой
    └── DapTransactionQueueController.h   ✅ Управление очередью

CellframeWallet/Modules/Web3/
├── Core/
│   ├── DapModuleWeb3.h/.cpp              ✅ QML facade
│   ├── Web3Dispatcher.h/.cpp             ✅ Роутинг
│   └── Web3ExecutionSession.h            ✅ Адаптер сессии
├── Protocol/
│   ├── IWeb3Protocol.h                   ✅ Интерфейс протокола
│   ├── IWeb3Session.h                    ✅ Интерфейс сессии
│   ├── WalletConnect/                    ✅ WC v2
│   └── HTTP/                             ✅ Legacy HTTP
└── Methods/                              ✅ 40+ методов
```

---

## 8. Известные проблемы

### 8.1 🐛 setWalletInfo не вызывается для auto-approve

**Файл:** `TransactionDispatcherIntegration.cpp`

При auto-approve path не вызывается `setWalletInfo()`, что может привести к проблемам с очередью транзакций.

**Исправление:**

```cpp
} else {
    // Auto-approve
    if (processor->updateTransactionData(m_dataManager)) {
        // ДОБАВИТЬ:
        QString walletName = request.params.value(Dap::KeysParam::WALLET_NAME).toString();
        auto walletInfo = m_dataManager->getWalletManager()->getWalletInfo(walletName);
        processor->setWalletInfo(walletInfo);
        
        processor->handleUserConfirmation(true);
    }
}
```

### 8.2 ⚠️ resolveWalletAddress отсутствует в некоторых методах

Методы без `resolveWalletAddress()`:
- Все методы в `StakingMethods.h`
- `DexOrderPurchaseMethod`
- `TxCreateJsonMethod`, `CondTxCreateMethod`

Менее критично после интеграции с `DapTransactionProcessor`, но рекомендуется добавить для раннего обнаружения ошибок.

---

*Документ создан: Декабрь 2024*

