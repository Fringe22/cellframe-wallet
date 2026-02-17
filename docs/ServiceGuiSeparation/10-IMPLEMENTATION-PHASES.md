# 10 - Фазы реализации

## Фаза 1: Транспортный слой и протокол сообщений

**Цель:** Определить все интерфейсы и форматы сообщений. Создать внутрипроцессный транспорт для тестирования.

### Новые файлы

| Файл | Расположение | Описание |
|------|-------------|----------|
| `ServiceMessage.h` | `cellframe-ui-sdk/transport/` | Структура `ServiceMessage`, enum `Type` |
| `ServiceMessageTypes.h` | `cellframe-ui-sdk/transport/` | Enum `NotificationType`, хелперы type-to-string |
| `ServiceMessageSerializer.h/.cpp` | `cellframe-ui-sdk/transport/` | JSON сериализация/десериализация |
| `IServiceTransport.h` | `cellframe-ui-sdk/transport/` | Абстрактный интерфейс транспорта (QObject с сигналами) |
| `InProcessTransport.h/.cpp` | `cellframe-ui-sdk/transport/` | Прямая signal-slot пара для тестирования в одном процессе |
| `CMakeLists.txt` | `cellframe-ui-sdk/transport/` | Конфигурация сборки транспортного модуля |

### Изменения существующих файлов

| Файл | Изменение |
|------|-----------|
| `cellframe-ui-sdk/CMakeLists.txt` | Добавить подкаталог `transport` |

### Критерии приёмки

- `ServiceMessage` может представлять все типы сообщений из протокола
- `ServiceMessageSerializer` выполняет round-trip для всех типов сообщений (сериализация -> десериализация -> сравнение)
- `InProcessTransport::createPair()` создаёт два связанных транспорта
- Отправка на одном вызывает `messageReceived` на другом (с QueuedConnection)
- Юнит-тесты проходят для сериализации и транспорта

---

## Фаза 2: Сериализация менеджеров

**Цель:** Добавить методы `toJson()` / `fromJson()` ко всем менеджерам и их структурам данных.

### Изменения существующих файлов

| Файл | Изменение |
|------|-----------|
| `DapNetworksTypes.h` | Добавить `toJson()` / `fromJson()` в `NetworkInfo`, `NetworkLoadProgress` |
| `WalletInfo.h` | Добавить `toJson()` / `fromJson()` в `WalletTokensInfo`, `WalletNetworkInfo`, `WalletInfo`, `FeeInfo` |
| `DapNetworksManagerBase.h/.cpp` | Добавить `toJsonSnapshot()`, возвращающий полное состояние как `QJsonObject` |
| `DapWalletsManager.h/.cpp` | Добавить `toJsonSnapshot()` и `toJsonWallet(name)` для одного кошелька |
| `DapWalletsManagerBase.h/.cpp` | Добавить `toJsonSnapshot()` |
| `DapFeeManagerBase.h/.cpp` | Добавить `toJsonSnapshot()` |
| `DapDataManager.h/.cpp` | Добавить `toFullSnapshot()`, возвращающий объединённый JSON всех менеджеров |

### Контракт сериализации

Каждая структура предоставляет:
```cpp
QJsonObject toJson() const;                    // instance -> JSON
static T fromJson(const QJsonObject& obj);     // JSON -> instance
```

Каждый менеджер предоставляет:
```cpp
QJsonObject toJsonSnapshot() const;            // full state -> JSON
```

### Критерии приёмки

- Все структуры данных сериализуются/десериализуются без потери данных
- `DapDataManager::toFullSnapshot()` создаёт валидный JSON, содержащий все состояния менеджеров
- Round-trip тесты: создать состояние -> сериализовать -> десериализовать -> сравнить

---

## Фаза 3: ServiceBridge

**Цель:** Реализовать мост на стороне сервиса, подписывающийся на изменения менеджеров и пушащий обновления.

### Новые файлы

| Файл | Расположение | Описание |
|------|-------------|----------|
| `ServiceBridge.h/.cpp` | `cellframe-ui-sdk/transport/` | Основной мост на стороне сервиса |

### Изменения существующих файлов

| Файл | Изменение |
|------|-----------|
| `DapServiceController.cpp` | Создание ServiceBridge, подключение транспорта, передача менеджеров |
| `cellframe-ui-sdk/transport/CMakeLists.txt` | Добавить исходники ServiceBridge |

### Порядок реализации

1. Конструктор и настройка (setTransport, setDataManager, setNotifyController)
2. Подписка на сигналы (connect ко всем сигналам менеджеров в `start()`)
3. Отправка DataUpdate (сериализация и push при срабатывании сигнала)
4. Обработка DataSyncRequest (сериализация полного снимка)
5. Обработка CommandRequest (десериализация, диспетчеризация в AppCommandDispatcher)
6. Отправка CommandResponse (сериализация результата обратно)
7. Обработка Handshake

### Критерии приёмки

