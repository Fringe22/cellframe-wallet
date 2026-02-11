@echo off
REM ################################################################################
REM # Cellframe Wallet - Git Hooks Setup Script (Windows)
REM # 
REM # Double-click this file to automatically install Git hooks system
REM # Or run from command prompt: utils\hooks\setup-hooks.bat
REM ################################################################################

setlocal enabledelayedexpansion
chcp 65001 >nul 2>&1

REM Set window title
title Cellframe Wallet - Git Hooks Setup

REM Clear screen
cls

echo ################################################################################
echo #                    Cellframe Wallet - Git Hooks Setup                       #
echo ################################################################################
echo.

echo This script will install Git hooks for code quality control
echo.
echo What will be installed:
echo   - Pre-commit hooks (C++ formatting, brace style, English comments)
echo   - Post-commit hooks (commit info and optional tests)
echo   - File size and whitespace checks
echo   - CMake syntax validation
echo.

pause

REM Navigate to project root (go up 2 levels from utils\hooks\)
cd /d "%~dp0..\.."

echo Project root: %CD%
echo.

REM Check if we're in the right directory
if not exist "utils\hooks\install.py" (
    echo FAIL: utils\hooks\install.py not found!
    echo.
    echo This script should be run from the Cellframe Wallet project.
    echo Current directory: %CD%
    echo.
    pause
    exit /b 1
)

REM Check Python
echo Checking Python...
python --version >nul 2>&1
if !errorlevel! equ 0 (
    for /f "tokens=2" %%i in ('python --version 2^>^&1') do set PYTHON_VERSION=%%i
    echo   OK Python found: !PYTHON_VERSION!
) else (
    python3 --version >nul 2>&1
    if !errorlevel! equ 0 (
        for /f "tokens=2" %%i in ('python3 --version 2^>^&1') do set PYTHON_VERSION=%%i
        echo   OK Python 3 found: !PYTHON_VERSION!
        set PYTHON_CMD=python3
    ) else (
        echo   FAIL Python not found!
        echo.
        echo Please install Python 3.6+ to continue:
        echo   Download from: https://www.python.org/downloads/
        echo   Make sure to check "Add Python to PATH" during installation
        echo.
        pause
        exit /b 1
    )
)

REM Set Python command (prefer python3 if available, otherwise python)
if not defined PYTHON_CMD (
    set PYTHON_CMD=python
)

REM Check Git
echo Checking Git...
git --version >nul 2>&1
if !errorlevel! equ 0 (
    for /f "tokens=1,2,3" %%i in ('git --version 2^>^&1') do set GIT_VERSION=%%i %%j %%k
    echo   OK Git found: !GIT_VERSION!
) else (
    echo   FAIL Git not found!
    echo.
    echo Please install Git to continue:
    echo   Download from: https://git-scm.com/download/win
    echo.
    pause
    exit /b 1
)

REM Check if in Git repository
if not exist ".git" (
    echo   FAIL Not in a Git repository!
    echo.
    echo Please ensure you're in the Cellframe Wallet project root.
    echo.
    pause
    exit /b 1
)

echo.
echo Installing Git hooks system...
echo.

REM Run the Python installer
%PYTHON_CMD% utils\hooks\install.py
if !errorlevel! equ 0 (
    echo.
    echo Installation completed successfully!
    echo.
    echo What's next:
    echo   1. Git hooks are now active for all commits
    echo   2. Try making a commit to test the hooks
    echo   3. Check utils\hooks\README.md for detailed documentation
    echo.
    echo Optional tools for better experience:
    echo   • clang-format: Install LLVM tools from https://llvm.org/releases/
    echo   • cppcheck: Install from https://cppcheck.sourceforge.io/
    echo.
    echo Hook groups installed:
    echo   cpp\     - C++ code quality checks
    echo   cmake\   - CMake file validation
    echo   general\ - File size and whitespace checks
    echo.
) else (
    echo.
    echo   FAIL Installation failed!
    echo.
    echo Please check the error messages above and try again.
    echo.
    pause
    exit /b 1
)

REM Install hooks in submodules using shared utils/hooks
set SUBMODULES=cpp-cellframe cellframe-ui-sdk dap-ui-sdk

for %%S in (%SUBMODULES%) do (
    if exist "%%S" (
        echo Installing Git hooks in submodule: %%S
        pushd %%S
        %PYTHON_CMD% ..\utils\hooks\install.py
        popd
    ) else (
        echo   Skipping %%S: directory not found
    )
)

echo.
echo Installation complete! You can close this window.
pause 