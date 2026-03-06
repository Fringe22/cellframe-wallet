#ifndef DAPNOTIFICATIONCONTROLLER_H
#define DAPNOTIFICATIONCONTROLLER_H

#include <QObject>
#include <QMutex>
#include <QQueue>
#include <QTimer>
#include <QAbstractListModel>

#include "DapNotificationEntry.h"

class DapSystemNotifier;
class DapNotificationHistoryModel;

/**
 * @brief Unified notification controller — singleton, thread-safe.
 *
 * Manages a queue of in-app toast notifications, OS system notifications,
 * and persistent notification history stored in notifications.json.
 *
 * Accessible from both C++ and QML.
 */
class DapNotificationController : public QObject
{
    Q_OBJECT

    // --- Toast state for QML binding ---
    Q_PROPERTY(bool toastVisible    READ toastVisible    NOTIFY toastVisibleChanged)
    Q_PROPERTY(QString toastMessage READ toastMessage    NOTIFY toastMessageChanged)
    Q_PROPERTY(QString toastTitle   READ toastTitle      NOTIFY toastTitleChanged)
    Q_PROPERTY(int toastType        READ toastType       NOTIFY toastTypeChanged)

    // --- History model for QML ListView ---
    Q_PROPERTY(QAbstractListModel* historyModel READ historyModel CONSTANT)

    // --- Settings ---
    Q_PROPERTY(bool notificationsEnabled READ notificationsEnabled
               WRITE setNotificationsEnabled NOTIFY notificationsEnabledChanged)
    Q_PROPERTY(bool systemNotificationsEnabled READ systemNotificationsEnabled
               WRITE setSystemNotificationsEnabled NOTIFY systemNotificationsEnabledChanged)

public:
    // --- Enums ---
    enum class Type { Info = 0, Error = 1, Warning = 2 };
    Q_ENUM(Type)

    enum TargetFlag
    {
        None    = 0x0,
        InApp   = 0x1,
        System  = 0x2,
        History = 0x4,
        All     = InApp | System | History
    };
    Q_DECLARE_FLAGS(Target, TargetFlag)
    Q_FLAG(Target)

    // --- Singleton ---
    static DapNotificationController *instance();

    // --- Initialization (call once at app startup) ---
    Q_INVOKABLE void initialize(const QString &dataPath, const QString &appIcon = QString());

    // --- Main API ---
    Q_INVOKABLE QString notify(
        const QString &message,
        int type = 0,           // Type::Info
        int target = 0x5,       // InApp | History
        int displayDurationMs = 0);

    Q_INVOKABLE QString notifyWithTitle(
        const QString &title,
        const QString &message,
        int type = 0,
        int target = 0x5,
        int displayDurationMs = 0);

    // --- Convenience shortcuts ---
    Q_INVOKABLE void info(const QString &message, int target = 0x5);
    Q_INVOKABLE void error(const QString &message, int target = 0x5);
    Q_INVOKABLE void warning(const QString &message, int target = 0x5);

    // --- System-only notification ---
    Q_INVOKABLE void systemNotify(const QString &title, const QString &message, int type = 0);

    // --- Queue control ---
    Q_INVOKABLE void dismissCurrent();
    Q_INVOKABLE void clearQueue();
    Q_INVOKABLE void clearAll();

    // --- History ---
    Q_INVOKABLE void clearHistory();
    Q_INVOKABLE int historyCount() const;
    QAbstractListModel *historyModel() const;

    // --- Settings ---
    bool notificationsEnabled() const;
    void setNotificationsEnabled(bool enabled);
    bool systemNotificationsEnabled() const;
    void setSystemNotificationsEnabled(bool enabled);

    // --- Platform ---
    Q_INVOKABLE void bringToForeground();
    Q_INVOKABLE void alertWindow();
    Q_INVOKABLE void requestPermissions();
    Q_INVOKABLE bool hasPermissions() const;

    // --- Toast state (read by QML) ---
    bool toastVisible() const;
    QString toastMessage() const;
    QString toastTitle() const;
    int toastType() const;

signals:
    void notificationReceived(const QString &id, const QString &message, int type);
    void toastVisibleChanged();
    void toastMessageChanged();
    void toastTitleChanged();
    void toastTypeChanged();
    void historyChanged();
    void notificationsEnabledChanged();
    void systemNotificationsEnabledChanged();
    void notificationClicked();

private:
    explicit DapNotificationController(QObject *parent = nullptr);
    ~DapNotificationController() override;

    static DapNotificationController *s_instance;

    // --- Private sub-systems ---
    DapSystemNotifier *m_systemNotifier = nullptr;
    DapNotificationHistoryModel *m_historyModel = nullptr;

    // --- Queue ---
    mutable QMutex m_mutex;
    QQueue<DapNotificationEntry> m_queue;
    DapNotificationEntry m_currentToast;
    bool m_toastVisible = false;
    QTimer *m_displayTimer = nullptr;
    QTimer *m_saveTimer = nullptr;

    // --- Storage ---
    QString m_dataPath;
    static constexpr int MAX_STORED_NOTIFICATIONS = 200;
    static constexpr int MAX_FILE_SIZE_BYTES = 32 * 1024; // 32 KB

    // --- Settings ---
    bool m_notificationsEnabled = true;
    bool m_systemNotificationsEnabled = true;
    bool m_initialized = false;

    // --- Private methods ---
    void enqueue(const DapNotificationEntry &entry, int target);
    void processQueue();
    void showToast(const DapNotificationEntry &entry);
    void hideToast();
    void addToHistory(const DapNotificationEntry &entry);
    void deliverToSystem(const DapNotificationEntry &entry);
    void loadHistory();
    void saveHistory();
    void scheduleSave();
    int defaultDuration(int type) const;
    void ensureGuiThread(std::function<void()> fn);
    QString notificationsFilePath() const;
};

Q_DECLARE_OPERATORS_FOR_FLAGS(DapNotificationController::Target)

// ─── Convenience macros (à la dapDebug / dapWarning / dapError) ─────
#define dapNotifyInfo(msg)    DapNotificationController::instance()->info(msg)
#define dapNotifyError(msg)   DapNotificationController::instance()->error(msg)
#define dapNotifyWarning(msg) DapNotificationController::instance()->warning(msg)

#endif // DAPNOTIFICATIONCONTROLLER_H
