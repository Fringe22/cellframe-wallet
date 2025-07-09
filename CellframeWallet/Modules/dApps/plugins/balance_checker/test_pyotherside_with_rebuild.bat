@echo off
chcp 65001 > nul
echo Пересборка и тестирование PyOtherSide...
echo.

echo 1. Внесены изменения в DapGuiApplication.cpp:
echo    - Включена автоматическая настройка PyOtherSideConfig
echo    - Исправлена версия Python с python3.12 на python3.11
echo    - Добавлены пути для site-packages
echo.

echo 2. Теперь нужно:
echo    a) Перекомпилировать Cellframe Wallet
echo    b) Или запустить уже скомпилированную версию
echo.

echo 3. Проверка файлов плагина:
set PLUGIN_DIR=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker

if exist "%PLUGIN_DIR%\balance_checker.qml" (
    echo ✓ balance_checker.qml найден
    echo Первые строки файла:
    type "%PLUGIN_DIR%\balance_checker.qml" | findstr /n "." | head -5
) else (
    echo ✗ balance_checker.qml НЕ найден!
    echo Нужно скопировать тестовый файл...
    copy "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\test_pyotherside_import.qml" "%PLUGIN_DIR%\balance_checker.qml" /Y
)

echo.
echo 4. Следующие шаги:
echo    a) Если компилируете сами - пересоберите проект
echo    b) Если используете готовую версию - запустите:
echo       "C:\Program Files\Cellframe Wallet\Cellframe-Wallet.exe"
echo    c) Активируйте плагин Balance Checker
echo    d) Проверьте консольный вывод для сообщений PyOtherSide
echo.

echo 5. Что должно произойти:
echo    ✓ В логах: "Found Python installation at: C:/msys64/mingw64"
echo    ✓ В логах: "PyOtherSide configured"
echo    ✓ В плагине: "PyOtherSide Import Test"
echo    ✓ Зеленое сообщение: "PyOtherSide импортирован успешно!"
echo.

echo 6. Если есть ошибки:
echo    - Проверьте логи для сообщений PyOtherSideConfig
echo    - Убедитесь, что Python 3.11 установлен в MSYS2
echo    - Проверьте путь к PyOtherSide модулю
echo.

pause 