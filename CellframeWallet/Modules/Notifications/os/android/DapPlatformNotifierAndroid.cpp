/*
 * DapPlatformNotifier — Android implementation.
 * Compiled only on Android (see CMakeLists.txt).
 */

#include "DapPlatformNotifier.h"

#include <QGuiApplication>
#include <QDebug>
#include <QJniObject>
#include <QJniEnvironment>
#include <QMetaObject>

static const char* LOG_TAG = "[PlatformNotifier:Android]";

namespace Dap {

// ─── Helpers ────────────────────────────────────────────────────────

static void showAndroidNotification(const QString& title, const QString& message,
                                     const QString& channelId, bool highPriority)
{
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;");

    if (!activity.isValid()) {
        qWarning() << LOG_TAG << "Failed to get Android activity";
        return;
    }

    QJniObject jTitle     = QJniObject::fromString(title);
    QJniObject jMessage   = QJniObject::fromString(message);
    QJniObject jChannelId = QJniObject::fromString(channelId);

    QJniObject::callStaticMethod<void>(
        "com/cellframe/wallet/WalletConnectNotifier",
        "showNotification",
        "(Landroid/content/Context;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Z)V",
        activity.object<jobject>(),
        jTitle.object<jstring>(),
        jMessage.object<jstring>(),
        jChannelId.object<jstring>(),
        static_cast<jboolean>(highPriority));

    qDebug() << LOG_TAG << "Android notification sent:" << title;
}

static void bringAndroidToForeground()
{
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;");

    if (!activity.isValid()) {
        qWarning() << LOG_TAG << "Failed to get Android activity";
        return;
    }

    QJniObject::callStaticMethod<void>(
        "com/cellframe/wallet/WalletConnectNotifier",
        "bringToForeground",
        "(Landroid/content/Context;)V",
        activity.object<jobject>());

    qDebug() << LOG_TAG << "Android bring to foreground requested";
}

static void vibrateDevice(int durationMs)
{
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;");

    if (!activity.isValid()) {
        qWarning() << LOG_TAG << "Failed to get Android activity for vibration";
        return;
    }

    QJniObject vibratorServiceName = QJniObject::fromString("vibrator");
    QJniObject vibrator = activity.callObjectMethod(
        "getSystemService",
        "(Ljava/lang/String;)Ljava/lang/Object;",
        vibratorServiceName.object<jstring>());

    if (!vibrator.isValid()) {
        qWarning() << LOG_TAG << "Failed to get Vibrator service";
        return;
    }

    vibrator.callMethod<void>("vibrate", "(J)V", static_cast<jlong>(durationMs));
    qDebug() << LOG_TAG << "Device vibration triggered for" << durationMs << "ms";
}

static void showOrVibrate(const QString& title, const QString& message,
                           const QString& channelId, bool highPriority)
{
    if (QGuiApplication::applicationState() != Qt::ApplicationActive) {
        showAndroidNotification(title, message, channelId, highPriority);
        bringAndroidToForeground();
    } else {
        qDebug() << LOG_TAG << "App is in foreground, vibrating only";
        vibrateDevice(300);
    }
}

// ─── Platform interface implementation ──────────────────────────────

void DapPlatformNotifier::platformInit(const QString& /*appIcon*/) {
    // Android doesn't need tray initialization.
    qInfo() << LOG_TAG << "Android notifier initialized";
}

void DapPlatformNotifier::platformCleanup() {
    // Nothing to clean up on Android.
}

void DapPlatformNotifier::platformShowNotification(const QString& title, const QString& message,
                                                    const QString& /*type*/)
{
    showAndroidNotification(title, message, "general_channel", false);
}

void DapPlatformNotifier::platformShowApproval(const QString& title, const QString& message) {
    showOrVibrate(title, message, "approval_channel", true);
}

void DapPlatformNotifier::platformShowProposal(const QString& title, const QString& message) {
    showOrVibrate(title, message, "proposal_channel", true);
}

void DapPlatformNotifier::platformBringToForeground() {
    bringAndroidToForeground();
}

void DapPlatformNotifier::platformAlertWindow() {
    // Android handles alerting via notification itself.
}

void DapPlatformNotifier::platformClearAll() {
    // TODO: Implement via JNI — clear NotificationManager.
}

void DapPlatformNotifier::platformRequestPermissions() {
    qInfo() << LOG_TAG << "Android notification permission requested at runtime";
    // TODO: Implement runtime permission request for Android 13+
}

bool DapPlatformNotifier::platformHasPermissions() const {
    // TODO: Check Android 13+ POST_NOTIFICATIONS permission.
    return true;
}

} // namespace Dap
