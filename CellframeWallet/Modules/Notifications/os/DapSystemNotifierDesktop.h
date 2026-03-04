#ifndef DAPSYSTEMNOTIFIERDESKTOP_H
#define DAPSYSTEMNOTIFIERDESKTOP_H

#include "DapSystemNotifier.h"

#include <QSystemTrayIcon>
#include <QMenu>
#include <QPointer>

/**
 * @brief Desktop (Windows / Linux) system notification implementation.
 *
 * Uses QSystemTrayIcon for tray icon and balloon notifications.
 * Uses QWindow::alert() for taskbar flashing.
 */
class DapSystemNotifierDesktop : public DapSystemNotifier
{
    Q_OBJECT

public:
    explicit DapSystemNotifierDesktop(QObject *parent = nullptr);
    ~DapSystemNotifierDesktop() override;

    void initialize(const QString &appIcon) override;
    void showNotification(const QString &title, const QString &message, int type) override;
    void clearAll() override;
    void requestPermissions() override;
    bool hasPermissions() const override;
    void bringToForeground() override;
    void alertWindow() override;

private:
    QPointer<QSystemTrayIcon> m_trayIcon;
    QPointer<QMenu> m_trayMenu;
    bool m_initialized = false;
};

#endif // DAPSYSTEMNOTIFIERDESKTOP_H
