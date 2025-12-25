# Cellframe Wallet - Модуль Notifications

## Архитектурная Схема

```
+==============================================================================+
|                         СИСТЕМА УВЕДОМЛЕНИЙ CELLFRAME WALLET                 |
+==============================================================================+

                              +--------------------------+
                              |      QML Frontend        |
                              | (QuiToolNotification.qml)|
                              +------------+-------------+
                                           |
                                           | signals/slots
                                           v
+------------------------------------------------------------------------------+
|                            APPLICATION LAYER                                  |
|                                                                              |
|   +----------------------+    +--------------------+    +------------------+ |
|   | DapModulesController |    |   DapModuleWeb3    |    |  Other Modules   | |
|   | (main coordinator)   |    | (Web3 operations)  |    | (Wallet, DEX)    | |
|   +---------+------------+    +---------+----------+    +--------+---------+ |
|             |                           |                        |           |
|             +---------------------------+------------------------+           |
|                                         |                                    |
|                                         v                                    |
|   +---------------------------------------------------------------------+   |
|   |                      DapOperationUIManager                          |   |
|   |                   (UI confirmation manager)                         |   |
|   +-------------------------+-------------------------------------------+   |
+------------------------------------------------------------------------------+
                              |
                              | showApprovalRequired()
                              | showNotification()
                              | showSessionProposal()
                              v
+------------------------------------------------------------------------------+
|                         NOTIFICATION CORE LAYER                              |
|                                                                              |
|   +---------------------------------------------------------------------+   |
|   |                      DapPlatformNotifier                            |   |
|   |                      (Dap::namespace)                               |   |
|   |                                                                     |   |
|   |   [Singleton Pattern]                                               |   |
|   |   - notificationsEnabled (property)                                 |   |
|   |   - soundEnabled (property)                                         |   |
|   |   - m_pendingRequestId                                              |   |
|   |   - m_pendingProposalId                                             |   |
|   |                                                                     |   |
|   |   Signals:                                                          |   |
|   |   - approvalNotificationClicked(requestId)                          |   |
|   |   - proposalNotificationClicked(proposalId)                         |   |
|   |   - notificationClicked()                                           |   |
|   |   - permissionsChanged(granted)                                     |   |
|   +---------------------------+-----------------------------------------+   |
|                               |                                             |
+------------------------------------------------------------------------------+
                               |
                               | Platform Detection
                               | #ifdef Q_OS_*
                               v
+------------------------------------------------------------------------------+
|                        PLATFORM-SPECIFIC LAYER                               |
|                                                                              |
|   +------------------+  +------------------+  +------------------+           |
|   |  DESKTOP (Win/   |  |      macOS       |  |      Linux       |           |
|   |  Linux)          |  |                  |  |                  |           |
|   +------------------+  +------------------+  +------------------+           |
|   | QSystemTrayIcon  |  | UNUserNotif-     |  | QSystemTrayIcon  |           |
|   | - tray menu      |  | icationCenter    |  | - notifications  |           |
|   | - balloon tips   |  | - native alerts  |  | - DE-specific    |           |
|   | - window flash   |  | - dock bounce    |  |                  |           |
|   +------------------+  +------------------+  +------------------+           |
|          ^                      ^                     ^                      |
|          |                      |                     |                      |
|          v                      v                     v                      |
|   +------------------+  +------------------+  +------------------+           |
|   | initDesktopTray()|  | DapPlatformNo-   |  | QWindow::alert() |           |
|   | showDesktopNo-   |  | tifier_macos.mm  |  |                  |           |
|   | tification()     |  |                  |  |                  |           |
|   | onTrayMessage-   |  | - macOSShow-     |  |                  |           |
|   | Clicked()        |  |   Notification() |  |                  |           |
|   +------------------+  | - macOSRequest-  |  |                  |           |
|                         |   UserAttention()|  |                  |           |
|                         | - macOSActivate- |  |                  |           |
|                         |   App()          |  |                  |           |
|                         +------------------+  +------------------+           |
|                                                                              |
|   +------------------+  +------------------+                                 |
|   |      iOS         |  |     Android      |                                 |
|   +------------------+  +------------------+                                 |
|   | UNUserNotif-     |  | NotificationCom- |                                 |
|   | icationCenter    |  | pat + Channels   |                                 |
|   | - local notif.   |  | - heads-up       |                                 |
|   | - badges         |  | - vibration      |                                 |
|   | - permissions    |  | - lock screen    |                                 |
|   +------------------+  +------------------+                                 |
|          ^                      ^                                            |
|          |                      |                                            |
|          v                      v                                            |
|   +------------------+  +------------------+                                 |
|   | IOSLocalNotif-   |  | WalletConnect-   |                                 |
|   | ication.mm       |  | Notifier.java    |                                 |
|   |                  |  |                  |                                 |
|   | - ios_showLocal- |  | - showNotif-     |                                 |
|   |   Notification() |  |   ication()      |                                 |
|   | - ios_request-   |  | - showApproval-  |                                 |
|   |   Permissions()  |  |   Notification() |                                 |
|   | - iosNotif-      |  | - bringToFore-   |                                 |
|   |   Callback()     |  |   ground()       |                                 |
|   +------------------+  | - vibrate()      |                                 |
|                         +------------------+                                 |
+------------------------------------------------------------------------------+


+------------------------------------------------------------------------------+
|                        NODE NOTIFICATIONS LAYER                              |
|                (Events from Cellframe Node via sockets)                      |
|                                                                              |
|   +------------------------------------+                                     |
|   |       DapNotifyController          |                                     |
|   | (cellframe-ui-sdk/wallet/)         |                                     |
|   +------------------------------------+                                     |
|   | - m_node_notify (shared_ptr)       |                                     |
|   | - tryConnectToNode()               |                                     |
|   | - rcvData()                        |                                     |
|   +----------------+-------------------+                                     |
|                    |                                                         |
|                    v                                                         |
|   +------------------------------------+                                     |
|   |   CellframeNotificationChannel     |                                     |
|   |   (cpp-cellframe/NodeInterface/)   |                                     |
|   +------------------------------------+                                     |
|   | Abstract Interface:                |                                     |
|   | - status()                         |                                     |
|   | - addNotifyDataCallback()          |                                     |
|   | - addNotifyStatusCallback()        |                                     |
|   +----------------+-------------------+                                     |
|                    |                                                         |
|         +----------+-----------+                                             |
|         |                      |                                             |
|         v                      v                                             |
|   +----------------+    +----------------+                                   |
|   | LocalSocket    |    | TcpSocket      |                                   |
|   | Implementation |    | Implementation |                                   |
|   +----------------+    +----------------+                                   |
|   | QLocalSocket   |    | QTcpSocket     |                                   |
|   | - Unix sockets |    | - TCP/IP       |                                   |
|   | - Named pipes  |    | - Remote node  |                                   |
|   +----------------+    +----------------+                                   |
|         |                      |                                             |
|         v                      v                                             |
|   +------------------------------------------+                               |
|   |          Cellframe Node                  |                               |
|   |    (notify socket / JSON messages)       |                               |
|   +------------------------------------------+                               |
|                                                                              |
+------------------------------------------------------------------------------+


+------------------------------------------------------------------------------+
|                    IN-APP NOTIFICATIONS LAYER                                |
|                 (DapNotification & History Model)                            |
|                                                                              |
|   +----------------------------------+                                       |
|   |        DapNotification           |                                       |
|   |     (dap-ui-sdk/core/)           |                                       |
|   +----------------------------------+                                       |
|   | - m_created (QDateTime)          |                                       |
|   | - m_message (QString)            |                                       |
|   | - m_type (Error/Warning/Info)    |                                       |
|   | - toJson() / fromJson()          |                                       |
|   +----------------+-----------------+                                       |
|                    |                                                         |
|                    v                                                         |
|   +----------------------------------+                                       |
|   |     DapNotificationHistory       |                                       |
|   |   (QAbstractListModel)           |                                       |
|   +----------------------------------+                                       |
|   | - m_list (QVector<Item>)         |                                       |
|   | - append(message, type)          |                                       |
|   | - load() / save()                |                                       |
|   | - removeOutdated() [3 days]      |                                       |
|   | - MAX_NOTIFICATIONS = 50         |                                       |
|   +----------------+-----------------+                                       |
|                    |                                                         |
|                    v                                                         |
|   +----------------------------------+                                       |
|   |    QuiNotificationsHistory       |                                       |
|   |    Form.qml (VPN SDK)            |                                       |
|   +----------------------------------+                                       |
|   | ListView with delegates:         |                                       |
|   | - Title items (date headers)     |                                       |
|   | - Notification items             |                                       |
|   +----------------------------------+                                       |
|                                                                              |
+------------------------------------------------------------------------------+
```

