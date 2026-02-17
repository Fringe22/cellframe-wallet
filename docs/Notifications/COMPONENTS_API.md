# API Компонентов Модуля Notifications

## 1. DapPlatformNotifier

### Расположение файлов
```
CellframeWallet/Modules/Notifications/
├── DapPlatformNotifier.h
├── DapPlatformNotifier.cpp
└── os/
    ├── ios/
    │   └── IOSLocalNotification.mm
    └── macos/
        └── DapPlatformNotifier_macos.mm
```

### Namespace
```cpp
namespace Dap {
    class DapPlatformNotifier : public QObject { ... };
}
```

### Singleton Pattern
```cpp
// Получение инстанса
DapPlatformNotifier* notifier = DapPlatformNotifier::instance();

// Инициализация (вызывается один раз при старте)
notifier->initialize(":/icons/app_icon.png");
```

### Public Methods

#### Показ уведомлений

```cpp
/**
 * @brief Показать общее уведомление
 * @param title   Заголовок уведомления
 * @param message Текст сообщения
 * @param type    Тип: "info", "warning", "error"
 */
Q_INVOKABLE void showNotification(
    const QString& title,
    const QString& message,
    const QString& type = "info"
);
```

```cpp
/**
 * @brief Показать уведомление о необходимости подтверждения
 * @param dAppName  Имя dApp или источника запроса
 * @param method    Название метода/операции
 * @param requestId Уникальный ID запроса (для callback)
 * @param params    Дополнительные параметры для отображения
 */
Q_INVOKABLE void showApprovalRequired(
    const QString& dAppName,
    const QString& method,
    const QString& requestId,
    const QVariantMap& params = QVariantMap()
);
```

```cpp
/**
 * @brief Показать уведомление о запросе подключения
 * @param dAppName   Имя dApp
 * @param dAppUrl    URL dApp
 * @param proposalId Уникальный ID предложения
 */
Q_INVOKABLE void showSessionProposal(
    const QString& dAppName,
    const QString& dAppUrl,
    const QString& proposalId
);
```

#### Управление окном приложения

```cpp
/**
 * @brief Попытка вывести окно приложения на передний план
 * Примечание: может быть заблокировано ОС на некоторых платформах
 */
Q_INVOKABLE void bringToForeground();

/**
 * @brief Мигание/алерт окна в taskbar/dock
 */
Q_INVOKABLE void alertWindow();
```

#### Управление уведомлениями

```cpp
/**
 * @brief Очистить все pending уведомления
 */
Q_INVOKABLE void clearAllNotifications();

/**
 * @brief Запросить разрешения на уведомления (iOS/Android 13+)
 */
Q_INVOKABLE void requestPermissions();

/**
 * @brief Проверить наличие разрешений
 * @return true если уведомления разрешены
 */
Q_INVOKABLE bool hasPermissions() const;
```

### Properties (Q_PROPERTY)

```cpp
// Включены ли уведомления (сохраняется в QSettings)
Q_PROPERTY(bool notificationsEnabled 
    READ notificationsEnabled 
    WRITE setNotificationsEnabled 
    NOTIFY notificationsEnabledChanged)

// Включен ли звук уведомлений (сохраняется в QSettings)
Q_PROPERTY(bool soundEnabled 
    READ soundEnabled 
    WRITE setSoundEnabled 
    NOTIFY soundEnabledChanged)
```

### Signals

```cpp
signals:
    /**
     * @brief Клик по уведомлению о подтверждении
     * @param requestId ID запроса для обработки
     */
    void approvalNotificationClicked(const QString& requestId);
    
    /**
     * @brief Клик по уведомлению о предложении сессии
     * @param proposalId ID предложения для обработки
     */
    void proposalNotificationClicked(const QString& proposalId);
    
    /**
     * @brief Клик по любому уведомлению
     */
    void notificationClicked();
    
    /**
     * @brief Изменение разрешений на уведомления
     * @param granted true если разрешения получены
     */
    void permissionsChanged(bool granted);
    
    void notificationsEnabledChanged();
    void soundEnabledChanged();
```

### Использование в QML

