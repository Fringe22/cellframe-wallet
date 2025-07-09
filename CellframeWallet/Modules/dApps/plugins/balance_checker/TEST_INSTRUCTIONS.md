# Инструкция по тестированию PyOtherSide

## 🔍 Диагностика проблем

### Этап 1: Тестирование без PyOtherSide

1. **Используйте тестовый файл** `test_pyotherside.qml`:
   - Скопируйте его в системную папку: `C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\`
   - Обновите `plugin.json` чтобы ссылаться на `test_pyotherside.qml`
   - Запустите Cellframe Wallet

2. **Ожидаемый результат**: Должен загрузиться интерфейс без ошибок

### Этап 2: Тестирование с PyOtherSide

1. **Используйте тестовый файл** `test_pyotherside_import.qml`:
   - Скопируйте его в системную папку
   - Обновите `plugin.json` чтобы ссылаться на `test_pyotherside_import.qml`
   - Запустите Cellframe Wallet

2. **Ожидаемый результат**: Должен показать версию Python и статус

### Этап 3: Тестирование основного плагина

1. **Используйте измененный** `balance_checker.qml`:
   - В нем PyOtherSide импорт закомментирован
   - Должен показать желтое сообщение о тестовом режиме
   - Должны работать тестовые данные

## 🔧 Копирование файлов

### Вручную (Windows Explorer):
1. Откройте папку: `C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\`
2. Скопируйте нужные файлы из: `C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\`

### PowerShell:
```powershell
# Скопировать все файлы
Copy-Item -Path "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\*" -Destination "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\" -Recurse -Force

# Или по отдельности
Copy-Item -Path "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\balance_checker.qml" -Destination "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\balance_checker.qml" -Force
```

## 📝 Обновление plugin.json

### Для тестирования без PyOtherSide:
```json
{
    "name": "Balance Checker",
    "version": "1.0.0",
    "description": "Проверка балансов кошельков",
    "author": "Cellframe Team",
    "main": "test_pyotherside.qml",
    "category": "wallet",
    "icon": "icon.png",
    "requires": []
}
```

### Для тестирования с PyOtherSide:
```json
{
    "name": "Balance Checker",
    "version": "1.0.0",
    "description": "Проверка балансов кошельков",
    "author": "Cellframe Team",
    "main": "test_pyotherside_import.qml",
    "category": "wallet",
    "icon": "icon.png",
    "requires": ["pyotherside"]
}
```

### Для основного плагина:
```json
{
    "name": "Balance Checker",
    "version": "1.0.0",
    "description": "Проверка балансов кошельков",
    "author": "Cellframe Team",
    "main": "balance_checker.qml",
    "category": "wallet",
    "icon": "icon.png",
    "requires": ["pyotherside"]
}
```

## 🐛 Отладка

### Проверка логов
1. Запустите Cellframe Wallet с отладкой
2. Проверьте логи в папке: `C:\Users\Public\Documents\Cellframe-Wallet\logs\`
3. Ищите сообщения о PyOtherSide

### Консольные сообщения
При успешной загрузке должны появиться:
- `"PyOtherSide paths configured for MSYS2"`
- `"Balance Checker Plugin loaded successfully!"`
- `"Test QML loaded successfully!"`

### Типичные ошибки

#### "Unknown error" на строке 4:
- Проблема с импортом PyOtherSide
- Используйте версию без импорта для тестирования

#### "module io.thp.pyotherside is not installed":
- PyOtherSide не найден
- Проверьте пути в `PYOTHERSIDE_SETUP.md`

#### "Python error":
- Проблема с Python окружением
- Проверьте переменные окружения

## 🔄 Последовательность тестирования

1. **Сначала** - `test_pyotherside.qml` (без PyOtherSide)
2. **Затем** - `test_pyotherside_import.qml` (с PyOtherSide)
3. **Наконец** - `balance_checker.qml` (полный плагин)

## 📊 Результаты

### Успешное тестирование:
- Этап 1: ✅ Базовый QML загружается
- Этап 2: ✅ PyOtherSide импортируется
- Этап 3: ✅ Python интеграция работает

### Проблемы:
- Этап 1: ❌ - проблема с QML синтаксисом
- Этап 2: ❌ - проблема с PyOtherSide установкой
- Этап 3: ❌ - проблема с Python окружением

## 🚀 Следующие шаги

После успешного тестирования всех этапов:
1. Раскомментируйте PyOtherSide импорт в `balance_checker.qml`
2. Раскомментируйте Python интеграцию
3. Протестируйте полную функциональность

---

**Важно**: Каждый раз после изменения файлов перезапускайте Cellframe Wallet! 