## Описание Компонентов

### 1. DapPlatformNotifier (Core)

**Файлы:**
- `CellframeWallet/Modules/Notifications/DapPlatformNotifier.h`
- `CellframeWallet/Modules/Notifications/DapPlatformNotifier.cpp`

**Назначение:**
Кроссплатформенная система уведомлений для привлечения внимания пользователя.

**Паттерн:** Singleton (instance())

**Ключевые методы:**
| Метод | Описание |
|-------|----------|
| `showNotification(title, message, type)` | Общее уведомление (info/warning/error) |
| `showApprovalRequired(dApp, method, requestId, params)` | Запрос подтверждения транзакции |
| `showSessionProposal(dApp, url, proposalId)` | Запрос подключения dApp |
| `bringToForeground()` | Вывод приложения на передний план |
| `alertWindow()` | Мигание окна/иконки в taskbar/dock |
| `requestPermissions()` | Запрос разрешений (iOS/Android 13+) |

**Свойства (Q_PROPERTY):**
- `notificationsEnabled` - включены ли уведомления
- `soundEnabled` - включен ли звук

**Сигналы:**
- `approvalNotificationClicked(requestId)` - клик по уведомлению о подтверждении
- `proposalNotificationClicked(proposalId)` - клик по уведомлению о подключении
- `notificationClicked()` - клик по общему уведомлению
- `permissionsChanged(granted)` - изменение разрешений

