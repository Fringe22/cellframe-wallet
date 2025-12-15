/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef ANDROID_WALLETCONNECT_H
#define ANDROID_WALLETCONNECT_H

#ifdef Q_OS_ANDROID

#include <QObject>
#include <QString>

/**
 * @brief Android-specific WalletConnect utilities
 * 
 * Provides JNI interface for:
 * - Deep link handling
 * - Background service management
 * - Application state handling
 */
class AndroidWalletConnect {
public:
    /**
     * @brief Notify Android that Qt is ready to receive deep links
     */
    static void notifyQtReady();
    
    /**
     * @brief Start background service to keep WebSocket alive
     * @param peerName Name of the connected dApp
     */
    static void startBackgroundService(const QString& peerName);
    
    /**
     * @brief Stop background service
     */
    static void stopBackgroundService();
    
    /**
     * @brief Check if background service is running
     */
    static bool isBackgroundServiceRunning();
};

// JNI callback declaration - called from Java
extern "C" {
    /**
     * @brief JNI Callback when WalletConnect URI is received via deep link
     * @param uri WalletConnect URI (wc:...)
     */
    void handleAndroidWalletConnectUri(const char* uri);
}

#endif // Q_OS_ANDROID

#endif // ANDROID_WALLETCONNECT_H

