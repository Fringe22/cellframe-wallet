#include "DapSystemNotifierIOS.h"

#import <UserNotifications/UserNotifications.h>
#import <UIKit/UIKit.h>

#include <QDebug>

DapSystemNotifierIOS::DapSystemNotifierIOS(QObject *parent)
    : DapSystemNotifier(parent)
{
}

DapSystemNotifierIOS::~DapSystemNotifierIOS()
{
}

void DapSystemNotifierIOS::initialize(const QString &appIcon)
{
    Q_UNUSED(appIcon)

    if (m_initialized)
        return;

    m_initialized = true;
    requestPermissions();
}

void DapSystemNotifierIOS::showNotification(const QString &title, const QString &message, int type)
{
    Q_UNUSED(type)

    if (!m_permissionsGranted)
    {
        qWarning() << "[DapSystemNotifierIOS] Notifications not permitted";
        return;
    }

    UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
    content.title = title.toNSString();
    content.body  = message.toNSString();
    content.sound = [UNNotificationSound defaultSound];
    content.badge = @([[UIApplication sharedApplication] applicationIconBadgeNumber] + 1);

    NSString *identifier = [NSString stringWithFormat:@"dap-%@",
                            [[NSUUID UUID] UUIDString]];

    UNNotificationRequest *request =
        [UNNotificationRequest requestWithIdentifier:identifier
                                             content:content
                                             trigger:nil];

    [[UNUserNotificationCenter currentNotificationCenter]
        addNotificationRequest:request
         withCompletionHandler:^(NSError *error) {
             if (error)
                 qWarning() << "[DapSystemNotifierIOS] Failed to show notification:"
                            << QString::fromNSString(error.localizedDescription);
         }];
}

void DapSystemNotifierIOS::clearAll()
{
    [[UNUserNotificationCenter currentNotificationCenter]
        removeAllDeliveredNotifications];
    [[UNUserNotificationCenter currentNotificationCenter]
        removeAllPendingNotificationRequests];
    [[UIApplication sharedApplication] setApplicationIconBadgeNumber:0];
}

void DapSystemNotifierIOS::requestPermissions()
{
    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    [center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert |
                                             UNAuthorizationOptionSound |
                                             UNAuthorizationOptionBadge)
                          completionHandler:^(BOOL granted, NSError *error) {
                              m_permissionsGranted = granted;
                              emit permissionsChanged(granted);
                              if (error)
                                  qWarning() << "[DapSystemNotifierIOS] Permission error:"
                                             << QString::fromNSString(error.localizedDescription);
                          }];
}

bool DapSystemNotifierIOS::hasPermissions() const
{
    return m_permissionsGranted;
}

void DapSystemNotifierIOS::bringToForeground()
{
    // iOS manages app lifecycle; nothing to do here.
}

void DapSystemNotifierIOS::alertWindow()
{
    // iOS handles alerts via push; nothing to do here.
}
