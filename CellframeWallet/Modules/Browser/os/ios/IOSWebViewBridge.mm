/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * iOS WebView Bridge - Enables dApps in WKWebView to communicate 
 * with wallet's HTTP API via JavaScript bridge.
 */

#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif

#if TARGET_OS_IPHONE

#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <Foundation/Foundation.h>
#include "IOSWebViewBridge.h"
#include <map>
#include <mutex>

static NSString* const BRIDGE_NAME = @"cellframeBridge";
static NSString* const LOG_TAG = @"[IOSWebViewBridge]";

// Callback for handling requests
static WebViewBridgeCallback s_bridgeCallback = nullptr;

// Map of request ID to WebView pointer (non-weak, we manage lifecycle)
static std::map<int, void*> s_pendingRequests;
static std::mutex s_requestMutex;

// Bridge JavaScript (loaded from bundle) - use __strong to ensure ARC retains it
static __strong NSString* s_bridgeScript = nil;

#pragma mark - Script Message Handler

@interface CellframeBridgeHandler : NSObject <WKScriptMessageHandler>
@end

@implementation CellframeBridgeHandler

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
    
    if (![message.name isEqualToString:BRIDGE_NAME]) {
        return;
    }
    
    NSLog(@"%@ Received message from JS", LOG_TAG);
    
    // Parse JSON message
    NSString* jsonString = nil;
    if ([message.body isKindOfClass:[NSString class]]) {
        jsonString = (NSString*)message.body;
    } else if ([message.body isKindOfClass:[NSDictionary class]]) {
        NSError* error = nil;
        NSData* data = [NSJSONSerialization dataWithJSONObject:message.body options:0 error:&error];
        if (data) {
            jsonString = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        }
    }
    
    if (!jsonString) {
        NSLog(@"%@ Invalid message format", LOG_TAG);
        return;
    }
    
    // Parse to get request ID
    NSError* parseError = nil;
    NSData* jsonData = [jsonString dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary* request = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:&parseError];
    
    if (parseError || !request[@"id"]) {
        NSLog(@"%@ Failed to parse request: %@", LOG_TAG, parseError);
        return;
    }
    
    int requestId = [request[@"id"] intValue];
    
    // Store WebView reference for response (as void* to avoid ARC issues)
    {
        std::lock_guard<std::mutex> lock(s_requestMutex);
        s_pendingRequests[requestId] = (__bridge void*)message.webView;
    }
    
    NSLog(@"%@ Request %d: %@ %@%@", LOG_TAG, requestId, 
          request[@"method"], request[@"path"], request[@"query"]);
    
    // Call C++ callback
    if (s_bridgeCallback) {
        s_bridgeCallback([jsonString UTF8String], requestId);
    } else {
        NSLog(@"%@ No callback registered!", LOG_TAG);
        // Send error response
        NSString* errorResponse = [NSString stringWithFormat:
            @"{\"id\":%d,\"error\":\"Bridge callback not registered\"}", requestId];
        ios_sendBridgeResponse(requestId, [errorResponse UTF8String]);
    }
}

@end

#pragma mark - Static Storage

static CellframeBridgeHandler* s_messageHandler = nil;
static NSMutableSet* s_configuredWebViews = nil;

#pragma mark - Helper Functions

static void loadBridgeScript(void) {
    // Check if already loaded and is valid NSString
    if (s_bridgeScript && [s_bridgeScript isKindOfClass:[NSString class]]) return;
    
    // Try to load from bundle
    NSBundle* bundle = [NSBundle mainBundle];
    NSString* scriptPath = [bundle pathForResource:@"CellframeBridge" ofType:@"js"];
    
    if (scriptPath) {
        NSError* error = nil;
        NSString* loadedScript = [NSString stringWithContentsOfFile:scriptPath 
                                                           encoding:NSUTF8StringEncoding 
                                                              error:&error];
        if (error || !loadedScript) {
            NSLog(@"%@ Failed to load bridge script: %@", LOG_TAG, error);
        } else {
            // Make a copy to ensure proper retention
            s_bridgeScript = [loadedScript copy];
            NSLog(@"%@ Bridge script loaded from bundle (%lu bytes)", 
                  LOG_TAG, (unsigned long)s_bridgeScript.length);
            return;
        }
    }
    
    NSLog(@"%@ Bridge script not found in bundle, using embedded", LOG_TAG);
    // Fallback: inline minimal version (the full version should be in bundle)
    s_bridgeScript = @"console.log('[CellframeBridge] Script not loaded - check bundle');";
}

