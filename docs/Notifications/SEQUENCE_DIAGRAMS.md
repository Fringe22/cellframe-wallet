# Диаграммы Последовательностей - Модуль Notifications

## 1. Поток Уведомления о Подтверждении Транзакции (Web3)

```
+--------+    +-------------+    +----------------+    +-------------------+
| dApp   |    |DapModuleWeb3|    |DapPlatform-    |    | Platform Specific |
|(browser)|    |             |    |Notifier        |    | (iOS/Android/     |
|        |    |             |    |                |    |  Desktop)         |
+---+----+    +------+------+    +-------+--------+    +--------+----------+
    |                |                   |                      |
    | eth_sendTransaction               |                      |
    |--------------->|                   |                      |
    |                |                   |                      |
    |                | Check if app      |                      |
    |                | is foreground     |                      |
    |                |                   |                      |
    |                |                   |                      |
    |           [App in background]      |                      |
    |                |                   |                      |
    |                |showApprovalRequired                      |
    |                |------------------>|                      |
    |                |                   |                      |
    |                |                   | Store pendingRequestId
    |                |                   |                      |
    |                |                   | Platform dispatch    |
    |                |                   |--------------------->|
    |                |                   |                      |
    |                |                   |                      | Show notification
    |                |                   |                      | (push/toast/tray)
    |                |                   |                      |
    |                |                   |                      |<--User taps
    |                |                   |                      |
    |                |                   |<--Callback-----------|
    |                |                   |                      |
    |                | approvalNotification                     |
    |                | Clicked(requestId)|                      |
    |                |<------------------|                      |
    |                |                   |                      |
    |                | bringToForeground()|                     |
    |                |------------------>|                      |
    |                |                   |                      |
    |                | Show approval     |                      |
    |                | dialog in app     |                      |
    |                |                   |                      |
+---+----+    +------+------+    +-------+--------+    +--------+----------+
```

## 2. Поток Уведомления от Ноды (Node Events)

```
+-------------+    +-------------+    +-----------------+    +-------------+
|Cellframe    |    |Notification |    |DapNotify-       |    |App UI       |
|Node         |    |Channel      |    |Controller       |    |Components   |
|(процесс)    |    |(socket impl)|    |                 |    |             |
+------+------+    +------+------+    +--------+--------+    +------+------+
       |                 |                     |                    |
       | JSON message    |                     |                    |
       | via socket      |                     |                    |
       |---------------->|                     |                    |
       |                 |                     |                    |
       |                 | socketReadyRead()   |                    |
       |                 |-------------------->|                    |
       |                 |                     |                    |
       |                 |                     | parseData()        |
       |                 |                     |                    |
       |                 |                     | Emit signal        |
       |                 |                     | based on class:    |
       |                 |                     |                    |
       |                 |                     |   [NetList]        |
       |                 |                     |   sigNotifyRcv-    |
       |                 |                     |   NetList()        |
       |                 |                     |------------------->|
       |                 |                     |                    |
       |                 |                     |   [WalletInfo]     |
       |                 |                     |   sigNotifyRcv-    |
       |                 |                     |   WalletInfo()     |
       |                 |                     |------------------->|
       |                 |                     |                    |
       |                 |                     |   [NetStates]      |
       |                 |                     |   netStates()      |
       |                 |                     |------------------->|
       |                 |                     |                    |
       |  Socket disconnected                  |                    |
       |                 |                     |                    |
       |              X  |                     |                    |
       |                 |                     |                    |
       |                 | socketStateChanged  |                    |
       |                 | (Disconnected)      |                    |
       |                 |-------------------->|                    |
       |                 |                     |                    |
       |                 |                     | notifySocket-      |
       |                 |                     | StateChanged(false)|
       |                 |                     |------------------->|
       |                 |                     |                    |
       |                 |  [1 sec timer]      |                    |
       |                 |  reconnect          |                    |
       |                 |<--------------------|                    |
       |                 |                     |                    |
+------+------+    +------+------+    +--------+--------+    +------+------+
```

## 3. Инициализация Системы Уведомлений

