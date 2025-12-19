/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "DapPlatformNotifier.h"

#include <QGuiApplication>
#include <QApplication>
#include <QWindow>
#include <QDebug>
#include <QSettings>
#include <QTimer>

#ifdef Q_OS_WIN
#include <windows.h>
#endif

#ifdef Q_OS_MACOS
// Forward declaration for macOS-specific functions
extern "C" void macOSRequestUserAttention();
extern "C" void macOSActivateApp();
extern "C" void macOSShowNotification(const char* title, const char* message, const char* identifier);
extern "C" void macOSRequestNotificationPermissions();
extern "C" bool macOSHasNotificationPermissions();
#endif

static const char* LOG_TAG = "[PlatformNotifier]";

namespace Dap {

// Singleton instance
DapPlatformNotifier* DapPlatformNotifier::s_instance = nullptr;

DapPlatformNotifier* DapPlatformNotifier::instance() {
    if (!s_instance) {
        s_instance = new DapPlatformNotifier(qApp);
    }
    return s_instance;
}

DapPlatformNotifier::DapPlatformNotifier(QObject* parent)
    : QObject(parent)
{
    // Load settings
    QSettings settings;
    m_notificationsEnabled = settings.value("notifications/enabled", true).toBool();
    m_soundEnabled = settings.value("notifications/sound", true).toBool();
    
    qInfo() << LOG_TAG << "Created, notifications:" << m_notificationsEnabled 
            << "sound:" << m_soundEnabled;
}

DapPlatformNotifier::~DapPlatformNotifier() {
#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS)
    if (m_trayIcon) {
        m_trayIcon->hide();
        delete m_trayIcon;
    }
    if (m_trayMenu) {
        delete m_trayMenu;
    }
#endif
    s_instance = nullptr;
}

void DapPlatformNotifier::initialize(const QString& appIcon) {
    if (m_initialized) {
        qDebug() << LOG_TAG << "Already initialized";
        return;
    }
    
    qInfo() << LOG_TAG << "Initializing...";
    
#ifdef Q_OS_MACOS
    // On macOS, request notification permissions for native notifications
    macOSRequestNotificationPermissions();
    // Still init tray for menu functionality
    initDesktopTray(appIcon);
#elif !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS)
    initDesktopTray(appIcon);
#endif

#ifdef Q_OS_IOS
    initIOSNotifications();
#endif
    
    m_initialized = true;
    qInfo() << LOG_TAG << "Initialized successfully";
}

void DapPlatformNotifier::setNotificationsEnabled(bool enabled) {
    if (m_notificationsEnabled != enabled) {
        m_notificationsEnabled = enabled;
        QSettings settings;
        settings.setValue("notifications/enabled", enabled);
        emit notificationsEnabledChanged();
        qInfo() << LOG_TAG << "Notifications" << (enabled ? "enabled" : "disabled");
    }
}

void DapPlatformNotifier::setSoundEnabled(bool enabled) {
    if (m_soundEnabled != enabled) {
        m_soundEnabled = enabled;
        QSettings settings;
        settings.setValue("notifications/sound", enabled);
        emit soundEnabledChanged();
    }
}

void DapPlatformNotifier::showApprovalRequired(
    const QString& dAppName,
    const QString& method,
    const QString& requestId,
    const QVariantMap& params)
{
    if (!m_notificationsEnabled) {
        qDebug() << LOG_TAG << "Notifications disabled, skipping approval notification";
        return;
    }
    
    m_pendingRequestId = requestId;
    
    QString title = tr("Approval Required");
    QString message = tr("%1 requests approval for '%2'").arg(dAppName, method);
    
    // Add parameter info if available
    if (params.contains("network")) {
        message += QString("\nNetwork: %1").arg(params["network"].toString());
    }
    if (params.contains("amount")) {
        message += QString("\nAmount: %1").arg(params["amount"].toString());
    }
    
    qInfo() << LOG_TAG << "Showing approval notification for" << dAppName << method;
    
#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS)
    // Desktop: show notification and alert window
    showDesktopNotification(title, message, QSystemTrayIcon::Warning);
    alertWindow();
#endif

#ifdef Q_OS_ANDROID
    // Android: only show notification if app is in background
    // If app is in foreground, just vibrate to alert user
    if (QGuiApplication::applicationState() != Qt::ApplicationActive) {
        showAndroidNotification(title, message, "approval_channel", true);
        bringAndroidToForeground();
    } else {
        // App in foreground - just vibrate, no push notification
        qDebug() << LOG_TAG << "App is in foreground, vibrating only";
        vibrateDevice(300);
    }
#endif

#ifdef Q_OS_IOS
    // iOS: only show notification if app is in background
    // If app is in foreground, user already sees the approval dialog
    if (QGuiApplication::applicationState() != Qt::ApplicationActive) {
        showIOSNotification(title, message, QString("approval_%1").arg(requestId), 1);
    } else {
        qDebug() << LOG_TAG << "App is in foreground, skipping iOS notification";
    }
#endif
}

void DapPlatformNotifier::showSessionProposal(
    const QString& dAppName,
    const QString& dAppUrl,
    const QString& proposalId)
{
    if (!m_notificationsEnabled) {
        return;
    }
    
    m_pendingProposalId = proposalId;
    
    QString title = tr("Connection Request");
    QString message = tr("%1 wants to connect\n%2").arg(dAppName, dAppUrl);
    
    qInfo() << LOG_TAG << "Showing session proposal notification for" << dAppName;
    
#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS)
    // Desktop: show notification and alert window
    showDesktopNotification(title, message, QSystemTrayIcon::Information);
    alertWindow();
#endif

#ifdef Q_OS_ANDROID
    // Android: only show notification if app is in background
    // If app is in foreground, just vibrate to alert user
    if (QGuiApplication::applicationState() != Qt::ApplicationActive) {
        showAndroidNotification(title, message, "proposal_channel", true);
        bringAndroidToForeground();
    } else {
        // App in foreground - just vibrate, no push notification
        qDebug() << LOG_TAG << "App is in foreground, vibrating only";
        vibrateDevice(300);
    }
#endif

#ifdef Q_OS_IOS
    // iOS: only show notification if app is in background
    // If app is in foreground, user already sees the proposal dialog
    if (QGuiApplication::applicationState() != Qt::ApplicationActive) {
        showIOSNotification(title, message, QString("proposal_%1").arg(proposalId), 1);
    } else {
        qDebug() << LOG_TAG << "App is in foreground, skipping iOS notification";
    }
#endif
}

void DapPlatformNotifier::showNotification(
    const QString& title,
    const QString& message,
    const QString& type)
{
    if (!m_notificationsEnabled) {
        return;
    }
    
    qDebug() << LOG_TAG << "Showing notification:" << title << "-" << message;
    
#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS)
    QSystemTrayIcon::MessageIcon icon = QSystemTrayIcon::Information;
    if (type == "warning") {
        icon = QSystemTrayIcon::Warning;
    } else if (type == "error") {
        icon = QSystemTrayIcon::Critical;
    }
    showDesktopNotification(title, message, icon);
#endif

#ifdef Q_OS_ANDROID
    showAndroidNotification(title, message, "general_channel", false);
#endif

#ifdef Q_OS_IOS
    showIOSNotification(title, message, "general", 0);
#endif
}

void DapPlatformNotifier::bringToForeground() {
    qDebug() << LOG_TAG << "Bringing app to foreground";
    
#ifdef Q_OS_ANDROID
    bringAndroidToForeground();
    return;
#endif

#ifdef Q_OS_IOS
    // iOS doesn't allow programmatic foreground bringing
    // User must tap the notification
    return;
#endif

    // Desktop platforms
    QWindowList windows = QGuiApplication::topLevelWindows();
    if (windows.isEmpty()) {
        qWarning() << LOG_TAG << "No windows to bring to foreground";
        return;
    }
    
    QWindow* mainWindow = windows.first();
    if (!mainWindow) return;
    
#ifdef Q_OS_WIN
    // Windows: Use native API for more reliable activation
    HWND hwnd = reinterpret_cast<HWND>(mainWindow->winId());
    if (hwnd) {
        // First, ensure the window is visible
        if (mainWindow->windowState() == Qt::WindowMinimized) {
            mainWindow->showNormal();
        }
        
        // Force foreground (may flash taskbar if blocked by OS)
        SetForegroundWindow(hwnd);
        SetActiveWindow(hwnd);
        BringWindowToTop(hwnd);
    }
#elif defined(Q_OS_MACOS)
    macOSActivateApp();
    mainWindow->raise();
    mainWindow->requestActivate();
#else
    // Linux and other platforms
    if (mainWindow->windowState() == Qt::WindowMinimized) {
        mainWindow->showNormal();
    }
    mainWindow->show();
    mainWindow->raise();
    mainWindow->requestActivate();
#endif
}

void DapPlatformNotifier::alertWindow() {
    qDebug() << LOG_TAG << "Alerting window";
    
#ifdef Q_OS_ANDROID
    // Android handles this via notification
    return;
#endif

#ifdef Q_OS_IOS
    // iOS uses badges
    return;
#endif

    // Desktop platforms
    QWindowList windows = QGuiApplication::topLevelWindows();
    if (windows.isEmpty()) return;
    
    QWindow* mainWindow = windows.first();
    
#ifdef Q_OS_WIN
    // Windows: Flash taskbar
    if (mainWindow) {
        QGuiApplication::alert(mainWindow, 0); // 0 = flash until focused
    }
#elif defined(Q_OS_MACOS)
    // macOS: Bounce dock icon
    macOSRequestUserAttention();
#elif defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    // Mobile: notifications handled separately
    Q_UNUSED(mainWindow)
#else
    // Linux: Use Qt's alert (implementation varies by desktop environment)
    if (mainWindow) {
        QApplication::alert(mainWindow, 5000); // Alert for 5 seconds
    }
#endif
}

void DapPlatformNotifier::clearAllNotifications() {
    qDebug() << LOG_TAG << "Clearing all notifications";
    
#ifdef Q_OS_ANDROID
    // Clear Android notifications
    // TODO: Implement via JNI
#endif

#ifdef Q_OS_IOS
    // Clear iOS notifications
    // TODO: Implement via UNUserNotificationCenter
#endif
    
    m_pendingRequestId.clear();
    m_pendingProposalId.clear();
}

void DapPlatformNotifier::requestPermissions() {
#ifdef Q_OS_IOS
    requestIOSPermissions();
#endif

#ifdef Q_OS_ANDROID
    // Android 13+ requires POST_NOTIFICATIONS permission
    // This is typically requested at app startup in AndroidManifest.xml
    // or via runtime permission request
    qInfo() << LOG_TAG << "Android notification permission requested at runtime";
    // TODO: Implement runtime permission request for Android 13+
#endif

#ifdef Q_OS_MACOS
    macOSRequestNotificationPermissions();
#endif

    // Other desktop platforms (Windows, Linux) don't need explicit permission
#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS) && !defined(Q_OS_MACOS)
    emit permissionsChanged(true);
#endif
}

bool DapPlatformNotifier::hasPermissions() const {
#ifdef Q_OS_IOS
    return hasIOSPermissions();
#endif

#ifdef Q_OS_ANDROID
    // TODO: Check Android 13+ permission
    return true;
#endif

#ifdef Q_OS_MACOS
    return macOSHasNotificationPermissions();
#endif

    // Other desktop platforms (Windows, Linux) always have permission
    return true;
}

// ==================== Desktop Implementation ====================

#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS)

void DapPlatformNotifier::initDesktopTray(const QString& iconPath) {
    if (!QSystemTrayIcon::isSystemTrayAvailable()) {
        qWarning() << LOG_TAG << "System tray not available on this platform";
        return;
    }
    
    // Create tray icon
    QIcon icon;
    if (!iconPath.isEmpty()) {
        icon = QIcon(iconPath);
    } else {
        // Try to find app icon
        icon = QGuiApplication::windowIcon();
        if (icon.isNull()) {
            // Use a default icon
            icon = QIcon(":/icons/app_icon.png");
        }
    }
    
    if (icon.isNull()) {
        qWarning() << LOG_TAG << "No icon available for tray";
    }
    
    m_trayIcon = new QSystemTrayIcon(icon, this);
    
    // Create context menu
    m_trayMenu = new QMenu();
    
    QAction* showAction = m_trayMenu->addAction(tr("Show Wallet"));
    connect(showAction, &QAction::triggered, this, &DapPlatformNotifier::bringToForeground);
    
    m_trayMenu->addSeparator();
    
    QAction* notifyAction = m_trayMenu->addAction(tr("Enable Notifications"));
    notifyAction->setCheckable(true);
    notifyAction->setChecked(m_notificationsEnabled);
    connect(notifyAction, &QAction::toggled, this, &DapPlatformNotifier::setNotificationsEnabled);
    
    m_trayMenu->addSeparator();
    
    QAction* quitAction = m_trayMenu->addAction(tr("Quit"));
    connect(quitAction, &QAction::triggered, qApp, &QGuiApplication::quit);
    
    m_trayIcon->setContextMenu(m_trayMenu);
    m_trayIcon->setToolTip(tr("Cellframe Wallet"));
    
    // Connect signals
    connect(m_trayIcon, &QSystemTrayIcon::messageClicked,
            this, &DapPlatformNotifier::onTrayMessageClicked);
    connect(m_trayIcon, &QSystemTrayIcon::activated,
            this, &DapPlatformNotifier::onTrayActivated);
    
    m_trayIcon->show();
    
    qInfo() << LOG_TAG << "Desktop tray icon initialized";
}

void DapPlatformNotifier::showDesktopNotification(
    const QString& title,
    const QString& message,
    QSystemTrayIcon::MessageIcon icon)
{
    // Check if app is in foreground - if so, don't show notification
    // (like Telegram - notifications only when app is not focused)
    QWindowList windows = QGuiApplication::topLevelWindows();
    bool appIsActive = false;
    for (QWindow* window : windows) {
        if (window && window->isActive()) {
            appIsActive = true;
            break;
        }
    }
    
    if (appIsActive) {
        qDebug() << LOG_TAG << "App is in foreground, skipping notification (UI is visible)";
        return;
    }
    
#ifdef Q_OS_MACOS
    // On macOS, use native UNUserNotificationCenter for proper notifications
    static int notificationId = 0;
    QString identifier = QString("notification_%1").arg(++notificationId);
    macOSShowNotification(
        title.toUtf8().constData(),
        message.toUtf8().constData(),
        identifier.toUtf8().constData()
    );
    qDebug() << LOG_TAG << "macOS native notification shown:" << title;
#else
    // Other desktop platforms (Windows, Linux) use QSystemTrayIcon
    if (!m_trayIcon) {
        qWarning() << LOG_TAG << "Tray icon not initialized, initializing now";
        initDesktopTray(QString());
    }
    
    if (!m_trayIcon) {
        qWarning() << LOG_TAG << "Failed to initialize tray icon";
        return;
    }
    
    // Show notification balloon/toast
    // Timeout in milliseconds (10 seconds)
    m_trayIcon->showMessage(title, message, icon, 10000);
    
    qDebug() << LOG_TAG << "Desktop notification shown:" << title;
#endif
}

void DapPlatformNotifier::onTrayMessageClicked() {
    qDebug() << LOG_TAG << "Tray message clicked";
    
    // Bring app to foreground
    bringToForeground();
    
    // Emit appropriate signal
    if (!m_pendingRequestId.isEmpty()) {
        emit approvalNotificationClicked(m_pendingRequestId);
        m_pendingRequestId.clear();
    } else if (!m_pendingProposalId.isEmpty()) {
        emit proposalNotificationClicked(m_pendingProposalId);
        m_pendingProposalId.clear();
    } else {
        emit notificationClicked();
    }
}

void DapPlatformNotifier::onTrayActivated(QSystemTrayIcon::ActivationReason reason) {
    switch (reason) {
        case QSystemTrayIcon::DoubleClick:
        case QSystemTrayIcon::Trigger:
            bringToForeground();
            break;
        default:
            break;
    }
}

#endif // Desktop

// ==================== iOS Implementation ====================

#ifdef Q_OS_IOS

// Forward declarations for Objective-C functions (ios_ prefix to avoid name conflicts)
extern "C" {
    void ios_initNotifications();
    void ios_requestNotificationPermissions();
    bool ios_hasNotificationPermissions();
    void ios_showLocalNotification(const char* title, const char* body, 
                                   const char* identifier, int badge, double delaySeconds);
    void ios_showApprovalNotification(const char* dAppName, const char* method, const char* requestId);
    void ios_showProposalNotification(const char* dAppName, const char* dAppUrl, const char* proposalId);
    void ios_clearNotifications();
    void ios_setBadge(int badge);
}

void DapPlatformNotifier::initIOSNotifications() {
    ios_initNotifications();
    qInfo() << LOG_TAG << "iOS notifications initialized";
}

void DapPlatformNotifier::showIOSNotification(const QString& title, const QString& message,
                                               const QString& identifier, int badge) {
    ios_showLocalNotification(
        title.toUtf8().constData(),
        message.toUtf8().constData(),
        identifier.toUtf8().constData(),
        badge,
        0.0 // Immediate delivery
    );
    qDebug() << LOG_TAG << "iOS notification sent:" << title;
}

void DapPlatformNotifier::requestIOSPermissions() {
    ios_requestNotificationPermissions();
}

bool DapPlatformNotifier::hasIOSPermissions() const {
    return ios_hasNotificationPermissions();
}

// C callback for iOS notification tap - called from Objective-C
extern "C" void iosNotificationCallback(const char* identifier) {
    qDebug() << LOG_TAG << "iOS notification callback:" << identifier;
    
    QString id = QString::fromUtf8(identifier);
    DapPlatformNotifier* notifier = DapPlatformNotifier::instance();
    
    if (notifier) {
        // Use QMetaObject::invokeMethod for thread safety
        QMetaObject::invokeMethod(notifier, [notifier, id]() {
            // Bring app to foreground
            notifier->bringToForeground();
            
            // Emit appropriate signal based on identifier prefix
            if (id.startsWith("approval_")) {
                QString requestId = id.mid(9); // Remove "approval_" prefix
                emit notifier->approvalNotificationClicked(requestId);
            } else if (id.startsWith("proposal_")) {
                QString proposalId = id.mid(9); // Remove "proposal_" prefix
                emit notifier->proposalNotificationClicked(proposalId);
            } else {
                emit notifier->notificationClicked();
            }
        }, Qt::QueuedConnection);
    }
}

#endif // Q_OS_IOS

// ==================== Android Implementation ====================

#ifdef Q_OS_ANDROID

#include <QJniObject>
#include <QJniEnvironment>

void DapPlatformNotifier::showAndroidNotification(
    const QString& title,
    const QString& message,
    const QString& channelId,
    bool highPriority)
{
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;"
    );
    
