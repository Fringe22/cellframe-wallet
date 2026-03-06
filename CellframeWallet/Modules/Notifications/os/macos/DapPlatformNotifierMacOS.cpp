/*
 * DapPlatformNotifier — macOS implementation.
 * Compiled only on macOS (see CMakeLists.txt).
 *
 * Uses native UNUserNotificationCenter via the C helpers defined
 * in DapPlatformNotifier_macos.mm (same directory).
 */

#include "DapPlatformNotifier.h"

#include <QGuiApplication>
#include <QWindow>
#include <QIcon>
#include <QAction>
#include <QDebug>
#include <QSystemTrayIcon>
#include <QMenu>

// C helpers implemented in DapPlatformNotifier_macos.mm
extern "C" void macOSRequestUserAttention();
extern "C" void macOSActivateApp();
extern "C" void macOSShowNotification(const char* title, const char* message, const char* identifier);
extern "C" void macOSRequestNotificationPermissions();
extern "C" bool macOSHasNotificationPermissions();

static const char* LOG_TAG = "[PlatformNotifier:macOS]";

static QSystemTrayIcon* s_trayIcon = nullptr;
static QMenu*           s_trayMenu = nullptr;
static int              s_notifId  = 0;

namespace Dap {

// ─── Helpers ────────────────────────────────────────────────────────

static void initMacOSTray(DapPlatformNotifier* self, const QString& iconPath)
{
    if (!QSystemTrayIcon::isSystemTrayAvailable()) {
        qWarning() << LOG_TAG << "System tray not available";
        return;
    }

    QIcon icon;
    if (!iconPath.isEmpty())
        icon = QIcon(iconPath);
    else {
        icon = QGuiApplication::windowIcon();
        if (icon.isNull())
            icon = QIcon(":/icons/app_icon.png");
    }

    s_trayIcon = new QSystemTrayIcon(icon, self);

    s_trayMenu = new QMenu();

    QAction* showAction = s_trayMenu->addAction(QObject::tr("Show Wallet"));
    QObject::connect(showAction, &QAction::triggered, self, &DapPlatformNotifier::bringToForeground);

    s_trayMenu->addSeparator();

    QAction* notifyAction = s_trayMenu->addAction(QObject::tr("Enable Notifications"));
    notifyAction->setCheckable(true);
    notifyAction->setChecked(self->notificationsEnabled());
    QObject::connect(notifyAction, &QAction::toggled, self, &DapPlatformNotifier::setNotificationsEnabled);

    s_trayMenu->addSeparator();

    QAction* quitAction = s_trayMenu->addAction(QObject::tr("Quit"));
    QObject::connect(quitAction, &QAction::triggered, qApp, &QGuiApplication::quit);

    s_trayIcon->setContextMenu(s_trayMenu);
    s_trayIcon->setToolTip(QObject::tr("Cellframe Wallet"));

    QObject::connect(s_trayIcon, &QSystemTrayIcon::messageClicked, self, [self]() {
        self->bringToForeground();
        emit self->notificationClicked();
    });
    QObject::connect(s_trayIcon, &QSystemTrayIcon::activated, self,
                     [self](QSystemTrayIcon::ActivationReason reason) {
        if (reason == QSystemTrayIcon::DoubleClick || reason == QSystemTrayIcon::Trigger)
            self->bringToForeground();
    });

    s_trayIcon->show();
    qInfo() << LOG_TAG << "macOS tray icon initialized";
}

static void showNativeNotification(const QString& title, const QString& message)
{
    // Skip if app is in foreground
    for (QWindow* w : QGuiApplication::topLevelWindows()) {
        if (w && w->isActive()) {
            qDebug() << LOG_TAG << "App is in foreground, skipping notification";
            return;
        }
    }

    QString identifier = QString("notification_%1").arg(++s_notifId);
    macOSShowNotification(title.toUtf8().constData(),
                          message.toUtf8().constData(),
                          identifier.toUtf8().constData());
    qDebug() << LOG_TAG << "macOS native notification shown:" << title;
}

// ─── Platform interface implementation ──────────────────────────────

void DapPlatformNotifier::platformInit(const QString& appIcon) {
    macOSRequestNotificationPermissions();
    initMacOSTray(this, appIcon);
}

void DapPlatformNotifier::platformCleanup() {
    if (s_trayIcon) {
        s_trayIcon->hide();
        delete s_trayIcon;
        s_trayIcon = nullptr;
    }
    delete s_trayMenu;
    s_trayMenu = nullptr;
}

void DapPlatformNotifier::platformShowNotification(const QString& title, const QString& message,
                                                    const QString& /*type*/)
{
    showNativeNotification(title, message);
}

void DapPlatformNotifier::platformShowApproval(const QString& title, const QString& message) {
    showNativeNotification(title, message);
    platformAlertWindow();
}

void DapPlatformNotifier::platformShowProposal(const QString& title, const QString& message) {
    showNativeNotification(title, message);
    platformAlertWindow();
}

void DapPlatformNotifier::platformBringToForeground() {
    macOSActivateApp();
    QWindowList windows = QGuiApplication::topLevelWindows();
    if (!windows.isEmpty()) {
        windows.first()->raise();
        windows.first()->requestActivate();
    }
}

void DapPlatformNotifier::platformAlertWindow() {
    macOSRequestUserAttention();
}

void DapPlatformNotifier::platformClearAll() {
    // macOS notifications auto-dismiss.
}

void DapPlatformNotifier::platformRequestPermissions() {
    macOSRequestNotificationPermissions();
}

bool DapPlatformNotifier::platformHasPermissions() const {
    return macOSHasNotificationPermissions();
}

} // namespace Dap
