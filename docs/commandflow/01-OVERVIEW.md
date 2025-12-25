# Cellframe Wallet Command Flow Architecture - Overview

## Executive Summary

Cellframe Wallet использует унифицированную систему выполнения команд, где **все операции** (UI, Web3, системные) проходят через единую точку входа — `AppCommandDispatcher`. Это обеспечивает:
- Консистентную обработку разрешений и квот
- Единый механизм подтверждений пользователем
- Централизованное логирование и историю
- Предотвращение UTxO-конфликтов через очередь транзакций

---

## Высокоуровневая архитектура

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              COMMAND SOURCES                                 │
├─────────────────┬──────────────────────┬────────────────────────────────────┤
│  QML/UI Layer   │  Web3 Protocols      │  System Timers                     │
│  (UISession)    │  HTTP / WalletConnect│  (SystemSession)                   │
│                 │  (Web3ExecutionSession)                                    │
└────────┬────────┴──────────┬───────────┴─────────────┬──────────────────────┘
         │                   │                         │
         ▼                   ▼                         ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                         AppCommandDispatcher                                 │
│  ─────────────────────────────────────────────────────────────────────────  │
│  • Единая точка входа для ВСЕХ команд                                        │
│  • Проверка разрешений сессии                                                │
│  • Проверка квот (quotas)                                                    │
│  • Запись в CommandHistoryService                                            │
│  • Маршрутизация к handlers (read/write)                                     │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                           CommandRouter                                      │
│  ─────────────────────────────────────────────────────────────────────────  │
│  • Создание OperationProcessor через фабрику                                 │
│  • Обогащение данных (enrichment) для write-операций                         │
│  • Маршрутизация: approval UI или прямое выполнение                          │
└──────────────┬──────────────────────────────────────┬───────────────────────┘
               │                                      │
               ▼                                      ▼
┌──────────────────────────────┐    ┌──────────────────────────────────────────┐
│   DapOperationUIManager      │    │        Direct Execution                   │
│   (если ApprovalRequired)    │    │        (если AutoApproved)                │
│   → QML Popup                │    │                                           │
│   → User approve/reject      │    │                                           │
└──────────────┬───────────────┘    └──────────────────┬───────────────────────┘
               │                                       │
               └───────────────────┬───────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                        Operation Processors                                  │
├─────────────────────┬────────────────────────┬──────────────────────────────┤
│ ReadOperationProcessor │ QueuedWriteProcessor │ NoQueueWriteProcessor       │
│ (прямое выполнение)    │ (через очередь)      │ (без очереди, например      │
│                        │                      │  сертификаты)               │
└─────────────────────┴──────────┬─────────────┴──────────────────────────────┘
                                 │
                                 ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                    DapTransactionQueueController                             │
│  ─────────────────────────────────────────────────────────────────────────  │
│  • Очередь операций по wallet address                                        │
│  • Персистентность на диск (DapTrQueue.bin)                                  │
│  • Мониторинг mempool                                                        │
│  • Восстановление после перезапуска                                          │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                          DapTaskRunner                                       │
│  ─────────────────────────────────────────────────────────────────────────  │
│  • Создание DapAbstractCommand через DapWorkerFactory                        │
│  • Установка session и opContext                                             │
│  • Асинхронное выполнение в QtConcurrent                                     │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                      DapAbstractCommand Subclass                             │
│  ─────────────────────────────────────────────────────────────────────────  │
│  • respondToClient() — основная логика команды                               │
│  • Доступ к session() и operationContext()                                   │
│  • Запрос к ноде через nodeUrl/nodeMode                                      │
└──────────────────────────────────────────────────────────────────────────────┘
```

---

## Ключевые компоненты

### 1. Sessions (Сессии)
Источник выполнения команды. Определяют:
- Права доступа (сети, кошельки, категории команд)
- Квоты (rate limits, auto-approve правила)
- Метаданные подключения (для Web3)

| Тип сессии | Источник | Особенности |
|------------|----------|-------------|
| `UISession` | QML/UI | Полное доверие, read auto-approve |
| `SystemSession` | Таймеры, polling | Всё auto-approve, внутренние операции |
| `Web3ExecutionSession` | HTTP/WC | Ограниченные права, квоты по dApp |

### 2. OperationContext
Полный контекст операции — единый источник истины для:
- `bootstrapParams` — оригинальные параметры (неизменяемые)
- `effectiveParams` — параметры после обогащения (fee, wallet address)
- Routing данные: `nodeUrl`, `nodeMode`
- Queue tracking: `queueHash`, `sessionId`, `txHash`

### 3. Command Types (Типы команд)
```
CommandType::Read   → ReadOperationProcessor   → Прямое выполнение
CommandType::Write  → usesQueue=true  → QueuedWriteProcessor  → Очередь
                   → usesQueue=false → NoQueueWriteProcessor → Прямое выполнение
