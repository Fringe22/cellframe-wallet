#include "ShutdownManager.h"
#include <QCoreApplication>
#include <QThreadPool>
#include <cstdlib>

extern "C" {
#include "dap_events.h"
}

// Static instance
ShutdownManager* ShutdownManager::s_instance = nullptr;

// Phase configuration - timeouts for each phase
const ShutdownManager::PhaseConfig* ShutdownManager::getPhaseConfig(ShutdownPhase phase)
{
    static const PhaseConfig configs[] = {
        {"NOT_SHUTTING_DOWN", 0},
        {"STOPPING_SERVICES", 3000},    // 3 seconds for services
        {"STOPPING_THREADS", 2000},     // 2 seconds for threads
        {"STOPPING_EVENTS", 1000},      // 1 second for dap_events
        {"CLEANING_QT_OBJECTS", 2000},  // 2 seconds for Qt cleanup
        {"FORCE_EXIT", 500}             // 500ms emergency exit
    };
    
    int index = static_cast<int>(phase);
    if (index >= 0 && index < 6) {
        return &configs[index];
    }
    return &configs[0]; // Default
}

ShutdownManager::ShutdownManager(QObject *parent)
    : QObject(parent)
{
    m_phaseTimer = new QTimer(this);
    m_phaseTimer->setSingleShot(true);
    connect(m_phaseTimer, &QTimer::timeout, this, &ShutdownManager::onPhaseTimeout);
    
    m_globalTimer = new QTimer(this);
    m_globalTimer->setSingleShot(true);
    connect(m_globalTimer, &QTimer::timeout, this, &ShutdownManager::forceExit);
}

ShutdownManager* ShutdownManager::instance()
{
    if (!s_instance) {
        s_instance = new ShutdownManager();
    }
    return s_instance;
}

void ShutdownManager::registerShutdownHandler(ShutdownPhase phase, const QString& name, 
                                             std::function<void()> handler, int timeoutMs)
{
    if (phase == ShutdownPhase::NOT_SHUTTING_DOWN || phase == ShutdownPhase::FORCE_EXIT) {
        qWarning() << "[ShutdownManager] Invalid phase for handler registration:" << name;
        return;
    }
    
    int phaseIndex = static_cast<int>(phase) - 1; // Adjust for array indexing (skip NOT_SHUTTING_DOWN)
    
    if (phaseIndex < 0 || phaseIndex >= PHASE_COUNT) {
        qWarning() << "[ShutdownManager] Invalid phase index for handler:" << name;
        return;
    }
    
    ShutdownHandler shutdownHandler;
    shutdownHandler.handler = handler;
    shutdownHandler.name = name;
    shutdownHandler.timeoutMs = timeoutMs;
    shutdownHandler.phase = phase;
    
    m_handlers[phaseIndex].append(shutdownHandler);
    
    qDebug() << "[ShutdownManager] Registered handler:" << name 
             << "for phase:" << getPhaseConfig(phase)->name
             << "timeout:" << timeoutMs << "ms";
}

void ShutdownManager::initiateShutdown(int exitCode)
{
    if (isShuttingDown()) {
        qWarning() << "[ShutdownManager] Shutdown already in progress";
        return;
    }
    
    m_exitCode = exitCode;
    
    qInfo() << "[ShutdownManager] ============================================";
    qInfo() << "[ShutdownManager] GRACEFUL SHUTDOWN INITIATED (exit code:" << exitCode << ")";
    qInfo() << "[ShutdownManager] ============================================";
    
    // Start global emergency timer (total maximum shutdown time: 15 seconds)
    m_globalTimer->start(15000);
    
    // Start with first phase
    m_currentPhase = ShutdownPhase::STOPPING_SERVICES;
    emit shutdownPhaseChanged(m_currentPhase);
    executePhase(m_currentPhase);
}

void ShutdownManager::executePhase(ShutdownPhase phase)
{
    const PhaseConfig* config = getPhaseConfig(phase);
    
    qInfo() << "[ShutdownManager] ======== PHASE:" << config->name << "========";
    qInfo() << "[ShutdownManager] Timeout:" << config->defaultTimeoutMs << "ms";
    
    int phaseIndex = static_cast<int>(phase) - 1;
    
    if (phaseIndex < 0 || phaseIndex >= PHASE_COUNT) {
        qWarning() << "[ShutdownManager] Invalid phase index:" << phaseIndex;
        QTimer::singleShot(0, this, &ShutdownManager::executeNextPhase);
        return;
    }
    
    const auto& handlers = m_handlers[phaseIndex];
    
    if (handlers.isEmpty()) {
        qDebug() << "[ShutdownManager] No handlers for phase" << config->name << "- proceeding to next phase";
        QTimer::singleShot(0, this, &ShutdownManager::executeNextPhase);
        return;
    }
    
    // Start phase timeout
    m_phaseTimer->start(config->defaultTimeoutMs);
    
    // Execute all handlers for this phase
    for (const auto& handler : handlers) {
        qDebug() << "[ShutdownManager] Executing handler:" << handler.name;
        
        try {
            handler.handler();
            qDebug() << "[ShutdownManager] Handler completed:" << handler.name;
        } catch (const std::exception& e) {
            qCritical() << "[ShutdownManager] Handler failed:" << handler.name << "Error:" << e.what();
        } catch (...) {
            qCritical() << "[ShutdownManager] Handler failed with unknown exception:" << handler.name;
        }
    }
    
    // Process events to let handlers complete
    QCoreApplication::processEvents();
    
    // Small delay to let async operations start their cleanup
    QTimer::singleShot(100, this, &ShutdownManager::executeNextPhase);
}

void ShutdownManager::executeNextPhase()
{
    // Stop current phase timer
    m_phaseTimer->stop();
    
    // Move to next phase
    int nextPhase = static_cast<int>(m_currentPhase) + 1;
    
    if (nextPhase >= static_cast<int>(ShutdownPhase::FORCE_EXIT)) {
        // Shutdown completed successfully
        qInfo() << "[ShutdownManager] ============================================";
        qInfo() << "[ShutdownManager] GRACEFUL SHUTDOWN COMPLETED SUCCESSFULLY";
        qInfo() << "[ShutdownManager] ============================================";
        
        m_globalTimer->stop();
        emit shutdownCompleted(m_exitCode);
        
        // Final exit
        std::exit(m_exitCode);
        return;
    }
    
    m_currentPhase = static_cast<ShutdownPhase>(nextPhase);
    emit shutdownPhaseChanged(m_currentPhase);
    executePhase(m_currentPhase);
}

void ShutdownManager::onPhaseTimeout()
{
    const PhaseConfig* config = getPhaseConfig(m_currentPhase);
    qWarning() << "[ShutdownManager] TIMEOUT in phase:" << config->name << "- forcing next phase";
    executeNextPhase();
}

void ShutdownManager::forceExit()
{
    qCritical() << "[ShutdownManager] ============================================";
    qCritical() << "[ShutdownManager] EMERGENCY FORCE EXIT - SHUTDOWN TOOK TOO LONG";
    qCritical() << "[ShutdownManager] Current phase:" << getPhaseConfig(m_currentPhase)->name;
    qCritical() << "[ShutdownManager] ============================================";
    
    // Force terminate
    std::_Exit(m_exitCode != 0 ? m_exitCode : 1);
} 