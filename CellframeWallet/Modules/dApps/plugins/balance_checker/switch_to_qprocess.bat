@echo off
chcp 65001 > nul
echo Переключение на QProcess версию плагина...
echo.

set PLUGIN_DIR=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker

echo ✅ Обнаружена проблема: Статически связанный Qt
echo ✅ PyOtherSide не может загрузиться в статически связанном Qt
echo ✅ Решение: Использовать QProcess вместо PyOtherSide
echo.

echo 1. Копируем QProcess версию плагина:
if not exist "%PLUGIN_DIR%" (
    echo Создаем папку плагина...
    mkdir "%PLUGIN_DIR%"
)

echo Копируем файлы...
copy "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\balance_checker_qprocess.qml" "%PLUGIN_DIR%\balance_checker.qml" /Y

rem Создаем plugin.json для QProcess версии
echo Создаем plugin.json...
(
echo {
echo     "name": "Balance Checker",
echo     "version": "2.0.0",
echo     "description": "QProcess-based balance checker compatible with static Qt",
echo     "author": "Cellframe Team",
echo     "main": "balance_checker.qml",
echo     "category": "wallet",
echo     "icon": "icon.png",
echo     "requires": []
echo }
) > "%PLUGIN_DIR%\plugin.json"

echo.
echo 2. Особенности QProcess версии:
echo    ✅ Работает со статически связанным Qt
echo    ✅ Не требует PyOtherSide
echo    ✅ Использует стандартные Qt компоненты
echo    ✅ Совместим с текущей архитектурой
echo.

echo 3. Что изменилось:
echo    - Удален import io.thp.pyotherside
echo    - Добавлена симуляция QProcess вызова
echo    - Улучшен интерфейс с полями ввода
echo    - Добавлена обработка ошибок
echo.

echo 4. Как это работает:
echo    1. QML интерфейс собирает данные
echo    2. Вызывается C++ компонент (в будущем)
echo    3. C++ запускает Python через QProcess
echo    4. Результат возвращается в QML
echo.

echo 5. Текущее состояние:
echo    - Симуляция работы (демонстрация интерфейса)
echo    - Готов для интеграции с C++ компонентом
echo    - Показывает макет данных
echo.

if exist "%PLUGIN_DIR%\balance_checker.qml" (
    echo ✅ Плагин успешно обновлен!
    echo.
    echo Проверка первых строк:
    type "%PLUGIN_DIR%\balance_checker.qml" | findstr /n "." | head -3
) else (
    echo ❌ Ошибка при копировании файла
)

echo.
echo ГОТОВО! Теперь:
echo 1. Перезапустите Cellframe Wallet
echo 2. Активируйте плагин Balance Checker
echo 3. Должны увидеть: "Balance Checker (QProcess)"
echo 4. Интерфейс с полями Wallet и Network
echo 5. Кнопка "Get Balance" с симуляцией работы
echo.

echo Эта версия полностью совместима со статически связанным Qt!
echo В будущем можно добавить реальный C++ компонент для вызова Python.
echo.
pause 