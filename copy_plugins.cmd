@echo off
echo Копирование плагинов в системную папку...

md "C:\Users\Public\Documents\Cellframe-Wallet\dapps" 2>nul

robocopy "CellframeWallet\Modules\dApps\plugins\balance_checker" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker" /E /PURGE
robocopy "CellframeWallet\Modules\dApps\plugins\token_viewer" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer" /E /PURGE
robocopy "CellframeWallet\Modules\dApps\plugins\transaction_history" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history" /E /PURGE

echo Готово! 