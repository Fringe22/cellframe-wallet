# Развертывание плагинов Cellframe Wallet

## Проблема
Система ищет плагины в папке: `C:\Users\Public\Documents\Cellframe-Wallet\dapps\`

## Решение
Нужно скопировать плагины из папки разработки в системную папку.

## Ручное копирование

### 1. Создайте папки:
```cmd
md "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker"
md "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer"
md "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history"
```

### 2. Скопируйте файлы balance_checker:
```cmd
copy "CellframeWallet\Modules\dApps\plugins\balance_checker\balance_checker.qml" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\"
copy "CellframeWallet\Modules\dApps\plugins\balance_checker\plugin.json" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\"
copy "CellframeWallet\Modules\dApps\plugins\balance_checker\README.md" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\balance_checker\"
```

### 3. Скопируйте файлы token_viewer:
```cmd
copy "CellframeWallet\Modules\dApps\plugins\token_viewer\token_viewer.qml" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer\"
copy "CellframeWallet\Modules\dApps\plugins\token_viewer\plugin.json" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer\"
copy "CellframeWallet\Modules\dApps\plugins\token_viewer\README.md" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\token_viewer\"
```

### 4. Скопируйте файлы transaction_history:
```cmd
copy "CellframeWallet\Modules\dApps\plugins\transaction_history\transaction_history.qml" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history\"
copy "CellframeWallet\Modules\dApps\plugins\transaction_history\plugin.json" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history\"
copy "CellframeWallet\Modules\dApps\plugins\transaction_history\README.md" "C:\Users\Public\Documents\Cellframe-Wallet\dapps\transaction_history\"
```

### 5. Перезапустите Cellframe Wallet

## Проверка
Файлы должны быть в папке:
```
C:\Users\Public\Documents\Cellframe-Wallet\dapps\
├── balance_checker\
│   ├── balance_checker.qml
│   ├── plugin.json
│   └── README.md
├── token_viewer\
│   ├── token_viewer.qml
│   ├── plugin.json
│   └── README.md
└── transaction_history\
    ├── transaction_history.qml
    ├── plugin.json
    └── README.md
```

## Альтернативный способ
Используйте проводник Windows:
1. Откройте две папки в проводнике
2. Источник: `C:\dap\cellframe-wallet\CellframeWallet\Modules\dApps\plugins\`
3. Назначение: `C:\Users\Public\Documents\Cellframe-Wallet\dapps\`
4. Скопируйте папки вручную 