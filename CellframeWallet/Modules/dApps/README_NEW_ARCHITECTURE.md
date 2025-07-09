# 🚀 **Новая архитектура dApps модуля Cellframe Wallet**

## 📋 **Обзор**

Полностью переработанный dApps модуль с новой архитектурой **QML → Python → cellframe-node-cli** для замены устаревшего HTTP API подхода.

### ⚡ **Ключевые преимущества:**
- 🔒 **Локальный доступ** - работа без внешней сети
- 🎯 **Полный API** - доступ ко всем функциям cellframe-node-cli  
- 🐍 **Python гибкость** - легкость разработки и расширения
- 📱 **QML интерфейс** - современный пользовательский интерфейс
- 🔄 **Реальное время** - прямое взаимодействие с узлом

---

## 🏗️ **Архитектура системы**

```mermaid
graph TD
    A[QML Interface] -->|PyOtherSide| B[Python Layer]
    B -->|subprocess| C[cellframe-node-cli]
    C -->|output| D[CLI Response]
    D -->|parsing| E[Python Parsers]
    E -->|structured data| F[dApps Applications]
    F -->|JSON/Lists| A
```

### 📁 **Структура проекта:**

```
dApps/
├── python/                          # Python backend
│   ├── cellframe_cli.py             # 🔧 Основной CLI модуль
│   ├── dapps_manager.py             # 🎛️ Управляющий модуль
│   ├── parsers/                     # 📊 Парсеры CLI вывода
│   │   ├── wallet_parser.py         # 👛 Парсер кошельков
│   │   ├── token_parser.py          # 🪙 Парсер токенов
│   │   └── transaction_parser.py    # 📋 Парсер транзакций
│   └── demo_apps/                   # 🎯 Демонстрационные приложения
│       ├── balance_checker.py       # 💰 Проверка балансов
│       ├── token_viewer.py          # 🪙 Просмотр токенов
│       └── transaction_history.py   # 📊 История транзакций
├── qml/                             # QML интерфейсы
│   └── BalanceChecker.qml           # 💰 UI для проверки балансов
└── test/                            # 🧪 Тестовые примеры
    ├── main.cpp                     # C++ тестовое приложение
    ├── main.qml                     # QML тестовый интерфейс
    └── requestCLI.py                # Python тестовый модуль
```

---

## 🛠️ **Компоненты системы**

### 1. 🔧 **cellframe_cli.py** - Основной CLI модуль
```python
class CellframeCLI:
    """Интерфейс для взаимодействия с cellframe-node-cli"""
    
    def wallet_list() -> CLIResponse
    def wallet_info(wallet_name) -> CLIResponse
    def token_list(network) -> CLIResponse
    def token_info(ticker, network) -> CLIResponse
    def tx_history(wallet, address, network) -> CLIResponse
```

### 2. 📊 **Парсеры CLI вывода**
- **WalletParser** - парсинг информации о кошельках
- **TokenParser** - парсинг данных о токенах
- **TransactionParser** - парсинг истории транзакций

### 3. 🎯 **Демонстрационные приложения**

#### 💰 **Balance Checker**
- Проверка балансов кошельков
- Поддержка множественных сетей
- Автоматическое обновление

#### 🪙 **Token Info Viewer**  
- Просмотр информации о токенах
- Поиск по тикеру/названию
- Статистика по сетям

#### 📊 **Transaction History**
- История транзакций
- Фильтрация по типам/статусам
- Детальная информация

---

## 🚀 **Использование**

### 🎯 **Быстрый старт:**

```python
# Импорт главного модуля
from dapps_manager import DAppsManager

# Инициализация
manager = DAppsManager()

# Получение списка приложений
apps = manager.get_available_apps()

# Запуск приложения
manager.init_app("balance_checker")
```

### 💰 **Balance Checker пример:**

```python
from demo_apps.balance_checker import BalanceChecker

# Создание экземпляра
checker = BalanceChecker()

# Получение списка кошельков
wallets = checker.get_wallet_list()

# Получение балансов
balances = checker.get_wallet_balances("my_wallet")
```

### 🪙 **Token Viewer пример:**

```python
from demo_apps.token_viewer import TokenViewer

# Создание экземпляра
viewer = TokenViewer()

# Получение сетей
networks = viewer.get_network_list()

# Получение токенов для сети
tokens = viewer.get_tokens_for_network("mainnet")

# Поиск токенов
found = viewer.search_tokens("DAP")
```

---

## 🔧 **Интеграция с QML**

### 📱 **PyOtherSide интеграция:**

```qml
import io.thp.pyotherside 1.5

Python {
    id: python
    
    Component.onCompleted: {
        // Импорт модуля
        addImportPath(Qt.resolvedUrl("../python"))
        importModule('dapps_manager')
        
        // Инициализация
        call('dapps_manager.init_dapps_manager', [], function(result) {
            console.log("dApps Manager loaded:", result)
        })
    }
    
    // Получение списка приложений
    function loadApps() {
        call('dapps_manager.get_available_apps_for_qml', [], function(apps) {
            // Обновление UI
            appListModel.clear()
            for (var i = 0; i < apps.length; i++) {
                appListModel.append({"name": apps[i]})
            }
        })
    }
}
```

