# Wallet Cache System

## Обзор

Система кеширования кошельков обеспечивает отображение данных кошельков в UI даже при отсутствии подключения к ноде. Кеш хранится в формате JSON на диске и работает как **база знаний** — накапливает данные из всех режимов работы (LIGHT, LOCAL, REMOTE) и сохраняет их между перезапусками приложения.

---

## Как это работает (кратко)

**Что делает:** Сохраняет данные кошельков (имена, адреса, балансы, сети) в файл `wallet_cache.json`, чтобы показывать их пользователю когда нет связи с нодой.

**Когда записывается:** Каждый раз когда нода присылает обновлённую информацию по кошельку — данные сразу сливаются в кеш. Никаких таймеров, никакой задержки.

**Когда читается:**
- При запуске приложения — если нода ещё не ответила, UI сразу показывает кешированные данные
- При смене режима (LIGHT → LOCAL → REMOTE) — пока новая нода не ответит, показывается кеш
- При потере связи с нодой — автоматический переход в кеш-режим

**Что показывается в оффлайне:**
- ✅ Список кошельков, адреса, балансы, токены — всё из кеша
- ✅ Оранжевый индикатор «Offline — cached data»
- ❌ Отправка транзакций заблокирована
- ❌ Создание shared funds заблокировано

**Главная особенность — накопление сетей:** Каждый режим ноды видит свои сети (LIGHT: Backbone/KelVPN, LOCAL: raiden/riemann/mileena). Кеш **не удаляет** сети при переключении режимов, а **накапливает** их. Поэтому при переходе в REMOTE (без ноды) пользователь видит данные по всем сетям из всех ранее использованных режимов.

**Принцип «не навреди»:** Пустые или неполные данные (без адреса, без сети) никогда не перезаписывают валидные кешированные. Кеш обновляется только когда новые данные лучше старых.

---

## Архитектура

```
┌───────────────────────────────────────────────────────────┐
│                    QML UI Layer                           │
│  ┌──────────────┐  ┌──────────────┐  ┌───────────────┐   │
│  │ WalletsShow   │  │ DapTopPanel  │  │ TokenInfo     │   │
│  │ (vertical)   │  │ (horizontal) │  │ (vertical)    │   │
│  │              │  │              │  │               │   │
│  │ isCachedData │  │ isCachedData │  │ isNodeWorking │   │
│  │ indicator    │  │ indicator    │  │ Send disabled │   │
│  └──────┬───────┘  └──────┬───────┘  └───────┬───────┘   │
│         │                 │                   │           │
│         └─────────────────┼───────────────────┘           │
│                           │                               │
│                    walletModule.isCachedData               │
│                    modulesController.isNodeWorking         │
└───────────────────────────┬───────────────────────────────┘
                            │
┌───────────────────────────┼───────────────────────────────┐
│              DapModuleWallet (UI Module)                   │
│                                                           │
│  • isCachedData() — Q_PROPERTY для QML                    │
│  • walletListChangedSlot() — обновление списка            │
│  • populateCachedDetailModels() — заполнение моделей      │
│  • resolveNetworkLoadState() — определение isLoad         │
│  • fallbackToCache() через slotUpdateData()               │
└───────────────────────────┬───────────────────────────────┘
                            │
┌───────────────────────────┼───────────────────────────────┐
│              DapWalletsManager (Data Manager)              │
│                                                           │
│  • m_walletsInfo — основной контейнер данных               │
│  • m_isCachedData — флаг режима кеша                      │
│  • initCache() — инициализация при старте                 │
│  • cleareAndUpdate() — очистка + восстановление из кеша   │
│  • fallbackToCache() — переход в кеш-режим                │
│  • walletInfoChangedSlot() → cache.merge()                │
│                                                           │
│  ┌─────────────────┐  ┌──────────────────┐                │
│  │ WalletsManagerApp│  │ WalletsManagerNode│               │
│  │ (scans .dwallet)│  │ (queries node)   │                │
│  │ knows path      │  │ knows networks   │                │
│  └─────────────────┘  └──────────────────┘                │
└───────────────────────────┬───────────────────────────────┘
                            │
┌───────────────────────────┼───────────────────────────────┐
│              DapWalletCache (Disk I/O)                     │
│                                                           │
│  • load() — загрузка из JSON в in-memory store            │
│  • merge() — слияние live-данных с кешем + запись         │
│  • hasCachedData() — проверка наличия кеша                │
│  • writeToDisk() — атомарная запись через QSaveFile       │
│                                                           │
│  Файл: <DATA_PATH>/wallet_cache.json                      │
└───────────────────────────────────────────────────────────┘
```

