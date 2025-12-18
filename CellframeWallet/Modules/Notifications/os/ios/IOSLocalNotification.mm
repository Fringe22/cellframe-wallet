/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif

#if TARGET_OS_IOS || TARGET_OS_SIMULATOR

#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
#import <Foundation/Foundation.h>

// Forward declarations for C++ callback
extern "C" void iosNotificationCallback(const char* identifier);

#pragma mark - Notification Delegate

@interface IOSNotificationDelegate : NSObject <UNUserNotificationCenterDelegate>
@end

@implementation IOSNotificationDelegate

// Called when notification is about to be presented while app is in foreground
- (void)userNotificationCenter:(UNUserNotificationCenter *)center
       willPresentNotification:(UNNotification *)notification
         withCompletionHandler:(void (^)(UNNotificationPresentationOptions))completionHandler {
    
    NSLog(@"[PlatformNotifier] iOS: Will present notification: %@", notification.request.identifier);
    
    // Show the notification even when app is in foreground
    if (@available(iOS 14.0, *)) {
        completionHandler(UNNotificationPresentationOptionBanner | 
                         UNNotificationPresentationOptionSound |
                         UNNotificationPresentationOptionBadge);
    } else {
        completionHandler(UNNotificationPresentationOptionAlert | 
                         UNNotificationPresentationOptionSound |
                         UNNotificationPresentationOptionBadge);
    }
}

// Called when user taps on notification
- (void)userNotificationCenter:(UNUserNotificationCenter *)center
didReceiveNotificationResponse:(UNNotificationResponse *)response
         withCompletionHandler:(void (^)(void))completionHandler {
    
    NSString* identifier = response.notification.request.identifier;
    NSLog(@"[PlatformNotifier] iOS: Notification tapped: %@", identifier);
    
    // Call C++ callback
    iosNotificationCallback([identifier UTF8String]);
    
    completionHandler();
}

@end

#pragma mark - Static Storage

static IOSNotificationDelegate* s_notificationDelegate = nil;
static bool s_permissionsRequested = false;
static bool s_permissionsGranted = false;

#pragma mark - C Interface

extern "C" {

/**
 * @brief Initialize iOS notification system
 * Sets up the notification delegate
 */
void ios_initNotifications() {
    if (s_notificationDelegate == nil) {
        s_notificationDelegate = [[IOSNotificationDelegate alloc] init];
        
        UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
        center.delegate = s_notificationDelegate;
        
        NSLog(@"[PlatformNotifier] iOS: Notification system initialized");
    }
}

/**
 * @brief Request notification permissions from user
 */
void ios_requestNotificationPermissions() {
    if (s_permissionsRequested) {
        NSLog(@"[PlatformNotifier] iOS: Permissions already requested");
        return;
    }
    
    UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
    
    UNAuthorizationOptions options = UNAuthorizationOptionAlert | 
                                     UNAuthorizationOptionSound | 
                                     UNAuthorizationOptionBadge;
    
    [center requestAuthorizationWithOptions:options
                          completionHandler:^(BOOL granted, NSError* error) {
        s_permissionsRequested = true;
        s_permissionsGranted = granted;
        
        if (error) {
            NSLog(@"[PlatformNotifier] iOS: Permission request error: %@", error.localizedDescription);
        } else {
            NSLog(@"[PlatformNotifier] iOS: Permission %@", granted ? @"granted" : @"denied");
        }
    }];
}

/**
 * @brief Check if notifications are authorized
 */
bool ios_hasNotificationPermissions() {
    __block bool hasPermission = false;
    dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
    
    UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
    [center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings* settings) {
        hasPermission = (settings.authorizationStatus == UNAuthorizationStatusAuthorized);
        dispatch_semaphore_signal(semaphore);
    }];
    
    // Wait max 1 second
    dispatch_semaphore_wait(semaphore, dispatch_time(DISPATCH_TIME_NOW, 1 * NSEC_PER_SEC));
    
    return hasPermission;
}