```qml
// Доступ через глобальное свойство (установленное в DapModulesController)
Connections {
    target: platformNotifier
    
    function onApprovalNotificationClicked(requestId) {
        console.log("Approval clicked:", requestId)
        // Показать диалог подтверждения
    }
    
    function onProposalNotificationClicked(proposalId) {
        console.log("Proposal clicked:", proposalId)
        // Показать диалог подключения
    }
}

// Показать уведомление из QML
Button {
    onClicked: {
        platformNotifier.showNotification(
            "Transaction Sent",
            "Your transaction has been submitted",
            "info"
        )
    }
}

// Управление настройками
Switch {
    checked: platformNotifier.notificationsEnabled
    onCheckedChanged: platformNotifier.notificationsEnabled = checked
}
```

---

## 2. DapNotifyController

### Расположение файлов
```
cellframe-ui-sdk/wallet/NotifyController/
├── DapNotifyController.h
└── DapNotifyController.cpp
```

### Constructor & Initialization

```cpp
explicit DapNotifyController(QObject *parent = nullptr);

/**
 * @brief Инициализация контроллера с конфигурацией ноды
 * @param config Текущая конфигурация ноды (notify работает только в LOCAL режиме)
 */
void init(const NodeConfig& config);
```

### Properties

```cpp
Q_PROPERTY(bool isConnected READ isConnected NOTIFY notifySocketStateChanged)
```

### Public Slots

```cpp
public slots:
    /**
     * @brief Попытка подключения к ноде
     */
    void tryConnectToNode();
```

### Signals

```cpp
signals:
    /**
     * @brief Изменение состояния сокета
     * @param connectState true если подключен
     */
    void notifySocketStateChanged(bool connectState);
    
    /**
     * @brief Получено обновление состояния сетей
     * @param netState Map с данными о состоянии
     */
    void netStates(QVariantMap netState);
    
    /**
     * @brief Получен список сетей
     */
    void sigNotifyRcvNetList(const QJsonDocument&);
    
    /**
     * @brief Получена информация о сети
     */
    void sigNotifyRcvNetInfo(const QJsonDocument&);
    
    /**
     * @brief Получена информация о всех сетях
     */
    void sigNotifyRcvNetsInfo(const QJsonDocument&);
    
    /**
     * @brief Получен список кошельков
     */
    void sigNotifyRcvWalletList(const QJsonDocument&);
    
    /**
     * @brief Получена информация о кошельке
     */
    void sigNotifyRcvWalletInfo(const QJsonDocument&);
    
    /**
     * @brief Получена информация о всех кошельках
     */
    void sigNotifyRcvWalletsInfo(const QJsonDocument&);
    
    /**
     * @brief Таймаут ожидания данных
     */
    void sigNotifyTimeOut();
```

### Классы сообщений от ноды

| Class Name | JSON Key | Description |
|------------|----------|-------------|
| `NetList` / `net_list` | `networks` (array) | Список сетей |
| `NetsInfo` / `nets_info` | `networks` (object) | Информация о сетях |
| `NetInfo` / `net_info` | - (root object) | Информация о конкретной сети |
| `WalletList` / `wallet_list` | `wallets` (array) | Список кошельков |
| `WalletsInfo` / `wallets_info` | `wallets` (object) | Информация о кошельках |
| `WalletInfo` / `wallet_info` | - (root object) | Информация о кошельке |
| `NetStates` / `net_states` | - (root object) | Состояние сетей |

---

## 3. CellframeNotificationChannel

### Расположение файлов
```
cpp-cellframe/NodeInterface/
├── CellframeNode.h                     # Interface definition
└── notify/
    ├── NotificationChannelLocalSocketImpl.h
    ├── NotificationChannelLocalSocketImpl.cpp
    ├── NotificationChannelTcpSocketImpl.h
    └── NotificationChannelTcpSocketImpl.cpp
```

### Abstract Interface