```
+----------------+    +----------------+    +------------------+
|DapModules-     |    |DapPlatform-    |    |Platform Specific |
|Controller      |    |Notifier        |    |Implementation    |
+-------+--------+    +-------+--------+    +--------+---------+
        |                     |                      |
        | initModules()       |                      |
        |                     |                      |
        | instance()          |                      |
        |-------------------->|                      |
        |                     | [create singleton]   |
        |                     |                      |
        |                     | Load settings        |
        |                     | from QSettings       |
        |                     |                      |
        |<--------------------|                      |
        |                     |                      |
        | initialize()        |                      |
        |-------------------->|                      |
        |                     |                      |
        |                     | Platform detection   |
        |                     | #ifdef Q_OS_*        |
        |                     |                      |
        |                [DESKTOP]                   |
        |                     |                      |
        |                     | initDesktopTray()    |
        |                     |--------------------->|
        |                     |                      |
        |                     |                      | Create QSystemTrayIcon
        |                     |                      | Create context menu
        |                     |                      | Connect signals
        |                     |                      | Show tray icon
        |                     |                      |
        |                [macOS]                     |
        |                     |                      |
        |                     | macOSRequest-        |
        |                     | NotificationPerm()   |
        |                     |--------------------->|
        |                     |                      |
        |                     |                      | Request from system
        |                     |                      | Set delegate
        |                     |                      |
        |                [iOS]                       |
        |                     |                      |
        |                     | initIOSNotifications |
        |                     |--------------------->|
        |                     |                      |
        |                     |                      | ios_initNotifications()
        |                     |                      | Set delegate
        |                     |                      |
        |                     | m_initialized = true |
        |                     |                      |
        |<--------------------|                      |
        |                     |                      |
        | setContextProperty  |                      |
        | ("platformNotifier")|                      |
        |                     |                      |
+-------+--------+    +-------+--------+    +--------+---------+
```

## 4. Показ Уведомления (Desktop Flow)

```
+----------------+    +----------------+    +-------------+    +----------+
|Caller          |    |DapPlatform-    |    |QSystemTray- |    |Desktop   |
|(Module/Ctrl)   |    |Notifier        |    |Icon         |    |System    |
+-------+--------+    +-------+--------+    +------+------+    +----+-----+
        |                     |                    |                |
        | showNotification()  |                    |                |
        |-------------------->|                    |                |
        |                     |                    |                |
        |                     | Check m_notif-     |                |
        |                     | icationsEnabled    |                |
        |                     |                    |                |
        |                [disabled]                |                |
        |                     | return early       |                |
        |<--------------------|                    |                |
        |                     |                    |                |
        |                [enabled]                 |                |
        |                     |                    |                |
        |                     | Check if window    |                |
        |                     | is active          |                |
        |                     |                    |                |
        |             [window active]              |                |
        |                     | Skip notification  |                |
        |                     | (user sees UI)     |                |
        |<--------------------|                    |                |
        |                     |                    |                |
        |           [window NOT active]            |                |
        |                     |                    |                |
        |                [macOS]                   |                |
        |                     |                    |                |
        |                     | macOSShow-         |                |
        |                     | Notification()     |                |
        |                     |----------------------------------->|
        |                     |                    |                |
        |                     |                    |                | Show
        |                     |                    |                | native
        |                     |                    |                | banner
        |                     |                    |                |
        |              [Win/Linux]                 |                |
        |                     |                    |                |
        |                     | showMessage()      |                |
        |                     |------------------>|                |
        |                     |                    |                |
        |                     |                    | showMessage()  |
        |                     |                    |--------------->|
        |                     |                    |                |
        |                     |                    |                | Show
        |                     |                    |                | balloon
        |                     |                    |                | tip
        |                     |                    |                |
        |<--------------------|                    |                |
        |                     |                    |                |
        |                     |         [User clicks notification] |
        |                     |                    |<---------------|
        |                     |                    |                |
        |                     | messageClicked()   |                |
        |                     |<-------------------|                |
        |                     |                    |                |
        |                     | bringToForeground()|                |
        |                     |                    |                |
        |                     | emit approvalNot-  |                |
        |                     | ificationClicked() |                |
        |                     | (if pending)       |                |
        |                     |                    |                |
+-------+--------+    +-------+--------+    +------+------+    +----+-----+
```

## 5. Показ Уведомления (Android Flow)

