@echo off
chcp 65001 > nul
echo Проверяем файлы плагина...
echo.

set TARGET_DIR=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker

echo Папка плагина: %TARGET_DIR%
echo.

if exist "%TARGET_DIR%" (
    echo ✓ Папка существует
    echo.
    
    echo Файлы в папке:
    dir "%TARGET_DIR%" /B
    echo.
    
    if exist "%TARGET_DIR%\plugin.json" (
        echo ✓ plugin.json найден
        echo.
        echo Содержимое plugin.json:
        type "%TARGET_DIR%\plugin.json"
        echo.
    ) else (
        echo ✗ plugin.json НЕ найден!
    )
    
    if exist "%TARGET_DIR%\test_pyotherside_import.qml" (
        echo ✓ test_pyotherside_import.qml найден
    ) else (
        echo ✗ test_pyotherside_import.qml НЕ найден!
    )
    
    if exist "%TARGET_DIR%\balance_checker.qml" (
        echo ✓ balance_checker.qml найден
    ) else (
        echo ✗ balance_checker.qml НЕ найден
    )
    
) else (
    echo ✗ Папка НЕ существует!
    echo Создать папку? (y/n)
    set /p choice=
    if /i "%choice%"=="y" (
        mkdir "%TARGET_DIR%"
        echo Папка создана!
    )
)

echo.
pause 