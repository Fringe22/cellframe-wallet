#ifndef MOCKSYSTEMNOTIFIER_H
#define MOCKSYSTEMNOTIFIER_H

#include "DapSystemNotifier.h"

#include <QList>
#include <QPair>

/**
 * @brief Mock implementation of DapSystemNotifier for testing.
 *
 * Records all calls so tests can verify interactions.
 */
class MockSystemNotifier : public DapSystemNotifier
{
    Q_OBJECT

public:
    struct NotificationRecord
    {
        QString title;
        QString message;
        int type;
    };

    explicit MockSystemNotifier(QObject *parent = nullptr)
        : DapSystemNotifier(parent)
    {}

    // --- DapSystemNotifier interface ---

    void initialize(const QString &appIcon) override
    {
        m_initialized = true;
        m_appIcon = appIcon;
    }

    void showNotification(const QString &title, const QString &message, int type) override
    {
        NotificationRecord rec;
        rec.title = title;
        rec.message = message;
        rec.type = type;
        m_notifications.append(rec);
    }

    void clearAll() override
    {
        m_clearAllCalled = true;
        m_notifications.clear();
    }

    void requestPermissions() override
    {
        m_permissionsRequested = true;
    }

    bool hasPermissions() const override
    {
        return m_hasPermissions;
    }

    void bringToForeground() override
    {
        m_bringToForegroundCalled = true;
    }

    void alertWindow() override
    {
        m_alertWindowCalled = true;
    }

    // --- Test helpers ---

    bool wasInitialized() const { return m_initialized; }
    QString lastAppIcon() const { return m_appIcon; }

    const QList<NotificationRecord> &notifications() const { return m_notifications; }
    int notificationCount() const { return m_notifications.size(); }

    bool wasClearAllCalled() const { return m_clearAllCalled; }
    bool wasPermissionsRequested() const { return m_permissionsRequested; }
    bool wasBringToForegroundCalled() const { return m_bringToForegroundCalled; }
    bool wasAlertWindowCalled() const { return m_alertWindowCalled; }

    void setHasPermissions(bool has) { m_hasPermissions = has; }

    void emitNotificationClicked() { emit notificationClicked(); }
    void emitPermissionsChanged(bool granted) { emit permissionsChanged(granted); }

    void reset()
    {
        m_initialized = false;
        m_appIcon.clear();
        m_notifications.clear();
        m_clearAllCalled = false;
        m_permissionsRequested = false;
        m_bringToForegroundCalled = false;
        m_alertWindowCalled = false;
        m_hasPermissions = true;
    }

private:
    bool m_initialized = false;
    QString m_appIcon;
    QList<NotificationRecord> m_notifications;
    bool m_clearAllCalled = false;
    bool m_permissionsRequested = false;
    bool m_bringToForegroundCalled = false;
    bool m_alertWindowCalled = false;
    bool m_hasPermissions = true;
};

#endif // MOCKSYSTEMNOTIFIER_H
