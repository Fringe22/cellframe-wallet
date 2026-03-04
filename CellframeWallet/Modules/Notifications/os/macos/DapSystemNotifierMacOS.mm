#include "DapSystemNotifierMacOS.h"

#import <UserNotifications/UserNotifications.h>
#import <AppKit/AppKit.h>

#include <QApplication>
#include <QWindow>
#include <QDebug>

DapSystemNotifierMacOS::DapSystemNotifierMacOS(QObject *parent)
    : DapSystemNotifier(parent)
{
}

DapSystemNotifierMacOS::~DapSystemNotifierMacOS()
{
}

void DapSystemNotifierMacOS::initialize(const QString &appIcon)
{
    Q_UNUSED(appIcon)

    if (m_initialized)
        return;

    m_initialized = true;
    requestPermissions();
}

void DapSystemNotifierMacOS::showNotification(const QString &title, const QString &message, int type)
{
    Q_UNUSED(type)

    if (!m_permissionsGranted)
    {
        qWarning() << "[DapSystemNotifierMacOS] Notifications not permitted";
        return;
    }

    UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
    content.title = title.toNSString();
    content.body  = message.toNSString();
    content.sound = [UNNotificationSound defaultSound];

    NSString *identifier = [NSString stringWithFormat:@"dap-%@",
                            [[NSUUID UUID] UUIDString]];

    UNNotificationRequest *request =
        [UNNotificationRequest requestWithIdentifier:identifier
                                             content:content
                                             trigger:nil]; // deliver immediately

    [[UNUserNotificationCenter currentNotificationCenter]
        addNotificationRequest:request
         withCompletionHandler:^(NSError *error) {
             if (error)
                 qWarning() << "[DapSystemNotifierMacOS] Failed to show notification:"
                            << QString::fromNSString(error.localizedDescription);
         }];
}

void DapSystemNotifierMacOS::clearAll()
{
    [[UNUserNotificationCenter currentNotificationCenter]
        removeAllDeliveredNotifications];
    [[UNUserNotificationCenter currentNotificationCenter]
        removeAllPendingNotificationRequests];
}

void DapSystemNotifierMacOS::requestPermissions()
{
    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    [center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert |
                                             UNAuthorizationOptionSound |
                                             UNAuthorizationOptionBadge)
                          completionHandler:^(BOOL granted, NSError *error) {
                              m_permissionsGranted = granted;
                              emit permissionsChanged(granted);
                              if (error)
                                  qWarning() << "[DapSystemNotifierMacOS] Permission error:"
                                             << QString::fromNSString(error.localizedDescription);
                          }];
}

bool DapSystemNotifierMacOS::hasPermissions() const
{
    return m_permissionsGranted;
}

void DapSystemNotifierMacOS::bringToForeground()
{
    [NSApp activateIgnoringOtherApps:YES];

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
}

void DapSystemNotifierMacOS::alertWindow()
{
    [NSApp requestUserAttention:NSCriticalRequest];
}
