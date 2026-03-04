#ifndef DAPSYSTEMNOTIFIER_H
#define DAPSYSTEMNOTIFIER_H

#include <QObject>
#include <QString>

/**
 * @brief Abstract interface for OS-level system notifications.
 *
 * Platform-specific implementations:
 *  - DapSystemNotifierDesktop  (Windows / Linux)
 *  - DapSystemNotifierMacOS    (macOS)
 *  - DapSystemNotifierIOS      (iOS)
 *  - DapSystemNotifierAndroid  (Android)
 *
 * Use DapSystemNotifier::create() to obtain the correct implementation.
 */
class DapSystemNotifier : public QObject
{
    Q_OBJECT

public:
    virtual ~DapSystemNotifier() = default;

    /**
     * @brief Initialize the notifier (app icon path, tray setup, etc.)
     */
    virtual void initialize(const QString &appIcon) = 0;

    /**
     * @brief Show an OS-level notification.
     * @param title   Notification title
     * @param message Notification body text
     * @param type    0=Info, 1=Error, 2=Warning
     */
    virtual void showNotification(const QString &title, const QString &message, int type) = 0;

    /**
     * @brief Clear all pending OS notifications.
     */
    virtual void clearAll() = 0;

    /**
     * @brief Request notification permissions from the OS (iOS/Android/macOS).
     */
    virtual void requestPermissions() = 0;

    /**
     * @brief Check if notification permissions are granted.
     */
    virtual bool hasPermissions() const = 0;

    /**
     * @brief Bring the application window to the foreground.
     */
    virtual void bringToForeground() = 0;

    /**
     * @brief Alert the application window (taskbar flash / dock bounce).
     */
    virtual void alertWindow() = 0;

    /**
     * @brief Factory method — creates the correct platform-specific instance.
     */
    static DapSystemNotifier *create(QObject *parent = nullptr);

signals:
    void notificationClicked();
    void permissionsChanged(bool granted);

protected:
    explicit DapSystemNotifier(QObject *parent = nullptr);
};

#endif // DAPSYSTEMNOTIFIER_H
