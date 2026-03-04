#ifndef DAPSYSTEMNOTIFIERMACOS_H
#define DAPSYSTEMNOTIFIERMACOS_H

#include "DapSystemNotifier.h"

/**
 * @brief macOS system notification implementation.
 *
 * Uses UNUserNotificationCenter for native notifications
 * and [NSApp requestUserAttention] for dock bounce.
 * Compiled only on macOS.
 */
class DapSystemNotifierMacOS : public DapSystemNotifier
{
    Q_OBJECT

public:
    explicit DapSystemNotifierMacOS(QObject *parent = nullptr);
    ~DapSystemNotifierMacOS() override;

    void initialize(const QString &appIcon) override;
    void showNotification(const QString &title, const QString &message, int type) override;
    void clearAll() override;
    void requestPermissions() override;
    bool hasPermissions() const override;
    void bringToForeground() override;
    void alertWindow() override;

private:
    bool m_initialized = false;
    bool m_permissionsGranted = false;
};

#endif // DAPSYSTEMNOTIFIERMACOS_H