```cpp
namespace cellframe_node {
namespace notify {

class CellframeNotificationChannel {
public:
    enum E_NOTIFY_STATUS {
        DISCONNECTED,
        CONNECTED,
    };
    
    typedef std::function<void(const std::string &data)> notify_callback_t;
    typedef std::function<void(const E_NOTIFY_STATUS &status)> notify_status_callback_t;
    
    /**
     * @brief Получить текущий статус подключения
     */
    virtual E_NOTIFY_STATUS status() = 0;
    
    /**
     * @brief Добавить callback для получения данных
     */
    void addNotifyDataCallback(notify_callback_t callback);
    
    /**
     * @brief Добавить callback для изменения статуса
     */
    void addNotifyStatusCallback(notify_status_callback_t callback);
    
    /**
     * @brief Очистить все callbacks
     */
    void clearAllCallbacks();

protected:
    void notifyAllCallbacks(const std::string &data);
    void notifyStatusCallbacks(const E_NOTIFY_STATUS &status);
};

}} // namespace
```

### LocalSocket Implementation

```cpp
/**
 * Реализация через Unix Domain Socket / Named Pipe
 * Используется для локальной ноды
 */
class NotificationChannelLocalSocketImpl : public CellframeNotificationChannel {
public:
    NotificationChannelLocalSocketImpl(const std::string &addr);
    virtual E_NOTIFY_STATUS status() override;
    
private:
    QLocalSocket *m_socket;
    std::string m_addr;
};
```

### TcpSocket Implementation

```cpp
/**
 * Реализация через TCP Socket
 * Используется для удаленной ноды
 */
class NotificationChannelTcpSocketImpl : public CellframeNotificationChannel {
public:
    NotificationChannelTcpSocketImpl(const std::string &addr, int port);
    virtual E_NOTIFY_STATUS status() override;
    
private:
    QTcpSocket *m_socket;
    std::string m_addr;
    int m_port;
};
```

### Получение канала уведомлений

```cpp
// Через интерфейс ноды
auto nodeInterface = cellframe_node::getCellframeNodeInterface("local");
auto notifyChannel = nodeInterface->openNotificationChannel();

// Добавление callbacks
notifyChannel->addNotifyDataCallback([](const std::string &data) {
    QJsonDocument doc = QJsonDocument::fromJson(data.c_str());
    // Обработка данных
});

notifyChannel->addNotifyStatusCallback([](E_NOTIFY_STATUS status) {
    if (status == CONNECTED) {
        // Подключен
    } else {
        // Отключен
    }
});
```

---

## 4. DapNotification

### Расположение файлов
```
dap-ui-sdk/core/
├── DapNotification.h
└── DapNotification.cpp
```

### Enum Types

```cpp
enum class Type {
    Invalid,
    Error,
    Notification,
    Warning
};

enum class FieldId {
    invalid,
    created,
    message,
    type,
    SIZE,
};
```

### Constructors

```cpp
DapNotification(QObject *parent = nullptr);
DapNotification(const DapNotification &source);
DapNotification(DapNotification &&source) noexcept;
DapNotification(const QDateTime &created, const QString &message, Type type);
```

### Properties

```cpp
// Дата/время создания
const QDateTime& created() const;
QString createdString() const;        // "hh:mm:ss dd.MM.yyyy"
QString createdStringAM() const;      // "hh:mm AP"
void setCreated(const QDateTime &value);
void setCreated(const QString &value);

// Текст уведомления
const QString& message() const;
void setMessage(const QString &value);

// Тип уведомления
Type type() const;
void setType(Type value);
```

### JSON Serialization

```cpp
static DapNotification fromJson(const QJsonObject &source);
QJsonObject toJson() const;
```

### JSON Format

```json
{
    "created": "14:30:45 25.12.2024",
    "message": "Transaction confirmed",
    "type": 2
}
```

---

## 5. DapNotificationHistory

### Расположение файлов
```
dap-ui-sdk/core/
├── DapNotificationHistory.h
└── DapNotificationHistory.cpp
```

### Singleton Pattern

```cpp
static DapNotificationHistory* instance();
```

### Internal Structure

```cpp
struct Item {
    bool isTitle;                    // true = заголовок с датой
    QDate titleDate;                 // Дата для заголовка
    DapNotification notification;    // Само уведомление
};
```

### Public Methods