- ServiceBridge подписывается на все сигналы менеджеров при start()
- Изменение состояния менеджера вызывает DataUpdate сообщение в транспорте
- DataSyncRequest возвращает полный DataSnapshot
- CommandRequest диспетчеризируется и результат возвращается как CommandResponse
- Обмен Handshake/HandshakeAck работает

---

## Фаза 4: Зеркальные менеджеры и GuiBridge

**Цель:** Создать зеркальные менеджеры на стороне GUI и мост, который их наполняет.

### Новые файлы

| Файл | Расположение | Описание |
|------|-------------|----------|
| `MirrorNetworksManager.h/.cpp` | `CellframeWallet/Mirrors/` | Зеркало DapNetworksManagerBase |
| `MirrorWalletsManager.h/.cpp` | `CellframeWallet/Mirrors/` | Зеркало DapWalletsManager |
| `MirrorFeeManager.h/.cpp` | `CellframeWallet/Mirrors/` | Зеркало DapFeeManagerBase |
| `MirrorDataManager.h/.cpp` | `CellframeWallet/Mirrors/` | IManagerProvider через зеркала |
| `GuiBridge.h/.cpp` | `CellframeWallet/Bridge/` | Мост на стороне GUI |
| `CMakeLists.txt` | `CellframeWallet/Mirrors/` | Конфигурация сборки |
| `CMakeLists.txt` | `CellframeWallet/Bridge/` | Конфигурация сборки |

### Изменения существующих файлов

| Файл | Изменение |
|------|-----------|
| `DapApplication.cpp` | Создание GuiBridge, MirrorDataManager, подключение транспорта |
| `DapServiceController.cpp` | requestToService маршрутизирует через GuiBridge вместо прямого AppCommandRunner |
| `CellframeWallet/CMakeLists.txt` | Добавить подкаталоги Mirrors/ и Bridge/ |

### Порядок реализации

1. MirrorNetworksManager с applySnapshot/applyUpdate
2. MirrorWalletsManager с applySnapshot/applyUpdate
3. MirrorFeeManager с applySnapshot/applyUpdate
4. MirrorDataManager, реализующий IManagerProvider
5. GuiBridge: обработка сообщений и маршрутизация
6. GuiBridge: жизненный цикл подключения (handshake, sync, reconnect)
7. GuiBridge: выполнение команд (executeCommand с корреляцией запрос-ответ)
8. Адаптация DapServiceController (маршрутизация через GuiBridge)

### Интеграционный тест

С использованием InProcessTransport:
1. Создать сторону Сервиса (DapDataManager + ServiceBridge + транспорт A)
2. Создать сторону GUI (MirrorDataManager + GuiBridge + транспорт B)
3. Связать транспорты
4. Проверить: GUI подключается -> handshake -> sync -> зеркала заполнены
5. Проверить: изменение менеджера на сервисе -> DataUpdate -> зеркало обновлено -> сигнал эмитирован
6. Проверить: GUI executeCommand -> ServiceBridge диспетчеризирует -> результат возвращается

---

## Фаза 5: Web3DataManager

**Цель:** Создать прокси-менеджер для Web3 и адаптировать поток подтверждения для удалённого GUI.

### Новые файлы

| Файл | Расположение | Описание |
|------|-------------|----------|
| `Web3DataManager.h/.cpp` | `cellframe-ui-sdk/wallet/handlers/Web3Commands/` | Прокси-менеджер для Web3 |

### Изменения существующих файлов

| Файл | Изменение |
|------|-----------|
| `DapOperationUIManager.h/.cpp` | Добавить режим моста, маршрутизация подтверждений через Web3DataManager |
| `CommandRouter.h/.cpp` | Принимать Web3DataManager, использовать для команд Web3-сессий |
| `ServiceBridge.h/.cpp` | Обработка Web3ApprovalResponse, перенаправление в Web3DataManager |
| `GuiBridge.h/.cpp` | Обработка Web3ApprovalRequest, эмиссия сигнала для QML |
| `Web3Commands/CMakeLists.txt` | Добавить исходники Web3DataManager |

### Порядок реализации

1. Web3DataManager, реализующий IManagerProvider (делегирование в DapDataManager)
2. Методы запроса/ответа подтверждения Web3DataManager
3. Режим моста DapOperationUIManager
4. Обработка Web3-сообщений ServiceBridge
5. Эмиссия сигнала подтверждения Web3 GuiBridge
6. Подключение QML-попапа подтверждения к GuiBridge

### Критерии приёмки

- Выполнение Web3-команды с подтверждением работает через транспорт
- Попап подтверждения показывается в GUI, ответ достигает Сервиса
- После подтверждения транзакция выполняется нормально

---

## Фаза 6: Очередь нотификаций

**Цель:** Реализовать ограниченный буфер нотификаций с получением истории.

### Новые файлы

| Файл | Расположение | Описание |
|------|-------------|----------|
| `NotificationQueue.h/.cpp` | `cellframe-ui-sdk/transport/` | Буфер нотификаций |

### Изменения существующих файлов

