@echo off
chcp 65001 > nul
echo Установка PyOtherSide в MSYS2...
echo.

echo Проверяем наличие MSYS2...
if not exist "C:\msys64\msys2.exe" (
    echo ✗ MSYS2 не найден в C:\msys64\
    echo Установите MSYS2 с: https://www.msys2.org/
    pause
    exit /b 1
)

echo ✓ MSYS2 найден
echo.

echo Запускаем установку PyOtherSide...
echo.
echo Выполняем команды:
echo   pacman -Sy
echo   pacman -S mingw-w64-x86_64-python-pyotherside --noconfirm
echo.

rem Запускаем MSYS2 с командами установки
C:\msys64\msys2.exe -c "pacman -Sy && pacman -S mingw-w64-x86_64-python-pyotherside --noconfirm"

echo.
echo Проверяем результат установки...
if exist "C:\msys64\mingw64\share\qt6\qml\io\thp\pyotherside" (
    echo ✓ PyOtherSide успешно установлен!
    echo Найдено в: C:\msys64\mingw64\share\qt6\qml\io\thp\pyotherside
    echo.
    dir "C:\msys64\mingw64\share\qt6\qml\io\thp\pyotherside" /B
) else (
    echo ✗ PyOtherSide не найден после установки
    echo.
    echo Попробуйте установить вручную:
    echo 1. Откройте MSYS2 терминал
    echo 2. Выполните: pacman -S mingw-w64-x86_64-python-pyotherside
    echo 3. Перезапустите этот скрипт
)

echo.
echo После успешной установки запустите:
echo   setup_pyotherside_paths.bat
echo.
pause 