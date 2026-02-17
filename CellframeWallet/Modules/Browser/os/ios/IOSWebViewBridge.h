/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * iOS WebView Bridge - Enables dApps in WKWebView to communicate 
 * with wallet's HTTP API via JavaScript bridge.
 */

#ifndef IOS_WEBVIEW_BRIDGE_H
#define IOS_WEBVIEW_BRIDGE_H

#ifdef __cplusplus
extern "C" {
#endif

/**
 * @brief Initialize the iOS WebView bridge
 * 
 * Sets up observers to detect WKWebViews and configure them
 * with the Cellframe bridge script message handler.
 */
void ios_initWebViewBridge(void);

/**
 * @brief Configure all existing WKWebViews with the bridge
 * 
 * Traverses the view hierarchy to find WKWebViews and adds
 * the script message handler to each one.
 */
void ios_configureWebViews(void);

/**
 * @brief Inject the bridge JavaScript into a WebView
 * 
 * Should be called after page load to inject the polyfill.
 */
void ios_injectBridgeScript(void);

/**
 * @brief Set callback for handling bridge requests
 * 
 * @param callback Function pointer that receives JSON request string
 *                 and returns JSON response string
 */
typedef void (*WebViewBridgeCallback)(const char* requestJson, int requestId);
void ios_setWebViewBridgeCallback(WebViewBridgeCallback callback);

/**
 * @brief Send response back to JavaScript
 * 
 * @param requestId The request ID from the original request
 * @param responseJson JSON string with the response
 */
void ios_sendBridgeResponse(int requestId, const char* responseJson);

#ifdef __cplusplus
}
#endif

#endif // IOS_WEBVIEW_BRIDGE_H

