@echo off
chcp 65001 > nul
echo Исправляем PyOtherSide тест...
echo.

rem Переходим в папку с плагинами
cd /d "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker"

rem Проверяем, что мы в правильной папке
echo Текущая папка: %CD%
echo.

rem Показываем содержимое
echo Файлы в папке:
dir /B
echo.

rem Копируем тестовый файл
echo Копируем тестовый файл...
copy "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\test_pyotherside_import.qml" . /Y
echo.

rem Создаем новый plugin.json
echo Создаем plugin.json...
echo {> plugin.json
echo     "name": "Balance Checker",>> plugin.json
echo     "version": "1.0.0",>> plugin.json
echo     "description": "PyOtherSide Import Test",>> plugin.json
echo     "author": "Cellframe Team",>> plugin.json
echo     "main": "test_pyotherside_import.qml",>> plugin.json
echo     "category": "wallet",>> plugin.json
echo     "icon": "icon.png",>> plugin.json
echo     "requires": ["pyotherside"]>> plugin.json
echo }>> plugin.json
echo.

echo Готово! Содержимое plugin.json:
type plugin.json
echo.

echo Файлы после копирования:
dir /B
echo.

echo Перезапустите Cellframe Wallet для применения изменений!
pause 