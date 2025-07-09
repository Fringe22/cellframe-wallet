@echo off
chcp 65001 > nul
echo Заменяем balance_checker.qml на PyOtherSide тест...
echo.

set SOURCE_FILE=C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\test_pyotherside_import.qml
set TARGET_FILE=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\balance_checker.qml

echo Исходный файл: %SOURCE_FILE%
echo Целевой файл: %TARGET_FILE%
echo.

if exist "%SOURCE_FILE%" (
    echo ✓ Исходный файл найден
    
    rem Копируем тестовый файл как balance_checker.qml
    copy "%SOURCE_FILE%" "%TARGET_FILE%" /Y
    
    if exist "%TARGET_FILE%" (
        echo ✓ Файл успешно скопирован!
        echo.
        echo Теперь balance_checker.qml содержит PyOtherSide тест
        echo.
        
        rem Показываем первые несколько строк для проверки
        echo Первые строки нового balance_checker.qml:
        echo ----------------------------------------
        type "%TARGET_FILE%" | findstr /n "." | head -10
        echo ----------------------------------------
        echo.
        
        echo ГОТОВО! Теперь:
        echo 1. Перезапустите Cellframe Wallet
        echo 2. Активируйте плагин Balance Checker
        echo 3. Должны увидеть "PyOtherSide Import Test"
        echo 4. Зеленое сообщение если PyOtherSide работает
        echo 5. Или ошибку PyOtherSide если есть проблемы с настройкой
        
    ) else (
        echo ✗ Ошибка при копировании файла!
    )
    
) else (
    echo ✗ Исходный файл не найден: %SOURCE_FILE%
)

echo.
pause 