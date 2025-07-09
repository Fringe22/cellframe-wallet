@echo off
echo Развертывание плагинов Cellframe Wallet...
echo.

REM Создаем системную папку
echo Создание системной папки...
mkdir "C:\Users\Public\Documents\Cellframe-Wallet\dapps" 2>nul

REM Копируем плагины
echo Копирование balance_checker...
xcopy "CellframeWallet\Modules\dApps\plugins\balance_checker" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\" /E /I /Y

echo Копирование token_viewer...
xcopy "CellframeWallet\Modules\dApps\plugins\token_viewer" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer\" /E /I /Y

echo Копирование transaction_history...
xcopy "CellframeWallet\Modules\dApps\plugins\transaction_history" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history\" /E /I /Y

echo.
echo Проверка результата...
dir "C:\Users\Public\Documents\Cellframe-Wallet\dapps"

echo.
echo Готово! Плагины скопированы в системную папку.
echo Перезапустите Cellframe Wallet для применения изменений.
pause 