### 2. Platform-Specific Implementations

#### 2.1 Desktop (Windows/Linux)

**Реализация:** QSystemTrayIcon

```
+------------------------+
|   System Tray Icon     |
+------------------------+
|                        |
| [Icon] Cellframe       |
|   |                    |
|   +-- Context Menu:    |
|       - Show Wallet    |
|       - Notifications ✓|
|       - Quit           |
|                        |
| Balloon Notifications  |
| (toast popups)         |
+------------------------+
```

**Особенности:**
- Иконка в системном трее с контекстным меню
- Balloon/Toast уведомления через `showMessage()`
- Мигание окна через `QWindow::alert()`
- Проверка активности окна перед показом (как в Telegram)

#### 2.2 macOS

**Файл:** `os/macos/DapPlatformNotifier_macos.mm`

**Реализация:** UNUserNotificationCenter (native Objective-C)

```
+------------------------+
|  macOS Notifications   |
+------------------------+
|                        |
| Native Notification    |
| Center (banners/alerts)|
|                        |
| Dock Bounce            |
| (requestUserAttention) |
|                        |
| App Activation         |
| (activateIgnoring-     |
|  OtherApps)            |
+------------------------+
```

**C-функции (extern "C"):**
- `macOSShowNotification(title, message, identifier)`
- `macOSRequestUserAttention()` - bounce dock icon
- `macOSActivateApp()` - foreground activation
- `macOSRequestNotificationPermissions()`
- `macOSHasNotificationPermissions()`
- `macOSSetDockBadge(text)`

#### 2.3 iOS

**Файл:** `os/ios/IOSLocalNotification.mm`

**Реализация:** UNUserNotificationCenter + UIKit

```
+------------------------+
|   iOS Notifications    |
+------------------------+
|                        |
| Local Notifications:   |
| - Banner/Alert         |
| - Sound                |
| - Badge on app icon    |
|                        |
| Permission Request:    |
| UNAuthorizationOption- |
| Alert|Sound|Badge      |
|                        |
| Delegate callbacks:    |
| - willPresentNotif.    |
| - didReceiveResponse   |
+------------------------+
```

**C-функции (extern "C"):**
- `ios_initNotifications()`
- `ios_showLocalNotification(title, body, id, badge, delay)`
- `ios_requestNotificationPermissions()`
- `ios_hasNotificationPermissions()`
- `ios_clearNotifications()`
- `ios_setBadge(badge)`

**Callback в C++:** `iosNotificationCallback(identifier)`

#### 2.4 Android

**Файл:** `Web3/Transport/os/android/WalletConnectNotifier.java`

**Реализация:** NotificationCompat + NotificationChannel