    if (!activity.isValid()) {
        qWarning() << LOG_TAG << "Failed to get Android activity";
        return;
    }
    
    QJniObject jTitle = QJniObject::fromString(title);
    QJniObject jMessage = QJniObject::fromString(message);
    QJniObject jChannelId = QJniObject::fromString(channelId);
    
    // Call our custom Java method to show notification
    QJniObject::callStaticMethod<void>(
        "com/cellframe/wallet/WalletConnectNotifier",
        "showNotification",
        "(Landroid/content/Context;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Z)V",
        activity.object<jobject>(),
        jTitle.object<jstring>(),
        jMessage.object<jstring>(),
        jChannelId.object<jstring>(),
        static_cast<jboolean>(highPriority)
    );
    
    qDebug() << LOG_TAG << "Android notification sent:" << title;
}

void DapPlatformNotifier::bringAndroidToForeground() {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;"
    );
    
    if (!activity.isValid()) {
        qWarning() << LOG_TAG << "Failed to get Android activity";
        return;
    }
    
    // Call method to bring activity to foreground
    QJniObject::callStaticMethod<void>(
        "com/cellframe/wallet/WalletConnectNotifier",
        "bringToForeground",
        "(Landroid/content/Context;)V",
        activity.object<jobject>()
    );
    
    qDebug() << LOG_TAG << "Android bring to foreground requested";
}

void DapPlatformNotifier::vibrateDevice(int durationMs) {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;"
    );
    
    if (!activity.isValid()) {
        qWarning() << LOG_TAG << "Failed to get Android activity for vibration";
        return;
    }
    
    // Get Vibrator service
    QJniObject vibratorServiceName = QJniObject::fromString("vibrator");
    QJniObject vibrator = activity.callObjectMethod(
        "getSystemService",
        "(Ljava/lang/String;)Ljava/lang/Object;",
        vibratorServiceName.object<jstring>()
    );
    
    if (!vibrator.isValid()) {
        qWarning() << LOG_TAG << "Failed to get Vibrator service";
        return;
    }
    
    // Vibrate for specified duration
    vibrator.callMethod<void>("vibrate", "(J)V", static_cast<jlong>(durationMs));
    qDebug() << LOG_TAG << "Device vibration triggered for" << durationMs << "ms";
}

#endif // Q_OS_ANDROID

// ==================== macOS Helper Functions ====================

#ifdef Q_OS_MACOS
// Implemented in DapPlatformNotifier_macos.mm
#endif

} // namespace Dap

