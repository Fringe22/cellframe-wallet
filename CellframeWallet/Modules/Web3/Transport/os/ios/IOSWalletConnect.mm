#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#include "IOSWalletConnect.h"
#include <string>

// Static storage for pending URI
static NSString* s_pendingWalletConnectUri = nil;
static bool s_handlerRegistered = false;

// Forward declaration of the callback
extern "C" void handleIOSWalletConnectUri(const char* uri);

#pragma mark - URL Handler Category

@interface QIOSApplicationDelegate : UIResponder <UIApplicationDelegate>
@end

@interface QIOSApplicationDelegate (WalletConnect)
@end

@implementation QIOSApplicationDelegate (WalletConnect)

// This method will be called when app is opened via URL scheme
- (BOOL)application:(UIApplication *)application
            openURL:(NSURL *)url
            options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options
{
    NSLog(@"[WalletConnect] iOS received URL: %@", url.absoluteString);
    
    if ([url.scheme isEqualToString:@"wc"]) {
        NSString* uriString = url.absoluteString;
        
        // Store for later if app is still launching
        s_pendingWalletConnectUri = [uriString copy];
        
        // Try to call the callback immediately
        if (s_handlerRegistered) {
            handleIOSWalletConnectUri([uriString UTF8String]);
            s_pendingWalletConnectUri = nil;
        }
        
        return YES;
    }
    
    // Call original implementation if exists
    SEL originalSelector = @selector(qt_original_application:openURL:options:);
    if ([self respondsToSelector:originalSelector]) {
        NSMethodSignature* sig = [self methodSignatureForSelector:originalSelector];
        if (sig) {
            NSInvocation* invocation = [NSInvocation invocationWithMethodSignature:sig];
            [invocation setSelector:originalSelector];
            [invocation setTarget:self];
            [invocation setArgument:&application atIndex:2];
            [invocation setArgument:&url atIndex:3];
            [invocation setArgument:&options atIndex:4];
            [invocation invoke];
            
            BOOL result;
            [invocation getReturnValue:&result];
            return result;
        }
    }
    
    return NO;
}

// Handle URL when app is launched from scratch
- (BOOL)application:(UIApplication *)application
    didFinishLaunchingWithOptions:(NSDictionary<UIApplicationLaunchOptionsKey, id> *)launchOptions
{
    NSURL* url = launchOptions[UIApplicationLaunchOptionsURLKey];
    if (url && [url.scheme isEqualToString:@"wc"]) {
        NSLog(@"[WalletConnect] iOS launched with URL: %@", url.absoluteString);
        s_pendingWalletConnectUri = [url.absoluteString copy];
    }
    
    // Call original implementation
    SEL originalSelector = @selector(qt_original_application:didFinishLaunchingWithOptions:);
    if ([self respondsToSelector:originalSelector]) {
        NSMethodSignature* sig = [self methodSignatureForSelector:originalSelector];
        if (sig) {
            NSInvocation* invocation = [NSInvocation invocationWithMethodSignature:sig];
            [invocation setSelector:originalSelector];
            [invocation setTarget:self];
            [invocation setArgument:&application atIndex:2];
            [invocation setArgument:&launchOptions atIndex:3];
            [invocation invoke];
            
            BOOL result;
            [invocation getReturnValue:&result];
            return result;
        }
    }
    
    return YES;
}

@end

#pragma mark - C Interface Implementation

extern "C" {

void initIOSWalletConnectUrlHandler() {
    s_handlerRegistered = true;
    NSLog(@"[WalletConnect] iOS URL handler initialized");
    
    // Process pending URI if any
    if (s_pendingWalletConnectUri != nil) {
        NSLog(@"[WalletConnect] Processing pending URI: %@", s_pendingWalletConnectUri);
        handleIOSWalletConnectUri([s_pendingWalletConnectUri UTF8String]);
        s_pendingWalletConnectUri = nil;
    }
}

const char* getIOSPendingWalletConnectUri() {
    if (s_pendingWalletConnectUri != nil) {
        return [s_pendingWalletConnectUri UTF8String];
    }
    return "";
}

void clearIOSPendingWalletConnectUri() {
    s_pendingWalletConnectUri = nil;
}

} // extern "C"

