@echo off
echo Создание архивов плагинов Cellframe Wallet...
echo.

echo Создание архива Balance Checker...
powershell -Command "Compress-Archive -Path balance_checker -DestinationPath balance_checker.zip -Force"
if %errorlevel% equ 0 (
    echo ✓ balance_checker.zip создан успешно
) else (
    echo ✗ Ошибка создания balance_checker.zip
)

echo.
echo Создание архива Token Viewer...
powershell -Command "Compress-Archive -Path token_viewer -DestinationPath token_viewer.zip -Force"
if %errorlevel% equ 0 (
    echo ✓ token_viewer.zip создан успешно
) else (
    echo ✗ Ошибка создания token_viewer.zip
)

echo.
echo Создание архива Transaction History...
powershell -Command "Compress-Archive -Path transaction_history -DestinationPath transaction_history.zip -Force"
if %errorlevel% equ 0 (
    echo ✓ transaction_history.zip создан успешно
) else (
    echo ✗ Ошибка создания transaction_history.zip
)

echo.
echo Создание архивов завершено!
echo.
echo Созданные файлы:
dir *.zip
echo.
pause 