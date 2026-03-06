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

namespace Dap {

/**
 * @brief Cross-platform notification system for wallet notifications
 *
 * Platform-specific behaviour is implemented in separate .cpp files
 * compiled only for their target OS (see CMakeLists.txt):
 *   - DapPlatformNotifier.cpp          — common (all platforms)
 *   - os/DapPlatformNotifierDesktop.cpp — Windows / Linux
 *   - os/macos/DapPlatformNotifierMacOS.cpp — macOS
 *   - os/android/DapPlatformNotifierAndroid.cpp — Android
 *   - os/ios/DapPlatformNotifierIOS.cpp — iOS
 *
 * Usage:
 *   DapPlatformNotifier::instance()->showNotification("Title", "Message", "info");
 */
class DapPlatformNotifier : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool notificationsEnabled READ notificationsEnabled WRITE setNotificationsEnabled NOTIFY notificationsEnabledChanged)
    Q_PROPERTY(bool soundEnabled READ soundEnabled WRITE setSoundEnabled NOTIFY soundEnabledChanged)

public:
    static DapPlatformNotifier* instance();

    Q_INVOKABLE void initialize(const QString& appIcon = QString());

    Q_INVOKABLE void showApprovalRequired(
        const QString& dAppName,
        const QString& method,
        const QString& requestId,
        const QVariantMap& params = QVariantMap());

    Q_INVOKABLE void showSessionProposal(
        const QString& dAppName,
        const QString& dAppUrl,
        const QString& proposalId);

    Q_INVOKABLE void showNotification(
        const QString& title,
        const QString& message,
        const QString& type = "info");

    Q_INVOKABLE void bringToForeground();
    Q_INVOKABLE void alertWindow();
    Q_INVOKABLE void clearAllNotifications();
    Q_INVOKABLE void requestPermissions();
    Q_INVOKABLE bool hasPermissions() const;

    // Properties
    bool notificationsEnabled() const { return m_notificationsEnabled; }
    void setNotificationsEnabled(bool enabled);

    bool soundEnabled() const { return m_soundEnabled; }
    void setSoundEnabled(bool enabled);

signals:
    void approvalNotificationClicked(const QString& requestId);
    void proposalNotificationClicked(const QString& proposalId);
    void notificationClicked();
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

    // ── Platform-specific private API ──
    // Implemented in per-platform .cpp files.
    void platformInit(const QString& appIcon);
    void platformCleanup();
    void platformShowNotification(const QString& title, const QString& message, const QString& type);
    void platformShowApproval(const QString& title, const QString& message);
    void platformShowProposal(const QString& title, const QString& message);
    void platformBringToForeground();
    void platformAlertWindow();
    void platformClearAll();
    void platformRequestPermissions();
    bool platformHasPermissions() const;
};

} // namespace Dap

#endif // DAP_PLATFORM_NOTIFIER_H