## Структуры данных

### WalletInfo (`WalletInfo.h`)

```cpp
namespace CommonWallet
{
    struct WalletTokensInfo
    {
        bool isLoad;
        QString tokenName;       // "CELL", "KEL", "tCELL" etc.
        QString value;           // Human-readable balance ("1234.56")
        QString datoshi;         // Balance in minimal units
        QString ticker;          // Token ticker
        QString network;         // Network name
        QString availableDatoshi;
        QString availableCoins;
    };

    struct WalletNetworkInfo
    {
        QString network;         // "Backbone", "KelVPN", "raiden" etc.
        QString address;         // Wallet address in this network
        bool isLoad;             // Data loaded from node
        QList<WalletTokensInfo> networkInfo;  // Tokens in this network
    };

    struct WalletInfo
    {
        QString walletName;
        QString status;          // "Active", "non-Active"
        QString path;            // Path to .dwallet file
        QString publicKeyHash;
        QString walletSign;
        bool isSignDeprecated;
        bool isNodeWallet;       // Belongs to node (vs local wallet)
        bool isMigrate;
        bool isLoad;             // Has network data
        QMap<QString, WalletNetworkInfo> walletInfo;  // network → info
    };
}
```

### JSON-формат кеш-файла

```json
{
    "version": 1,
    "wallets": {
        "MyWallet": {
            "walletName": "MyWallet",
            "status": "Active",
            "path": "/path/to/MyWallet.dwallet",
            "publicKeyHash": "0x...",
            "walletSign": "sig_dilithium",
            "isSignDeprecated": false,
            "isNodeWallet": false,
            "isMigrate": false,
            "networks": {
                "Backbone": {
                    "network": "Backbone",
                    "address": "cell1q...",
                    "tokens": [
                        {
                            "tokenName": "CELL",
                            "value": "1000.50",
                            "datoshi": "1000500000000000000",
                            "ticker": "CELL",
                            "network": "Backbone",
                            "availableDatoshi": "900000000000000000",
                            "availableCoins": "900.0"
                        }
                    ]
                },
                "KelVPN": {
                    "network": "KelVPN",
                    "address": "kel1q...",
                    "tokens": [ ... ]
                },
                "raiden": {
                    "network": "raiden",
                    "address": "raiden1q...",
                    "tokens": [ ... ]
                }
            }
        }
    }
}
```

> **Примечание:** Кеш накапливает сети из ВСЕХ режимов — `Backbone` и `KelVPN` из LIGHT, `raiden`/`riemann`/`mileena` из LOCAL.

---

## Компоненты

### 1. DapWalletCache

**Файлы:**
- `cellframe-ui-sdk/wallet/DataManager/WalletsManager/DapWalletCache.h`
- `cellframe-ui-sdk/wallet/DataManager/WalletsManager/DapWalletCache.cpp`

**Ответственность:** Сериализация, десериализация, валидация и запись на диск.

#### Конструктор

```cpp
DapWalletCache(const QString &cacheDirPath, QObject *parent = nullptr);
```

Формирует путь к файлу: `<cacheDirPath>/wallet_cache.json`.

#### Публичные методы

| Метод | Описание |
|-------|----------|
| `load()` | Загружает JSON с диска в `m_cachedData`. Возвращает копию. Устанавливает `m_loaded = true`. |
| `merge(liveWallets)` | Сливает live-данные с in-memory кешем. Записывает на диск только при наличии изменений. |
| `hasCachedData()` | Возвращает `true` если кеш содержит данные (или файл существует до первой загрузки). |

#### Внутренние флаги

