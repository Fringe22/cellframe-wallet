#ifndef IOSWALLETCONNECT_H
#define IOSWALLETCONNECT_H

#ifdef Q_OS_IOS

// C function declarations for iOS WalletConnect functionality
extern "C" {
    /**
     * @brief Initialize iOS URL handler for WalletConnect deep links
     */
    void initIOSWalletConnectUrlHandler();
    
    /**
     * @brief Check if there's a pending WalletConnect URI from app launch
     * @return The pending URI or empty string
     */
    const char* getIOSPendingWalletConnectUri();
    
    /**
     * @brief Clear the pending WalletConnect URI
     */
    void clearIOSPendingWalletConnectUri();
}

// Callback function declarations - called from iOS native code
extern "C" {
    /**
     * @brief Callback when WalletConnect URI is received via deep link
     * @param uri WalletConnect URI (wc:...)
     */
    void handleIOSWalletConnectUri(const char* uri);
    
    /**
     * @brief Callback when browser deep link is received
     * @param action Action type ("open", "home")
     * @param url URL to open (for "open" action)
     */
    void handleIOSBrowserDeepLink(const char* action, const char* url);
}

#include <functional>

/**
 * @brief Set callback for browser deep links
 */
void setIOSBrowserDeepLinkCallback(std::function<void(const char*, const char*)> callback);

#endif // Q_OS_IOS

#endif // IOSWALLETCONNECT_H