```cpp
/**
 * @brief Добавить уведомление в историю
 * @param message Текст сообщения
 * @param type    Тип уведомления
 * 
 * Автоматически:
 * - Добавляет заголовок даты если новый день
 * - Игнорирует дубликаты (тот же текст в ту же минуту)
 * - Запускает отложенное сохранение
 */
void append(const QString &message, DapNotification::Type type);

/**
 * @brief Очистить всю историю
 */
void clear();

/**
 * @brief Загрузить из хранилища
 */
void load();

/**
 * @brief Сохранить в хранилище
 */
void save();

/**
 * @brief Удалить устаревшие записи (>3 дней)
 */
void removeOutdated();
```

### QAbstractListModel Roles

```cpp
enum class FieldId {
    invalid,
    created,      // QString - время создания
    message,      // QString - текст сообщения
    type,         // int - тип уведомления
    isTitle,      // bool - это заголовок?
    titleDate,    // QString - дата заголовка ("December 25")
    typeString,   // QString - тип в виде строки ("Error"/"Warning"/"Notification")
    createdTime,  // QString - время в формате AM/PM
    size,
};
```

### Ограничения хранилища

| Параметр | Значение |
|----------|----------|
| MAX_NOTIFICATIONS | 50 записей |
| MAX_JSON_SIZE | 8000 байт |
| MAX_AGE | 3 дня |
| SAVE_DELAY | 2 секунды |

### Использование в QML

```qml
ListView {
    model: DapNotificationHistory
    
    delegate: Item {
        // Заголовок с датой
        visible: model.isTitle
        Text { text: model.titleDate }  // "December 25"
        
        // Уведомление
        visible: !model.isTitle
        Text { text: model.typeString }  // "Error", "Warning", etc
        Text { text: model.message }
        Text { text: model.createdTime } // "2:30 PM"
    }
}
```

---

## 6. Platform-Specific C Functions

### macOS (extern "C")

```cpp
// DapPlatformNotifier_macos.mm

// Bounce dock icon
void macOSRequestUserAttention();
void macOSCancelUserAttention();

// Activate app
void macOSActivateApp();

// Native notifications
void macOSShowNotification(const char* title, const char* message, const char* identifier);
void macOSRequestNotificationPermissions();
bool macOSHasNotificationPermissions();

// Dock badge
void macOSSetDockBadge(const char* badgeText);
void macOSClearDockBadge();
```

### iOS (extern "C")

```cpp
// IOSLocalNotification.mm

// Initialization
void ios_initNotifications();

// Permissions
void ios_requestNotificationPermissions();
bool ios_hasNotificationPermissions();

// Show notifications
void ios_showLocalNotification(
    const char* title, 
    const char* body, 
    const char* identifier, 
    int badge, 
    double delaySeconds
);
void ios_showApprovalNotification(
    const char* dAppName, 
    const char* method, 
    const char* requestId
);
void ios_showProposalNotification(
    const char* dAppName, 
    const char* dAppUrl, 
    const char* proposalId
);

// Cleanup
void ios_clearNotifications();
void ios_setBadge(int badge);
void ios_clearBadge();
```

### Android (Java static methods)

```java
// WalletConnectNotifier.java

// Channels
public static void createNotificationChannels(Context context);

// Show notifications  
public static void showNotification(
    Context context, 
    String title, 
    String message, 
    String channelId, 
    boolean highPriority
);
public static void showApprovalNotification(
    Context context, 
    String dAppName, 
    String method, 
    String requestId
);
public static void showProposalNotification(
    Context context, 
    String dAppName, 
    String dAppUrl, 
    String proposalId
);

// Control
public static void bringToForeground(Context context);
public static void cancelAll(Context context);
public static void cancelByChannel(Context context, String channelId);
public static boolean hasNotificationPermission(Context context);
```

### Android Notification Channels

| Channel ID | Name | Importance | Features |
|------------|------|------------|----------|
| `approval_channel` | Transaction Approvals | HIGH | DND bypass, vibration, lights |
| `proposal_channel` | Connection Requests | HIGH | Lights, vibration |
| `general_channel` | General Notifications | DEFAULT | Standard |