```
+------------------------+
|  Android Notifications |
+------------------------+
|                        |
| Notification Channels: |
| - approval_channel     |
|   (IMPORTANCE_HIGH)    |
| - proposal_channel     |
|   (IMPORTANCE_HIGH)    |
| - general_channel      |
|   (IMPORTANCE_DEFAULT) |
|                        |
| Features:              |
| - Heads-up display     |
| - Vibration pattern    |
| - Lock screen visible  |
| - Bypass DND (approval)|
| - LED lights           |
+------------------------+
```

**Java методы:**
- `createNotificationChannels(context)`
- `showNotification(context, title, message, channelId, highPriority)`
- `showApprovalNotification(context, dAppName, method, requestId)`
- `showProposalNotification(context, dAppName, dAppUrl, proposalId)`
- `bringToForeground(context)`
- `vibrate(context)` - VibrationEffect
- `cancelAll(context)` / `cancelByChannel(context, channelId)`

### 3. DapNotifyController (Node Events)

**Файлы:**
- `cellframe-ui-sdk/wallet/NotifyController/DapNotifyController.h`
- `cellframe-ui-sdk/wallet/NotifyController/DapNotifyController.cpp`

**Назначение:**
Получение уведомлений от Cellframe Node через socket соединение.

```
+----------------------------------+
|      DapNotifyController         |
+----------------------------------+
| init(NodeConfig):                |
|   - LOCAL mode only              |
|   - Creates notification channel |
|   - Sets up callbacks            |
|                                  |
| Received Events (JSON):          |
| - NetStates / net_states         |
| - NetList / net_list             |
| - NetsInfo / nets_info           |
| - WalletList / wallet_list       |
| - WalletsInfo / wallets_info     |
| - NetInfo / net_info             |
| - WalletInfo / wallet_info       |
+----------------------------------+
```

**Signals:**
- `notifySocketStateChanged(bool)`
- `netStates(QVariantMap)`
- `sigNotifyRcvNetList(QJsonDocument)`
- `sigNotifyRcvNetInfo(QJsonDocument)`
- `sigNotifyRcvWalletList(QJsonDocument)`
- `sigNotifyRcvWalletInfo(QJsonDocument)`
- `sigNotifyTimeOut()`

### 4. CellframeNotificationChannel (Node Interface)

**Файлы:**
- `cpp-cellframe/NodeInterface/CellframeNode.h` (interface)
- `cpp-cellframe/NodeInterface/notify/NotificationChannelLocalSocketImpl.cpp`
- `cpp-cellframe/NodeInterface/notify/NotificationChannelTcpSocketImpl.cpp`

**Абстрактный интерфейс:**
```cpp
class CellframeNotificationChannel {
    enum E_NOTIFY_STATUS { DISCONNECTED, CONNECTED };
    
    virtual E_NOTIFY_STATUS status() = 0;
    void addNotifyDataCallback(callback);
    void addNotifyStatusCallback(callback);
    void clearAllCallbacks();
};
```

**Реализации:**

| Класс | Socket | Использование |
|-------|--------|---------------|
| `NotificationChannelLocalSocketImpl` | QLocalSocket | Локальная нода (Unix/Named pipe) |
| `NotificationChannelTcpSocketImpl` | QTcpSocket | Удаленная нода (TCP/IP) |

**Протокол данных:**
- JSON сообщения разделенные `\x00`
- Автореконнект при разрыве (QTimer 1 сек)

### 5. DapNotificationHistory (In-App History)

**Файлы:**
- `dap-ui-sdk/core/DapNotification.h/.cpp`
- `dap-ui-sdk/core/DapNotificationHistory.h/.cpp`

**DapNotification:**
```
+---------------------------+
|     DapNotification       |
+---------------------------+
| Type enum:                |
| - Invalid                 |
| - Error                   |
| - Notification            |
| - Warning                 |
+---------------------------+
| Fields:                   |
| - created (QDateTime)     |
| - message (QString)       |
| - type (Type)             |
+---------------------------+
| Methods:                  |
| - toJson() / fromJson()   |
| - createdString()         |
| - createdStringAM()       |
+---------------------------+
```

