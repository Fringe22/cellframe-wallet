#ifndef DAPSYSTEMNOTIFIERIOS_H
#define DAPSYSTEMNOTIFIERIOS_H

#include "DapSystemNotifier.h"

/**
 * @brief iOS system notification implementation.
 *
 * Uses UNUserNotificationCenter with categories.
 * Compiled only on iOS.
 */
class DapSystemNotifierIOS : public DapSystemNotifier
{
    Q_OBJECT

public:
    explicit DapSystemNotifierIOS(QObject *parent = nullptr);
    ~DapSystemNotifierIOS() override;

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

#endif // DAPSYSTEMNOTIFIERIOS_H