```

### 4. Quota System (Система квот)
Определяет, требуется ли подтверждение пользователем:
- `QuotaDecision::AutoApproved` — выполнить без подтверждения
- `QuotaDecision::ApprovalRequired` — показать UI-попап
- `QuotaDecision::Denied` — отклонить операцию

---

## User Flow (Пользовательский флоу)

### Типичный сценарий: отправка транзакции из UI

```
1. [QML] User clicks "Send" button
         ↓
2. [QML→C++] DapPainting::sendTransaction(params)
         ↓
3. [Dispatcher] AppCommandDispatcher::dispatch(
       CommandRequest::forUI("DapTxCreate", params, callback)
   )
         ↓
4. [Dispatcher] Находит CommandDescriptor в CommandRegistry
         ↓
5. [Dispatcher] Проверяет session.canExecuteCommand()
         ↓
6. [Dispatcher] Проверяет квоты: session.checkQuotas()
         ↓
7. [Dispatcher] Записывает в CommandHistoryService
         ↓
8. [Router] CommandRouter::route() создаёт QueuedWriteProcessor
         ↓
9. [Router] processor.prepare() — обогащение (fee, wallet addr)
         ↓
10. [Router] Если ApprovalRequired → DapOperationUIManager
         ↓
11. [UI] QML popup: "Подтвердите транзакцию..."
         ↓
12. [UI] User approves
         ↓
13. [Processor] QueuedWriteProcessor::execute()
         ↓
14. [Queue] DapQueueTransactionChooser::sendTxWithContext()
         ↓
15. [Queue] Добавление в DapTransactionQueueController
         ↓
16. [Queue] Сохранение на диск (DapTrQueue.bin)
         ↓
17. [TaskRunner] DapTaskRunner::runWithContext()
         ↓
18. [Command] DapTxCreate::respondToClient()
         ↓
19. [Callback] onSuccess(result) → QML обновляет UI
```

---

## Файловая структура ключевых модулей

```
cellframe-ui-sdk/wallet/
├── handlers/
│   ├── Core/
│   │   ├── IExecutionSession.h    ← Интерфейс сессий
│   │   ├── ICommandDescriptor.h   ← Метаданные команд
│   │   ├── ISessionQuota.h        ← Система квот
│   │   ├── OperationContext.h     ← Контекст операции
│   │   ├── SessionRegistry.h      ← Реестр сессий
│   │   ├── CommandRegistry.h      ← Реестр команд
│   │   └── CommandHistoryService.h← История выполнения
│   ├── Dispatcher/
│   │   └── AppCommandDispatcher.h ← Единая точка входа
│   ├── Factory/
│   │   ├── DapTaskRunner.h        ← Запуск команд
│   │   ├── DapWorkerFactory.h     ← Фабрика команд
│   │   └── CommandRegistration.h  ← Макросы регистрации
│   └── [Command directories...]
├── TransactionModule/
│   ├── CommandRouter.h            ← Маршрутизация
│   ├── IOperationProcessor.h      ← Интерфейс процессоров
│   ├── QueuedWriteProcessor.h     ← Write с очередью
│   ├── ReadOperationProcessor.h   ← Read операции
│   └── DapOperationUIManager.h    ← UI подтверждение
└── TransactionQueue/
    └── DapTransactionQueueController.h ← Очередь транзакций

CellframeWallet/Modules/Web3/
├── Core/
│   ├── Web3Dispatcher.h           ← Диспетчер Web3
│   ├── Web3ExecutionSession.h     ← Адаптер сессий
│   └── Web3Method.h               ← Базовый класс методов
├── Methods/                       ← Web3 методы по категориям
└── Protocol/
    ├── HTTP/                      ← HTTP протокол
    └── WalletConnect/             ← WalletConnect протокол
```

---

## Связанные документы

- [02-SESSIONS.md](./02-SESSIONS.md) — Система сессий
- [03-OPERATION-CONTEXT.md](./03-OPERATION-CONTEXT.md) — Контекст операции
- [04-TRANSACTION-QUEUE.md](./04-TRANSACTION-QUEUE.md) — Очередь транзакций
- [05-QUOTA-SYSTEM.md](./05-QUOTA-SYSTEM.md) — Система квот
- [06-ROUTING.md](./06-ROUTING.md) — Маршрутизация операций
- [07-WEB3-MODULE.md](./07-WEB3-MODULE.md) — Web3 модуль
- [08-DISK-PERSISTENCE.md](./08-DISK-PERSISTENCE.md) — Персистентность данных

