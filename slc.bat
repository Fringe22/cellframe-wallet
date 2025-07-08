@echo off
REM Smart Layered Context - CLI v2.0
REM Windows обёртка для запуска модульного CLI

REM Определяем путь к скрипту
set "SCRIPT_DIR=%~dp0"
set "CLI_SCRIPT=%SCRIPT_DIR%.context\tools\scripts\slc_cli.py"

REM Проверяем существование скрипта
if not exist "%CLI_SCRIPT%" (
    echo ❌ CLI скрипт не найден: %CLI_SCRIPT%
    echo 💡 Убедитесь, что вы находитесь в корне проекта СЛК
    exit /b 1
)

REM Проверяем наличие Python 3
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Python не найден
    echo 💡 Установите Python 3 для работы СЛК CLI
    exit /b 1
)

REM Проверяем наличие Windows-совместимой версии
set "WINDOWS_CLI_SCRIPT=%SCRIPT_DIR%.context\tools\scripts\slc_cli_windows.py"
if exist "%WINDOWS_CLI_SCRIPT%" (
    echo 🚀 Используется Windows-совместимая версия CLI
    python "%WINDOWS_CLI_SCRIPT%" %*
) else (
    echo 🚀 Используется стандартная версия CLI
    python "%CLI_SCRIPT%" %*
) 