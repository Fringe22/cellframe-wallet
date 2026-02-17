/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "DapModuleBrowser.h"
#include "../DapModulesController.h"

#include <QDebug>
#include <QDesktopServices>
#include <QUrl>

#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QCoreApplication>
#endif

#ifdef Q_OS_IOS
extern "C" {
    void ios_initWebViewBridge(void);
    void ios_configureWebViews(void);
}
#endif

static const char* LOG_TAG = "[Browser]";

namespace Browser {

DapModuleBrowser::DapModuleBrowser(DapModulesController* parent)
    : DapAbstractModule(parent)
{
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    qInfo() << LOG_TAG << "Module created (WebView mode for mobile)";
#else
    qInfo() << LOG_TAG << "Module created (System browser mode for desktop)";
#endif

#ifdef Q_OS_IOS
    // Initialize iOS WebView bridge once - it sets up observers for WebView detection
    ios_initWebViewBridge();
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
    if (url.isEmpty()) {
        qWarning() << LOG_TAG << "openUrl: empty URL";
        return;
    }
    
    QString finalUrl = url;
    
    // Add https if no scheme
    if (!finalUrl.startsWith("http://") && !finalUrl.startsWith("https://")) {
        finalUrl = "https://" + finalUrl;
    }
    
    qInfo() << LOG_TAG << "Opening URL:" << finalUrl;
    
    // If browser is not visible, this is the starting URL - set as home
    if (!m_browserVisible) {
        m_homeUrl = finalUrl;
        emit homeUrlChanged();
        qInfo() << LOG_TAG << "Home URL set to:" << finalUrl;
    }
    
    m_currentUrl = finalUrl;
    emit currentUrlChanged();
    
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    // Mobile: use in-app WebView
    qInfo() << LOG_TAG << "Mobile platform detected, using WebView";
    setBrowserVisible(true);
    emit navigateToUrl(finalUrl);
#else
    // Desktop: open in system browser
    qInfo() << LOG_TAG << "Desktop platform, using system browser";
    QDesktopServices::openUrl(QUrl(finalUrl));
#endif
}

void DapModuleBrowser::closeBrowser() {
    qInfo() << LOG_TAG << "Closing browser";
    setBrowserVisible(false);
}

void DapModuleBrowser::goHome() {
    if (m_homeUrl.isEmpty()) {
        qWarning() << LOG_TAG << "goHome: no home URL set";
        return;
    }
    
    qInfo() << LOG_TAG << "Going home:" << m_homeUrl;
    
    m_currentUrl = m_homeUrl;
    emit currentUrlChanged();
    emit navigateToUrl(m_homeUrl);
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
    // Configure newly created WebView with bridge handler
    // ios_initWebViewBridge() already set up observers, but we trigger immediate scan
    // since we know a WebView was just created
    qInfo() << LOG_TAG << "Configuring iOS WKWebView bridge";
    ios_configureWebViews();
#endif
}

} // namespace Browser
