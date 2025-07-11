# Testing Guide - Transaction History Plugin

## Быстрый тест исправлений

### Шаг 1: Тестирование Python модулей
```bash
cd CellframeWallet/Modules/dApps/plugins/transaction_history/python
python test_imports.py
```

**Ожидаемый результат:**
```
✅ ALL IMPORTS SUCCESSFUL!
✅ ALL QML FUNCTIONS WORKING!
🎉 ALL TESTS PASSED! Plugin ready for QML integration.
```

### Шаг 2: Проверка в QML приложении
1. Запустите Cellframe Wallet
2. Откройте Transaction History plugin
3. Проверьте лог на отсутствие ошибок:
   - ~~`NameError: name 'transaction_history' is not defined`~~ ✅ ИСПРАВЛЕНО
   - ~~`Parameter "traceback" is not declared`~~ ✅ ИСПРАВЛЕНО
   - ~~`Cannot convert: QVariant(std::nullptr_t, (nullptr))`~~ ✅ ИСПРАВЛЕНО
   - ~~`Python function returned: [TypeError: Type error]`~~ ✅ ИСПРАВЛЕНО

### Шаг 3: Функциональное тестирование
1. **Выбор кошелька**: Должен отображать `asdf.dwallet` вместо `Wallet: status: deprecated:`
2. **Выбор сети**: Должен отображать `Backbone, KelVPN` вместо `networks: Backbone, KelVPN`
3. **Кнопка "Тест"**: Должна работать без ошибок в логах
4. **Кнопка "Обновить"**: Должна загружать транзакции (или показывать корректную ошибку)

## Исправленные функции

### Python модули:
- ✅ `test_simple_transaction_history()` - работает
- ✅ `get_wallet_list()` - правильный парсинг
- ✅ `get_networks()` - правильный парсинг
- ✅ `get_transaction_history_for_qml()` - обработка пустых параметров

### QML интеграция:
- ✅ PyOtherSide импорт модулей
- ✅ Обработка ошибок
- ✅ Передача параметров
- ✅ Обратные вызовы (callbacks)

## Если что-то не работает

### Проблема: "Module not found"
**Решение**: Убедитесь, что все файлы находятся в правильных местах:
```
python/
├── __init__.py          # Обновлен
├── cellframe_cli.py     # Обновлен
├── transaction_history.py # Обновлен
├── transaction_parser.py
├── test_module.py       # Обновлен
└── test_imports.py      # Новый
```

### Проблема: "Python error" в логах
**Решение**: Запустите тест:
```bash
python test_imports.py
```

### Проблема: Пустые списки кошельков/сетей
**Решение**: Убедитесь, что Cellframe Node запущен и доступен по пути:
- Windows: `C:\Program Files\cellframe-node\cellframe-node-cli.exe`
- Linux: `/usr/bin/cellframe-node-cli`
- macOS: `/Applications/Cellframe.app/Contents/MacOS/cellframe-node-cli`

## Успешный тест выглядит так:
```
5. Testing get_wallet_list...
   Result: ['asdf.dwallet']...
6. Testing get_networks...
   Result: ['Backbone,', 'KelVPN']
```

## Контакты для поддержки
Если проблемы остаются, предоставьте:
1. Вывод `python test_imports.py`
2. Логи из QML приложения
3. Информацию о системе (Windows/Linux/macOS) 