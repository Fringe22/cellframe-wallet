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
}

#endif // Q_OS_IOS

#endif // IOSWALLETCONNECT_H

