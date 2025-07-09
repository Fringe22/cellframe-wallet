@echo off
echo Развертывание плагинов...

md "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker" 2>nul
md "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer" 2>nul
md "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history" 2>nul

copy "CellframeWallet\Modules\dApps\plugins\balance_checker\plugin.json" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\"
copy "CellframeWallet\Modules\dApps\plugins\balance_checker\balance_checker.qml" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\"
copy "CellframeWallet\Modules\dApps\plugins\balance_checker\README.md" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\"

copy "CellframeWallet\Modules\dApps\plugins\token_viewer\plugin.json" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer\"
copy "CellframeWallet\Modules\dApps\plugins\token_viewer\token_viewer.qml" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer\"
copy "CellframeWallet\Modules\dApps\plugins\token_viewer\README.md" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer\"

copy "CellframeWallet\Modules\dApps\plugins\transaction_history\plugin.json" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history\"
copy "CellframeWallet\Modules\dApps\plugins\transaction_history\transaction_history.qml" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history\"
copy "CellframeWallet\Modules\dApps\plugins\transaction_history\README.md" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history\"

echo Готово! 