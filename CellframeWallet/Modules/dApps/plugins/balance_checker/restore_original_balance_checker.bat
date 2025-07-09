@echo off
chcp 65001 > nul
echo Восстанавливаем оригинальный balance_checker.qml...
echo.

set SOURCE_FILE=C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\balance_checker.qml
set TARGET_FILE=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\balance_checker.qml

echo Исходный файл: %SOURCE_FILE%
echo Целевой файл: %TARGET_FILE%
echo.

if exist "%SOURCE_FILE%" (
    echo ✓ Исходный файл найден
    
    rem Копируем оригинальный файл обратно
    copy "%SOURCE_FILE%" "%TARGET_FILE%" /Y
    
    if exist "%TARGET_FILE%" (
        echo ✓ Оригинальный файл восстановлен!
        echo.
        echo Теперь balance_checker.qml содержит оригинальный код
        echo.
        
        echo ГОТОВО! Теперь:
        echo 1. Перезапустите Cellframe Wallet
        echo 2. Активируйте плагин Balance Checker
        echo 3. Должны увидеть оригинальный интерфейс Balance Checker
        
    ) else (
        echo ✗ Ошибка при восстановлении файла!
    )
    
) else (
    echo ✗ Исходный файл не найден: %SOURCE_FILE%
)

echo.
pause 