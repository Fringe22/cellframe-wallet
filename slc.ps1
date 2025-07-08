# Smart Layered Context - CLI v2.0
# PowerShell обёртка для запуска модульного CLI

# Определяем путь к скрипту
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$CliScript = Join-Path $ScriptDir ".context\tools\scripts\slc_cli.py"

# Проверяем существование скрипта
if (-not (Test-Path $CliScript)) {
    Write-Host "❌ CLI скрипт не найден: $CliScript" -ForegroundColor Red
    Write-Host "💡 Убедитесь, что вы находитесь в корне проекта СЛК" -ForegroundColor Yellow
    exit 1
}

# Проверяем наличие Python 3
try {
    $pythonVersion = python --version 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "Python не найден"
    }
} catch {
    Write-Host "❌ Python не найден" -ForegroundColor Red
    Write-Host "💡 Установите Python 3 для работы СЛК CLI" -ForegroundColor Yellow
    exit 1
}

# Проверяем наличие Windows-совместимой версии
$WindowsCliScript = Join-Path $ScriptDir ".context\tools\scripts\slc_cli_windows.py"
if (Test-Path $WindowsCliScript) {
    Write-Host "🚀 Используется Windows-совместимая версия CLI" -ForegroundColor Green
    & python $WindowsCliScript $args
} else {
    Write-Host "🚀 Используется стандартная версия CLI" -ForegroundColor Yellow
    & python $CliScript $args
} 