| Флаг | Назначение |
|------|-----------|
| `m_dirty` | Устанавливается в `true` при любом изменении `m_cachedData` в `merge()`. `writeToDisk()` вызывается только если `m_dirty == true`. |
| `m_lastWrittenJson` | Байты последнего записанного JSON. Defense-in-depth: даже если `m_dirty` ложно сработал, запись пропускается при совпадении байтов. |
| `m_loaded` | Устанавливается после первого вызова `load()`. После этого `hasCachedData()` доверяет `m_cachedData` и не перечитывает диск. |
| `m_cacheFileCorrupted` | Устанавливается если файл существует но JSON невалиден. |

#### Алгоритм merge()

```
1. Удаление кошельков
   Для каждого кошелька в m_cachedData:
     Если его НЕТ в liveWallets → удалить из кеша (кошелёк удалён)

2. Слияние данных кошельков
   Для каждого кошелька в liveWallets:
     a. Пропустить если path пуст И кошелька ещё нет в кеше
        (remote-кошельки без локального файла)
     b. Создать запись в кеше если не существует
     c. Обновить метаданные (status, path, publicKeyHash, walletSign, etc.)
        - path обновляется только если live-path не пуст (сохраняет cached path)
        - publicKeyHash и walletSign обновляются только если не пусты
     d. Слить сетевые данные:
        - Сети НЕ удаляются из кеша (разные режимы видят разные сети)
        - Сеть обновляется ТОЛЬКО если isNetworkDataValid() == true
        - Dirty flag проверяет: address, количество токенов,
          и для каждого токена все 7 полей
     e. Установить isLoad = !cached.walletInfo.isEmpty()

3. Запись на диск (если m_dirty == true)
```

#### Валидация сетевых данных

```cpp
bool isNetworkDataValid(const WalletNetworkInfo &netInfo) const
{
    return netInfo.isLoad
        && !netInfo.network.isEmpty()
        && !netInfo.address.isEmpty();
}
```

Невалидные данные (skeleton-данные из сканирования файлов) **не перезаписывают** валидные кешированные данные.

#### Атомарная запись

Используется `QSaveFile` — запись происходит во временный файл, затем атомарный rename при `commit()`. Если приложение крашнется посреди записи, кеш-файл остаётся в предыдущем валидном состоянии.

При удалении всех кошельков кеш-файл удаляется с диска.

---

### 2. DapWalletsManager

**Файлы:**
- `cellframe-ui-sdk/wallet/DataManager/WalletsManager/DapWalletsManager.h`
- `cellframe-ui-sdk/wallet/DataManager/WalletsManager/DapWalletsManager.cpp`

**Ответственность:** Управление данными кошельков, координация sub-менеджеров (App/Node), интеграция с кешем.

#### Ключевые поля

| Поле | Тип | Описание |
|------|-----|----------|
| `m_walletsInfo` | `QMap<QString, WalletInfo>` | Основной контейнер данных всех кошельков |
| `m_cache` | `DapWalletCache*` | Указатель на кеш (создаётся в `initCache()`) |
| `m_isCachedData` | `bool` | `true` когда UI показывает кешированные данные |
| `m_walletsApp` | `DapWalletsManagerApp*` | Менеджер локальных .dwallet файлов |
| `m_walletsNode` | `DapWalletsManagerNode*` | Менеджер кошельков через ноду |

#### Методы кеширования

##### `initCache(dataPath)`

Вызывается из `DapServiceController::configureService()` после создания менеджеров.

```
1. Создать DapWalletCache если ещё не создан
2. Если cleareAndUpdate() уже загрузил кеш → пропустить
3. Если файл кеша существует:
   a. Загрузить данные через cache->load()
   b. Установить m_isCachedData = true
   c. Эмитить walletListChanged() + cachedDataStateChanged(true)
```

##### `cleareAndUpdate()`

Вызывается при смене режима ноды. Очищает данные и пытается восстановить из кеша.

```
1. m_isCachedData = false
2. Очистить sub-менеджеры БЕЗ emit walletListChanged()
   (избегает мигания пустого UI)
3. Если кеш есть → загрузить в m_walletsInfo, m_isCachedData = true
4. Один emit walletListChanged() (с кешем или пустой)
5. updateData() — запуск запросов к ноде
```

> **Важно:** `cleareAndUpdate()` эмитит **один** сигнал `walletListChanged()`, а не два (пустой + кешированный). Это предотвращает мигание UI.

