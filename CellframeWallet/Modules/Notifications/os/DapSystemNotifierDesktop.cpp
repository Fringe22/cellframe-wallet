#include "DapSystemNotifierDesktop.h"

#include <QApplication>
#include <QWindow>
#include <QIcon>
#include <QDebug>

DapSystemNotifierDesktop::DapSystemNotifierDesktop(QObject *parent)
    : DapSystemNotifier(parent)
{
}

DapSystemNotifierDesktop::~DapSystemNotifierDesktop()
{
    if (m_trayIcon)
    {
        m_trayIcon->hide();
        delete m_trayIcon;
    }
    delete m_trayMenu;
}

void DapSystemNotifierDesktop::initialize(const QString &appIcon)
{
    if (m_initialized)
        return;

    m_initialized = true;

    if (!QSystemTrayIcon::isSystemTrayAvailable())
    {
        qWarning() << "[DapSystemNotifierDesktop] System tray is not available";
        return;
    }

    m_trayMenu = new QMenu();
    m_trayMenu->addAction(QObject::tr("Open"), [this]() {
        bringToForeground();
    });
    m_trayMenu->addSeparator();
    m_trayMenu->addAction(QObject::tr("Quit"), []() {
        QApplication::quit();
    });

    m_trayIcon = new QSystemTrayIcon(this);
    m_trayIcon->setContextMenu(m_trayMenu);

    if (!appIcon.isEmpty())
        m_trayIcon->setIcon(QIcon(appIcon));
    else
        m_trayIcon->setIcon(QApplication::windowIcon());

    m_trayIcon->setToolTip(QApplication::applicationName());

    connect(m_trayIcon, &QSystemTrayIcon::messageClicked, this, [this]() {
        emit notificationClicked();
        bringToForeground();
    });

    connect(m_trayIcon, &QSystemTrayIcon::activated, this,
            [this](QSystemTrayIcon::ActivationReason reason) {
                if (reason == QSystemTrayIcon::Trigger ||
                    reason == QSystemTrayIcon::DoubleClick)
                {
                    bringToForeground();
                }
            });

    m_trayIcon->show();
}

void DapSystemNotifierDesktop::showNotification(const QString &title, const QString &message, int type)
{
    if (!m_trayIcon || !m_trayIcon->isVisible())
    {
        qWarning() << "[DapSystemNotifierDesktop] Tray icon not available, cannot show notification";
        return;
    }

    QSystemTrayIcon::MessageIcon icon = QSystemTrayIcon::Information;
    switch (type)
    {
    case 1: // Error
        icon = QSystemTrayIcon::Critical;
        break;
    case 2: // Warning
        icon = QSystemTrayIcon::Warning;
        break;
    default:
        icon = QSystemTrayIcon::Information;
        break;
    }

    m_trayIcon->showMessage(
        title.isEmpty() ? QApplication::applicationName() : title,
        message,
        icon,
        5000);
}

void DapSystemNotifierDesktop::clearAll()
{
    // Desktop balloon notifications auto-dismiss; nothing to clear explicitly.
}

void DapSystemNotifierDesktop::requestPermissions()
{
    // Desktop platforms don't require explicit permission requests.
    emit permissionsChanged(true);
}

bool DapSystemNotifierDesktop::hasPermissions() const
{
    // On desktop, notifications are always allowed if tray is available.
    return QSystemTrayIcon::isSystemTrayAvailable();
}

void DapSystemNotifierDesktop::bringToForeground()
{
    const auto windows = QApplication::allWindows();
    for (QWindow *window : windows)
    {
        if (window->isVisible())
        {
            window->show();
            window->raise();
            window->requestActivate();
            return;
        }
    }

    // If no visible window found, try the first one
    if (!windows.isEmpty())
    {
        QWindow *w = windows.first();
        w->show();
        w->raise();
        w->requestActivate();
    }
}

void DapSystemNotifierDesktop::alertWindow()
{
    const auto windows = QApplication::allWindows();
    for (QWindow *window : windows)
    {
        if (window->isVisible())
        {
            window->alert(0); // 0 = indefinite alert until focused
            return;
        }
    }
}
