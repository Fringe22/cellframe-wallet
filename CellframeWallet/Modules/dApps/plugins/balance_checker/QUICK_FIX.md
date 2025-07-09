# Быстрое исправление проблемы с PyOtherSide тестом

## Проблема
Скрипт `switch_to_pyotherside_test.bat` не сработал, и вы всё ещё видите сообщение о том, что PyOtherSide отключён.

## Варианты решения

### Вариант 1: PowerShell (Рекомендуется)
```
run_pyotherside_test.bat
```
Или напрямую:
```
powershell -ExecutionPolicy Bypass -File "copy_pyotherside_test.ps1"
```

### Вариант 2: CMD
```
manual_copy_pyotherside_test.bat
```

### Вариант 3: Проверка состояния файлов
```
check_plugin_status.bat
```

## Что должно произойти после успешного копирования:

1. **Перезапустите Cellframe Wallet**
2. **Активируйте плагин Balance Checker**
3. **Должны увидеть:**
   - Заголовок: "PyOtherSide Import Test"
   - Зеленое сообщение: "PyOtherSide imported successfully!"
   - Синий текст: "Testing PyOtherSide import..."

## Если что-то не работает:

1. Запустите `check_plugin_status.bat` для диагностики
2. Убедитесь, что файл `plugin.json` содержит: `"main": "test_pyotherside_import.qml"`
3. Проверьте, что файл `test_pyotherside_import.qml` скопирован в системную папку

## Следующие шаги:
- Если увидите зелёное сообщение "PyOtherSide imported successfully!" - переходите к Stage 3
- Если увидите ошибку PyOtherSide - это означает, что модуль найден, но есть проблемы с интеграцией
- Тогда нужно будет настроить пути PyOtherSide в приложении 