# Command Flow Architecture Documentation

Документация по архитектуре выполнения команд в Cellframe Wallet.

## Содержание

1. **[01-OVERVIEW.md](./01-OVERVIEW.md)** — Общий обзор архитектуры
   - Высокоуровневая диаграмма
   - Ключевые компоненты
   - User flow (типичный сценарий)
   - Файловая структура модулей

2. **[02-SESSIONS.md](./02-SESSIONS.md)** — Система сессий
   - Иерархия классов (IExecutionSession → UISession, SystemSession, Web3ExecutionSession)
   - SessionRegistry — центральный реестр
   - Жизненный цикл сессий
   - Сохранение и восстановление

3. **[03-OPERATION-CONTEXT.md](./03-OPERATION-CONTEXT.md)** — Контекст операции
   - Структура OperationContext
   - bootstrapParams vs effectiveParams
   - Routing context и service data
   - Сериализация и десериализация

4. **[04-TRANSACTION-QUEUE.md](./04-TRANSACTION-QUEUE.md)** — Очередь транзакций
   - DapTransactionQueueController
   - Жизненный цикл операции
   - Сохранение на диск
   - Восстановление с валидацией сессий
   - Обработка ошибок

5. **[05-QUOTA-SYSTEM.md](./05-QUOTA-SYSTEM.md)** — Система квот
   - QuotaDecision (Denied/ApprovalRequired/AutoApproved)
   - Встроенные квоты (ReadOnlyAutoApprove, TrustedMethods)
   - QuotaFactory — создание и персистентность
   - Проверка квот в сессии

6. **[06-ROUTING.md](./06-ROUTING.md)** — Маршрутизация операций
   - Типы операций (Read/WriteQueued/WriteNoQueue)
   - Operation Processors
   - Approval flow vs Direct execution
   - DapCommand execution flow (детально)

7. **[07-WEB3-MODULE.md](./07-WEB3-MODULE.md)** — Web3 модуль
   - Protocols (HTTP, WalletConnect)
   - Web3ExecutionSession — адаптер
   - Web3Methods и регистрация
   - Declarative parameters
   - JSON-RPC формат

8. **[08-DISK-PERSISTENCE.md](./08-DISK-PERSISTENCE.md)** — Персистентность данных
   - Что сохраняется на диск
   - Порядок загрузки при старте
   - Форматы файлов
   - Диагностика проблем

---

## Быстрый старт

### Как выполняется команда?

```
User Action → CommandRequest → AppCommandDispatcher → CommandRouter → Processor → DapTaskRunner → DapAbstractCommand
```

### Ключевые точки входа

| Сценарий | Точка входа | Factory method |
|----------|-------------|----------------|
| UI команда | `AppCommandDispatcher::dispatch()` | `CommandRequest::forUI()` |
| Системная команда | `AppCommandDispatcher::dispatch()` | `CommandRequest::forSystem()` |
| Web3 запрос | `Web3Dispatcher::dispatch()` | `CommandRequest::forSession()` |

### Как добавить новую команду?

1. Создать класс, наследующий `DapAbstractCommand`
2. Реализовать `respondToClient()`
3. Зарегистрировать через макрос:
   ```cpp
   REGISTER_COMMAND_READ(MyReadCommand, "category")
   // или
   REGISTER_COMMAND_WRITE(MyWriteCommand, "category")
   ```

### Как добавить Web3 метод?

1. Создать класс, наследующий `Web3Method`
2. Определить `methodName()`, `commandClass()`, `parameters()`
3. Зарегистрировать: `REGISTER_WEB3_METHOD(MyMethod)`

---

## Диаграммы

### Общий поток

```
┌──────────────┐     ┌────────────────────┐     ┌────────────────┐
│   Sources    │────▶│ AppCommandDispatcher│────▶│ CommandRouter  │
│ UI/Web3/Sys  │     │   - Permissions    │     │   - Create     │
└──────────────┘     │   - Quotas         │     │   - Prepare    │
                     │   - History        │     │   - Route      │
                     └────────────────────┘     └───────┬────────┘
                                                        │
                              ┌──────────────────┬──────┴───────┐
                              ▼                  ▼              ▼
                     ┌────────────────┐ ┌────────────┐ ┌────────────────┐
                     │ UI Approval    │ │ Direct     │ │ Queue          │
                     │ (popup)        │ │ Execution  │ │ Controller     │
                     └────────────────┘ └────────────┘ └────────────────┘
```

### Типы операций

```
CommandType::Read   ──▶ ReadOperationProcessor   ──▶ Direct execution
CommandType::Write  ──▶ usesQueue=true  ──▶ QueuedWriteProcessor  ──▶ Transaction Queue
                    ──▶ usesQueue=false ──▶ NoQueueWriteProcessor ──▶ Direct execution
```

---

## Важные классы

| Класс | Файл | Назначение |
|-------|------|------------|
| `AppCommandDispatcher` | `Dispatcher/AppCommandDispatcher.h` | Единая точка входа для всех команд |
| `CommandRouter` | `TransactionModule/CommandRouter.h` | Маршрутизация к processors |
| `IExecutionSession` | `Core/IExecutionSession.h` | Интерфейс сессий |
| `SessionRegistry` | `Core/SessionRegistry.h` | Реестр сессий |
| `OperationContext` | `Core/OperationContext.h` | Контекст операции |
| `ISessionQuota` | `Core/ISessionQuota.h` | Интерфейс квот |
| `DapTransactionQueueController` | `TransactionQueue/...` | Очередь транзакций |
| `DapTaskRunner` | `Factory/DapTaskRunner.h` | Запуск команд |
| `Web3Dispatcher` | `Modules/Web3/Core/...` | Диспетчер Web3 |
| `Web3Method` | `Modules/Web3/Core/...` | Базовый класс методов |

---

## Соглашения

### Регистрация команд

```cpp
// Read-only (no approval)
REGISTER_COMMAND_READ(ClassName, "category")

// Write with queue (optional approval)
REGISTER_COMMAND_WRITE(ClassName, "category")

// Write without queue
REGISTER_COMMAND_WRITE_NO_QUEUE(ClassName, "category")

// Write with required approval (cannot be auto-approved)
REGISTER_COMMAND_WRITE_REQUIRED_APPROVAL(ClassName, "category")
```

### Категории команд

| Категория | Описание |
|-----------|----------|
| `wallet` | Операции с кошельками |
| `transaction` | Транзакции |
| `network` | Сетевые операции |
| `certificate` | Работа с сертификатами |
| `staking` | Стейкинг |
| `dex` | DEX операции |
| `general` | Общие команды |

