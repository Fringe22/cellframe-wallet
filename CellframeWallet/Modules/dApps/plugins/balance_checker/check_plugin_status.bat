@echo off
echo Checking plugin status...
echo.

set PLUGIN_DIR=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker

echo Plugin directory: %PLUGIN_DIR%
echo.

if exist "%PLUGIN_DIR%" (
    echo Directory exists!
    echo.
    echo Files in directory:
    dir "%PLUGIN_DIR%" /b
    echo.
    
    if exist "%PLUGIN_DIR%\plugin.json" (
        echo Contents of plugin.json:
        type "%PLUGIN_DIR%\plugin.json"
        echo.
    ) else (
        echo ERROR: plugin.json not found!
    )
    
    if exist "%PLUGIN_DIR%\test_pyotherside_import.qml" (
        echo test_pyotherside_import.qml exists!
    ) else (
        echo ERROR: test_pyotherside_import.qml not found!
    )
    
    if exist "%PLUGIN_DIR%\balance_checker.qml" (
        echo balance_checker.qml exists!
    ) else (
        echo balance_checker.qml not found
    )
    
) else (
    echo ERROR: Plugin directory does not exist!
)

echo.
pause 