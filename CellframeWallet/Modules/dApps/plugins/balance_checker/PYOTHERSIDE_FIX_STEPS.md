# Исправление проблемы с PyOtherSide

## Проблема
Ошибка на строке 3 в `balance_checker.qml` при попытке импортировать PyOtherSide:
```
Unknown error at line 3: import io.thp.pyotherside 1.5
```

## Решение (по шагам)

### Шаг 1: Проверка системы
```
check_pyotherside_system.bat
```
Это покажет, где находится PyOtherSide и какие пути настроены.

### Шаг 2: Установка PyOtherSide (если не найден)
```
install_pyotherside_msys2.bat
```
Автоматически установит PyOtherSide в MSYS2.

### Шаг 3: Настройка путей
```
setup_pyotherside_paths.bat
```
Создаст специальный скрипт запуска с правильными путями.

### Шаг 4: Запуск Cellframe Wallet
```
launch_cellframe_with_pyotherside.bat
```
Запустит Cellframe Wallet с настроенными путями PyOtherSide.

### Шаг 5: Тестирование
1. Активируйте плагин Balance Checker
2. Должны увидеть: "PyOtherSide Import Test"
3. Зеленые сообщения о успешной работе PyOtherSide

## Ожидаемый результат

### Успех ✅
- Заголовок: "PyOtherSide Import Test"
- Зеленое сообщение: "PyOtherSide импортирован успешно!"
- Зеленое сообщение: "Python готов к работе"
- Информация о версии Python

### Если есть проблемы ❌
- Конкретные ошибки PyOtherSide в логах
- Сообщения об ошибках Python
- Проблемы с путями или переменными окружения

## Восстановление оригинального плагина
После тестирования:
```
restore_original_balance_checker.bat
```
Вернет оригинальный код Balance Checker.

## Альтернативные пути установки PyOtherSide

### MSYS2 (рекомендуется)
```bash
pacman -S mingw-w64-x86_64-python-pyotherside
```

### Ручная установка
1. Скачать с: https://github.com/thp/pyotherside/releases
2. Скопировать в папку QML модулей Qt
3. Настроить переменные окружения

## Диагностика проблем

### Если PyOtherSide не найден
- Проверить установку MSYS2
- Проверить пути Qt6 QML модулей
- Установить вручную через pacman

### Если PyOtherSide найден, но не работает
- Проверить версию Python
- Настроить PYTHONHOME и PYTHONPATH
- Проверить совместимость с Qt6

### Если Python не работает
- Проверить установку Python в MSYS2
- Настроить переменные окружения Python
- Проверить версию PyOtherSide 