@echo off
chcp 65001 > nul
echo Настраиваем пути PyOtherSide для Cellframe Wallet...
echo.

rem Основные пути для PyOtherSide
set MSYS2_QML_PATH=C:\msys64\mingw64\share\qt6\qml
set QT_QML_PATH=C:\Qt\6.5.0\mingw_64\qml
set QT_QML_PATH2=C:\Qt\6.4.0\mingw_64\qml

echo 1. Проверяем наличие PyOtherSide...
echo.

set PYOTHERSIDE_FOUND=0

if exist "%MSYS2_QML_PATH%\io\thp\pyotherside" (
    echo ✓ PyOtherSide найден в MSYS2: %MSYS2_QML_PATH%\io\thp\pyotherside
    set PYOTHERSIDE_PATH=%MSYS2_QML_PATH%
    set PYOTHERSIDE_FOUND=1
) else if exist "%QT_QML_PATH%\io\thp\pyotherside" (
    echo ✓ PyOtherSide найден в Qt: %QT_QML_PATH%\io\thp\pyotherside
    set PYOTHERSIDE_PATH=%QT_QML_PATH%
    set PYOTHERSIDE_FOUND=1
) else if exist "%QT_QML_PATH2%\io\thp\pyotherside" (
    echo ✓ PyOtherSide найден в Qt: %QT_QML_PATH2%\io\thp\pyotherside
    set PYOTHERSIDE_PATH=%QT_QML_PATH2%
    set PYOTHERSIDE_FOUND=1
) else (
    echo ✗ PyOtherSide не найден ни в одном из стандартных путей!
    echo.
    echo Нужно установить PyOtherSide:
    echo   MSYS2: pacman -S mingw-w64-x86_64-python-pyotherside
    echo   Или скачать с: https://github.com/thp/pyotherside/releases
    echo.
    pause
    exit /b 1
)

echo.
echo 2. Настраиваем переменные окружения...
echo.

rem Настройка переменных окружения для текущей сессии
set QML2_IMPORT_PATH=%PYOTHERSIDE_PATH%
set QT_QML_IMPORT_PATH=%PYOTHERSIDE_PATH%

echo QML2_IMPORT_PATH = %QML2_IMPORT_PATH%
echo QT_QML_IMPORT_PATH = %QT_QML_IMPORT_PATH%

echo.
echo 3. Создаем скрипт запуска Cellframe Wallet с PyOtherSide...
echo.

rem Создаем скрипт запуска
echo @echo off > launch_cellframe_with_pyotherside.bat
echo chcp 65001 ^> nul >> launch_cellframe_with_pyotherside.bat
echo echo Запуск Cellframe Wallet с PyOtherSide поддержкой... >> launch_cellframe_with_pyotherside.bat
echo echo. >> launch_cellframe_with_pyotherside.bat
echo. >> launch_cellframe_with_pyotherside.bat
echo rem Настройка путей PyOtherSide >> launch_cellframe_with_pyotherside.bat
echo set QML2_IMPORT_PATH=%PYOTHERSIDE_PATH% >> launch_cellframe_with_pyotherside.bat
echo set QT_QML_IMPORT_PATH=%PYOTHERSIDE_PATH% >> launch_cellframe_with_pyotherside.bat
echo set PYTHONHOME=C:\msys64\mingw64 >> launch_cellframe_with_pyotherside.bat
echo set PYTHONPATH=C:\msys64\mingw64\lib\python3.11;C:\msys64\mingw64\lib\python3.11\site-packages >> launch_cellframe_with_pyotherside.bat
echo. >> launch_cellframe_with_pyotherside.bat
echo echo Переменные окружения: >> launch_cellframe_with_pyotherside.bat
echo echo QML2_IMPORT_PATH = %%QML2_IMPORT_PATH%% >> launch_cellframe_with_pyotherside.bat
echo echo QT_QML_IMPORT_PATH = %%QT_QML_IMPORT_PATH%% >> launch_cellframe_with_pyotherside.bat
echo echo PYTHONHOME = %%PYTHONHOME%% >> launch_cellframe_with_pyotherside.bat
echo echo PYTHONPATH = %%PYTHONPATH%% >> launch_cellframe_with_pyotherside.bat
echo echo. >> launch_cellframe_with_pyotherside.bat
echo. >> launch_cellframe_with_pyotherside.bat
echo rem Поиск и запуск Cellframe Wallet >> launch_cellframe_with_pyotherside.bat
echo if exist "C:\Program Files\Cellframe Wallet\Cellframe-Wallet.exe" ( >> launch_cellframe_with_pyotherside.bat
echo     echo Запуск из Program Files... >> launch_cellframe_with_pyotherside.bat
echo     start "" "C:\Program Files\Cellframe Wallet\Cellframe-Wallet.exe" >> launch_cellframe_with_pyotherside.bat
echo ^) else if exist "C:\Users\%%USERNAME%%\AppData\Local\Cellframe Wallet\Cellframe-Wallet.exe" ( >> launch_cellframe_with_pyotherside.bat
echo     echo Запуск из AppData... >> launch_cellframe_with_pyotherside.bat
echo     start "" "C:\Users\%%USERNAME%%\AppData\Local\Cellframe Wallet\Cellframe-Wallet.exe" >> launch_cellframe_with_pyotherside.bat
echo ^) else ( >> launch_cellframe_with_pyotherside.bat
echo     echo Cellframe Wallet не найден в стандартных путях! >> launch_cellframe_with_pyotherside.bat
echo     echo Укажите путь к Cellframe-Wallet.exe >> launch_cellframe_with_pyotherside.bat
echo ^) >> launch_cellframe_with_pyotherside.bat

echo ✓ Создан скрипт: launch_cellframe_with_pyotherside.bat
echo.

echo ГОТОВО!
echo.
echo Следующие шаги:
echo 1. Запустите: launch_cellframe_with_pyotherside.bat
echo 2. Активируйте плагин Balance Checker
echo 3. Если все работает - увидите PyOtherSide Import Test
echo 4. Если ошибка - сообщите подробности

echo.
pause 