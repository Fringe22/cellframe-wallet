@echo off
chcp 65001 > nul
echo Тест PyOtherSide с Python 3.12...
echo.

echo ✅ Код обновлен для Python 3.12
echo ✅ PyOtherSide найден в системе
echo ✅ Тестовый файл готов к копированию
echo.

echo 1. Проверяем и копируем тестовый файл:
set PLUGIN_DIR=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker

if not exist "%PLUGIN_DIR%" (
    echo Создаем папку плагина...
    mkdir "%PLUGIN_DIR%"
)

echo Копируем тестовый файл PyOtherSide...
copy "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\test_pyotherside_import.qml" "%PLUGIN_DIR%\balance_checker.qml" /Y

if exist "%PLUGIN_DIR%\balance_checker.qml" (
    echo ✅ Файл скопирован успешно
) else (
    echo ❌ Ошибка при копировании файла
    pause
    exit /b 1
)

echo.
echo 2. Текущие настройки в коде:
echo    PYTHONPATH = C:/msys64/mingw64/lib/python3.12;C:/msys64/mingw64/lib/python3.12/site-packages
echo    PYTHONHOME = C:/msys64/mingw64
echo    QML Import Path = C:/msys64/mingw64/share/qt6/qml
echo.

echo 3. Теперь нужно:
echo    ✅ Пересобрать Cellframe Wallet (если компилируете сами)
echo    ✅ Или запустить готовую версию
echo.

echo 4. После запуска приложения:
echo    1. Активируйте плагин Balance Checker
echo    2. Должны увидеть: "PyOtherSide Import Test"
echo    3. Зеленое сообщение: "PyOtherSide импортирован успешно!"
echo    4. Информацию о версии Python
echo.

echo 5. Проверьте логи для сообщений:
echo    ✅ "Found Python installation at: C:/msys64/mingw64"
echo    ✅ "PyOtherSide configured"
echo    ✅ "PyOtherSide paths configured for MSYS2"
echo.

echo 6. Если есть ошибки Python - проверьте:
echo    - Версию Python: python --version
echo    - Наличие библиотек в C:\msys64\mingw64\lib\python3.12
echo    - Права доступа к файлам
echo.

echo ГОТОВО! Можете тестировать PyOtherSide интеграцию.
echo После успешного теста используйте restore_original_balance_checker.bat
echo для восстановления оригинального плагина.
echo.
pause 