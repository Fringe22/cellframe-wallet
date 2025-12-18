#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#include "IOSWalletConnect.h"
#include <string>
#include <functional>

// Static storage for pending URIs
static NSString* s_pendingWalletConnectUri = nil;
static NSString* s_pendingBrowserAction = nil;
static NSString* s_pendingBrowserUrl = nil;
static bool s_handlerRegistered = false;

// Browser deep link callback
static std::function<void(const char*, const char*)> s_browserDeepLinkCallback;

void setIOSBrowserDeepLinkCallback(std::function<void(const char*, const char*)> callback) {
    s_browserDeepLinkCallback = callback;
}

// Forward declaration of the callbacks
extern "C" void handleIOSWalletConnectUri(const char* uri);

extern "C" void handleIOSBrowserDeepLink(const char* action, const char* url) {
    NSLog(@"[WalletConnect] Browser deep link - action: %s url: %s", action, url);
    if (s_browserDeepLinkCallback) {
        s_browserDeepLinkCallback(action, url);
    }
}

#pragma mark - URL Handler Category

@interface QIOSApplicationDelegate : UIResponder <UIApplicationDelegate>
@end

@interface QIOSApplicationDelegate (WalletConnect)
@end

@implementation QIOSApplicationDelegate (WalletConnect)

// Helper to handle cellframewallet:// URLs
- (void)handleCellframeDeepLink:(NSURL *)url {
    NSString* host = url.host;
    
    if ([host isEqualToString:@"browser"]) {
        // cellframewallet://browser?url=https://example.com
        NSURLComponents* components = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
        NSString* browserUrl = nil;
        
        for (NSURLQueryItem* item in components.queryItems) {
            if ([item.name isEqualToString:@"url"]) {
                browserUrl = item.value;
                break;
            }
        }
        
        if (browserUrl && browserUrl.length > 0) {
            if (s_handlerRegistered) {
                handleIOSBrowserDeepLink("open", [browserUrl UTF8String]);
            } else {
                s_pendingBrowserAction = @"open";
                s_pendingBrowserUrl = [browserUrl copy];
            }
        } else {
            if (s_handlerRegistered) {
                handleIOSBrowserDeepLink("home", "");
            } else {
                s_pendingBrowserAction = @"home";
                s_pendingBrowserUrl = @"";
            }
        }
    } else if ([host isEqualToString:@"connect"]) {
        // cellframewallet://connect?wc=xxx
        NSURLComponents* components = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
        for (NSURLQueryItem* item in components.queryItems) {
            if ([item.name isEqualToString:@"wc"]) {
                NSString* wcUri = item.value;
                if (s_handlerRegistered) {
                    handleIOSWalletConnectUri([wcUri UTF8String]);
                } else {
                    s_pendingWalletConnectUri = [wcUri copy];
                }
                break;
            }
        }
    }
}

// This method will be called when app is opened via URL scheme
- (BOOL)application:(UIApplication *)application
            openURL:(NSURL *)url
            options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options
{
    NSLog(@"[WalletConnect] iOS received URL: %@", url.absoluteString);
    
    NSString* scheme = url.scheme.lowercaseString;
    
    if ([scheme isEqualToString:@"wc"]) {
        NSString* uriString = url.absoluteString;
        
        // Store for later if app is still launching
        s_pendingWalletConnectUri = [uriString copy];
        
        // Try to call the callback immediately
        if (s_handlerRegistered) {
            handleIOSWalletConnectUri([uriString UTF8String]);
            s_pendingWalletConnectUri = nil;
        }
        
        return YES;
    } else if ([scheme isEqualToString:@"cellframewallet"]) {
        [self handleCellframeDeepLink:url];
        return YES;
    } else if ([scheme isEqualToString:@"https"] && [url.host isEqualToString:@"cellframe.net"]) {
        // Universal Link from cellframe.net
        NSString* path = url.path;
        if ([path hasPrefix:@"/wallet"]) {
            if (s_handlerRegistered) {
                handleIOSBrowserDeepLink("open", [url.absoluteString UTF8String]);
            } else {
                s_pendingBrowserAction = @"open";
                s_pendingBrowserUrl = [url.absoluteString copy];
            }
            return YES;
        }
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
    if (url) {
        NSString* scheme = url.scheme.lowercaseString;
        if ([scheme isEqualToString:@"wc"]) {
            NSLog(@"[WalletConnect] iOS launched with WC URL: %@", url.absoluteString);
        s_pendingWalletConnectUri = [url.absoluteString copy];
        } else if ([scheme isEqualToString:@"cellframewallet"]) {
            NSLog(@"[WalletConnect] iOS launched with Cellframe URL: %@", url.absoluteString);
            [self handleCellframeDeepLink:url];
        }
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
    
    // Process pending WalletConnect URI if any
    if (s_pendingWalletConnectUri != nil) {
        NSLog(@"[WalletConnect] Processing pending WC URI: %@", s_pendingWalletConnectUri);
        handleIOSWalletConnectUri([s_pendingWalletConnectUri UTF8String]);
        s_pendingWalletConnectUri = nil;
    }
    
    // Process pending browser action if any
    if (s_pendingBrowserAction != nil) {
        NSLog(@"[WalletConnect] Processing pending browser action: %@ url: %@", s_pendingBrowserAction, s_pendingBrowserUrl);
        handleIOSBrowserDeepLink([s_pendingBrowserAction UTF8String], 
                                  s_pendingBrowserUrl ? [s_pendingBrowserUrl UTF8String] : "");
        s_pendingBrowserAction = nil;
        s_pendingBrowserUrl = nil;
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

