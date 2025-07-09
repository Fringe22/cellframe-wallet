@echo off
title Развертывание плагинов Cellframe Wallet

echo Запуск развертывания плагинов...
echo.

powershell -ExecutionPolicy Bypass -File "%~dp0deploy_plugins.ps1"

echo.
echo Развертывание завершено!
pause 