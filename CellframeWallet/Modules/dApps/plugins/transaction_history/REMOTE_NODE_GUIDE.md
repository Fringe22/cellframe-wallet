# Руководство по работе с удаленной нодой

## Обзор

Плагин истории транзакций теперь поддерживает два источника данных:
1. **Локальный CLI** - получение данных через локальный узел Cellframe
2. **Удаленная нода** - получение данных через HTTP API удаленного узла

## Новые возможности

### 🌐 Выбор источника данных
- Переключение между локальным CLI и удаленной нодой через радиокнопки
- Автоматическое тестирование соединения с удаленной нодой
- Индикатор статуса подключения

### 🔄 API удаленной ноды
- URL по умолчанию: `http://rpc.cellframe.net`
- Поддержка метода `tx_history` для получения истории транзакций
- Автоматический парсинг ответов в унифицированный формат

## Структура API запросов

### Запрос истории транзакций
```json
{
    "method": "tx_history",
    "params": ["tx_history;-net;Backbone;-addr;WALLET_ADDRESS;-limit;50;-offset;0;-head"],
    "id": "1"
}
```

### Запрос списка кошельков
```json
{
    "method": "wallet",
    "params": ["wallet;list;"],
    "id": "1"
}
```

### Запрос списка сетей
```json
{
    "method": "net", 
    "params": ["-net;list"],
    "id": "1"
}
```

### Структура ответов

#### Ответ для истории транзакций
```json
{
    "type": 2,
    "result": [
        [
            {"address": "WALLET_ADDRESS"},
            {"limit": 50},
            {
                "status": "ACCEPTED",
                "hash": "0x9B5EC43972F053D48DA47B9EF16810BE7E637887017395BC9D7330A15E26A02A",
                "atom_hash": "0x893749F8E93355193DE8737C0E325CE05B6ED30E0368C49021DB4D4D031FABE0",
                "ret_code": 0,
                "ret_code_str": "No error",
                "action": "regular",
                "service": "transfer",
                "tx_created": "Thu, 29 Sep 2022 07:50:24 +0000",
                "data": [
                    {
                        "tx_type": "recv",
                        "recv_coins": "100.0",
                        "recv_datoshi": "100000000000000000000",
                        "token": "CELL",
                        "source_address": "SENDER_ADDRESS"
                    }
                ]
            }
        ],
        {
            "network": "Backbone",
            "chain": "main",
            "accepted_tx": 49,
            "rejected_tx": 1,
            "tx_sum": 50,
            "total_tx_count": 2374
        }
    ],
    "id": 1,
    "version": 1
}
```

#### Ответ для списка кошельков
```json
{
    "type": 2,
    "result": [
        [
            {"Wallet": "12323.dwallet", "status": "unprotected", "deprecated": "false"},
            {"Wallet": "test.dwallet", "status": "unprotected", "deprecated": "false"},
            {"Wallet": "Rrr.dwallet", "status": "unprotected", "deprecated": "false"},
            {"Wallet": "WL.dwallet", "status": "unprotected", "deprecated": "false"},
            {"Wallet": "horus.dwallet", "status": "unprotected", "deprecated": "false"},
            {"Wallet": "wallet_1.dwallet", "status": "unprotected", "deprecated": "false"}
        ]
    ],
    "id": 1,
    "version": 1
}
```

#### Ответ для списка сетей
```json
{
    "type": 2,
    "result": [
        {"networks": ["Backbone", "KelVPN"]}
    ],
    "id": 1,
    "version": 1
}
```

## Компоненты системы

### 1. RemoteNodeClient
Основной класс для работы с удаленной нодой:
- Выполнение HTTP запросов
- Обработка ошибок соединения
- Тестирование подключения

### 2. RemoteNodeTransactionParser
Парсер для преобразования ответов API в унифицированный формат:
- Обработка различных типов транзакций (recv, send)
- Извлечение информации о комиссиях
- Парсинг списка кошельков с автоматическим удалением расширений .dwallet
- Парсинг списка сетей
- Унификация формата данных

### 3. QML интерфейс
Обновленный интерфейс с поддержкой:
- Выбора источника данных
- Индикатора статуса подключения
- Автоматического переключения между источниками

## Типы транзакций

### Входящие транзакции (recv)
```json
{
    "tx_type": "recv",
    "recv_coins": "100.0",
    "recv_datoshi": "100000000000000000000",
    "token": "CELL",
    "source_address": "SENDER_ADDRESS"
}
```

