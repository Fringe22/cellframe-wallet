@echo off
echo Создание системной папки для плагинов...
mkdir "C:\Users\Public\Documents\Cellframe-Wallet\dapps" 2>nul

echo Копирование плагинов...
xcopy "balance_checker" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\" /E /I /Y
xcopy "token_viewer" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer\" /E /I /Y
xcopy "transaction_history" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history\" /E /I /Y

echo Проверка результата...
dir "C:\Users\Public\Documents\Cellframe-Wallet\dapps"

echo Готово! Плагины скопированы.
pause 