##### `fallbackToCache()`

Вызывается при потере связи с нодой.

```
1. Если уже в кеш-режиме → return
2. Если m_walletsInfo не пуст (содержит live-данные):
   a. m_isCachedData = true
   b. emit cachedDataStateChanged(true) + walletListChanged()
   (данные остаются, просто помечаются как кешированные)
3. Если m_walletsInfo пуст → загрузить с диска через cache->load()
```

##### `walletInfoChangedSlot()`

При получении обновлённых данных кошелька от ноды:

```
1. Обновить m_walletsInfo
2. Сохранить path из предыдущей версии кошелька
   (node wallets в LOCAL режиме не содержат path)
3. Если не в кеш-режиме → cache->merge(m_walletsInfo)
```

##### `walletListChangedSlot()`

При изменении списка кошельков:

```
1. Если в кеш-режиме и нет сетей → пропустить
   (не затирать rich cached data skeleton-данными)
2. Объединить данные из App и Node менеджеров
   - Сохранить path из App-менеджера для Node-кошельков
3. Заменить m_walletsInfo только если есть live-данные
4. Переход cache → live: m_isCachedData = false
5. emit walletListChanged()
```

#### Сохранение path

В LOCAL режиме существуют два менеджера:
- **App-менеджер** — сканирует `.dwallet` файлы, знает **path**
- **Node-менеджер** — запрашивает ноду, получает данные **без path**

При объединении в `walletListChangedSlot()` node-версия заменяет app-версию, но **path сохраняется** из app-менеджера:

```cpp
walletList.insert(wallet.walletName, wallet);
if (wallet.path.isEmpty() && !appPath.isEmpty())
{
    walletList[wallet.walletName].path = appPath;
}
```

Аналогично в `walletInfoChangedSlot()`:

```cpp
QString preservedPath = oldWalletInfo.path;
m_walletsInfo.insert(walletName, info);
if (m_walletsInfo[walletName].path.isEmpty() && !preservedPath.isEmpty())
{
    m_walletsInfo[walletName].path = preservedPath;
}
```

---

### 3. DapModuleWallet (UI Module)

**Файлы:**
- `CellframeWallet/Modules/Wallet/DapModuleWallet.h`
- `CellframeWallet/Modules/Wallet/DapModuleWallet.cpp`

**Ответственность:** Связь между данными кошельков и QML UI.

#### Q_PROPERTY

```cpp
Q_PROPERTY(bool isCachedData READ isCachedData NOTIFY isCachedDataChanged)
```

Доступно в QML как `walletModule.isCachedData`.

#### Вспомогательные методы

##### `resolveNetworkLoadState(walletInfo, network)`

Определяет значение `isLoad` для текущего кошелька/сети:

```
Если сеть есть в walletInfo и она не пуста:
  → return walletInfo[network].isLoad
Иначе:
  → return isCachedData() (в кеш-режиме считаем данные загруженными)
```

##### `populateCachedDetailModels(walletInfo, preferredNetwork)`

Заполняет модели деталей кошелька (`m_infoWallet`, `m_tokenModel`) из кешированных данных:

```
1. Если не в кеш-режиме или walletInfo пуст → return
2. m_infoWallet->updateModel(walletInfo)
3. Определить сеть:
   a. preferredNetwork если есть
   b. Иначе первая доступная сеть
4. Установить currentNetworkName (важно для getCurrentAddressWallet())
5. setDataIsLoad(true)
```

> **Важно:** В оффлайн-режиме `walletInfoChangedSlot()` не вызывается (нет ответов от ноды). Поэтому `populateCachedDetailModels()` вызывается явно из `walletListChangedSlot()` и `currentWalletChangedSlot()`.

#### Обработка смены режима ноды

При `sigNodeModeChagned`:

```
1. Очистить UI модели
2. Сбросить m_isFirstUpdate и текущий кошелёк
3. cleareAndUpdate() уже загрузил кеш в m_walletsInfo
4. Если есть кеш → walletListChangedSlot() (заполняет UI)
5. Иначе → setDataIsLoad(false) (показывает лоадер)
```

#### Обработка потери связи

При `slotUpdateData()`:

```
1. Очистить UI модели
2. getWalletManager()->fallbackToCache()
3. Если есть кеш → walletListChangedSlot() (заполняет UI)
4. Иначе → setDataIsLoad(false) (показывает лоадер)
```

---

### 4. DapNetworksManagerRemote (Connection State)

**Файлы:**
- `cellframe-ui-sdk/wallet/DataManager/NetworkManager/DapNetworksManagerRemote.h`
- `cellframe-ui-sdk/wallet/DataManager/NetworkManager/DapNetworksManagerRemote.cpp`

**Ответственность:** Определение потери связи с remote-нодой.

#### Механизм определения связи

```
requestNetworkList()
  ├─ Ответ получен:
  │   ├─ Ошибка/пустой → retryCount++
  │   │   └─ retryCount >= MAX_RETRY_COUNT → setRemoteConnected(false)
  │   └─ Успешный → retryCount = 0, setRemoteConnected(true)
  │
  └─ Таймаут (REQUEST_TIMEOUT_MS = 15s):
      └─ retryCount++
          └─ retryCount >= MAX_RETRY_COUNT → setRemoteConnected(false)
```

#### Константы

| Константа | Значение | Описание |
|-----------|----------|----------|
| `MAX_RETRY_COUNT` | 3 | Максимум попыток до объявления disconnect |
| `REQUEST_TIMEOUT_MS` | 15000ms | Таймаут ожидания ответа |
| `RETRY_INTERVAL_MS` | 2000ms | Интервал между повторными попытками |

#### Сигнал

```cpp
void setRemoteConnected(bool connected);
```

Эмитит `isConnectedChanged(bool)` **только при смене состояния** (дедупликация).

Сигнал обрабатывается в `DapModuleNetworks::slotNotifyIsConnected()`:

```cpp
void DapModuleNetworks::slotNotifyIsConnected(bool isConnected)
{
    if (!isConnected)
    {
        clearAll();
        m_modulesCtrl->setIsNodeWorking(false);
        m_modulesCtrl->setNodeIsConnected(false);
    }
    else
    {
        m_modulesCtrl->setIsNodeWorking(true);
        m_modulesCtrl->setNodeIsConnected(true);
    }
}
```

---

## QML интеграция

### Индикатор кешированных данных

**Горизонтальный режим** (`DapTopPanel.qml`):

```qml
Rectangle {
    id: cachedDataIndicator
    visible: walletModule.isCachedData && walletModelList.count > 0
    // Оранжевый текст "Offline — cached data" в верхней панели
}
```

**Вертикальный режим** (`WalletsShow.qml`):

```qml
Rectangle {
    visible: walletModule.isCachedData
    // Индикатор кешированных данных вверху экрана кошельков
}
```

### Блокировка операций в оффлайне

**Отправка транзакций** (`TokenInfo.qml`, vertical mode):

```qml
DapButton {
    textButton: qsTr("Send")
    enabled: modulesController.isNodeWorking && !walletModule.isCachedData
    opacity: enabled ? 1.0 : 0.4
}
```

**Shared Funds** (`SharedFundsScreen.qml`):

```qml
DapButton {
    enabled: modulesController.nodeIsConnected
             && modulesController.isNodeWorking
             && walletModelList.get(walletModule.currentWalletIndex)
                .statusProtected !== "non-Active"
}
```

**Горизонтальный режим** (`DapDashboardTopPanel.qml`):

```qml
DapButton {
    id: newPaymentButton
    visible: isNodeWorking
    // Кнопка Send полностью скрыта когда нода не работает
}
```

### Свойства QML

| Свойство | Источник | Описание |
|----------|----------|----------|
| `walletModule.isCachedData` | `DapModuleWallet::isCachedData()` | Данные из кеша (оффлайн) |
| `modulesController.isNodeWorking` | `DapModulesController` | Нода работает и отвечает |
| `modulesController.nodeIsConnected` | `DapModulesController` | Есть соединение с нодой |

---

## Жизненный цикл

### Запуск приложения

