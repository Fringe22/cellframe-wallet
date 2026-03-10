# Web3 Module - GUI Components Reference

Справочник QML компонентов для Web3 функциональности.

---

## 📂 Структура компонентов

```
CellframeWallet/GUI/
├── commonComponents/           # Общие компоненты (desktop + mobile)
├── horizontalMode/forms/       # Desktop-специфичные
│   ├── Browser/
│   ├── WalletConnect/
│   ├── dApps/
│   ├── Settings/MenuBlocks/
│   └── controls/
└── verticalMode/forms/         # Mobile-специфичные
    ├── dApps/
    ├── Menu/
    ├── Settings/
    └── controls/
```

---

## 1. WalletConnect (Подключение к dApps)

Компоненты для установки и управления WalletConnect соединениями.

| Файл | Путь | Описание |
|------|------|----------|
| `DapWalletConnectPopup.qml` | `commonComponents/` | Главный попап WalletConnect (QR + ввод URI) |
| `DapWalletConnectContent.qml` | `commonComponents/` | Содержимое попапа (форма ввода, статус подключения) |
| `DapWalletConnectDrawer.qml` | `commonComponents/` | Drawer для управления сессиями (общая версия) |
| `DapWalletConnectDrawer.qml` | `verticalMode/forms/Menu/` | Drawer для мобильного режима |
| `DapWalletConnectBlock.qml` | `horizontalMode/forms/Settings/MenuBlocks/` | Блок настроек WalletConnect в Settings |

### Использование

```qml
// Открытие попапа подключения
DapWalletConnectPopup {
    id: wcPopup
    onSessionEstablished: {
        console.log("Connected to:", sessionInfo.peerName)
    }
}

// Кнопка подключения
Button {
    onClicked: wcPopup.open()
}
```

---

## 2. Web3 Sessions (Управление сессиями)

Компоненты для отображения и управления активными Web3 сессиями.

| Файл | Путь | Описание |
|------|------|----------|
| `DapWeb3SessionDelegate.qml` | `commonComponents/` | Делегат для отображения одной сессии в списке |
| `DapWeb3SessionDelegate.qml` | `verticalMode/forms/Menu/` | Версия для вертикального режима |
| `DapWeb3RightPanelOverlay.qml` | `horizontalMode/forms/controls/` | Оверлей правой панели для Web3 операций |
| `Web3UrlValidator.qml` | `commonComponents/` | Валидатор Web3 URL (wc:, cfw:) |

### DapWeb3SessionDelegate Properties

| Property | Type | Description |
|----------|------|-------------|
| `sessionData` | var | Данные сессии (sessionId, peerName, peerUrl, etc.) |
| `showDisconnectButton` | bool | Показывать кнопку отключения |

### Signals

| Signal | Description |
|--------|-------------|
| `disconnectRequested(sessionId)` | Запрос на отключение сессии |
| `sessionClicked(sessionData)` | Клик по сессии |

---

## 3. Web3 Errors (Обработка ошибок)

Компоненты для отображения ошибок Web3 операций.

| Файл | Путь | Описание |
|------|------|----------|
| `DapWeb3ErrorPopup.qml` | `horizontalMode/forms/controls/` | Попап ошибок (desktop) |
| `DapWeb3ErrorPopupVertical.qml` | `verticalMode/forms/controls/` | Попап ошибок (mobile) |

### Properties

| Property | Type | Description |
|----------|------|-------------|
| `errorCode` | int | Код ошибки (-32601, -32602, etc.) |
| `errorMessage` | string | Текст ошибки |
| `errorDetails` | var | Дополнительные детали (optional) |

---

## 4. User Confirmation (Подтверждение операций)

Универсальные компоненты для подтверждения любых Web3 операций (транзакции, session proposals, и т.д.).

| Файл | Путь | Описание |
|------|------|----------|
| `DapUserConfirmationPopup.qml` | `commonComponents/` | Попап подтверждения (desktop) |
| `DapUserConfirmationPopupContent.qml` | `commonComponents/` | Содержимое попапа (переиспользуемое) |
| `DapUserConfirmationBottomSheet.qml` | `commonComponents/` | Bottom sheet подтверждения (mobile) |

### Data Format

```javascript
{
    head: "Token transfer",           // Заголовок операции
    body: [                           // Массив полей для отображения
        { 
            name: "From:", 
            info: "wallet_name", 
            copyButton: false 
        },
        { 
            name: "To:", 
            info: "0x1234...5678", 
            copyButton: true,
            additionalInfo: "External" 
        },
        { 
            name: "Amount:", 
            info: "100.5", 
            additionalInfo: "CELL" 
        }
    ],
    rawParams: { ... },               // Технический JSON (для режима Technical)
    confirmText: "Send",              // Текст кнопки подтверждения
    cancelText: "Cancel"              // Текст кнопки отмены
}
```

