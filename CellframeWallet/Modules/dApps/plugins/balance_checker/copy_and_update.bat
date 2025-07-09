@echo off
chcp 65001 > nul
echo Копируем и обновляем PyOtherSide тест...
echo.

set SOURCE_DIR=%~dp0
set TARGET_DIR=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker

echo Исходная папка: %SOURCE_DIR%
echo Целевая папка: %TARGET_DIR%
echo.

rem Создаем целевую папку если её нет
if not exist "%TARGET_DIR%" (
    mkdir "%TARGET_DIR%"
    echo Создана папка: %TARGET_DIR%
)

rem Копируем файлы
echo Копируем файлы...
copy "%SOURCE_DIR%test_pyotherside_import.qml" "%TARGET_DIR%\" /Y
copy "%SOURCE_DIR%icon.png" "%TARGET_DIR%\" /Y 2>nul
echo.

rem Создаем plugin.json с правильными настройками
echo Создаем plugin.json...
(
echo {
echo     "name": "Balance Checker",
echo     "version": "1.0.0",
echo     "description": "PyOtherSide Import Test",
echo     "author": "Cellframe Team",
echo     "main": "test_pyotherside_import.qml",
echo     "category": "wallet",
echo     "icon": "icon.png",
echo     "requires": ["pyotherside"]
echo }
) > "%TARGET_DIR%\plugin.json"

echo.
echo Содержимое plugin.json:
type "%TARGET_DIR%\plugin.json"
echo.

echo Файлы в целевой папке:
dir "%TARGET_DIR%" /B
echo.

echo ГОТОВО! Теперь:
echo 1. Перезапустите Cellframe Wallet
echo 2. Активируйте плагин Balance Checker
echo 3. Должны увидеть "PyOtherSide Import Test"
echo.
pause 