@echo off
chcp 65001 >nul
echo ====================================
echo  Deploy Test Files for Cellframe
echo ====================================
echo.

set SOURCE_DIR=C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker
set TARGET_DIR=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker

echo Checking folders...
if not exist "%TARGET_DIR%" (
    echo Creating folder: %TARGET_DIR%
    mkdir "%TARGET_DIR%"
)

echo.
echo Choose file to deploy:
echo 1. test_pyotherside.qml (without PyOtherSide)
echo 2. test_pyotherside_import.qml (with PyOtherSide)
echo 3. balance_checker.qml (main plugin)
echo 4. All files
echo.

set /p choice=Enter number (1-4): 

if "%choice%"=="1" (
    echo Copying test_pyotherside.qml...
    copy "%SOURCE_DIR%\test_pyotherside.qml" "%TARGET_DIR%\" /Y
    echo Updating plugin.json...
    echo {> "%TARGET_DIR%\plugin.json"
    echo     "name": "Balance Checker",>> "%TARGET_DIR%\plugin.json"
    echo     "version": "1.0.0",>> "%TARGET_DIR%\plugin.json"
    echo     "description": "Test without PyOtherSide",>> "%TARGET_DIR%\plugin.json"
    echo     "author": "Cellframe Team",>> "%TARGET_DIR%\plugin.json"
    echo     "main": "test_pyotherside.qml",>> "%TARGET_DIR%\plugin.json"
    echo     "category": "wallet",>> "%TARGET_DIR%\plugin.json"
    echo     "icon": "icon.png",>> "%TARGET_DIR%\plugin.json"
    echo     "requires": []>> "%TARGET_DIR%\plugin.json"
    echo }>> "%TARGET_DIR%\plugin.json"
    echo [OK] Test file without PyOtherSide deployed
) else if "%choice%"=="2" (
    echo Copying test_pyotherside_import.qml...
    copy "%SOURCE_DIR%\test_pyotherside_import.qml" "%TARGET_DIR%\" /Y
    echo Updating plugin.json...
    echo {> "%TARGET_DIR%\plugin.json"
    echo     "name": "Balance Checker",>> "%TARGET_DIR%\plugin.json"
    echo     "version": "1.0.0",>> "%TARGET_DIR%\plugin.json"
    echo     "description": "Test with PyOtherSide",>> "%TARGET_DIR%\plugin.json"
    echo     "author": "Cellframe Team",>> "%TARGET_DIR%\plugin.json"
    echo     "main": "test_pyotherside_import.qml",>> "%TARGET_DIR%\plugin.json"
    echo     "category": "wallet",>> "%TARGET_DIR%\plugin.json"
    echo     "icon": "icon.png",>> "%TARGET_DIR%\plugin.json"
    echo     "requires": ["pyotherside"]>> "%TARGET_DIR%\plugin.json"
    echo }>> "%TARGET_DIR%\plugin.json"
    echo [OK] Test file with PyOtherSide deployed
) else if "%choice%"=="3" (
    echo Copying balance_checker.qml...
    copy "%SOURCE_DIR%\balance_checker.qml" "%TARGET_DIR%\" /Y
    echo Updating plugin.json...
    echo {> "%TARGET_DIR%\plugin.json"
    echo     "name": "Balance Checker",>> "%TARGET_DIR%\plugin.json"
    echo     "version": "1.0.0",>> "%TARGET_DIR%\plugin.json"
    echo     "description": "Balance checker plugin",>> "%TARGET_DIR%\plugin.json"
    echo     "author": "Cellframe Team",>> "%TARGET_DIR%\plugin.json"
    echo     "main": "balance_checker.qml",>> "%TARGET_DIR%\plugin.json"
    echo     "category": "wallet",>> "%TARGET_DIR%\plugin.json"
    echo     "icon": "icon.png",>> "%TARGET_DIR%\plugin.json"
    echo     "requires": ["pyotherside"]>> "%TARGET_DIR%\plugin.json"
    echo }>> "%TARGET_DIR%\plugin.json"
    echo [OK] Main plugin deployed
) else if "%choice%"=="4" (
    echo Copying all files...
    copy "%SOURCE_DIR%\*.*" "%TARGET_DIR%\" /Y
    echo [OK] All files copied
) else (
    echo [ERROR] Invalid choice
    goto :end
)

echo.
echo Files copied to: %TARGET_DIR%
echo.
echo Folder contents:
dir "%TARGET_DIR%" /B

echo.
echo ====================================
echo  Deployment completed!
echo ====================================
echo.
echo Next steps:
echo 1. Restart Cellframe Wallet
echo 2. Check logs for errors
echo 3. Try to activate the plugin
echo.

:end
pause 