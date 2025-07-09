# Краткая инструкция по развертыванию

## 🚀 Быстрый старт

### Вариант 1: PowerShell (рекомендуется)
```powershell
cd "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker"
.\deploy_test_files.ps1
```

### Вариант 2: CMD (исправленная кодировка)
```cmd
cd "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker"
deploy_test_files_fixed.bat
```

### Вариант 3: Прямое копирование
```powershell
Copy-Item -Path "C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\balance_checker\balance_checker.qml" -Destination "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\balance_checker.qml" -Force
```

## 📋 Последовательность тестирования

1. **Начните с варианта 3** (основной плагин) - он показывает желтое сообщение "ТЕСТОВЫЙ РЕЖИМ"
2. **Если работает** - попробуйте вариант 2 (с PyOtherSide)
3. **Если не работает** - попробуйте вариант 1 (без PyOtherSide)

## 🔧 Решение проблем с кодировкой

### Если кириллица не отображается в CMD:
1. Используйте PowerShell версию
2. Или используйте `deploy_test_files_fixed.bat` (без кириллицы)
3. Или вручную скопируйте файлы

### Установка UTF-8 в CMD (одноразово):
```cmd
chcp 65001
```

## ⚡ Супер-быстрый способ

Просто скопируйте файл вручную в Windows Explorer:
1. Откройте папку: `C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\`
2. Скопируйте туда: `balance_checker.qml` из папки разработки
3. Перезапустите Cellframe Wallet

---

**Помните**: После каждого изменения файлов перезапускайте Cellframe Wallet! 