static void configureWebView(WKWebView* webView) {
    if (!webView) return;
    
    // Check if already configured using pointer comparison
    NSValue* key = [NSValue valueWithPointer:(__bridge void*)webView];
    if ([s_configuredWebViews containsObject:key]) {
        NSLog(@"%@ WebView already configured", LOG_TAG);
        return;
    }
    
    // Add message handler
    WKUserContentController* contentController = webView.configuration.userContentController;
    
    // Remove existing handler if any (to avoid duplicates)
    @try {
        [contentController removeScriptMessageHandlerForName:BRIDGE_NAME];
    } @catch (NSException* e) {
        // Handler wasn't registered, that's fine
    }
    
    // Add our handler
    [contentController addScriptMessageHandler:s_messageHandler name:BRIDGE_NAME];
    
    // Add user script to inject bridge on page load
    loadBridgeScript();
    // Sanity check - ensure s_bridgeScript is valid NSString
    if (s_bridgeScript && [s_bridgeScript isKindOfClass:[NSString class]] && s_bridgeScript.length > 100) {
        WKUserScript* userScript = [[WKUserScript alloc] 
            initWithSource:s_bridgeScript
            injectionTime:WKUserScriptInjectionTimeAtDocumentEnd
            forMainFrameOnly:NO];
        [contentController addUserScript:userScript];
        NSLog(@"%@ User script added for automatic injection", LOG_TAG);
    }
    
    [s_configuredWebViews addObject:key];
    NSLog(@"%@ WebView configured with bridge handler", LOG_TAG);
}

static void findAndConfigureWebViews(UIView* view) {
    if (!view) return;
    
    // Check if this is a WKWebView
    if ([view isKindOfClass:[WKWebView class]]) {
        WKWebView* webView = (WKWebView*)view;
        configureWebView(webView);
    }
    
    // Recursively check subviews
    for (UIView* subview in view.subviews) {
        findAndConfigureWebViews(subview);
    }
}

#pragma mark - C Interface

extern "C" {

void ios_initWebViewBridge(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        s_messageHandler = [[CellframeBridgeHandler alloc] init];
        s_configuredWebViews = [NSMutableSet new];
        loadBridgeScript();
        
        NSLog(@"%@ Bridge initialized", LOG_TAG);
        
        // Observe window changes to detect new WebViews
        [[NSNotificationCenter defaultCenter] addObserverForName:UIWindowDidBecomeKeyNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification* note) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), 
                          dispatch_get_main_queue(), ^{
                ios_configureWebViews();
            });
        }];
        
        // Also use a timer to periodically check for new WebViews
        // This catches WebViews created after window becomes key
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), 
                      dispatch_get_main_queue(), ^{
            ios_configureWebViews();
        });
    });
}

void ios_configureWebViews(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSLog(@"%@ Searching for WebViews to configure...", LOG_TAG);
        
        for (UIWindow* window in [UIApplication sharedApplication].windows) {
            findAndConfigureWebViews(window);
        }
    });
}

void ios_injectBridgeScript(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        loadBridgeScript();
        
        if (!s_bridgeScript || s_bridgeScript.length < 100) {
            NSLog(@"%@ No bridge script to inject", LOG_TAG);
            return;
        }
        
        for (UIWindow* window in [UIApplication sharedApplication].windows) {
            findAndConfigureWebViews(window);
        }
    });
}

void ios_setWebViewBridgeCallback(WebViewBridgeCallback callback) {
    s_bridgeCallback = callback;
    NSLog(@"%@ Callback registered: %p", LOG_TAG, callback);
}

void ios_sendBridgeResponse(int requestId, const char* responseJson) {
    if (!responseJson) return;
    
    NSString* jsonStr = [NSString stringWithUTF8String:responseJson];
    
    dispatch_async(dispatch_get_main_queue(), ^{
        WKWebView* webView = nil;
        
        {
            std::lock_guard<std::mutex> lock(s_requestMutex);
            auto it = s_pendingRequests.find(requestId);
            if (it != s_pendingRequests.end()) {
                webView = (__bridge WKWebView*)it->second;
                s_pendingRequests.erase(it);
            }
        }
        
        if (!webView) {
            // Try to find any configured WebView
            for (UIWindow* window in [UIApplication sharedApplication].windows) {
                for (UIView* view in window.subviews) {
                    if ([view isKindOfClass:[WKWebView class]]) {
                        webView = (WKWebView*)view;
                        break;
                    }
                }
                if (webView) break;
            }
        }
        
        if (webView) {
            // Escape JSON for JavaScript string
            NSMutableString* escapedJson = [jsonStr mutableCopy];
            [escapedJson replaceOccurrencesOfString:@"\\" withString:@"\\\\" options:0 range:NSMakeRange(0, escapedJson.length)];
            [escapedJson replaceOccurrencesOfString:@"'" withString:@"\\'" options:0 range:NSMakeRange(0, escapedJson.length)];
            [escapedJson replaceOccurrencesOfString:@"\n" withString:@"\\n" options:0 range:NSMakeRange(0, escapedJson.length)];
            [escapedJson replaceOccurrencesOfString:@"\r" withString:@"\\r" options:0 range:NSMakeRange(0, escapedJson.length)];
            
            NSString* script = [NSString stringWithFormat:
                @"if(window.__cellframeBridgeCallback){window.__cellframeBridgeCallback('%@');}", 
                escapedJson];
            
            [webView evaluateJavaScript:script completionHandler:^(id result, NSError* error) {
                if (error) {
                    NSLog(@"%@ Response callback error: %@", LOG_TAG, error);
                } else {
                    NSLog(@"%@ Response sent for request %d", LOG_TAG, requestId);
                }
            }];
        } else {
            NSLog(@"%@ No WebView found for response %d", LOG_TAG, requestId);
        }
    });
}

} // extern "C"

#endif // TARGET_OS_IPHONE
