#include "DapSystemNotifier.h"

// Platform-specific includes
#if defined(Q_OS_ANDROID)
#include "DapSystemNotifierAndroid.h"
#elif defined(Q_OS_IOS)
#include "DapSystemNotifierIOS.h"
#elif defined(Q_OS_MACOS)
#include "DapSystemNotifierMacOS.h"
#else
#include "DapSystemNotifierDesktop.h"
#endif

DapSystemNotifier::DapSystemNotifier(QObject *parent)
    : QObject(parent)
{
}

DapSystemNotifier *DapSystemNotifier::create(QObject *parent)
{
#if defined(Q_OS_ANDROID)
    return new DapSystemNotifierAndroid(parent);
#elif defined(Q_OS_IOS)
    return new DapSystemNotifierIOS(parent);
#elif defined(Q_OS_MACOS)
    return new DapSystemNotifierMacOS(parent);
#else
    return new DapSystemNotifierDesktop(parent);
#endif
}
