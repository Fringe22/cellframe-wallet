@echo off
echo Copying PyOtherSide test file manually...

REM Copy the test file
copy "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\test_pyotherside_import.qml" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\test_pyotherside_import.qml" /Y

REM Update plugin.json to use the test file
echo { > "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\plugin.json"
echo     "name": "Balance Checker", >> "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\plugin.json"
echo     "version": "1.0.0", >> "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\plugin.json"
echo     "description": "PyOtherSide Import Test", >> "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\plugin.json"
echo     "author": "Cellframe Team", >> "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\plugin.json"
echo     "main": "test_pyotherside_import.qml", >> "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\plugin.json"
echo     "category": "wallet", >> "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\plugin.json"
echo     "icon": "icon.png", >> "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\plugin.json"
echo     "requires": ["pyotherside"] >> "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\plugin.json"
echo } >> "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\plugin.json"

echo.
echo Files copied! Now restart Cellframe Wallet.
echo You should see PyOtherSide import test instead of the test mode message.
echo.
pause 