```
+----------------+    +----------------+    +-----------------+    +--------+
|Caller          |    |DapPlatform-    |    |WalletConnect-   |    |Android |
|(C++)           |    |Notifier (JNI)  |    |Notifier (Java)  |    |System  |
+-------+--------+    +-------+--------+    +--------+--------+    +---+----+
        |                     |                      |                 |
        | showApproval-       |                      |                 |
        | Required()          |                      |                 |
        |-------------------->|                      |                 |
        |                     |                      |                 |
        |                     | Check app state      |                 |
        |                     |                      |                 |
        |             [App Active]                   |                 |
        |                     |                      |                 |
        |                     | vibrateDevice()      |                 |
        |                     | (only vibrate)       |                 |
        |                     |----------------------+---------------->|
        |                     |                      |                 |
        |           [App in Background]              |                 |
        |                     |                      |                 |
        |                     | showAndroid-         |                 |
        |                     | Notification()       |                 |
        |                     |--------------------->|                 |
        |                     |                      |                 |
        |                     |                      | createNotif-    |
        |                     |                      | icationChannels |
        |                     |                      |---------------->|
        |                     |                      |                 |
        |                     |                      | Create          |
        |                     |                      | PendingIntent   |
        |                     |                      |                 |
        |                     |                      | NotificationCompat
        |                     |                      | .Builder()      |
        |                     |                      |                 |
        |                     |                      | .setPriority    |
        |                     |                      | (HIGH)          |
        |                     |                      |                 |
        |                     |                      | .setFullScreen- |
        |                     |                      | Intent()        |
        |                     |                      |                 |
        |                     |                      | notify()        |
        |                     |                      |---------------->|
        |                     |                      |                 |
        |                     |                      |                 | Heads-up
        |                     |                      |                 | notification
        |                     |                      |                 |
        |                     |                      | vibrate()       |
        |                     |                      |---------------->|
        |                     |                      |                 |
        |                     | bringAndroid-        |                 |
        |                     | ToForeground()       |                 |
        |                     |--------------------->|                 |
        |                     |                      |                 |
        |                     |                      | bringTo-        |
        |                     |                      | Foreground()    |
        |                     |                      |                 |
        |                     |                      | startActivity   |
        |                     |                      | (FLAG_NEW_TASK) |
        |                     |                      |---------------->|
        |                     |                      |                 |
+-------+--------+    +-------+--------+    +--------+--------+    +---+----+
```

## 6. Показ Уведомления (iOS Flow)

```
+----------------+    +----------------+    +------------------+    +--------+
|Caller          |    |DapPlatform-    |    |IOSLocalNotif-    |    |iOS     |
|(C++)           |    |Notifier        |    |ication.mm        |    |System  |
+-------+--------+    +-------+--------+    +--------+---------+    +---+----+
        |                     |                      |                 |
        | showApproval-       |                      |                 |
        | Required()          |                      |                 |
        |-------------------->|                      |                 |
        |                     |                      |                 |
        |                     | Check app state      |                 |
        |                     |                      |                 |
        |             [App Active]                   |                 |
        |                     |                      |                 |
        |                     | Skip notification    |                 |
        |                     | (user sees dialog)   |                 |
        |<--------------------|                      |                 |
        |                     |                      |                 |
        |           [App in Background]              |                 |
        |                     |                      |                 |
        |                     | showIOSNotification()|                 |
        |                     |--------------------->|                 |
        |                     |                      |                 |
        |                     |                      | ios_showLocal-  |
        |                     |                      | Notification()  |
        |                     |                      |                 |
        |                     |                      | Check           |
        |                     |                      | permissions     |
        |                     |                      |                 |
        |                 [No permission]            |                 |
        |                     |                      |                 |
        |                     |                      | Request         |
        |                     |                      | permissions     |
        |                     |                      |---------------->|
        |                     |                      |                 |
        |                [Has permission]            |                 |
        |                     |                      |                 |
        |                     |                      | UNMutableNo-    |
        |                     |                      | tificationContent
        |                     |                      |                 |
        |                     |                      | UNNotification- |
        |                     |                      | Request         |
        |                     |                      |                 |
        |                     |                      | addNotification-|
        |                     |                      | Request()       |
        |                     |                      |---------------->|
        |                     |                      |                 |
        |                     |                      |                 | Show
        |                     |                      |                 | banner
        |                     |                      |                 | + badge
        |                     |                      |                 |
        |                     |          [User taps notification]     |
        |                     |                      |<----------------|
        |                     |                      |                 |
        |                     |                      | didReceiveNo-   |
        |                     |                      | tificationResp. |
        |                     |                      |                 |
        |                     |                      | iosNotification-|
        |                     |                      | Callback()      |
        |                     |<---------------------|                 |
        |                     |                      |                 |
        |                     | QMetaObject::        |                 |
        |                     | invokeMethod         |                 |
        |                     | (thread safety)      |                 |
        |                     |                      |                 |
        |                     | emit approvalNo-     |                 |
        |                     | tificationClicked()  |                 |
        |                     |                      |                 |
+-------+--------+    +-------+--------+    +--------+---------+    +---+----+
```

## 7. In-App Notification History Flow