/**
 * @brief Show a local notification
 * @param title Notification title
 * @param body Notification body/message
 * @param identifier Unique identifier for this notification
 * @param badge Badge number to show (0 to not change)
 * @param delaySeconds Delay before showing (0 for immediate)
 */
void ios_showLocalNotification(const char* title, 
                               const char* body, 
                               const char* identifier,
                               int badge,
                               double delaySeconds) {
    
    if (!ios_hasNotificationPermissions()) {
        NSLog(@"[PlatformNotifier] iOS: No notification permission, requesting...");
        ios_requestNotificationPermissions();
        return;
    }
    
    UNMutableNotificationContent* content = [[UNMutableNotificationContent alloc] init];
    content.title = [NSString stringWithUTF8String:title];
    content.body = [NSString stringWithUTF8String:body];
    content.sound = [UNNotificationSound defaultSound];
    
    if (badge > 0) {
        content.badge = @(badge);
    }
    
    // Create trigger (nil for immediate delivery, or time interval)
    UNNotificationTrigger* trigger = nil;
    if (delaySeconds > 0) {
        trigger = [UNTimeIntervalNotificationTrigger 
            triggerWithTimeInterval:delaySeconds 
            repeats:NO];
    }
    
    NSString* idString = [NSString stringWithUTF8String:identifier];
    UNNotificationRequest* request = [UNNotificationRequest 
        requestWithIdentifier:idString
        content:content
        trigger:trigger];
    
    UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
    [center addNotificationRequest:request withCompletionHandler:^(NSError* error) {
        if (error) {
            NSLog(@"[PlatformNotifier] iOS: Failed to schedule notification: %@", error.localizedDescription);
        } else {
            NSLog(@"[PlatformNotifier] iOS: Notification scheduled: %@", idString);
        }
    }];
}

/**
 * @brief Show approval required notification
 * High priority notification that shows even in foreground
 */
void ios_showApprovalNotification(const char* dAppName, 
                                  const char* method, 
                                  const char* requestId) {
    
    char title[256];
    snprintf(title, sizeof(title), "Approval Required");
    
    char body[512];
    snprintf(body, sizeof(body), "%s requests approval for '%s'", dAppName, method);
    
    char identifier[128];
    snprintf(identifier, sizeof(identifier), "approval_%s", requestId);
    
    ios_showLocalNotification(title, body, identifier, 1, 0);
}

/**
 * @brief Show session proposal notification
 */
void ios_showProposalNotification(const char* dAppName, 
                                  const char* dAppUrl, 
                                  const char* proposalId) {
    
    char title[256];
    snprintf(title, sizeof(title), "Connection Request");
    
    char body[512];
    snprintf(body, sizeof(body), "%s wants to connect\n%s", dAppName, dAppUrl);
    
    char identifier[128];
    snprintf(identifier, sizeof(identifier), "proposal_%s", proposalId);
    
    ios_showLocalNotification(title, body, identifier, 1, 0);
}

/**
 * @brief Clear all pending notifications
 */
void ios_clearNotifications() {
    UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
    [center removeAllPendingNotificationRequests];
    [center removeAllDeliveredNotifications];
    
    // Clear badge
    dispatch_async(dispatch_get_main_queue(), ^{
        [UIApplication sharedApplication].applicationIconBadgeNumber = 0;
    });
    
    NSLog(@"[PlatformNotifier] iOS: All notifications cleared");
}

/**
 * @brief Set app badge number
 */
void ios_setBadge(int badge) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [UIApplication sharedApplication].applicationIconBadgeNumber = badge;
    });
}

/**
 * @brief Clear app badge
 */
void ios_clearBadge() {
    ios_setBadge(0);
}

} // extern "C"

#endif // TARGET_OS_IOS || TARGET_OS_SIMULATOR

