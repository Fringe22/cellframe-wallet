/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef DAP_MODULE_BROWSER_H
#define DAP_MODULE_BROWSER_H

#include "../DapAbstractModule.h"
#include <QObject>
#include <QString>

class DapModulesController;

namespace Browser {

/**
 * @brief In-App Browser module using QML WebView
 * 
 * Simple WebView that opens on top of wallet UI.
 * Main event loop keeps running - HTTP protocol works.
 * 
 * Platforms:
 * - Android: QtWebView (uses native Android WebView)
 * - iOS: QtWebView (uses WKWebView)
 * - macOS/Windows/Linux: QtWebEngine or system browser fallback
 */
class DapModuleBrowser : public DapAbstractModule {
    Q_OBJECT
    
    Q_PROPERTY(bool browserVisible READ browserVisible WRITE setBrowserVisible NOTIFY browserVisibleChanged)
    Q_PROPERTY(QString currentUrl READ currentUrl NOTIFY currentUrlChanged)
    Q_PROPERTY(QString homeUrl READ homeUrl NOTIFY homeUrlChanged)
    Q_PROPERTY(QString pageTitle READ pageTitle NOTIFY pageTitleChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(int loadProgress READ loadProgress NOTIFY loadProgressChanged)
    
public:
    explicit DapModuleBrowser(DapModulesController* parent = nullptr);
    ~DapModuleBrowser() override;
    
    bool browserVisible() const { return m_browserVisible; }
    QString currentUrl() const { return m_currentUrl; }
    QString homeUrl() const { return m_homeUrl; }
    QString pageTitle() const { return m_pageTitle; }
    bool loading() const { return m_loading; }
    int loadProgress() const { return m_loadProgress; }

public slots:
    /**
     * @brief Open URL in WebView (mobile) or system browser (desktop)
     * 
     * If browser is not visible, this URL becomes the home URL.
     */
    Q_INVOKABLE void openUrl(const QString& url);
    
    /**
     * @brief Close WebView
     */
    Q_INVOKABLE void closeBrowser();
    
    /**
     * @brief Navigate to home URL (the URL browser was opened with)
     */
    Q_INVOKABLE void goHome();
    
    // Navigation
    Q_INVOKABLE void goBack();
    Q_INVOKABLE void goForward();
    Q_INVOKABLE void reload();
    
    // Visibility control
    void setBrowserVisible(bool visible);

    // Called from QML WebView
    void onUrlChanged(const QString& url);
    void onTitleChanged(const QString& title);
    void onLoadingChanged(bool loading);
    void onLoadProgressChanged(int progress);
    
    /**
     * @brief Called from QML when WebView is created
     * 
     * Triggers iOS bridge configuration for WKWebView.
     * This is the recommended way to configure the bridge - exactly when needed.
     */
    Q_INVOKABLE void onWebViewCreated();

signals:
    void browserVisibleChanged();
    void currentUrlChanged();
    void homeUrlChanged();
    void pageTitleChanged();
    void loadingChanged();
    void loadProgressChanged();
    
    // Commands to QML WebView
    void navigateToUrl(const QString& url);
    void requestGoBack();
    void requestGoForward();
    void requestReload();
    void requestClose();
    
private:
    bool m_browserVisible = false;
    QString m_currentUrl;
    QString m_homeUrl;
    QString m_pageTitle;
    bool m_loading = false;
    int m_loadProgress = 0;
};

} // namespace Browser

#endif // DAP_MODULE_BROWSER_H
