/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef DAP_PLATFORM_NOTIFIER_H
#define DAP_PLATFORM_NOTIFIER_H

#include <QObject>
#include <QString>
#include <QVariantMap>

#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS)
#include <QSystemTrayIcon>
#include <QMenu>
#endif

class QWindow;

namespace Dap {

/**
 * @brief Cross-platform notification system for wallet notifications
 * 
 * Platform-specific implementations:
 * - Desktop (Windows/macOS/Linux): QSystemTrayIcon with native notifications
 * - Android: Notification with PendingIntent to bring app to foreground
 * - iOS: UNUserNotificationCenter local notifications
 * 
 * This is a general-purpose notifier that can be used by any wallet module
 * (Web3, transactions, staking events, etc.)
 * 
 * Usage:
 *   DapPlatformNotifier::instance()->showNotification("Title", "Message", "info");
 */
class DapPlatformNotifier : public QObject {
    Q_OBJECT
    
    Q_PROPERTY(bool notificationsEnabled READ notificationsEnabled WRITE setNotificationsEnabled NOTIFY notificationsEnabledChanged)
    Q_PROPERTY(bool soundEnabled READ soundEnabled WRITE setSoundEnabled NOTIFY soundEnabledChanged)

public:
    /**
     * @brief Get singleton instance
     */
    static DapPlatformNotifier* instance();
    
    /**
     * @brief Initialize the notifier (call once at app startup)
     * @param appIcon Path to application icon
     */
    Q_INVOKABLE void initialize(const QString& appIcon = QString());
    
    /**
     * @brief Show notification that approval is required
     * @param dAppName Name of the dApp requesting approval
     * @param method Method name (e.g., "sendTransaction")
     * @param requestId Unique request ID for callback
     * @param params Optional additional parameters for display
     */
    Q_INVOKABLE void showApprovalRequired(
        const QString& dAppName,
        const QString& method,
        const QString& requestId,
        const QVariantMap& params = QVariantMap()
    );
    
    /**
     * @brief Show notification for new session proposal
     * @param dAppName Name of the dApp
     * @param dAppUrl URL of the dApp
     * @param proposalId Unique proposal ID
     */
    Q_INVOKABLE void showSessionProposal(
        const QString& dAppName,
        const QString& dAppUrl,
        const QString& proposalId
    );
    
    /**
     * @brief Show generic notification
     * @param title Notification title
     * @param message Notification message
     * @param type Type: "info", "warning", "error"
     */
    Q_INVOKABLE void showNotification(
        const QString& title,
        const QString& message,
        const QString& type = "info"
    );
    
    /**
     * @brief Try to bring app window to foreground
     * Note: May be blocked by OS on some platforms
     */
    Q_INVOKABLE void bringToForeground();
    
    /**
     * @brief Flash/alert the window in taskbar/dock
     */
    Q_INVOKABLE void alertWindow();
    
    /**
     * @brief Clear all pending notifications
     */
    Q_INVOKABLE void clearAllNotifications();
    
    /**
     * @brief Request notification permissions (iOS/Android 13+)
     */
    Q_INVOKABLE void requestPermissions();
    
    /**
     * @brief Check if notifications are permitted
     */
    Q_INVOKABLE bool hasPermissions() const;
    
    // Properties
    bool notificationsEnabled() const { return m_notificationsEnabled; }
    void setNotificationsEnabled(bool enabled);
    
    bool soundEnabled() const { return m_soundEnabled; }
    void setSoundEnabled(bool enabled);

signals:
    /**
     * @brief Emitted when user clicks on approval notification
     */
    void approvalNotificationClicked(const QString& requestId);
    
    /**
     * @brief Emitted when user clicks on session proposal notification
     */
    void proposalNotificationClicked(const QString& proposalId);
    
    /**
     * @brief Emitted when any notification is clicked
     */
    void notificationClicked();
    
    /**
     * @brief Emitted when notification permissions change
     */
    void permissionsChanged(bool granted);
    
    void notificationsEnabledChanged();
    void soundEnabledChanged();

private:
    explicit DapPlatformNotifier(QObject* parent = nullptr);
    ~DapPlatformNotifier();
    
    static DapPlatformNotifier* s_instance;
    
    bool m_initialized = false;
    bool m_notificationsEnabled = true;
    bool m_soundEnabled = true;
    QString m_pendingRequestId;
    QString m_pendingProposalId;
    
#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS)
    // Desktop implementation
    QSystemTrayIcon* m_trayIcon = nullptr;
    QMenu* m_trayMenu = nullptr;
    
    void initDesktopTray(const QString& iconPath);
    void showDesktopNotification(const QString& title, const QString& message, 
                                  QSystemTrayIcon::MessageIcon icon = QSystemTrayIcon::Information);
    void onTrayMessageClicked();
    void onTrayActivated(QSystemTrayIcon::ActivationReason reason);
#endif

#ifdef Q_OS_ANDROID
    void showAndroidNotification(const QString& title, const QString& message, 
                                  const QString& channelId, bool highPriority = true);
    void bringAndroidToForeground();
    void vibrateDevice(int durationMs = 200);
#endif

#ifdef Q_OS_IOS
    void initIOSNotifications();
    void showIOSNotification(const QString& title, const QString& message,
                              const QString& identifier, int badge = 0);
    void requestIOSPermissions();
    bool hasIOSPermissions() const;
#endif
};

} // namespace Dap

#endif // DAP_PLATFORM_NOTIFIER_H