### Usage

```qml
DapUserConfirmationPopup {
    id: confirmPopup
}

// Вызов подтверждения
confirmPopup.setData(
    confirmationData,
    function() { /* onConfirm */ },
    function() { /* onCancel */ }
)
confirmPopup.open()
```

### Signals

| Signal | Description |
|--------|-------------|
| `confirmClicked()` | Пользователь подтвердил |
| `cancelClicked()` | Пользователь отменил |
| `closeClicked()` | Закрытие без действия |

---

## 5. QR Scanner (Сканер QR-кодов)

Компоненты для сканирования WalletConnect QR-кодов.

| Файл | Путь | Описание |
|------|------|----------|
| `DapQrScannerPopup.qml` | `commonComponents/` | Попап QR сканера (общий) |
| `DapQrScannerPopup.qml` | `horizontalMode/forms/WalletConnect/` | Desktop версия с камерой |

### Signals

| Signal | Description |
|--------|-------------|
| `qrCodeDetected(uri)` | QR-код распознан |
| `scannerError(message)` | Ошибка сканирования |

---

## 6. Web3 Browser (Встроенный браузер)

Компоненты для встроенного Web3 браузера (только desktop).

| Файл | Путь | Описание |
|------|------|----------|
| `DapBrowserPopup.qml` | `horizontalMode/forms/Browser/` | Попап браузера |
| `DapBrowserOverlay.qml` | `horizontalMode/forms/Browser/` | Оверлей браузера поверх основного UI |

### Features

- WebView с инжекцией Web3 провайдера
- Автоматическое подключение к dApps
- Blocklist опасных сайтов
- История посещений

---

## 7. dApps (Приложения)

Компоненты для установки и управления dApps.

### Основные экраны

| Файл | Путь | Описание |
|------|------|----------|
| `DapAppsTab.qml` | `horizontalMode/forms/dApps/` | Вкладка dApps (desktop) |
| `DapAppsTab.qml` | `verticalMode/forms/dApps/` | Вкладка dApps (mobile) |
| `DapAppsScreen.qml` | `horizontalMode/forms/dApps/` | Главный экран dApps (desktop) |
| `DapAppsScreen.qml` | `verticalMode/forms/dApps/` | Главный экран dApps (mobile) |

### Панели и части

| Файл | Путь | Описание |
|------|------|----------|
| `DapDappsTopPanel.qml` | `verticalMode/forms/dApps/` | Верхняя панель с поиском/фильтрами |
| `DapNativeAppOverlay.qml` | `verticalMode/forms/dApps/` | Оверлей для нативных приложений |
| `DappsInfo.qml` | `verticalMode/forms/dApps/Parts/` | Информация о dApp (описание, версия) |
| `InstallDapp.qml` | `verticalMode/forms/dApps/Parts/` | UI установки dApp |
| `DapProgressBar.qml` | `*/forms/dApps/*/` | Прогресс-бар загрузки |

### Правые панели

| Файл | Путь | Описание |
|------|------|----------|
| `DapAppsDefaultRightPanel.qml` | `*/forms/dApps/RightPanel/` | Панель по умолчанию |
| `DapAppsDownloadRightPanel.qml` | `*/forms/dApps/RightPanel/` | Панель загрузки dApp |

### Логика

| Файл | Путь | Описание |
|------|------|----------|
| `AppsLogic.qml` | `*/forms/dApps/logic/` | Бизнес-логика dApps модуля |

### Меню

| Файл | Путь | Описание |
|------|------|----------|
| `DapDapsMenu.qml` | `verticalMode/forms/Menu/` | Меню dApps в боковом drawer |

---

## 8. Настройки Web3

Компоненты для настройки Web3 функциональности.

| Файл | Путь | Описание |
|------|------|----------|
| `DapWalletConnectBlock.qml` | `horizontalMode/forms/Settings/MenuBlocks/` | Настройки WalletConnect |
| `DapExtensionsBlock.qml` | `*/forms/Settings/MenuBlocks/` | Настройки расширений/dApps |

---

## 9. Связи между компонентами

