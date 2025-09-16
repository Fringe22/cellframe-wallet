#ifndef THREADSAFETIMER_H
#define THREADSAFETIMER_H

#include <QObject>
#include <QTimer>
#include <QThread>
#include <QMetaObject>

/**
 * @brief Thread-safe wrapper for QTimer
 * 
 * This class provides thread-safe operations for QTimer objects,
 * ensuring that timer operations are performed in the correct thread context.
 */
class ThreadSafeTimer : public QObject
{
    Q_OBJECT

public:
    explicit ThreadSafeTimer(QObject *parent = nullptr);
    ~ThreadSafeTimer();

    /**
     * @brief Start timer in thread-safe manner
     * @param msec Interval in milliseconds
     */
    void start(int msec);

    /**
     * @brief Stop timer in thread-safe manner
     */
    void stop();

    /**
     * @brief Set single shot mode
     * @param singleShot True for single shot, false for repeating
     */
    void setSingleShot(bool singleShot);

    /**
     * @brief Connect timeout signal to slot
     * @param receiver Receiver object
     * @param slot Slot to connect to
     * @param connectionType Connection type (default: QueuedConnection for thread safety)
     */
    void connectTimeout(QObject *receiver, const char *slot, 
                       Qt::ConnectionType connectionType = Qt::QueuedConnection);

    /**
     * @brief Get underlying QTimer pointer
     * @return Pointer to QTimer (use with caution)
     */
    QTimer* timer() const { return m_timer; }

signals:
    void timeout();

private:
    QTimer *m_timer;
    QThread *m_ownerThread;
};

#endif // THREADSAFETIMER_H 