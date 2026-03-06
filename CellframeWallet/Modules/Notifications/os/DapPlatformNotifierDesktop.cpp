/*
 * DapPlatformNotifier — Desktop (Windows / Linux) implementation.
 * Compiled only when NOT Android, NOT iOS, NOT macOS (see CMakeLists.txt).
 */

#include "DapPlatformNotifier.h"

#include <QGuiApplication>
#include <QWindow>
#include <QIcon>
#include <QAction>
#include <QDebug>
#include <QSystemTrayIcon>
#include <QMenu>

#ifdef Q_OS_WIN
#include <windows.h>
#endif

static const char* LOG_TAG = "[PlatformNotifier:Desktop]";

// ─── File-local state (no need to pollute the header) ───────────────
static QSystemTrayIcon* s_trayIcon = nullptr;
static QMenu*           s_trayMenu = nullptr;

namespace Dap {

// ─── Helpers ────────────────────────────────────────────────────────

static void initDesktopTray(DapPlatformNotifier* self, const QString& iconPath)
{
    if (!QSystemTrayIcon::isSystemTrayAvailable()) {
        qWarning() << LOG_TAG << "System tray not available on this platform";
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

    if (icon.isNull())
        qWarning() << LOG_TAG << "No icon available for tray";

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
        qDebug() << LOG_TAG << "Tray message clicked";
        self->bringToForeground();
        emit self->notificationClicked();
    });
    QObject::connect(s_trayIcon, &QSystemTrayIcon::activated, self,
                     [self](QSystemTrayIcon::ActivationReason reason) {
        if (reason == QSystemTrayIcon::DoubleClick || reason == QSystemTrayIcon::Trigger)
            self->bringToForeground();
    });

    s_trayIcon->show();
    qInfo() << LOG_TAG << "Desktop tray icon initialized";
}

static void showDesktopNotification(const QString& title, const QString& message,
                                     QSystemTrayIcon::MessageIcon icon)
{
    // Skip if app is in foreground
    for (QWindow* w : QGuiApplication::topLevelWindows()) {
        if (w && w->isActive()) {
            qDebug() << LOG_TAG << "App is in foreground, skipping notification";
            return;
        }
    }

    if (!s_trayIcon) {
        qWarning() << LOG_TAG << "Tray icon not initialized";
        return;
    }

    s_trayIcon->showMessage(title, message, icon, 10000);
    qDebug() << LOG_TAG << "Desktop notification shown:" << title;
}

// ─── Platform interface implementation ──────────────────────────────

void DapPlatformNotifier::platformInit(const QString& appIcon) {
    initDesktopTray(this, appIcon);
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
                                                    const QString& type)
{
    QSystemTrayIcon::MessageIcon icon = QSystemTrayIcon::Information;
    if (type == "warning")
        icon = QSystemTrayIcon::Warning;
    else if (type == "error")
        icon = QSystemTrayIcon::Critical;
    showDesktopNotification(title, message, icon);
}

void DapPlatformNotifier::platformShowApproval(const QString& title, const QString& message) {
    showDesktopNotification(title, message, QSystemTrayIcon::Warning);
    platformAlertWindow();
}

void DapPlatformNotifier::platformShowProposal(const QString& title, const QString& message) {
    showDesktopNotification(title, message, QSystemTrayIcon::Information);
    platformAlertWindow();
}

void DapPlatformNotifier::platformBringToForeground() {
    QWindowList windows = QGuiApplication::topLevelWindows();
    if (windows.isEmpty()) {
        qWarning() << LOG_TAG << "No windows to bring to foreground";
        return;
    }

    QWindow* mainWindow = windows.first();
    if (!mainWindow) return;

#ifdef Q_OS_WIN
    HWND hwnd = reinterpret_cast<HWND>(mainWindow->winId());
    if (hwnd) {
        if (mainWindow->windowState() == Qt::WindowMinimized)
            mainWindow->showNormal();
        SetForegroundWindow(hwnd);
        SetActiveWindow(hwnd);
        BringWindowToTop(hwnd);
    }
#else
    // Linux
    if (mainWindow->windowState() == Qt::WindowMinimized)
        mainWindow->showNormal();
    mainWindow->show();
    mainWindow->raise();
    mainWindow->requestActivate();
#endif
}

void DapPlatformNotifier::platformAlertWindow() {
    QWindowList windows = QGuiApplication::topLevelWindows();
    if (windows.isEmpty()) return;
    QWindow* mainWindow = windows.first();
    if (!mainWindow) return;

#ifdef Q_OS_WIN
    mainWindow->alert(0); // flash until focused
#else
    mainWindow->alert(5000); // 5 seconds
#endif
}

void DapPlatformNotifier::platformClearAll() {
    // Desktop balloon notifications auto-dismiss; nothing to clear.
}

void DapPlatformNotifier::platformRequestPermissions() {
    // Desktop platforms don't need explicit permission.
    emit permissionsChanged(true);
}

bool DapPlatformNotifier::platformHasPermissions() const {
    return QSystemTrayIcon::isSystemTrayAvailable();
}

} // namespace Dap
