# Cellframe Wallet Web3 API Tests

Автотесты для проверки Web3 API Cellframe Wallet.

## Требования

- Python 3.8+
- Запущенный Cellframe Wallet с включенным Web3 API

## Быстрый старт

```bash
# Перейти в директорию тестов
cd tests

# Установить зависимости
pip install -r requirements.txt

# Запустить все тесты
pytest

# Или использовать скрипт
chmod +x run_tests.sh
./run_tests.sh
```

## Структура тестов

```
tests/
├── conftest.py          # Фикстуры и API клиент
├── pytest.ini           # Конфигурация pytest
├── requirements.txt     # Зависимости
├── run_tests.sh         # Скрипт запуска
├── test_connect.py      # Тесты Connect
├── test_networks.py     # Тесты GetNetworks
├── test_wallets.py      # Тесты кошельков (GetWallets, GetDataWallet, etc.)
├── test_transactions.py # Тесты транзакций
└── test_staking.py      # Тесты стейкинга
```

## Запуск тестов

### Все тесты

```bash
pytest
```

### По категориям (маркерам)

```bash
# Только Connect тесты
pytest -m connect

# Только тесты сетей
pytest -m networks

# Только тесты кошельков
pytest -m wallets

# Только тесты транзакций
pytest -m transactions

# Только тесты стейкинга
pytest -m staking
```

### По сценариям

```bash
# Только позитивные сценарии
pytest -m positive

# Только негативные сценарии
pytest -m negative

# Исключить медленные тесты
pytest -m "not slow"
```

### С отчётом

```bash
# HTML отчёт
pytest --html=report.html --self-contained-html

# Подробный вывод
pytest -v

# Очень подробный вывод
pytest -vv
```

### Используя скрипт

```bash
./run_tests.sh              # Все тесты
./run_tests.sh quick        # Без медленных
./run_tests.sh positive     # Только позитивные
./run_tests.sh negative     # Только негативные
./run_tests.sh report       # С HTML отчётом
./run_tests.sh connect      # Только connect
./run_tests.sh networks     # Только networks
./run_tests.sh wallets      # Только wallets
./run_tests.sh transactions # Только transactions
./run_tests.sh staking      # Только staking
```

## Конфигурация

### Переменные окружения

| Переменная | По умолчанию | Описание |
|------------|--------------|----------|
| `CELLFRAME_API_URL` | `http://127.0.0.1:8045` | URL API |
| `WALLET_NAME` | `main_1` | Имя кошелька |
| `CHECKED_NET` | `riemann` | Сеть для тестов |
| `TX_TO_ADDR` | (длинный адрес) | Адрес для транзакций |
| `TX_VALUE` | `0.1e+18` | Сумма транзакции |
| `STAKE_TOKEN_NAME` | `tKEL` | Токен для стейкинга |
| `TIME_STAKING` | `261110` | Время стейкинга |
| `REINVEST` | `50` | Процент реинвестирования |

### Пример запуска с кастомной конфигурацией

```bash
CELLFRAME_API_URL=http://192.168.1.100:8045 \
WALLET_NAME=my_wallet \
CHECKED_NET=backbone \
pytest -v
```

## Тестируемые методы API

| Метод | Описание | Тесты |
|-------|----------|-------|
| `Connect` | Подключение к кошельку | ✅ |
| `GetNetworks` | Список сетей | ✅ |
| `GetWallets` | Список кошельков | ✅ |
| `GetDataWallet` | Данные кошелька | ✅ |
| `GetVersions` | Версии | ✅ |
| `GetFee` | Комиссия сети | ✅ |
| `GetListKeys` | Список ключей | ✅ |
| `SendTransaction` | Отправка транзакции | ✅ |
| `GetTransactions` | История транзакций | ✅ |
| `GetQueueHash` | Хеш очереди | ✅ |
| `RemoveItemQueue` | Удаление из очереди | ✅ |
| `GetMempoolList` | Список mempool | ✅ |
| `GetMempoolTxHash` | Транзакция из mempool | ✅ |
| `GetLedgerTxHash` | Транзакция из ledger | ✅ |
| `StakeLockHold` | Стейкинг | ✅ |

## Важные замечания

1. **Подключение**: При первом запуске тестов необходимо подтвердить подключение в интерфейсе Cellframe Wallet.

2. **Транзакции**: Тесты транзакций помечены как `slow` и требуют реальных токенов на кошельке.

3. **Стейкинг**: Тесты стейкинга также требуют токенов и помечены как `slow`.

4. **Негативные тесты**: Проверяют корректную обработку ошибок API.

## CI/CD интеграция

Пример для GitHub Actions:

```yaml
name: API Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Python
        uses: actions/setup-python@v4
        with:
          python-version: '3.10'
      
      - name: Install dependencies
        run: |
          cd tests
          pip install -r requirements.txt
      
      - name: Run tests
        run: |
          cd tests
          pytest -v -m "not slow" --html=report.html
      
      - name: Upload report
        uses: actions/upload-artifact@v3
        with:
          name: test-report
          path: tests/report.html
```

## Лицензия

GNU General Public License

Copyright (c) DeM Labs Inc.

