@echo off
chcp 65001 > nul
echo Проверяем PyOtherSide в системе...
echo.

echo 1. Проверяем пути Qt6 QML модулей:
echo.

set QT_QML_PATHS=C:\msys64\mingw64\share\qt6\qml;C:\Qt\6.5.0\mingw_64\qml;C:\Qt\6.4.0\mingw_64\qml;C:\Qt\Tools\QtCreator\bin\qml

for %%p in (%QT_QML_PATHS%) do (
    if exist "%%p" (
        echo ✓ Найдена папка QML: %%p
        if exist "%%p\io\thp\pyotherside" (
            echo   ✓ PyOtherSide найден: %%p\io\thp\pyotherside
            dir "%%p\io\thp\pyotherside" /B
        ) else (
            echo   ✗ PyOtherSide НЕ найден в: %%p\io\thp\pyotherside
        )
        echo.
    ) else (
        echo ✗ Папка не найдена: %%p
    )
)

echo.
echo 2. Проверяем переменные окружения:
echo.

echo QML2_IMPORT_PATH = %QML2_IMPORT_PATH%
echo QT_QML_IMPORT_PATH = %QT_QML_IMPORT_PATH%
echo PATH (связанные с Qt):
echo %PATH% | findstr /i qt

echo.
echo 3. Проверяем процессы Qt:
echo.
tasklist | findstr /i qt

echo.
echo 4. Проверяем установленные версии Qt:
echo.
if exist "C:\Qt" (
    echo Qt папки:
    dir "C:\Qt" /B /AD
)

if exist "C:\msys64\mingw64\bin" (
    echo MSYS2 Qt версия:
    if exist "C:\msys64\mingw64\bin\qmake.exe" (
        C:\msys64\mingw64\bin\qmake.exe --version
    )
)

echo.
pause 