```
DapServiceController::configureService()
  │
  ├─ DapDataManager::configureManagers()
  │   └─ DapWalletsManager создан
  │       ├─ DapWalletsManagerApp (сканирует .dwallet файлы)
  │       └─ DapWalletsManagerNode (запрашивает ноду)
  │
  └─ walletManager->initCache(DATA_PATH)
      └─ DapWalletCache создан
          ├─ Файл есть → load() → m_walletsInfo = cached data
          │   └─ emit walletListChanged() ← DapModuleWallet ещё НЕ создан!
          └─ Файла нет → ничего

DapModulesController::initDone()
  └─ DapModuleWallet ловит сигнал
      └─ Если isCachedData() && walletsInfo не пуст:
          └─ walletListChangedSlot() — заполняет UI из кеша
```

### Смена режима ноды (LIGHT → LOCAL → REMOTE)

```
DapApplication::setNodeMode()
  │
  ├─ emit sigNodeModeChagned()
  │   └─ DapModuleWallet: очистка UI + сброс состояния
  │
  └─ DapServiceController::configureService()
      └─ DapDataManager::configureManagers()
          └─ DapWalletsManager::cleareAndUpdate()
              ├─ Очистка sub-менеджеров (без сигнала)
              ├─ Загрузка кеша если есть
              ├─ emit walletListChanged() (один раз)
              └─ updateData() → запросы к новой ноде

DapModuleWallet (sigNodeModeChagned handler):
  ├─ Очистка UI моделей
  ├─ Если кеш есть → walletListChangedSlot() (заполняет UI)
  └─ Иначе → setDataIsLoad(false)
```

### Получение live-данных

```
Node отвечает → DapWalletsManagerNode
  │
  ├─ walletListChangedSlot()
  │   ├─ Объединяет App + Node данные
  │   ├─ m_isCachedData = false (переход cache → live)
  │   ├─ emit cachedDataStateChanged(false)
  │   └─ emit walletListChanged()
  │
  └─ walletInfoChangedSlot(info, network)
      ├─ Обновляет m_walletsInfo[wallet]
      ├─ Сохраняет path
      └─ cache->merge(m_walletsInfo) — инкрементальное обновление кеша
```

### Потеря связи с нодой

```
DapNetworksManagerRemote: MAX_RETRY_COUNT (3) неуспешных попыток
  │
  └─ setRemoteConnected(false)
      └─ emit isConnectedChanged(false)
          └─ DapModuleNetworks::slotNotifyIsConnected(false)
              ├─ clearAll()
              ├─ modulesController.isNodeWorking = false
              └─ modulesController.nodeIsConnected = false
                  │
                  └─ QML реагирует:
                      ├─ Send кнопки → disabled
                      ├─ SharedFunds → disabled
                      └─ Loading panel → visible
```

### Завершение приложения

Кеш записывается **инкрементально** при каждом `walletInfoChangedSlot()`. Специальная логика при завершении **не требуется** — все данные уже на диске.

---

## Накопление сетей по режимам

Каждый режим ноды видит **свой** набор сетей:

| Режим | Сети |
|-------|------|
| LIGHT | Backbone, KelVPN |
| LOCAL | raiden, riemann, mileena |
| REMOTE | Зависит от настроенной ноды |

Кеш **не удаляет** сети при переключении режимов. Вместо этого он **накапливает** данные:

```
1. Пользователь включает LIGHT → кеш: {Backbone, KelVPN}
2. Переключает в LOCAL → кеш: {Backbone, KelVPN, raiden, riemann, mileena}
3. Переключает в REMOTE (без ноды) → UI показывает все 5 сетей из кеша
```

Это реализовано удалением логики очистки сетей из `merge()` — сети только добавляются/обновляются, но никогда не удаляются из кеша.

---

## Оптимизации

### 1. Dirty Flag

`merge()` устанавливает `m_dirty = true` только при реальных изменениях данных. Если данные не изменились, `writeToDisk()` не вызывается, избегая лишней JSON-сериализации.

Проверяются все поля:
- Метаданные кошелька: `status`, `path`, `publicKeyHash`, `walletSign`, `isSignDeprecated`, `isNodeWallet`, `isMigrate`
- Сетевые данные: `address`, количество токенов
- Данные токенов (7 полей): `tokenName`, `value`, `datoshi`, `ticker`, `network`, `availableDatoshi`, `availableCoins`

