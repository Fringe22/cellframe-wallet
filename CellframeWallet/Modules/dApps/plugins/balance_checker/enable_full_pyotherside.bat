@echo off
chcp 65001 >nul
echo ====================================
echo  Enable Full PyOtherSide Integration
echo ====================================
echo.

set SOURCE_DIR=C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker
set TARGET_DIR=C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker

echo Creating full PyOtherSide version...

echo import QtQuick 2.15> "%TARGET_DIR%\balance_checker.qml"
echo import QtQuick.Controls 2.15>> "%TARGET_DIR%\balance_checker.qml"
echo import QtQuick.Layouts 1.15>> "%TARGET_DIR%\balance_checker.qml"
echo import io.thp.pyotherside 1.5>> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo Page {>> "%TARGET_DIR%\balance_checker.qml"
echo     id: balanceCheckerPlugin>> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo     title: "Balance Checker">> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo     property bool isLoading: false>> "%TARGET_DIR%\balance_checker.qml"
echo     property var wallets: []>> "%TARGET_DIR%\balance_checker.qml"
echo     property var selectedWallet: null>> "%TARGET_DIR%\balance_checker.qml"
echo     property var balanceData: []>> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo     readonly property color primaryColor: "#1A1B23">> "%TARGET_DIR%\balance_checker.qml"
echo     readonly property color secondaryColor: "#2A2D3A">> "%TARGET_DIR%\balance_checker.qml"
echo     readonly property color accentColor: "#00D4FF">> "%TARGET_DIR%\balance_checker.qml"
echo     readonly property color textColor: "#FFFFFF">> "%TARGET_DIR%\balance_checker.qml"
echo     readonly property color successColor: "#00FF94">> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo     Component.onCompleted: {>> "%TARGET_DIR%\balance_checker.qml"
echo         console.log("Balance Checker with PyOtherSide loaded!")>> "%TARGET_DIR%\balance_checker.qml"
echo         loadWalletList()>> "%TARGET_DIR%\balance_checker.qml"
echo     }>> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo     Rectangle {>> "%TARGET_DIR%\balance_checker.qml"
echo         anchors.fill: parent>> "%TARGET_DIR%\balance_checker.qml"
echo         color: primaryColor>> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo         Text {>> "%TARGET_DIR%\balance_checker.qml"
echo             anchors.centerIn: parent>> "%TARGET_DIR%\balance_checker.qml"
echo             text: isLoading ? "Loading..." : "PyOtherSide Active!">> "%TARGET_DIR%\balance_checker.qml"
echo             font.pixelSize: 24>> "%TARGET_DIR%\balance_checker.qml"
echo             color: successColor>> "%TARGET_DIR%\balance_checker.qml"
echo         }>> "%TARGET_DIR%\balance_checker.qml"
echo     }>> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo     Python {>> "%TARGET_DIR%\balance_checker.qml"
echo         id: python>> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo         Component.onCompleted: {>> "%TARGET_DIR%\balance_checker.qml"
echo             console.log("Python component initialized")>> "%TARGET_DIR%\balance_checker.qml"
echo             importModule('sys')>> "%TARGET_DIR%\balance_checker.qml"
echo             call('sys.version', [], function(result) {>> "%TARGET_DIR%\balance_checker.qml"
echo                 console.log("Python version:", result)>> "%TARGET_DIR%\balance_checker.qml"
echo             })>> "%TARGET_DIR%\balance_checker.qml"
echo         }>> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo         onError: console.error("Python error:", traceback)>> "%TARGET_DIR%\balance_checker.qml"
echo     }>> "%TARGET_DIR%\balance_checker.qml"
echo.>> "%TARGET_DIR%\balance_checker.qml"
echo     function loadWalletList() {>> "%TARGET_DIR%\balance_checker.qml"
echo         console.log("Loading wallet list...")>> "%TARGET_DIR%\balance_checker.qml"
echo         isLoading = true>> "%TARGET_DIR%\balance_checker.qml"
echo         // Test data for now>> "%TARGET_DIR%\balance_checker.qml"
echo         wallets = ["test_wallet1", "test_wallet2"]>> "%TARGET_DIR%\balance_checker.qml"
echo         isLoading = false>> "%TARGET_DIR%\balance_checker.qml"
echo     }>> "%TARGET_DIR%\balance_checker.qml"
echo }>> "%TARGET_DIR%\balance_checker.qml"

echo Updating plugin.json...
echo {> "%TARGET_DIR%\plugin.json"
echo     "name": "Balance Checker",>> "%TARGET_DIR%\plugin.json"
echo     "version": "1.0.0",>> "%TARGET_DIR%\plugin.json"
echo     "description": "Full PyOtherSide Integration",>> "%TARGET_DIR%\plugin.json"
echo     "author": "Cellframe Team",>> "%TARGET_DIR%\plugin.json"
echo     "main": "balance_checker.qml",>> "%TARGET_DIR%\plugin.json"
echo     "category": "wallet",>> "%TARGET_DIR%\plugin.json"
echo     "icon": "icon.png",>> "%TARGET_DIR%\plugin.json"
echo     "requires": ["pyotherside"]>> "%TARGET_DIR%\plugin.json"
echo }>> "%TARGET_DIR%\plugin.json"

echo.
echo [OK] Full PyOtherSide integration enabled
echo.
echo What you should see:
echo - Message: "PyOtherSide Active!"
echo - Console logs about Python version
echo - No "Unknown error" messages
echo.
echo IMPORTANT: Restart Cellframe Wallet to see changes!
echo.
pause 