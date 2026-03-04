#include "DapSystemNotifierAndroid.h"

#include <QDebug>

#if defined(Q_OS_ANDROID)
#include <QJniObject>
#include <QJniEnvironment>
#include <QCoreApplication>
#endif

DapSystemNotifierAndroid::DapSystemNotifierAndroid(QObject *parent)
    : DapSystemNotifier(parent)
{
}

DapSystemNotifierAndroid::~DapSystemNotifierAndroid()
{
}

void DapSystemNotifierAndroid::initialize(const QString &appIcon)
{
    Q_UNUSED(appIcon)

    if (m_initialized)
        return;

    m_initialized = true;

#if defined(Q_OS_ANDROID)
    // Create notification channel via JNI
    QJniObject channelId   = QJniObject::fromString("cellframe_general");
    QJniObject channelName = QJniObject::fromString("General Notifications");

    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>(
        "createNotificationChannel",
        "(Ljava/lang/String;Ljava/lang/String;)V",
        channelId.object<jstring>(),
        channelName.object<jstring>());
#endif
}

void DapSystemNotifierAndroid::showNotification(const QString &title, const QString &message, int type)
{
    Q_UNUSED(type)

#if defined(Q_OS_ANDROID)
    QJniObject jTitle   = QJniObject::fromString(title.isEmpty() ? QCoreApplication::applicationName() : title);
    QJniObject jMessage = QJniObject::fromString(message);

    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>(
        "showNotification",
        "(Ljava/lang/String;Ljava/lang/String;I)V",
        jTitle.object<jstring>(),
        jMessage.object<jstring>(),
        static_cast<jint>(++m_notificationId));
#else
    Q_UNUSED(title)
    Q_UNUSED(message)
#endif
}

void DapSystemNotifierAndroid::clearAll()
{
#if defined(Q_OS_ANDROID)
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>("clearAllNotifications", "()V");
#endif
}

void DapSystemNotifierAndroid::requestPermissions()
{
#if defined(Q_OS_ANDROID)
    // Android 13+ requires POST_NOTIFICATIONS runtime permission
    // For now, assume granted; proper implementation would use
    // QtAndroid::requestPermissionsSync
    emit permissionsChanged(true);
#endif
}

bool DapSystemNotifierAndroid::hasPermissions() const
{
    // Simplified: assume granted on Android < 13, check runtime on 13+
    return true;
}

void DapSystemNotifierAndroid::bringToForeground()
{
#if defined(Q_OS_ANDROID)
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>("bringToForeground", "()V");
#endif
}

void DapSystemNotifierAndroid::alertWindow()
{
    // Android doesn't have a direct "alert window" equivalent.
    // Vibration could be used here.
}
