# PowerShell script to copy PyOtherSide test file

Write-Host "Copying PyOtherSide test file..." -ForegroundColor Green

$SOURCE_FILE = "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\test_pyotherside_import.qml"
$TARGET_DIR = "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker"
$TARGET_FILE = "$TARGET_DIR\test_pyotherside_import.qml"
$PLUGIN_JSON = "$TARGET_DIR\plugin.json"

# Create target directory if it doesn't exist
if (!(Test-Path $TARGET_DIR)) {
    New-Item -ItemType Directory -Path $TARGET_DIR -Force
    Write-Host "Created directory: $TARGET_DIR" -ForegroundColor Cyan
}

# Copy the test file
if (Test-Path $SOURCE_FILE) {
    Copy-Item -Path $SOURCE_FILE -Destination $TARGET_FILE -Force
    Write-Host "Copied: test_pyotherside_import.qml" -ForegroundColor Green
} else {
    Write-Host "ERROR: Source file not found: $SOURCE_FILE" -ForegroundColor Red
    exit 1
}

# Create new plugin.json
$pluginConfig = @{
    name = "Balance Checker"
    version = "1.0.0"
    description = "PyOtherSide Import Test"
    author = "Cellframe Team"
    main = "test_pyotherside_import.qml"
    category = "wallet"
    icon = "icon.png"
    requires = @("pyotherside")
}

$pluginConfig | ConvertTo-Json -Depth 10 | Out-File -FilePath $PLUGIN_JSON -Encoding UTF8
Write-Host "Updated: plugin.json" -ForegroundColor Green

Write-Host ""
Write-Host "SUCCESS: Files copied successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Restart Cellframe Wallet" -ForegroundColor White
Write-Host "2. Activate Balance Checker plugin" -ForegroundColor White
Write-Host "3. Look for: 'PyOtherSide Import Test' title" -ForegroundColor White
Write-Host "4. Should see green message: 'PyOtherSide imported successfully!'" -ForegroundColor White
Write-Host ""

# Show what files are in target directory
Write-Host "Files in target directory:" -ForegroundColor Yellow
Get-ChildItem -Path $TARGET_DIR | Format-Table Name, Length

Read-Host "Press Enter to continue" 