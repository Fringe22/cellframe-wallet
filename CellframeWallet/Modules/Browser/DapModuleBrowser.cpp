/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "DapModuleBrowser.h"
#include "../DapModulesController.h"
#include "../Web3/Core/DapModuleWeb3.h"

#include <QDebug>
#include <QDesktopServices>
#include <QUrl>
#include <QTimer>

#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QCoreApplication>
#endif

#ifdef Q_OS_IOS
extern "C" {
    void ios_configureWebViews(void);
    void ios_injectBridgeScript(void);
}
#endif

static const char* LOG_TAG = "[Browser]";

namespace Browser {

DapModuleBrowser::DapModuleBrowser(DapModulesController* parent)
    : DapAbstractModule(parent)
    , m_modulesController(parent)
{
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    qInfo() << LOG_TAG << "Module created (WebView mode for mobile)";
#else
    qInfo() << LOG_TAG << "Module created (System browser mode for desktop)";
#endif
}

DapModuleBrowser::~DapModuleBrowser() {
    qInfo() << LOG_TAG << "Module destroyed";
}

void DapModuleBrowser::setBrowserVisible(bool visible) {
    if (m_browserVisible != visible) {
        m_browserVisible = visible;
        emit browserVisibleChanged();
        
        qInfo() << LOG_TAG << "Browser visible:" << visible;
        
        if (!visible) {
            emit requestClose();
        }
    }
}

void DapModuleBrowser::openUrl(const QString& url) {
    QString finalUrl = url;
    
    // Add https if no scheme
    if (!finalUrl.startsWith("http://") && !finalUrl.startsWith("https://")) {
        finalUrl = "https://" + finalUrl;
    }
    
    qInfo() << LOG_TAG << "Opening URL:" << finalUrl;
    
    m_currentUrl = finalUrl;
    emit currentUrlChanged();
    
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    // Mobile: use in-app WebView
    qInfo() << LOG_TAG << "Mobile platform detected, using WebView";
    qInfo() << LOG_TAG << "Setting browserVisible=true";
    setBrowserVisible(true);
    qInfo() << LOG_TAG << "Emitting navigateToUrl signal";
    emit navigateToUrl(finalUrl);
    qInfo() << LOG_TAG << "Signals emitted, browserVisible=" << m_browserVisible;
    
    // Platform-specific WebView configuration is now triggered by onWebViewCreated()
    // which is called from QML when the WebView is actually created
#else
    // Desktop: open in system browser
    qInfo() << LOG_TAG << "Desktop platform, using system browser";
    QDesktopServices::openUrl(QUrl(finalUrl));
#endif
}

void DapModuleBrowser::openDApp(const QString& dappUrl) {
    QString url = dappUrl;
    
    // If no URL provided, try to get from WalletConnect session
    if (url.isEmpty() && m_modulesController) {
        auto* module = m_modulesController->getModule("web3Module");
        auto* web3Module = qobject_cast<Web3::DapModuleWeb3*>(module);
        if (web3Module) {
            url = web3Module->wcPeerUrl();
        }
    }
    
    if (url.isEmpty()) {
        // No dApp URL, open home
        goHome();
    } else {
        openUrl(url);
    }
}

void DapModuleBrowser::openDAppUrl(const QString& url) {
    if (url.isEmpty()) {
        qWarning() << LOG_TAG << "openDAppUrl: empty URL";
        return;
    }
    
    qInfo() << LOG_TAG << "openDAppUrl:" << url;
    
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    // Mobile: use in-app WebView
    openUrl(url);
#else
    // Desktop: open in system browser
    QString finalUrl = url;
    if (!finalUrl.startsWith("http://") && !finalUrl.startsWith("https://")) {
        finalUrl = "https://" + finalUrl;
    }
    QDesktopServices::openUrl(QUrl(finalUrl));
#endif
}

void DapModuleBrowser::closeBrowser() {
    qInfo() << LOG_TAG << "Closing browser";
    setBrowserVisible(false);
}

void DapModuleBrowser::goHome() {
    openUrl(HOME_URL);
}

void DapModuleBrowser::goBack() {
    qInfo() << LOG_TAG << "Go back";
    emit requestGoBack();
}

void DapModuleBrowser::goForward() {
    qInfo() << LOG_TAG << "Go forward";
    emit requestGoForward();
}

void DapModuleBrowser::reload() {
    qInfo() << LOG_TAG << "Reload";
    emit requestReload();
}

// Called from QML WebView

void DapModuleBrowser::onUrlChanged(const QString& url) {
    if (m_currentUrl != url) {
        m_currentUrl = url;
        emit currentUrlChanged();
        qInfo() << LOG_TAG << "URL changed:" << url;
    }
}

void DapModuleBrowser::onTitleChanged(const QString& title) {
    if (m_pageTitle != title) {
        m_pageTitle = title;
        emit pageTitleChanged();
    }
}

void DapModuleBrowser::onLoadingChanged(bool loading) {
    if (m_loading != loading) {
        m_loading = loading;
        emit loadingChanged();
    }
}

void DapModuleBrowser::onLoadProgressChanged(int progress) {
    if (m_loadProgress != progress) {
        m_loadProgress = progress;
        emit loadProgressChanged();
    }
}

void DapModuleBrowser::onWebViewCreated() {
    qInfo() << LOG_TAG << "WebView created, configuring platform-specific features...";
    
#ifdef Q_OS_ANDROID
    qInfo() << LOG_TAG << "Configuring Android WebView for mixed content";
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;");
    if (activity.isValid()) {
        QJniObject::callStaticMethod<void>(
            "com/cellframe/wallet/WebViewHelper",
            "onWebViewCreated",
            "(Landroid/app/Activity;)V",
            activity.object<jobject>());
    }
#endif
    
#ifdef Q_OS_IOS
    qInfo() << LOG_TAG << "Configuring iOS WKWebView bridge";
    ios_configureWebViews();
    
    // Also try after a short delay in case WebView needs time to fully initialize
    QTimer::singleShot(300, []() {
        qInfo() << LOG_TAG << "iOS bridge configuration (delayed)";
        ios_configureWebViews();
    });
#endif
}

} // namespace Browser
