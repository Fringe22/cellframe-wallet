@echo off
echo ====================================
echo  Развертывание тестовых файлов
echo ====================================
echo.

set SOURCE_DIR=C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker
set TARGET_DIR=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker

echo Проверка папок...
if not exist "%TARGET_DIR%" (
    echo Создание папки: %TARGET_DIR%
    mkdir "%TARGET_DIR%"
)

echo.
echo Выберите файл для развертывания:
echo 1. test_pyotherside.qml (без PyOtherSide)
echo 2. test_pyotherside_import.qml (с PyOtherSide)
echo 3. balance_checker.qml (основной плагин)
echo 4. Все файлы
echo.

set /p choice=Введите номер (1-4): 

if "%choice%"=="1" (
    echo Копирование test_pyotherside.qml...
    copy "%SOURCE_DIR%\test_pyotherside.qml" "%TARGET_DIR%\" /Y
    echo Обновление plugin.json...
    echo {> "%TARGET_DIR%\plugin.json"
    echo     "name": "Balance Checker",>> "%TARGET_DIR%\plugin.json"
    echo     "version": "1.0.0",>> "%TARGET_DIR%\plugin.json"
    echo     "description": "Тест без PyOtherSide",>> "%TARGET_DIR%\plugin.json"
    echo     "author": "Cellframe Team",>> "%TARGET_DIR%\plugin.json"
    echo     "main": "test_pyotherside.qml",>> "%TARGET_DIR%\plugin.json"
    echo     "category": "wallet",>> "%TARGET_DIR%\plugin.json"
    echo     "icon": "icon.png",>> "%TARGET_DIR%\plugin.json"
    echo     "requires": []>> "%TARGET_DIR%\plugin.json"
    echo }>> "%TARGET_DIR%\plugin.json"
    echo ✅ Файл для тестирования без PyOtherSide развернут
) else if "%choice%"=="2" (
    echo Копирование test_pyotherside_import.qml...
    copy "%SOURCE_DIR%\test_pyotherside_import.qml" "%TARGET_DIR%\" /Y
    echo Обновление plugin.json...
    echo {> "%TARGET_DIR%\plugin.json"
    echo     "name": "Balance Checker",>> "%TARGET_DIR%\plugin.json"
    echo     "version": "1.0.0",>> "%TARGET_DIR%\plugin.json"
    echo     "description": "Тест с PyOtherSide",>> "%TARGET_DIR%\plugin.json"
    echo     "author": "Cellframe Team",>> "%TARGET_DIR%\plugin.json"
    echo     "main": "test_pyotherside_import.qml",>> "%TARGET_DIR%\plugin.json"
    echo     "category": "wallet",>> "%TARGET_DIR%\plugin.json"
    echo     "icon": "icon.png",>> "%TARGET_DIR%\plugin.json"
    echo     "requires": ["pyotherside"]>> "%TARGET_DIR%\plugin.json"
    echo }>> "%TARGET_DIR%\plugin.json"
    echo ✅ Файл для тестирования с PyOtherSide развернут
) else if "%choice%"=="3" (
    echo Копирование balance_checker.qml...
    copy "%SOURCE_DIR%\balance_checker.qml" "%TARGET_DIR%\" /Y
    echo Обновление plugin.json...
    echo {> "%TARGET_DIR%\plugin.json"
    echo     "name": "Balance Checker",>> "%TARGET_DIR%\plugin.json"
    echo     "version": "1.0.0",>> "%TARGET_DIR%\plugin.json"
    echo     "description": "Проверка балансов кошельков",>> "%TARGET_DIR%\plugin.json"
    echo     "author": "Cellframe Team",>> "%TARGET_DIR%\plugin.json"
    echo     "main": "balance_checker.qml",>> "%TARGET_DIR%\plugin.json"
    echo     "category": "wallet",>> "%TARGET_DIR%\plugin.json"
    echo     "icon": "icon.png",>> "%TARGET_DIR%\plugin.json"
    echo     "requires": ["pyotherside"]>> "%TARGET_DIR%\plugin.json"
    echo }>> "%TARGET_DIR%\plugin.json"
    echo ✅ Основной плагин развернут
) else if "%choice%"=="4" (
    echo Копирование всех файлов...
    copy "%SOURCE_DIR%\*.*" "%TARGET_DIR%\" /Y
    echo ✅ Все файлы скопированы
) else (
    echo ❌ Неверный выбор
    goto :end
)

echo.
echo Файлы скопированы в: %TARGET_DIR%
echo.
echo Содержимое папки:
dir "%TARGET_DIR%" /B

echo.
echo ====================================
echo  Развертывание завершено!
echo ====================================
echo.
echo Следующие шаги:
echo 1. Перезапустите Cellframe Wallet
echo 2. Проверьте логи на наличие ошибок
echo 3. Попробуйте активировать плагин
echo.

:end
pause 