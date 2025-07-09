@echo off
title Быстрое развертывание плагинов

echo Создание системной папки...
md "C:\Users\Public\Documents\Cellframe-Wallet\dapps" 2>nul

echo Копирование файлов balance_checker...
xcopy "balance_checker\*" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\" /E /I /Y

echo Копирование файлов token_viewer...
xcopy "token_viewer\*" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer\" /E /I /Y

echo Копирование файлов transaction_history...
xcopy "transaction_history\*" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history\" /E /I /Y

echo.
echo Проверка результата:
dir "C:\Users\Public\Documents\Cellframe-Wallet\dapps"

echo.
echo Готово! Плагины скопированы.
echo Перезапустите Cellframe Wallet.
pause 