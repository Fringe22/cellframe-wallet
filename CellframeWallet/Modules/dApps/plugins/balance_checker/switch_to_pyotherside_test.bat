@echo off
chcp 65001 >nul
echo ====================================
echo  Switch to PyOtherSide Test
echo ====================================
echo.

set SOURCE_DIR=C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker
set TARGET_DIR=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker

echo Copying PyOtherSide test file...
copy "%SOURCE_DIR%\test_pyotherside_import.qml" "%TARGET_DIR%\" /Y

echo Updating plugin.json to use PyOtherSide test...
echo {> "%TARGET_DIR%\plugin.json"
echo     "name": "Balance Checker",>> "%TARGET_DIR%\plugin.json"
echo     "version": "1.0.0",>> "%TARGET_DIR%\plugin.json"
echo     "description": "PyOtherSide Import Test",>> "%TARGET_DIR%\plugin.json"
echo     "author": "Cellframe Team",>> "%TARGET_DIR%\plugin.json"
echo     "main": "test_pyotherside_import.qml",>> "%TARGET_DIR%\plugin.json"
echo     "category": "wallet",>> "%TARGET_DIR%\plugin.json"
echo     "icon": "icon.png",>> "%TARGET_DIR%\plugin.json"
echo     "requires": ["pyotherside"]>> "%TARGET_DIR%\plugin.json"
echo }>> "%TARGET_DIR%\plugin.json"

echo.
echo [OK] Switched to PyOtherSide test mode
echo.
echo What you should see after restart:
echo - Green message: "PyOtherSide imported successfully!"
echo - Python version information
echo - Environment variables (PYTHONHOME, PYTHONPATH)
echo.
echo IMPORTANT: Restart Cellframe Wallet to see changes!
echo.
pause 