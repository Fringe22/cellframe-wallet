/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef ANDROID_WALLETCONNECT_H
#define ANDROID_WALLETCONNECT_H

#if defined(Q_OS_ANDROID) || defined(__ANDROID__)

#include <QObject>
#include <QString>
#include <functional>

/**
 * @brief Android-specific WalletConnect utilities
 * 
 * Provides JNI interface for:
 * - Deep link handling
 * - In-App Browser deep links
 */
class AndroidWalletConnect {
public:
    /**
     * @brief Notify Android that Qt is ready to receive deep links
     */
    static void notifyQtReady();
    
    /**
     * @brief Set callback for browser deep links
     * @param callback Function to call with (action, url)
     */
    static void setBrowserDeepLinkCallback(std::function<void(const QString&, const QString&)> callback);
};

// JNI callback declaration - called from Java
extern "C" {
    /**
     * @brief JNI Callback when WalletConnect URI is received via deep link
     * @param uri WalletConnect URI (wc:...)
     */
    void handleAndroidWalletConnectUri(const char* uri);
}

#endif // Q_OS_ANDROID || __ANDROID__

#endif // ANDROID_WALLETCONNECT_H
