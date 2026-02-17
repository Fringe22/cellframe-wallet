/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#if defined(Q_OS_ANDROID) || defined(__ANDROID__)

#include "AndroidWalletConnect.h"
#include <QJniObject>
#include <QJniEnvironment>
#include <QDebug>
#include <functional>

// Static callback for browser deep links
static std::function<void(const QString&, const QString&)> s_browserDeepLinkCallback;

void AndroidWalletConnect::setBrowserDeepLinkCallback(std::function<void(const QString&, const QString&)> callback) {
    s_browserDeepLinkCallback = callback;
}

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

// JNI callback for browser deep links
extern "C" JNIEXPORT void JNICALL
Java_com_cellframe_wallet_WalletExportActivity_handleBrowserDeepLink(
    JNIEnv* env, jclass, jstring action, jstring url) {
    
    const char* actionStr = env->GetStringUTFChars(action, nullptr);
    const char* urlStr = env->GetStringUTFChars(url, nullptr);
    
    QString qAction = QString::fromUtf8(actionStr);
    QString qUrl = QString::fromUtf8(urlStr);
    
    env->ReleaseStringUTFChars(action, actionStr);
    env->ReleaseStringUTFChars(url, urlStr);
    
    qInfo() << "[AndroidWalletConnect] Browser deep link - action:" << qAction << "url:" << qUrl;
    
    if (s_browserDeepLinkCallback) {
        s_browserDeepLinkCallback(qAction, qUrl);
    }
}

#endif // Q_OS_ANDROID || __ANDROID__