Если `m_dirty` уже `true`, детальная проверка сетей пропускается — данные обновляются в памяти без сравнения.

### 2. Defense-in-Depth (m_lastWrittenJson)

Даже если dirty flag ложно сработал, `writeToDisk()` сравнивает сериализованный JSON с `m_lastWrittenJson` и пропускает запись при полном совпадении.

### 3. Atomic Write (QSaveFile)

`QSaveFile` пишет во временный файл и делает атомарный rename при `commit()`. Кеш-файл либо полностью обновлён, либо остаётся в предыдущем валидном состоянии.

### 4. Один сигнал в cleareAndUpdate()

`cleareAndUpdate()` не вызывает `cleareData()` напрямую (который эмитит `walletListChanged()` с пустым списком). Вместо этого он очищает sub-менеджеры вручную и эмитит **один** `walletListChanged()` — с кешированными данными или пустой.

### 5. Флаг m_loaded

После первого вызова `load()` (даже если файла нет), `hasCachedData()` доверяет `m_cachedData` и не проверяет существование файла на диске повторно.

---

## Расположение файлов

```
cellframe-ui-sdk/wallet/DataManager/WalletsManager/
├── DapWalletCache.h          — Интерфейс кеша
├── DapWalletCache.cpp        — Реализация кеша
├── DapWalletsManager.h       — Менеджер кошельков
├── DapWalletsManager.cpp     — Интеграция с кешем
├── DapWalletsManagerApp.cpp  — Менеджер .dwallet файлов
├── DapWalletsManagerNode.cpp — Менеджер кошельков через ноду
└── DapWalletsManagerBase.h/cpp — Базовый класс

cellframe-ui-sdk/wallet/DataManager/
├── WalletInfo.h              — Структуры данных кошельков
└── NetworkManager/
    └── DapNetworksManagerRemote.h/cpp — Определение связи с remote-нодой

CellframeWallet/Modules/
├── Wallet/
│   ├── DapModuleWallet.h     — UI модуль кошельков
│   └── DapModuleWallet.cpp   — Интеграция кеша с QML
└── Networks/
    └── DapModuleNetworks.cpp — Обработка isConnectedChanged

CellframeWallet/GUI/
├── verticalMode/forms/Wallets/
│   ├── WalletsShow.qml       — Индикатор кеша (vertical)
│   └── Parts/TokenInfo.qml   — Блокировка Send (vertical)
└── horizontalMode/forms/
    ├── controls/DapTopPanel.qml    — Индикатор кеша (horizontal)
    └── Dashboard/DapDashboardTopPanel.qml — Блокировка Send (horizontal)
```

---

## Диаграмма переходов состояний

```
                    ┌──────────────┐
                    │   NO CACHE   │
                    │ (first start)│
                    └──────┬───────┘
                           │ live data arrives
                           │ walletInfoChangedSlot → merge()
                           ▼
┌──────────────┐    ┌──────────────┐
│  CACHED MODE │◄───│  LIVE MODE   │
│ isCachedData │    │ isCachedData │
│   = true     │    │   = false    │
│              │    │              │
│ UI: cached   │    │ UI: normal   │
│ indicator    │    │ no indicator │
│ Send blocked │    │ Send enabled │
└──────┬───────┘    └──────┬───────┘
       │                   │
       │ live data arrives │ connection lost
       │ walletListChanged │ fallbackToCache()
       │ hasLiveData=true  │ OR cleareAndUpdate()
       ▼                   ▼
┌──────────────┐    ┌──────────────┐
│  LIVE MODE   │    │  CACHED MODE │
│ transition   │    │ (with live   │
│ from cache   │    │  data in     │
│              │    │  memory)     │
└──────────────┘    └──────────────┘
```

---

## Известные ограничения

1. **Кеш не удаляет сети** — если сеть была удалена из ноды, она останется в кеше до удаления кеш-файла
2. **Один кеш-файл** — все кошельки хранятся в одном JSON-файле; при большом количестве кошельков может быть неоптимально
3. **Нет шифрования** — кеш хранит адреса и балансы в открытом виде на диске
4. **Нет TTL** — кешированные данные не истекают; могут показывать устаревшие балансы

