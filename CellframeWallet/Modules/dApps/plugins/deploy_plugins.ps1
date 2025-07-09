# Развертывание плагинов Cellframe Wallet в системную папку
# Копирует плагины из папки разработки в папку системы

Write-Host "Развертывание плагинов Cellframe Wallet..." -ForegroundColor Green
Write-Host ""

# Папка системы Cellframe Wallet
$systemPath = "C:\Users\Public\Documents\Cellframe-Wallet\dapps"
$currentPath = Get-Location

# Проверяем существование системной папки
if (-not (Test-Path $systemPath)) {
    Write-Host "Создание системной папки: $systemPath" -ForegroundColor Yellow
    New-Item -ItemType Directory -Path $systemPath -Force | Out-Null
}

# Список плагинов для копирования
$plugins = @("balance_checker", "token_viewer", "transaction_history")

foreach ($plugin in $plugins) {
    Write-Host "Копирование плагина: $plugin" -ForegroundColor Yellow
    
    $sourcePath = Join-Path $currentPath $plugin
    $targetPath = Join-Path $systemPath $plugin
    
    if (Test-Path $sourcePath) {
        # Удаляем целевую папку если существует
        if (Test-Path $targetPath) {
            Remove-Item $targetPath -Recurse -Force
        }
        
        # Копируем папку плагина
        Copy-Item -Path $sourcePath -Destination $targetPath -Recurse -Force
        
        # Проверяем результат
        if (Test-Path $targetPath) {
            Write-Host "✓ $plugin скопирован успешно" -ForegroundColor Green
            
            # Показываем содержимое
            $files = Get-ChildItem -Path $targetPath -File
            foreach ($file in $files) {
                Write-Host "  - $($file.Name)" -ForegroundColor Gray
            }
        } else {
            Write-Host "✗ Ошибка копирования $plugin" -ForegroundColor Red
        }
    } else {
        Write-Host "✗ Плагин не найден: $plugin" -ForegroundColor Red
    }
    
    Write-Host ""
}

Write-Host "Развертывание завершено!" -ForegroundColor Green
Write-Host ""
Write-Host "Путь к плагинам: $systemPath" -ForegroundColor Cyan
Write-Host ""

# Показываем содержимое системной папки
Write-Host "Содержимое системной папки:" -ForegroundColor Cyan
if (Test-Path $systemPath) {
    Get-ChildItem -Path $systemPath -Directory | ForEach-Object {
        Write-Host "  📁 $($_.Name)" -ForegroundColor White
        
        # Показываем файлы в папке плагина
        Get-ChildItem -Path $_.FullName -File | ForEach-Object {
            Write-Host "    - $($_.Name)" -ForegroundColor Gray
        }
    }
} else {
    Write-Host "  Папка не найдена" -ForegroundColor Red
}

Write-Host ""
Write-Host "Теперь можно активировать плагины в Cellframe Wallet!" -ForegroundColor Green
Write-Host ""
Write-Host "Нажмите любую клавишу для выхода..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown") 