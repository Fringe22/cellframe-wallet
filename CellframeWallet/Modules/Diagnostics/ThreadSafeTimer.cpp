#include "ThreadSafeTimer.h"
#include <QCoreApplication>
#include <QDebug>

ThreadSafeTimer::ThreadSafeTimer(QObject *parent)
    : QObject(parent)
    , m_timer(new QTimer(this))
    , m_ownerThread(QThread::currentThread())
{
    // Connect internal timer timeout to our signal
    connect(m_timer, &QTimer::timeout, this, &ThreadSafeTimer::timeout, Qt::DirectConnection);
}

ThreadSafeTimer::~ThreadSafeTimer()
{
    // Stop timer before destruction
    stop();
}

void ThreadSafeTimer::start(int msec)
{
    // Check if we're in the same thread as the timer
    if (QThread::currentThread() == m_ownerThread) {
        // Direct call if in same thread
        m_timer->start(msec);
    } else {
        // Use invokeMethod for thread safety
        QMetaObject::invokeMethod(m_timer, "start", Qt::QueuedConnection, Q_ARG(int, msec));
    }
}

void ThreadSafeTimer::stop()
{
    // Check if we're in the same thread as the timer
    if (QThread::currentThread() == m_ownerThread) {
        // Direct call if in same thread
        m_timer->stop();
    } else {
        // Use invokeMethod for thread safety
        QMetaObject::invokeMethod(m_timer, "stop", Qt::QueuedConnection);
    }
}

void ThreadSafeTimer::setSingleShot(bool singleShot)
{
    // Check if we're in the same thread as the timer
    if (QThread::currentThread() == m_ownerThread) {
        // Direct call if in same thread
        m_timer->setSingleShot(singleShot);
    } else {
        // Use invokeMethod for thread safety
        QMetaObject::invokeMethod(m_timer, "setSingleShot", Qt::QueuedConnection, Q_ARG(bool, singleShot));
    }
}

void ThreadSafeTimer::connectTimeout(QObject *receiver, const char *slot, Qt::ConnectionType connectionType)
{
    // Always use the specified connection type for thread safety
    connect(this, SIGNAL(timeout()), receiver, slot, connectionType);
} 