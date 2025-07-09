# Создание архивов плагинов Cellframe Wallet
# Запускать из папки CellframeWallet/Modules/dApps/plugins

Write-Host "Создание архивов плагинов Cellframe Wallet..." -ForegroundColor Green
Write-Host ""

# Проверяем наличие папок
$plugins = @("balance_checker", "token_viewer", "transaction_history")
$missing = @()

foreach ($plugin in $plugins) {
    if (-not (Test-Path $plugin)) {
        $missing += $plugin
    }
}

if ($missing.Count -gt 0) {
    Write-Host "Ошибка: Не найдены папки:" -ForegroundColor Red
    foreach ($m in $missing) {
        Write-Host "  - $m" -ForegroundColor Red
    }
    Write-Host ""
    Write-Host "Убедитесь, что вы находитесь в папке CellframeWallet/Modules/dApps/plugins" -ForegroundColor Yellow
    exit 1
}

# Создаем архивы
foreach ($plugin in $plugins) {
    Write-Host "Создание архива $plugin..." -ForegroundColor Yellow
    
    try {
        $archiveName = "$plugin.zip"
        
        # Удаляем старый архив если существует
        if (Test-Path $archiveName) {
            Remove-Item $archiveName -Force
        }
        
        # Создаем новый архив
        Compress-Archive -Path $plugin -DestinationPath $archiveName -Force
        
        if (Test-Path $archiveName) {
            $fileSize = (Get-Item $archiveName).Length
            $fileSizeKB = [math]::Round($fileSize / 1KB, 2)
            Write-Host "✓ $archiveName создан успешно ($fileSizeKB KB)" -ForegroundColor Green
        } else {
            Write-Host "✗ Ошибка создания $archiveName" -ForegroundColor Red
        }
    }
    catch {
        Write-Host "✗ Ошибка при создании $archiveName : $($_.Exception.Message)" -ForegroundColor Red
    }
    
    Write-Host ""
}

Write-Host "Создание архивов завершено!" -ForegroundColor Green
Write-Host ""

# Показываем созданные файлы
Write-Host "Созданные архивы:" -ForegroundColor Cyan
Get-ChildItem -Filter "*.zip" | ForEach-Object {
    $size = [math]::Round($_.Length / 1KB, 2)
    Write-Host "  📦 $($_.Name) - $size KB" -ForegroundColor White
}

Write-Host ""
Write-Host "Готово! Архивы можно загрузить на dapps.cellframe.net" -ForegroundColor Green
Write-Host ""
Write-Host "Нажмите любую клавишу для выхода..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown") 