---

## 🧪 **Тестирование**

### 🔍 **Доступные команды cellframe-node-cli:**

Из файла `cellframe-node-cli_help_output.txt`:
- `wallet` - управление кошельками
- `token` - операции с токенами  
- `ledger` - работа с леджером
- `tx_create` - создание транзакций
- `tx_history` - история транзакций
- `mempool` - просмотр мемпула
- `stats` - статистика сети

### 🧪 **Тестовые функции:**

```python
# Тест Balance Checker
from demo_apps.balance_checker import test_balance_checker
result = test_balance_checker()

# Тест Token Viewer
from demo_apps.token_viewer import test_token_viewer
result = test_token_viewer()

# Тест Transaction History
from demo_apps.transaction_history import test_transaction_history
result = test_transaction_history()

# Общий тест системы
from dapps_manager import test_dapps_manager
result = test_dapps_manager()
```

---

## 📈 **Преимущества новой архитектуры**

### ✅ **По сравнению со старой системой:**

| Аспект | Старая архитектура | Новая архитектура |
|--------|-------------------|-------------------|
| 🌐 **Подключение** | HTTP API (dapps.cellframe.net) | Локальный CLI |
| 🔒 **Безопасность** | Зависимость от внешнего сервера | Полностью локально |
| ⚡ **Производительность** | Сетевые задержки | Прямой доступ |
| 🛠️ **Функциональность** | Ограничено API сервера | Полный доступ к CLI |
| 🐛 **Отладка** | Сложная (внешний сервер) | Простая (локальные логи) |
| 🔄 **Обновления** | Зависимость от сервера | Синхронно с узлом |

### 🎯 **Технические преимущества:**

- **🔄 Реальное время:** Прямое взаимодействие с узлом
- **📊 Полные данные:** Доступ ко всем функциям CLI
- **🐍 Гибкость:** Python для быстрой разработки
- **🎨 Современный UI:** QML интерфейсы
- **🧩 Модульность:** Легко расширяемая архитектура

---

## 🔮 **Планы развития**

### 📅 **Ближайшие задачи:**

1. **🔄 Рефакторинг старого модуля** - замена HTTP подхода
2. **🧪 Расширенное тестирование** - проверка всех сценариев
3. **📚 Документация** - подробные руководства
4. **🎨 UI улучшения** - современный дизайн

### 🚀 **Долгосрочные цели:**

1. **🔌 Плагинная система** - поддержка внешних dApps
2. **🌐 Многосетевая поддержка** - работа с разными блокчейнами
3. **📊 Аналитика** - расширенная статистика
4. **🔐 Безопасность** - дополнительные механизмы защиты

---

## 📞 **Поддержка**

### 🛠️ **Требования:**
- Python 3.7+
- PyOtherSide для QML интеграции
- cellframe-node-cli в PATH
- Qt 5.15+ / Qt 6.x

### 🔧 **Установка зависимостей:**
```bash
# PyOtherSide (если не установлен)
pip install pyotherside

# Проверка cellframe-node-cli
cellframe-node-cli help
```

---

## 🎉 **Заключение**

Новая архитектура dApps модуля представляет собой современное, гибкое и мощное решение для разработки децентрализованных приложений в экосистеме Cellframe. 

**🎯 Ключевые достижения:**
- ✅ Полная замена устаревшего HTTP API
- ✅ 3 рабочих демонстрационных приложения
- ✅ Модульная и расширяемая архитектура
- ✅ Современный QML интерфейс
- ✅ Простота разработки новых dApps

**🚀 Готово к использованию и дальнейшему развитию!**

---

## 🔌 **Интеграция плагинов**

### 📋 **Как включить плагин в дашборд:**

Интеграция плагина в Cellframe Wallet остаётся простой и удобной:

#### 1. **📁 Структура плагина:**
```
MyPlugin/
├── main.qml              # Главный QML файл (обязательно)
├── components/           # Компоненты QML (опционально)
├── python/              # Python код (опционально)
├── resources/           # Ресурсы (опционально)
└── plugin.json          # Метаданные плагина
```

#### 2. **🎯 Основные требования:**
- **main.qml** - главный файл плагина, содержащий корневой компонент
- Плагин должен быть самодостаточным (все зависимости включены)
- Поддержка PyOtherSide для интеграции с Python (если нужно)

#### 3. **📄 Файл plugin.json:**
```json
{
    "name": "MyPlugin",
    "version": "1.0.0",
    "description": "Описание плагина",
    "author": "Автор",
    "main": "main.qml",
    "permissions": ["network", "storage"],
    "cellframe_version": ">=1.0.0"
}
```

