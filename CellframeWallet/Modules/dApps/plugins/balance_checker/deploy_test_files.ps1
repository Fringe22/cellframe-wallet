# PowerShell script для развертывания тестовых файлов
# Поддерживает кириллицу без проблем

Write-Host "====================================" -ForegroundColor Green
Write-Host "  Развертывание тестовых файлов" -ForegroundColor Green
Write-Host "====================================" -ForegroundColor Green
Write-Host ""

$SOURCE_DIR = "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker"
$TARGET_DIR = "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker"

Write-Host "Проверка папок..." -ForegroundColor Yellow
if (!(Test-Path $TARGET_DIR)) {
    Write-Host "Создание папки: $TARGET_DIR" -ForegroundColor Cyan
    New-Item -ItemType Directory -Path $TARGET_DIR -Force | Out-Null
}

Write-Host ""
Write-Host "Выберите файл для развертывания:" -ForegroundColor Yellow
Write-Host "1. test_pyotherside.qml (без PyOtherSide)" -ForegroundColor White
Write-Host "2. test_pyotherside_import.qml (с PyOtherSide)" -ForegroundColor White
Write-Host "3. balance_checker.qml (основной плагин)" -ForegroundColor White
Write-Host "4. Все файлы" -ForegroundColor White
Write-Host ""

$choice = Read-Host "Введите номер (1-4)"

switch ($choice) {
    "1" {
        Write-Host "Копирование test_pyotherside.qml..." -ForegroundColor Cyan
        Copy-Item -Path "$SOURCE_DIR\test_pyotherside.qml" -Destination "$TARGET_DIR\" -Force
        
        Write-Host "Обновление plugin.json..." -ForegroundColor Cyan
        $pluginJson = @{
            name = "Balance Checker"
            version = "1.0.0"
            description = "Тест без PyOtherSide"
            author = "Cellframe Team"
            main = "test_pyotherside.qml"
            category = "wallet"
            icon = "icon.png"
            requires = @()
        } | ConvertTo-Json -Depth 10
        
        $pluginJson | Out-File -FilePath "$TARGET_DIR\plugin.json" -Encoding UTF8
        Write-Host "✅ Файл для тестирования без PyOtherSide развернут" -ForegroundColor Green
    }
    
    "2" {
        Write-Host "Копирование test_pyotherside_import.qml..." -ForegroundColor Cyan
        Copy-Item -Path "$SOURCE_DIR\test_pyotherside_import.qml" -Destination "$TARGET_DIR\" -Force
        
        Write-Host "Обновление plugin.json..." -ForegroundColor Cyan
        $pluginJson = @{
            name = "Balance Checker"
            version = "1.0.0"
            description = "Тест с PyOtherSide"
            author = "Cellframe Team"
            main = "test_pyotherside_import.qml"
            category = "wallet"
            icon = "icon.png"
            requires = @("pyotherside")
        } | ConvertTo-Json -Depth 10
        
        $pluginJson | Out-File -FilePath "$TARGET_DIR\plugin.json" -Encoding UTF8
        Write-Host "✅ Файл для тестирования с PyOtherSide развернут" -ForegroundColor Green
    }
    
    "3" {
        Write-Host "Копирование balance_checker.qml..." -ForegroundColor Cyan
        Copy-Item -Path "$SOURCE_DIR\balance_checker.qml" -Destination "$TARGET_DIR\" -Force
        
        Write-Host "Обновление plugin.json..." -ForegroundColor Cyan
        $pluginJson = @{
            name = "Balance Checker"
            version = "1.0.0"
            description = "Проверка балансов кошельков"
            author = "Cellframe Team"
            main = "balance_checker.qml"
            category = "wallet"
            icon = "icon.png"
            requires = @("pyotherside")
        } | ConvertTo-Json -Depth 10
        
        $pluginJson | Out-File -FilePath "$TARGET_DIR\plugin.json" -Encoding UTF8
        Write-Host "✅ Основной плагин развернут" -ForegroundColor Green
    }
    
    "4" {
        Write-Host "Копирование всех файлов..." -ForegroundColor Cyan
        Copy-Item -Path "$SOURCE_DIR\*.*" -Destination "$TARGET_DIR\" -Recurse -Force
        Write-Host "✅ Все файлы скопированы" -ForegroundColor Green
    }
    
    default {
        Write-Host "❌ Неверный выбор" -ForegroundColor Red
        exit
    }
}

Write-Host ""
Write-Host "Файлы скопированы в: $TARGET_DIR" -ForegroundColor Cyan
Write-Host ""
Write-Host "Содержимое папки:" -ForegroundColor Yellow
Get-ChildItem -Path $TARGET_DIR | Format-Table Name, Length, LastWriteTime

Write-Host ""
Write-Host "====================================" -ForegroundColor Green
Write-Host "  Развертывание завершено!" -ForegroundColor Green
Write-Host "====================================" -ForegroundColor Green
Write-Host ""
Write-Host "Следующие шаги:" -ForegroundColor Yellow
Write-Host "1. Перезапустите Cellframe Wallet" -ForegroundColor White
Write-Host "2. Проверьте логи на наличие ошибок" -ForegroundColor White
Write-Host "3. Попробуйте активировать плагин" -ForegroundColor White
Write-Host ""

Read-Host "Нажмите Enter для выхода" 