| Файл | Изменение |
|------|-----------|
| `ServiceBridge.h/.cpp` | Интеграция NotificationQueue: push при событиях, обслуживание запросов истории |
| `GuiBridge.h/.cpp` | Отслеживание lastReceivedSequence, запрос истории при переподключении |
| `cellframe-ui-sdk/transport/CMakeLists.txt` | Добавить исходники NotificationQueue |

### Порядок реализации

1. Класс NotificationQueue с push/getAfter/isSequenceAvailable
2. Интеграция с ServiceBridge: push нотификаций в очередь
3. ServiceBridge: обработка NotificationHistoryRequest
4. GuiBridge: отслеживание sequence, запрос истории при переподключении
5. GuiBridge: обработка ошибки "sequence expired" -> fallback на полную синхронизацию

### Критерии приёмки

- Нотификации хранятся с монотонными порядковыми номерами
- getAfter возвращает корректное подмножество
- Буфер вытесняет старейшие при переполнении
- GUI при переподключении получает пропущенные нотификации
- Истёкший sequence вызывает fallback на полную синхронизацию

---

## Фаза 7: Реальная реализация транспорта

**Цель:** Заменить InProcessTransport реальным IPC для развёртывания в двух процессах.

### Варианты

| Транспорт | Плюсы | Минусы |
|-----------|-------|--------|
| **QLocalSocket** | Быстрый, не требует конфигурации сети, нативный для Qt | Платформо-зависимые пути сокетов |
| **WebSocket** (через DapWsClient) | Существующий код, кроссплатформенный, может работать по сети | Немного больше оверхед |
| **TCP** | Простой, отлаживаемый инструментами | Управление портами, файрвол |

### Рекомендуется: QLocalSocket

Лучший баланс производительности и простоты для IPC на одной машине.

### Новые файлы

| Файл | Расположение | Описание |
|------|-------------|----------|
| `LocalSocketTransport.h/.cpp` | `cellframe-ui-sdk/transport/` | Транспорт на основе QLocalSocket |
| `LocalSocketServer.h/.cpp` | `cellframe-ui-sdk/transport/` | Серверная сторона (QLocalServer) |

### Изменения

- Сервисный процесс: создать `LocalSocketServer`, принимать подключения, создавать `LocalSocketTransport` для каждого клиента
- GUI-процесс: создать `LocalSocketTransport` (клиент), подключиться к серверу
- Проводной формат: JSON-фреймы с префиксом длины

### Критерии приёмки

- Сервис запускает QLocalServer на известном пути сокета
- GUI подключается через QLocalSocket
- Полный протокол работает (handshake, sync, команды, обновления, нотификации)
- Корректная обработка разрыва/переподключения
- Работает на Linux, macOS, Windows

---

## Сводка: Матрица изменений файлов

### Новые файлы (по фазам)

| Фаза | Количество | Расположение |
|------|-----------|-------------|
| 1 | 6 | `cellframe-ui-sdk/transport/` |
| 2 | 0 | (только модификации) |
| 3 | 1 | `cellframe-ui-sdk/transport/` |
| 4 | 7 | `CellframeWallet/Mirrors/`, `CellframeWallet/Bridge/` |
| 5 | 1 | `cellframe-ui-sdk/wallet/handlers/Web3Commands/` |
| 6 | 1 | `cellframe-ui-sdk/transport/` |
| 7 | 2 | `cellframe-ui-sdk/transport/` |
| **Итого** | **18** | |

### Модифицируемые файлы (ключевые)

| Файл | Фазы |
|------|------|
| `DapDataManager.h/.cpp` | 2 |
| `DapNetworksManagerBase.h/.cpp` | 2 |
| `DapWalletsManager.h/.cpp` | 2 |
| `DapFeeManagerBase.h/.cpp` | 2 |
| `DapNetworksTypes.h` | 2 |
| `WalletInfo.h` | 2 |
| `DapServiceController.h/.cpp` | 3, 4 |
| `DapApplication.cpp` | 4 |
| `DapOperationUIManager.h/.cpp` | 5 |
| `CommandRouter.h/.cpp` | 5 |
| `ServiceBridge.h/.cpp` | 5, 6 |
| `GuiBridge.h/.cpp` | 5, 6 |
| Различные `CMakeLists.txt` | 1, 3, 4, 5, 6, 7 |

### Оценка сложности

| Фаза | Сложность | Оценка трудозатрат |
|------|-----------|-------------------|
| 1 - Транспорт | Средняя | Проектирование интерфейсов + реализация InProcess + тесты |
| 2 - Сериализация | Низкая-Средняя | Механическое JSON-преобразование для каждой структуры |
| 3 - ServiceBridge | Высокая | Подписка на сигналы + формирование сообщений + маршрутизация команд |
| 4 - Зеркала + GuiBridge | Высокая | Классы зеркал + мост + рефакторинг DapServiceController |
| 5 - Web3DataManager | Средняя | Переработка потока подтверждения |
| 6 - Очередь нотификаций | Низкая | Простой буфер с отслеживанием последовательности |
| 7 - Реальный транспорт | Средняя | Реализация QLocalSocket + интеграционное тестирование |
