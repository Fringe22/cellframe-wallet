/*
 * DapPlatformNotifier — iOS implementation.
 * Compiled only on iOS (see CMakeLists.txt).
 *
 * Uses native UNUserNotificationCenter via the C helpers defined
 * in IOSLocalNotification.mm (same directory).
 */

#include "DapPlatformNotifier.h"

#include <QGuiApplication>
#include <QDebug>
#include <QMetaObject>

// C helpers implemented in IOSLocalNotification.mm
extern "C" {
    void ios_initNotifications();
    void ios_requestNotificationPermissions();
    bool ios_hasNotificationPermissions();
    void ios_showLocalNotification(const char* title, const char* body,
                                   const char* identifier, int badge, double delaySeconds);
    void ios_clearNotifications();
}

static const char* LOG_TAG = "[PlatformNotifier:iOS]";

namespace Dap {

// ─── Helpers ────────────────────────────────────────────────────────

static void showIOSNotification(const QString& title, const QString& message,
                                 const QString& identifier, int badge = 0)
{
    // Only show if app is in background
    if (QGuiApplication::applicationState() == Qt::ApplicationActive) {
        qDebug() << LOG_TAG << "App is in foreground, skipping iOS notification";
        return;
    }

    ios_showLocalNotification(
        title.toUtf8().constData(),
        message.toUtf8().constData(),
        identifier.toUtf8().constData(),
        badge,
        0.0); // immediate

    qDebug() << LOG_TAG << "iOS notification sent:" << title;
}

// ─── Platform interface implementation ──────────────────────────────

void DapPlatformNotifier::platformInit(const QString& /*appIcon*/) {
    ios_initNotifications();
    qInfo() << LOG_TAG << "iOS notifications initialized";
}

void DapPlatformNotifier::platformCleanup() {
    // Nothing to clean up on iOS.
}

void DapPlatformNotifier::platformShowNotification(const QString& title, const QString& message,
                                                    const QString& /*type*/)
{
    showIOSNotification(title, message, "general", 0);
}

void DapPlatformNotifier::platformShowApproval(const QString& title, const QString& message) {
    showIOSNotification(title, message,
                        QString("approval_%1").arg(m_pendingRequestId), 1);
}

void DapPlatformNotifier::platformShowProposal(const QString& title, const QString& message) {
    showIOSNotification(title, message,
                        QString("proposal_%1").arg(m_pendingProposalId), 1);
}

void DapPlatformNotifier::platformBringToForeground() {
    // iOS doesn't allow programmatic foreground bringing.
    // User must tap the notification.
}

void DapPlatformNotifier::platformAlertWindow() {
    // iOS uses badges; nothing else to do.
}

void DapPlatformNotifier::platformClearAll() {
    ios_clearNotifications();
}

void DapPlatformNotifier::platformRequestPermissions() {
    ios_requestNotificationPermissions();
}

bool DapPlatformNotifier::platformHasPermissions() const {
    return ios_hasNotificationPermissions();
}

// ─── C callback for iOS notification tap ────────────────────────────

extern "C" void iosNotificationCallback(const char* identifier) {
    qDebug() << LOG_TAG << "iOS notification callback:" << identifier;

    QString id = QString::fromUtf8(identifier);
    DapPlatformNotifier* notifier = DapPlatformNotifier::instance();

    if (notifier) {
        QMetaObject::invokeMethod(notifier, [notifier, id]() {
            notifier->bringToForeground();

            if (id.startsWith("approval_")) {
                emit notifier->approvalNotificationClicked(id.mid(9));
            } else if (id.startsWith("proposal_")) {
                emit notifier->proposalNotificationClicked(id.mid(9));
            } else {
                emit notifier->notificationClicked();
            }
        }, Qt::QueuedConnection);
    }
}

} // namespace Dap
