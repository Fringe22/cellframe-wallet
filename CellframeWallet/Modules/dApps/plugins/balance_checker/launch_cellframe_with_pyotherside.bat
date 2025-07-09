@echo off
chcp 65001 > nul
echo Запуск Cellframe Wallet с PyOtherSide поддержкой...
echo.

rem Настройка путей PyOtherSide
set QML2_IMPORT_PATH=C:\msys64\mingw64\share\qt6\qml
set QT_QML_IMPORT_PATH=C:\msys64\mingw64\share\qt6\qml
set PYTHONHOME=C:\msys64\mingw64
set PYTHONPATH=C:\msys64\mingw64\lib\python3.12;C:\msys64\mingw64\lib\python3.12\site-packages

echo Переменные окружения:
echo QML2_IMPORT_PATH = %QML2_IMPORT_PATH%
echo QT_QML_IMPORT_PATH = %QT_QML_IMPORT_PATH%
echo PYTHONHOME = %PYTHONHOME%
echo PYTHONPATH = %PYTHONPATH%
echo.

rem Поиск и запуск Cellframe Wallet
if exist "C:\Program Files\Cellframe Wallet\Cellframe-Wallet.exe" (
    echo Запуск из Program Files...
    start "" "C:\Program Files\Cellframe Wallet\Cellframe-Wallet.exe"
) else if exist "C:\Users\%USERNAME%\AppData\Local\Cellframe Wallet\Cellframe-Wallet.exe" (
    echo Запуск из AppData...
    start "" "C:\Users\%USERNAME%\AppData\Local\Cellframe Wallet\Cellframe-Wallet.exe"
) else (
    echo Cellframe Wallet не найден в стандартных путях!
    echo Укажите путь к Cellframe-Wallet.exe
)

echo.
echo Cellframe Wallet запущен с PyOtherSide поддержкой!
echo Теперь активируйте плагин Balance Checker и проверьте результат.
pause 