**DapNotificationHistory:**
```
+---------------------------+
| DapNotificationHistory    |
| (QAbstractListModel)      |
+---------------------------+
| [Singleton]               |
|                           |
| Storage:                  |
| - QVector<Item> m_list    |
| - Item = isTitle + date + |
|   notification            |
|                           |
| Persistence:              |
| - JSON in QSettings       |
| - Max 50 notifications    |
| - Max 8KB JSON size       |
| - Auto-cleanup >3 days    |
|                           |
| Delayed save (2 sec)      |
+---------------------------+
```

## Диаграмма Потока Данных

```
                    +-------------------+
                    |   User Action /   |
                    |   External Event  |
                    +--------+----------+
                             |
         +-------------------+-------------------+
         |                   |                   |
         v                   v                   v
+----------------+  +----------------+  +----------------+
| Web3 Request   |  | Node Event     |  | UI Operation   |
| (WalletConnect)|  | (socket)       |  | (confirmation) |
+-------+--------+  +-------+--------+  +-------+--------+
        |                   |                   |
        v                   v                   v
+----------------+  +----------------+  +----------------+
|DapModuleWeb3   |  |DapNotify-      |  |DapOperation-   |
|                |  |Controller      |  |UIManager       |
+-------+--------+  +-------+--------+  +-------+--------+
        |                   |                   |
        +-------------------+-------------------+
                            |
                            v
                    +-------+--------+
                    |DapPlatform-    |
                    |Notifier        |
                    +-------+--------+
                            |
            +---------------+---------------+
            |               |               |
            v               v               v
    +-------+----+  +-------+----+  +-------+----+
    |  Desktop   |  |   Mobile   |  |  History   |
    | Tray/Native|  | Push/Local |  | (in-app)   |
    +------------+  +------------+  +------------+
            |               |               |
            v               v               v
    +-------+----+  +-------+----+  +-------+----+
    |   USER     |  |   USER     |  |   USER     |
    | (desktop)  |  | (mobile)   |  | (history)  |
    +------------+  +------------+  +------------+
```

## Особенности и Ограничения

### Desktop (Windows/Linux)
- QSystemTrayIcon требует Qt::Widgets
- Уведомления показываются только когда окно не активно
- Windows: `FlashWindow`, `SetForegroundWindow`
- Linux: поведение зависит от Desktop Environment

### macOS
- Требует разрешения на уведомления (macOS 10.14+)
- Native UNUserNotificationCenter для push-like уведомлений
- Dock bounce для привлечения внимания
- `activateIgnoringOtherApps` для форсированного фокуса

### iOS  
- Локальные уведомления (не push)
- Требует разрешения пользователя
- Badge на иконке приложения
- Callback через delegate при тапе
- Нельзя программно вывести на foreground

### Android
- Notification Channels (Android 8.0+)
- POST_NOTIFICATIONS permission (Android 13+)
- Heads-up уведомления для высокого приоритета
- Full-screen intent для lock screen
- Вибрация через Vibrator/VibratorManager
- PendingIntent для открытия приложения

## Интеграция с Модулями

```
DapModulesController::initModules() {
    // ...
    auto* notifier = Dap::DapPlatformNotifier::instance();
    notifier->initialize();
    s_appEngine->rootContext()->setContextProperty("platformNotifier", notifier);
}
```

**Использование в QML:**
```qml
// Доступ через глобальное свойство
platformNotifier.showNotification("Title", "Message", "info")
platformNotifier.notificationsEnabled = true
```

**Использование в C++:**
```cpp
// Запрос подтверждения транзакции
Dap::DapPlatformNotifier::instance()->showApprovalRequired(
    "dApp Name",
    "sendTransaction",
    requestId,
    QVariantMap{{"network", "Backbone"}, {"amount", "100 CELL"}}
);

// Общее уведомление
Dap::DapPlatformNotifier::instance()->showNotification(
    "Operation Complete",
    "Your transaction was confirmed",
    "info"  // или "warning", "error"
);
```

## Зависимости

| Платформа | Frameworks/Libraries |
|-----------|---------------------|
| Desktop | Qt::Widgets (QSystemTrayIcon, QMenu) |
| macOS | AppKit, UserNotifications |
| iOS | UIKit, UserNotifications |
| Android | androidx.core:core (NotificationCompat) |

## Конфигурация

Настройки сохраняются в QSettings:
- `notifications/enabled` - bool
- `notifications/sound` - bool

История уведомлений сохраняется в:
- `DapDataLocal::NOTIFICATION_HISTORY` - JSON массив

