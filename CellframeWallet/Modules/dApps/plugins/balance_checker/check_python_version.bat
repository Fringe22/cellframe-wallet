@echo off
chcp 65001 > nul
echo Проверка версии Python в MSYS2...
echo.

echo 1. Проверяем Python в MSYS2:
if exist "C:\msys64\mingw64\bin\python.exe" (
    echo ✓ Python найден: C:\msys64\mingw64\bin\python.exe
    echo.
    echo Версия Python:
    C:\msys64\mingw64\bin\python.exe --version
    echo.
    echo Путь к Python:
    C:\msys64\mingw64\bin\python.exe -c "import sys; print('Python executable:', sys.executable)"
    echo.
    echo Путь к библиотекам:
    C:\msys64\mingw64\bin\python.exe -c "import sys; print('Python paths:'); [print('  ', p) for p in sys.path]"
    echo.
) else (
    echo ✗ Python НЕ найден в C:\msys64\mingw64\bin\python.exe
    echo.
    echo Попробуйте установить:
    echo   pacman -S mingw-w64-x86_64-python
    echo.
)

echo 2. Проверяем папки библиотек Python:
echo.
if exist "C:\msys64\mingw64\lib\python3.11" (
    echo ✓ Python 3.11 библиотеки найдены
    dir "C:\msys64\mingw64\lib\python3.11" | findstr /i DIR
) else (
    echo ✗ Python 3.11 библиотеки НЕ найдены
)

if exist "C:\msys64\mingw64\lib\python3.12" (
    echo ✓ Python 3.12 библиотеки найдены
    dir "C:\msys64\mingw64\lib\python3.12" | findstr /i DIR
) else (
    echo ✗ Python 3.12 библиотеки НЕ найдены
)

echo.
echo 3. Проверяем site-packages:
echo.
if exist "C:\msys64\mingw64\lib\python3.11\site-packages" (
    echo ✓ site-packages 3.11 найдены
    echo Установленные пакеты:
    dir "C:\msys64\mingw64\lib\python3.11\site-packages" /B | findstr /v "__pycache__" | head -10
) else (
    echo ✗ site-packages 3.11 НЕ найдены
)

if exist "C:\msys64\mingw64\lib\python3.12\site-packages" (
    echo ✓ site-packages 3.12 найдены
    echo Установленные пакеты:
    dir "C:\msys64\mingw64\lib\python3.12\site-packages" /B | findstr /v "__pycache__" | head -10
) else (
    echo ✗ site-packages 3.12 НЕ найдены
)

echo.
echo 4. Рекомендации:
echo.
if exist "C:\msys64\mingw64\lib\python3.12" (
    echo Обнаружен Python 3.12 - нужно обновить код в DapGuiApplication.cpp:
    echo   Заменить python3.11 на python3.12
) else if exist "C:\msys64\mingw64\lib\python3.11" (
    echo ✓ Python 3.11 найден - код настроен правильно
) else (
    echo ✗ Python не найден - установите его:
    echo   pacman -S mingw-w64-x86_64-python
)

echo.
pause 