```
+----------------+    +----------------+    +----------------+    +-----------+
|Source          |    |DapNotification-|    |DapDataLocal    |    |QML UI     |
|(Error/Warning) |    |History         |    |(Storage)       |    |(ListView) |
+-------+--------+    +-------+--------+    +-------+--------+    +-----+-----+
        |                     |                     |                   |
        | append(msg, type)   |                     |                   |
        |-------------------->|                     |                   |
        |                     |                     |                   |
        |                     | Check duplicates    |                   |
        |                     | (same msg, minute)  |                   |
        |                     |                     |                   |
        |              [Duplicate]                  |                   |
        |                     | return early        |                   |
        |<--------------------|                     |                   |
        |                     |                     |                   |
        |            [New notification]             |                   |
        |                     |                     |                   |
        |                     | Check if new day    |                   |
        |                     |                     |                   |
        |              [New day]                    |                   |
        |                     |                     |                   |
        |                     | beginInsertRows()   |                   |
        |                     | Insert title item   |                   |
        |                     | (date header)       |                   |
        |                     | endInsertRows()     |                   |
        |                     |-----------------------------------------|
        |                     |                     |                   |
        |                     | beginInsertRows()   |                   |
        |                     | Insert notification |                   |
        |                     | endInsertRows()     |                   |
        |                     |-----------------------------------------|
        |                     |                     |                   |
        |                     | _delayedSave()      |                   |
        |                     |                     |                   |
        |                     |    [2 sec timer]    |                   |
        |                     |                     |                   |
        |                     | Remove >3 days old  |                   |
        |                     |                     |                   |
        |                     | Limit to 50 items   |                   |
        |                     |                     |                   |
        |                     | Check JSON size     |                   |
        |                     | (max 8KB)           |                   |
        |                     |                     |                   |
        |                     | saveToSettings()    |                   |
        |                     |-------------------->|                   |
        |                     |                     |                   |
        |                     |                     | Write to         |
        |                     |                     | QSettings        |
        |                     |                     |                   |
        |                     |                     |                   |
        |         [App startup - load()]            |                   |
        |                     |                     |                   |
        |                     | loadFromSettings()  |                   |
        |                     |-------------------->|                   |
        |                     |                     |                   |
        |                     | Parse JSON array    |                   |
        |                     |                     |                   |
        |                     | Skip items >3 days  |                   |
        |                     |                     |                   |
        |                     | beginResetModel()   |                   |
        |                     | Populate m_list     |                   |
        |                     | endResetModel()     |                   |
        |                     |-----------------------------------------|
        |                     |                     |                   |
+-------+--------+    +-------+--------+    +-------+--------+    +-----+-----+
```

## 8. Node Notification Channel Connection

```
+-------------+    +----------------+    +----------------+    +-------------+
|ICellframe-  |    |NotificationCh- |    |QLocalSocket/   |    |Cellframe    |
|Node         |    |annelImpl       |    |QTcpSocket      |    |Node Process |
+------+------+    +-------+--------+    +-------+--------+    +------+------+
       |                   |                     |                    |
       | openNotification- |                     |                    |
       | Channel()         |                     |                    |
       |------------------>|                     |                    |
       |                   |                     |                    |
       |                   | Create socket       |                    |
       |                   |-------------------->|                    |
       |                   |                     |                    |
       |                   | Connect signals:    |                    |
       |                   | - readyRead         |                    |
       |                   | - stateChanged      |                    |
       |                   |                     |                    |
       |                   | connectToServer/    |                    |
       |                   | connectToHost       |                    |
       |                   |-------------------->|                    |
       |                   |                     |                    |
       |                   |                     | Connect to         |
       |                   |                     | node socket        |
       |                   |                     |------------------->|
       |                   |                     |                    |
       |                   |                     |<---- Connected ----|
       |                   |                     |                    |
       |                   | stateChanged        |                    |
       |                   | (Connected)         |                    |
       |                   |<--------------------|                    |
       |                   |                     |                    |
       |                   | notifyStatus-       |                    |
       |                   | Callbacks(CONNECTED)|                    |
       |<------------------|                     |                    |
       |                   |                     |                    |
       |                   |                     |<-- JSON data ------|
       |                   |                     |                    |
       |                   | readyRead()         |                    |
       |                   |<--------------------|                    |
       |                   |                     |                    |
       |                   | readAll()           |                    |
       |                   |-------------------->|                    |
       |                   |                     |                    |
       |                   | Split by \x00       |                    |
       |                   | Parse JSON          |                    |
       |                   |                     |                    |
       |                   | notifyAll-          |                    |
       |                   | Callbacks(data)     |                    |
       |<------------------|                     |                    |
       |                   |                     |                    |
       |                   |        [Connection lost]                 |
       |                   |                     |                    |
       |                   |                     |X--- Disconnected---|
       |                   |                     |                    |
       |                   | stateChanged        |                    |
       |                   | (Disconnected)      |                    |
       |                   |<--------------------|                    |
       |                   |                     |                    |
       |                   | notifyStatus-       |                    |
       |                   | Callbacks(DISCONN.) |                    |
       |<------------------|                     |                    |
       |                   |                     |                    |
       |                   | QTimer::singleShot  |                    |
       |                   | (1000ms, reconnect) |                    |
       |                   |                     |                    |
       |                   |    [Timer fires]    |                    |
       |                   |                     |                    |
       |                   | connectToServer()   |                    |
       |                   |-------------------->|                    |
       |                   |                     |                    |
+------+------+    +-------+--------+    +-------+--------+    +------+------+
```

