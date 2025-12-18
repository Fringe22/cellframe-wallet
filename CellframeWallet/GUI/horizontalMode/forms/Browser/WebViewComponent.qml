import QtQuick
import QtWebView

/**
 * WebView component for mobile platforms (Android/iOS)
 * Uses QtWebView which wraps native WebView/WKWebView
 */
WebView {
    id: webView
    anchors.fill: parent
    
    // Forward signals to browser module
    onUrlChanged: {
        if (typeof browserModule !== "undefined") {
            browserModule.onUrlChanged(url.toString())
        }
    }
    
    onTitleChanged: {
        if (typeof browserModule !== "undefined") {
            browserModule.onTitleChanged(title)
        }
    }
    
    onLoadingChanged: function(loadRequest) {
        if (typeof browserModule !== "undefined") {
            browserModule.onLoadingChanged(loading)
        }
    }
    
    onLoadProgressChanged: {
        if (typeof browserModule !== "undefined") {
            browserModule.onLoadProgressChanged(loadProgress)
        }
    }
}

