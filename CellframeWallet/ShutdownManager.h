#ifndef SHUTDOWNMANAGER_H
#define SHUTDOWNMANAGER_H

#include <QObject>
#include <QTimer>
#include <QList>
#include <QDebug>
#include <functional>

/**
 * @brief ShutdownManager - Graceful shutdown pattern implementation
 * 
 * Manages application shutdown in phases with timeouts and proper cleanup order.
 * Similar to how Chrome, Firefox, and other large applications handle shutdown.
 */
class ShutdownManager : public QObject
{
    Q_OBJECT

public:
    enum class ShutdownPhase {
        NOT_SHUTTING_DOWN = 0,
        STOPPING_SERVICES,      // Stop HTTP, commands, background operations
        STOPPING_THREADS,       // Stop thread pools and async operations  
        STOPPING_EVENTS,        // Stop dap_events and C callbacks
        CLEANING_QT_OBJECTS,    // Clean up Qt objects and QML
        FORCE_EXIT             // Emergency force exit
    };

    enum class ShutdownResult {
        SUCCESS,
        TIMEOUT,
        SHUTDOWN_ERROR
    };

    struct ShutdownHandler {
        std::function<void()> handler;
        QString name;
        int timeoutMs;
        ShutdownPhase phase;
    };

    static ShutdownManager* instance();
    
    /**
     * @brief Start graceful shutdown process
     * @param exitCode Application exit code
     */
    void initiateShutdown(int exitCode = 0);
    
    /**
     * @brief Register a shutdown handler for specific phase
     * @param phase Shutdown phase when handler should be called
     * @param name Human-readable name for debugging
     * @param handler Function to call during shutdown
     * @param timeoutMs Maximum time to wait for this handler (default 5000ms)
     */
    void registerShutdownHandler(ShutdownPhase phase, const QString& name, 
                                std::function<void()> handler, int timeoutMs = 5000);
    
    /**
     * @brief Check if application is shutting down
     */
    bool isShuttingDown() const { return m_currentPhase != ShutdownPhase::NOT_SHUTTING_DOWN; }
    
    /**
     * @brief Get current shutdown phase
     */
    ShutdownPhase getCurrentPhase() const { return m_currentPhase; }

signals:
    void shutdownPhaseChanged(ShutdownPhase phase);
    void shutdownCompleted(int exitCode);

private slots:
    void onPhaseTimeout();
    void executeNextPhase();

private:
    explicit ShutdownManager(QObject *parent = nullptr);
    
    void executePhase(ShutdownPhase phase);
    void forceExit();
    
    static ShutdownManager* s_instance;
    
    ShutdownPhase m_currentPhase = ShutdownPhase::NOT_SHUTTING_DOWN;
    QTimer* m_phaseTimer;
    QTimer* m_globalTimer;
    int m_exitCode = 0;
    
    // Handlers organized by phase (using fixed size instead of enum-based)
    static const int PHASE_COUNT = 4; // STOPPING_SERVICES, STOPPING_THREADS, STOPPING_EVENTS, CLEANING_QT_OBJECTS
    QList<ShutdownHandler> m_handlers[PHASE_COUNT];
    
    // Phase configuration
    struct PhaseConfig {
        QString name;
        int defaultTimeoutMs;
    };
    
    static const PhaseConfig* getPhaseConfig(ShutdownPhase phase);
};

#endif // SHUTDOWNMANAGER_H 