#### 4. **📦 Процесс интеграции:**

1. **📥 Загрузка плагина:** Плагин загружается через старый менеджер из dapps.cellframe.net
2. **🔍 Автоматическое обнаружение:** Система автоматически находит main.qml
3. **📑 Создание вкладки:** В дашборде появляется новая вкладка с названием плагина
4. **🎨 Отображение:** Содержимое main.qml отображается в новой вкладке

#### 5. **🎨 Пример main.qml:**
```qml
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import io.thp.pyotherside 1.5

Page {
    id: pluginRoot
    
    title: "Мой плагин"
    
    // Доступ к новой архитектуре через Python
    Python {
        id: python
        
        Component.onCompleted: {
            addImportPath(Qt.resolvedUrl("../../../python"))
            importModule('cellframe_cli')
            
            // Использование нового CLI
            call('cellframe_cli.get_wallet_list', [], function(result) {
                console.log("Кошельки:", result)
            })
        }
    }
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        
        Text {
            text: "Добро пожаловать в мой плагин!"
            font.pixelSize: 24
            color: "#ffffff"
        }
        
        Button {
            text: "Получить баланс"
            onClicked: {
                // Вызов новой архитектуры
                python.call('cellframe_cli.wallet_list', [], function(result) {
                    console.log("Результат:", result)
                })
            }
        }
    }
}
```

### 🔧 **Управление плагинами через старый менеджер:**

Старый менеджер (`DapDappsNetworkManager.cpp` и `DapModuledApps.cpp`) **остаётся без изменений** и продолжает выполнять свои функции:

#### 📡 **Возможности старого менеджера:**
- **📥 Загрузка плагинов** с dapps.cellframe.net
- **🔄 Обновление плагинов** до новых версий
- **📋 Управление каталогом** доступных плагинов
- **🔌 Включение/отключение** плагинов
- **🗑️ Удаление плагинов**

#### 🎯 **Как работает интеграция:**

1. **🌐 Каталог плагинов:** dapps.cellframe.net остаётся доступным
2. **📥 Загрузка:** Пользователь выбирает плагин в каталоге
3. **📁 Установка:** Плагин загружается в локальную папку
4. **🔍 Обнаружение:** Система находит главный QML файл
5. **📑 Интеграция:** Автоматически создаётся вкладка в дашборде
6. **🎨 Отображение:** Плагин работает в своей вкладке

### 🔄 **Совместимость с новой архитектурой:**

#### ✅ **Плагины могут использовать:**
- **🐍 Новую Python архитектуру** для работы с CLI
- **📊 Все парсеры** (wallet_parser, token_parser, transaction_parser)
- **🔧 Готовые компоненты** (BalanceChecker, TokenViewer, TransactionHistory)
- **🎨 Новые QML компоненты** с современным дизайном

#### 📝 **Пример использования новой архитектуры в плагине:**
```qml
// В main.qml плагина
Python {
    id: python
    
    Component.onCompleted: {
        // Путь к новой архитектуре
        addImportPath(Qt.resolvedUrl("../../../python"))
        
        // Импорт модулей
        importModule('cellframe_cli')
        importModule('parsers.wallet_parser')
        importModule('demo_apps.balance_checker')
        
        // Инициализация CLI
        call('cellframe_cli.create_cli_instance', [], function(cli) {
            console.log("CLI готов:", cli)
        })
    }
}
```

### 🛠️ **Практические рекомендации:**

#### 💡 **Для разработчиков плагинов:**
1. **📱 Используйте PyOtherSide** для интеграции с Python
2. **🔧 Импортируйте готовые модули** новой архитектуры
3. **🎨 Следуйте дизайн-системе** Cellframe Wallet
4. **📊 Используйте готовые парсеры** для работы с данными
5. **🧪 Тестируйте** с реальными данными CLI

#### 🎯 **Для пользователей:**
1. **📥 Загружайте плагины** через встроенный каталог
2. **🔍 Ищите обновления** в настройках
3. **🗑️ Удаляйте неиспользуемые** плагины
4. **📋 Управляйте правами доступа** плагинов

---

## 🎯 **Преимущества новой интеграции:**

### ✅ **Для разработчиков:**
- **🐍 Полный доступ к CLI** через Python
- **📊 Готовые парсеры** для обработки данных
- **🎨 Современные QML компоненты**
- **🔧 Простая отладка** и тестирование

### ✅ **Для пользователей:**
- **🚀 Быстрая работа** без сетевых задержек
- **🔒 Полная безопасность** (локальная обработка)
- **🔄 Актуальные данные** от узла
- **🎨 Единый интерфейс** со всеми плагинами

### ✅ **Для экосистемы:**
- **🔌 Обратная совместимость** со старыми плагинами
- **📈 Новые возможности** для разработки
- **🌐 Сохранение каталога** dapps.cellframe.net
- **🔄 Плавная миграция** на новую архитектуру