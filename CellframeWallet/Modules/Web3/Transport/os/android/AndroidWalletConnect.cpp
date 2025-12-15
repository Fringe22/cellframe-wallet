/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifdef Q_OS_ANDROID

#include "AndroidWalletConnect.h"
#include <QJniObject>
#include <QJniEnvironment>
#include <QDebug>

void AndroidWalletConnect::notifyQtReady() {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;"
    );
    
    if (activity.isValid()) {
        QJniObject::callStaticMethod<void>(
            "com/cellframe/wallet/WalletExportActivity",
            "setQtReady",
            "()V"
        );
        qInfo() << "[AndroidWalletConnect] Notified Android that Qt is ready for deep links";
    }
}

void AndroidWalletConnect::startBackgroundService(const QString& peerName) {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;"
    );
    
    if (activity.isValid()) {
        QJniObject peerNameJava = QJniObject::fromString(peerName);
        
        QJniObject::callStaticMethod<void>(
            "com/cellframe/wallet/WalletConnectService",
            "startService",
            "(Landroid/content/Context;Ljava/lang/String;)V",
            activity.object<jobject>(),
            peerNameJava.object<jstring>()
        );
        qInfo() << "[AndroidWalletConnect] Started background service for:" << peerName;
    }
}

void AndroidWalletConnect::stopBackgroundService() {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;"
    );
    
    if (activity.isValid()) {
        QJniObject::callStaticMethod<void>(
            "com/cellframe/wallet/WalletConnectService",
            "stopService",
            "(Landroid/content/Context;)V",
            activity.object<jobject>()
        );
        qInfo() << "[AndroidWalletConnect] Stopped background service";
    }
}

bool AndroidWalletConnect::isBackgroundServiceRunning() {
    // TODO: Implement service status check
    return false;
}

#endif // Q_OS_ANDROID

