#ifndef DAPSYSTEMNOTIFIERANDROID_H
#define DAPSYSTEMNOTIFIERANDROID_H

#include "DapSystemNotifier.h"

/**
 * @brief Android system notification implementation.
 *
 * Uses NotificationCompat via JNI.
 * Compiled only on Android.
 */
class DapSystemNotifierAndroid : public DapSystemNotifier
{
    Q_OBJECT

public:
    explicit DapSystemNotifierAndroid(QObject *parent = nullptr);
    ~DapSystemNotifierAndroid() override;

    void initialize(const QString &appIcon) override;
    void showNotification(const QString &title, const QString &message, int type) override;
    void clearAll() override;
    void requestPermissions() override;
    bool hasPermissions() const override;
    void bringToForeground() override;
    void alertWindow() override;

private:
    bool m_initialized = false;
    int m_notificationId = 0;
};

#endif // DAPSYSTEMNOTIFIERANDROID_H