### Исходящие транзакции (send)
```json
{
    "tx_type": "send",
    "send_coins": "10.0",
    "send_datoshi": "10000000000000000000",
    "token": "CELL",
    "destination_address": "RECEIVER_ADDRESS"
}
```

### Комиссии
```json
{
    "tx_type": "send",
    "send_coins": "0.05",
    "send_datoshi": "50000000000000000",
    "token": "CELL",
    "destination_address": "DAP_CHAIN_TX_OUT_COND_SUBTYPE_FEE"
}
```

## Настройка и использование

### Переключение источника данных
1. Откройте плагин Transaction History
2. В верхней панели выберите источник данных:
   - **Локальный CLI** - для работы с локальным узлом
   - **Удаленная нода** - для работы с удаленным узлом
3. Следите за индикатором статуса подключения

### Тестирование
Для тестирования работы с удаленной нодой:
```bash
cd CellframeWallet/Modules/dApps/plugins/transaction_history/python
python test_remote_node.py
```

## Обработка ошибок

### Типичные ошибки
1. **Ошибки соединения**
   - Таймаут соединения
   - Недоступность удаленного узла
   - Проблемы с сетью

2. **Ошибки API**
   - Неверный формат запроса
   - Недопустимые параметры
   - Ошибки обработки на стороне узла

3. **Ошибки парсинга**
   - Неожиданный формат ответа
   - Отсутствие обязательных полей
   - Некорректные данные

### Логирование
Все операции логируются с использованием стандартного модуля logging Python:
- Информационные сообщения о запросах
- Предупреждения о потенциальных проблемах
- Ошибки с подробным описанием

## Производительность

### Оптимизация запросов
- Настраиваемый таймаут (по умолчанию 30 секунд)
- Ограничение количества транзакций в запросе
- Поддержка пагинации через параметры limit и offset

### Кэширование
- Результаты запросов не кэшируются для получения актуальных данных
- Рекомендуется не делать частые запросы к удаленной ноде

## Безопасность

### Проверка данных
- Валидация всех входных параметров
- Проверка формата ответов от API
- Санитизация данных перед отображением

### Сетевая безопасность
- Использование HTTPS для безопасного соединения (когда доступно)
- Обработка ошибок без раскрытия чувствительной информации
- Ограничение времени ожидания для предотвращения зависания

## Примеры использования

### Получение истории транзакций
```python
from remote_node_client import get_transaction_history_from_remote_node

# Получение истории для адреса
address = "Rj7J7MiX2bWy8sNyXpxCHa7WTTmUvzBfXiDXJrrwYd47g5VT9jLezcqd3n6ucTKf9pxUDhXPApXMXUz4RKn3x6qj1b69gkCrXfsWTDx5"
transactions = get_transaction_history_from_remote_node(address, "Backbone", 50, 0)

for tx in transactions:
    print(f"Hash: {tx['hash']}")
    print(f"Type: {tx['type']}")
    print(f"Amount: {tx['amount']} {tx['token']}")
    print(f"Status: {tx['status']}")
    print("---")
```

### Получение списка кошельков
```python
from remote_node_client import get_remote_node_wallets

# Получение списка кошельков от удаленной ноды
wallets = get_remote_node_wallets()
print(f"Доступные кошельки: {wallets}")
# Результат: ['wallet_1', 'test', 'main_1', 'mywallets']
```

### Получение списка сетей
```python
from remote_node_client import get_remote_node_networks

# Получение списка сетей от удаленной ноды
networks = get_remote_node_networks()
print(f"Доступные сети: {networks}")
# Результат: ['Backbone', 'KelVPN']
```

### Тестирование соединения
```python
from remote_node_client import test_remote_node_connection

result = test_remote_node_connection()
if result['success']:
    print("Connection successful!")
else:
    print(f"Connection failed: {result['message']}")
```

## Поддержка и отладка

### Включение подробного логирования
```python
import logging
logging.basicConfig(level=logging.DEBUG)
```

### Проверка состояния модуля
Используйте кнопку "Тест" в интерфейсе для проверки всех компонентов системы.

## Расширение функциональности

### Добавление новых сетей
Обновите список сетей в методе `get_networks()` класса `RemoteNodeClient`.

### Настройка URL удаленной ноды
Измените параметр `base_url` при создании экземпляра `RemoteNodeClient`.

### Добавление новых методов API
Расширьте класс `RemoteNodeClient` новыми методами для работы с дополнительными API endpoints.

---

*Документация обновлена для версии плагина с поддержкой удаленной ноды* 