```
┌─────────────────────────────────────────────────────────────────┐
│                        Main Application                          │
│  ┌─────────────────┐    ┌─────────────────┐                     │
│  │ DapAppsTab      │    │ Settings        │                     │
│  │  └─AppsScreen   │    │  └─WCBlock      │                     │
│  │     └─AppsLogic │    │  └─ExtBlock     │                     │
│  └─────────────────┘    └─────────────────┘                     │
│           │                      │                               │
│           ▼                      ▼                               │
│  ┌─────────────────────────────────────────┐                    │
│  │           DapWalletConnectPopup         │◄──── QR Scan       │
│  │  ┌─────────────────────────────────┐    │      Button        │
│  │  │    DapWalletConnectContent      │    │                    │
│  │  │  ┌───────────────────────────┐  │    │                    │
│  │  │  │    DapQrScannerPopup      │  │    │                    │
│  │  │  └───────────────────────────┘  │    │                    │
│  │  └─────────────────────────────────┘    │                    │
│  └─────────────────────────────────────────┘                    │
│                       │                                          │
│                       ▼ (on session/request)                     │
│  ┌─────────────────────────────────────────┐                    │
│  │      DapUserConfirmationPopup           │                    │
│  │  ┌─────────────────────────────────┐    │                    │
│  │  │ DapUserConfirmationPopupContent │    │                    │
│  │  └─────────────────────────────────┘    │                    │
│  └─────────────────────────────────────────┘                    │
│                       │                                          │
│                       ▼ (on error)                               │
│  ┌─────────────────────────────────────────┐                    │
│  │         DapWeb3ErrorPopup               │                    │
│  └─────────────────────────────────────────┘                    │
│                                                                  │
│  Sessions List:                                                  │
│  ┌─────────────────────────────────────────┐                    │
│  │      DapWalletConnectDrawer             │                    │
│  │  ┌─────────────────────────────────┐    │                    │
│  │  │   DapWeb3SessionDelegate (×N)   │    │                    │
│  │  └─────────────────────────────────┘    │                    │
│  └─────────────────────────────────────────┘                    │
└─────────────────────────────────────────────────────────────────┘
```

---

## 10. Интеграция с C++ Backend

QML компоненты взаимодействуют с C++ через глобальный объект `dapModuleWeb3`:

### QML Bindings

```qml
// Получение списка сессий
ListView {
    model: dapModuleWeb3.activeSessions
    delegate: DapWeb3SessionDelegate {
        sessionData: modelData
    }
}

// Подключение через URI
dapModuleWeb3.initiatePairing("walletconnect", wcUri)

// Отключение сессии
dapModuleWeb3.disconnectSession(sessionId)

// Обработка подтверждений
Connections {
    target: dapModuleWeb3
    
    function onProposalReceived(proposalInfo) {
        confirmPopup.setData(proposalInfo, 
            () => dapModuleWeb3.approveProposal(proposalInfo.id, {}),
            () => dapModuleWeb3.rejectProposal(proposalInfo.id, "User rejected")
        )
        confirmPopup.open()
    }
    
    function onDirectMethodApprovalRequired(requestId, method, params, sessionInfo) {
        // Show approval UI
    }
}
```

### Signals from C++

| Signal | Description |
|--------|-------------|
| `proposalReceived(proposalInfo)` | Новый session proposal |
| `sessionEstablished(sessionInfo)` | Сессия установлена |
| `sessionDisconnected(sessionId, reason)` | Сессия отключена |
| `directMethodApprovalRequired(...)` | Требуется подтверждение метода |
| `errorOccurred(code, message)` | Произошла ошибка |

---

## 11. Стилизация

Все компоненты используют глобальные темы через `currTheme`:

```qml
Rectangle {
    color: currTheme.mainBackground      // Основной фон
    border.color: currTheme.border       // Границы
}

Text {
    color: currTheme.white               // Основной текст
    font: mainFont.dapFont.medium14      // Шрифт
}

// Hover эффекты
MouseArea {
    hoverEnabled: true
    Rectangle {
        color: parent.containsMouse ? currTheme.rowHover : "transparent"
    }
}

// Акцентные цвета
Text {
    color: currTheme.lime                // Зелёный акцент
}
```

---

## 12. Responsive Design

Компоненты адаптируются к размеру экрана через `guiApp.scaleFactor`:

```qml
Rectangle {
    width: 40 * guiApp.scaleFactor
    height: 40 * guiApp.scaleFactor
    radius: 8 * guiApp.scaleFactor
}

Text {
    font.pixelSize: 14 * guiApp.scaleFactor
}

ColumnLayout {
    spacing: 16 * guiApp.scaleFactor
}
```

### Desktop vs Mobile

- **Desktop (`horizontalMode/`)**: Использует попапы, правые панели, hover-эффекты
- **Mobile (`verticalMode/`)**: Использует bottom sheets, drawers, touch-friendly элементы

---

## Итого

| Категория | Количество компонентов |
|-----------|------------------------|
| WalletConnect | 5 |
| Web3 Sessions | 4 |
| Web3 Errors | 2 |
| User Confirmation | 3 |
| QR Scanner | 2 |
| Browser | 2 |
| dApps | 12 |
| Settings | 2 |
| **Всего** | **~32** |

