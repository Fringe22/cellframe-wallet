Write-Host "Развертывание плагинов Cellframe Wallet..." -ForegroundColor Green

# Создаем системную папку
$targetPath = "C:\Users\Public\Documents\Cellframe-Wallet\dapps"
if (-not (Test-Path $targetPath)) {
    New-Item -ItemType Directory -Path $targetPath -Force | Out-Null
    Write-Host "Создана папка: $targetPath" -ForegroundColor Yellow
}

# Копируем плагины
$plugins = @("balance_checker", "token_viewer", "transaction_history")

foreach ($plugin in $plugins) {
    $sourcePath = "CellframeWallet\Modules\dApps\plugins\$plugin"
    $destPath = "$targetPath\$plugin"
    
    if (Test-Path $sourcePath) {
        # Удаляем целевую папку если существует
        if (Test-Path $destPath) {
            Remove-Item $destPath -Recurse -Force
        }
        
        # Копируем
        Copy-Item -Path $sourcePath -Destination $destPath -Recurse -Force
        Write-Host "✓ Скопирован: $plugin" -ForegroundColor Green
    } else {
        Write-Host "✗ Не найден: $plugin" -ForegroundColor Red
    }
}

# Проверяем результат
Write-Host "`nСодержимое папки $targetPath :" -ForegroundColor Cyan
Get-ChildItem -Path $targetPath | ForEach-Object {
    Write-Host "  📁 $($_.Name)" -ForegroundColor White
}

Write-Host "`nГотово! Перезапустите Cellframe Wallet." -ForegroundColor Green 