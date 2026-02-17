/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

// This file is only compiled on macOS (CMake: APPLE AND NOT IOS)
#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>
#import <UserNotifications/UserNotifications.h>

#pragma mark - Notification Delegate

// Delegate to handle notifications when app is in foreground
API_AVAILABLE(macos(10.14))
@interface MacOSNotificationDelegate : NSObject <UNUserNotificationCenterDelegate>
@end

@implementation MacOSNotificationDelegate

// This is called when notification is about to be presented while app is in foreground
- (void)userNotificationCenter:(UNUserNotificationCenter *)center
       willPresentNotification:(UNNotification *)notification
         withCompletionHandler:(void (^)(UNNotificationPresentationOptions))completionHandler {
    
    NSLog(@"[PlatformNotifier] macOS: Presenting notification in foreground: %@", notification.request.identifier);
    
    // Show banner, sound and badge even when app is in foreground
    if (@available(macOS 11.0, *)) {
        completionHandler(UNNotificationPresentationOptionBanner | 
                         UNNotificationPresentationOptionSound |
                         UNNotificationPresentationOptionBadge |
                         UNNotificationPresentationOptionList);
    } else {
        completionHandler(UNNotificationPresentationOptionAlert | 
                         UNNotificationPresentationOptionSound |
                         UNNotificationPresentationOptionBadge);
    }
}

// Called when user clicks on notification
- (void)userNotificationCenter:(UNUserNotificationCenter *)center
didReceiveNotificationResponse:(UNNotificationResponse *)response
         withCompletionHandler:(void (^)(void))completionHandler {
    
    NSLog(@"[PlatformNotifier] macOS: Notification clicked: %@", response.notification.request.identifier);
    completionHandler();
}

@end

static MacOSNotificationDelegate* s_notificationDelegate = nil;

#pragma mark - C Interface

extern "C" {

/**
 * @brief Request user attention (bounce dock icon)
 * 
 * Bounces the application icon in the dock to alert the user.
 * Uses NSInformationalRequest for a single bounce, or NSCriticalRequest for continuous bouncing.
 */
void macOSRequestUserAttention() {
    // NSCriticalRequest bounces until user clicks, NSInformationalRequest bounces once
    [NSApp requestUserAttention:NSCriticalRequest];
}

/**
 * @brief Cancel user attention request
 */
void macOSCancelUserAttention() {
    [NSApp cancelUserAttentionRequest:NSCriticalRequest];
}

/**
 * @brief Activate the application (bring to foreground)
 * 
 * Attempts to bring the application to the foreground.
 * Uses activateIgnoringOtherApps which can bypass the usual focus-stealing prevention.
 */
void macOSActivateApp() {
    // Activate the application, bringing all its windows to front
    [NSApp activateIgnoringOtherApps:YES];
    
    // Also bring the main window to front if it exists
    NSWindow* mainWindow = [NSApp mainWindow];
    if (mainWindow) {
        [mainWindow makeKeyAndOrderFront:nil];
    } else {
        // Try key window
        NSWindow* keyWindow = [NSApp keyWindow];
        if (keyWindow) {
            [keyWindow makeKeyAndOrderFront:nil];
        } else {
            // Get first visible window
            for (NSWindow* window in [NSApp windows]) {
                if ([window isVisible]) {
                    [window makeKeyAndOrderFront:nil];
                    break;
                }
            }
        }
    }
}

/**
 * @brief Show macOS native notification via UNUserNotificationCenter
 */
void macOSShowNotification(const char* title, const char* message, const char* identifier) {
    NSLog(@"[PlatformNotifier] macOS: Showing notification - Title: %s, ID: %s", title, identifier);
    
    if (@available(macOS 10.14, *)) {
        // Ensure delegate is set
        UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
        if (s_notificationDelegate == nil) {
            s_notificationDelegate = [[MacOSNotificationDelegate alloc] init];
            center.delegate = s_notificationDelegate;
            NSLog(@"[PlatformNotifier] macOS: Delegate was not set, setting now");
        }
        
        UNMutableNotificationContent* content = [[UNMutableNotificationContent alloc] init];
        content.title = [NSString stringWithUTF8String:title];
        content.body = [NSString stringWithUTF8String:message];
        content.sound = [UNNotificationSound defaultSound];
        
        NSString* idString = [NSString stringWithUTF8String:identifier];
        UNNotificationRequest* request = [UNNotificationRequest 
            requestWithIdentifier:idString
            content:content
            trigger:nil]; // Deliver immediately
        
        [center addNotificationRequest:request withCompletionHandler:^(NSError* error) {
            if (error) {
                NSLog(@"[PlatformNotifier] macOS notification error: %@", error);
            } else {
                NSLog(@"[PlatformNotifier] macOS notification scheduled successfully: %@", idString);
            }
        }];
    }
}

/**
 * @brief Request notification permissions for macOS 10.14+
 */
void macOSRequestNotificationPermissions() {
    if (@available(macOS 10.14, *)) {
        UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
        
        // Set delegate to allow notifications when app is in foreground
        if (s_notificationDelegate == nil) {
            s_notificationDelegate = [[MacOSNotificationDelegate alloc] init];
        }
        center.delegate = s_notificationDelegate;
        NSLog(@"[PlatformNotifier] macOS: Notification delegate set");
        
        [center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | 
                                                 UNAuthorizationOptionSound | 
                                                 UNAuthorizationOptionBadge)
                              completionHandler:^(BOOL granted, NSError* error) {
            if (error) {
                NSLog(@"[PlatformNotifier] macOS notification permission error: %@", error);
            } else {
                NSLog(@"[PlatformNotifier] macOS notification permission %@", granted ? @"granted" : @"denied");
            }
        }];
    }
}

/**
 * @brief Check if notifications are authorized
 */
bool macOSHasNotificationPermissions() {
    if (@available(macOS 10.14, *)) {
        __block bool hasPermission = false;
        dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
        
        UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
        [center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings* settings) {
            hasPermission = (settings.authorizationStatus == UNAuthorizationStatusAuthorized);
            dispatch_semaphore_signal(semaphore);
        }];
        
        dispatch_semaphore_wait(semaphore, dispatch_time(DISPATCH_TIME_NOW, 1 * NSEC_PER_SEC));
        return hasPermission;
    }
    
    // Pre-10.14 always allowed
    return true;
}

/**
 * @brief Set dock badge text (e.g., "1" for pending notifications)
 */
void macOSSetDockBadge(const char* badgeText) {
    if (badgeText && strlen(badgeText) > 0) {
        [[NSApp dockTile] setBadgeLabel:[NSString stringWithUTF8String:badgeText]];
    } else {
        [[NSApp dockTile] setBadgeLabel:nil];
    }
}

/**
 * @brief Clear dock badge
 */
void macOSClearDockBadge() {
    [[NSApp dockTile] setBadgeLabel:nil];
}

} // extern "C"

