#include "DapNodeStartStage.h"
#include "CellframeNodeQmlWrapper.h"
#include "Modules/DapModulesController.h"
#include "DapApplication.h"
#include <QDebug>

DapNodeStartStage::DapNodeStartStage()
    : DapAbstractMasterNodeCommand()
{
}

DapNodeStartStage::~DapNodeStartStage()
{
    cleanupTimersAndConnections();
}

void DapNodeStartStage::startNodeAndWait(DapModulesController* modulesCtrl)
{
    m_stageCompleted = false;  // Initialize completion flag for this stage
    
    if (!modulesCtrl)
    {
        qWarning() << "[MasterNode] [DapNodeStartStage] modulesCtrl is null";
        stopCreationMasterNode(23, "Failed to access modules controller");
        return;
    }
    
    m_modulesCtrl = modulesCtrl;
    
    auto dapApp = modulesCtrl->getDapApplication();
    if (!dapApp)
    {
        qWarning() << "[MasterNode] [DapNodeStartStage] Failed to get DapApplication";
        stopCreationMasterNode(14, "Failed to access application instance");
        return;
    }
    
    m_nodeWrapper = dapApp->nodeWrapper();
    if (!m_nodeWrapper)
    {
        qWarning() << "[MasterNode] [DapNodeStartStage] Failed to get CellframeNodeQmlWrapper";
        stopCreationMasterNode(14, "Failed to access node wrapper");
        return;
    }
    
    connect(m_nodeWrapper, &CellframeNodeQmlWrapper::nodeRunningChange, this, &DapNodeStartStage::onNodeRunningStatusChanged);
    connect(m_modulesCtrl, &DapModulesController::nodeWorkingChanged, this, &DapNodeStartStage::onNodeWorkingChanged);
    
    // Check if node is already running before starting wait timers
    bool isNodeWorking = m_modulesCtrl->isNodeWorking();
    bool isNodeRunning = m_nodeWrapper ? m_nodeWrapper->nodeRunning() : false;
    
    if (isNodeWorking && isNodeRunning)
    {
        qInfo() << "[MasterNode] [DapNodeStartStage] Node is already running and working, completing stage immediately";
        completeStage();
        return;
    }
    
    qInfo() << "[MasterNode] [DapNodeStartStage] Starting initial wait period for node to start automatically";
    
    startInitialWaitTimer();
}

void DapNodeStartStage::startInitialWaitTimer()
{
    qInfo() << "[MasterNode] [DapNodeStartStage] Starting initial wait timer for" << INITIAL_WAIT_MS << "ms";
    
    m_initialWaitTimer = new QTimer(this);
    m_initialWaitTimer->setSingleShot(true);
    m_initialWaitTimer->setInterval(INITIAL_WAIT_MS);
    
    connect(m_initialWaitTimer, &QTimer::timeout, this, &DapNodeStartStage::onInitialWaitExpired);
    m_initialWaitTimer->start();
}

void DapNodeStartStage::onInitialWaitExpired()
{
    qInfo() << "[MasterNode] [DapNodeStartStage] Initial wait expired, checking node status";
    
    if (!m_nodeWrapper) {
        qWarning() << "[MasterNode] [DapNodeStartStage] Node wrapper is null, stopping creation";
        stopCreationMasterNode(14, "Node wrapper was destroyed");
        return;
    }
    
    bool currentState = m_nodeWrapper->nodeRunning();
    if (currentState) {
        qInfo() << "[MasterNode] [DapNodeStartStage] Node started automatically during initial wait";
        m_waitingForMasterNode = true;
        return;
    }
    
    qInfo() << "[MasterNode] [DapNodeStartStage] Node not started automatically, calling nodeStart()";

    if (m_nodeWrapper) {
        m_nodeWrapper->startNode();
    } else {
        qWarning() << "[MasterNode] [DapNodeStartStage] Cannot start node: wrapper is null";
        stopCreationMasterNode(14, "Node wrapper was destroyed during operation");
        return;
    }
    m_nodeStartCalled = true;
    startSecondWaitTimer();
}

void DapNodeStartStage::startSecondWaitTimer()
{
    qInfo() << "[MasterNode] [DapNodeStartStage] Starting second wait timer for" << SECOND_WAIT_MS << "ms";
    
    m_secondWaitTimer = new QTimer(this);
    m_secondWaitTimer->setSingleShot(true);
    m_secondWaitTimer->setInterval(SECOND_WAIT_MS);
    
    connect(m_secondWaitTimer, &QTimer::timeout, this, &DapNodeStartStage::onSecondWaitExpired);
    m_secondWaitTimer->start();
}

void DapNodeStartStage::onNodeRunningStatusChanged()
{
    if (!m_nodeWrapper) {
        qWarning() << "[MasterNode] [DapNodeStartStage] Node wrapper is null in status change handler";
        return;
    }
    
    bool currentState = m_nodeWrapper->nodeRunning();
    qInfo() << "[MasterNode] [DapNodeStartStage] Node status changed to:" << (currentState ? "running" : "stopped");
    
    if (currentState)
    {
        qInfo() << "[MasterNode] [DapNodeStartStage] Node started successfully, now waiting for master node signal";
        
        if (m_initialWaitTimer)
        {
            m_initialWaitTimer->stop();
            delete m_initialWaitTimer;
            m_initialWaitTimer = nullptr;
        }
        
        if (m_secondWaitTimer)
        {
            m_secondWaitTimer->stop();
            delete m_secondWaitTimer;
            m_secondWaitTimer = nullptr;
        }
        
        m_waitingForMasterNode = true;
        // Now wait for signal from DapModulesController::nodeWorkingChanged
    }
}

void DapNodeStartStage::onNodeWorkingChanged()
{
    if (!m_waitingForMasterNode)
    {
        return;
    }
    
    if (!m_modulesCtrl)
    {
        qWarning() << "[MasterNode] [DapNodeStartStage] Modules controller is null in working change handler";
        return;
    }
    
    if (!m_nodeWrapper)
    {
        qWarning() << "[MasterNode] [DapNodeStartStage] Node wrapper is null in working change handler";
        return;
    }
    
    bool isNodeWorking = m_modulesCtrl->isNodeWorking();
    bool isNodeRunning = m_nodeWrapper->nodeRunning();
    
    qInfo() << "[MasterNode] [DapNodeStartStage] Node working changed - running:" << isNodeRunning << "working:" << isNodeWorking;
    
    if (isNodeWorking && isNodeRunning)
    {
        qInfo() << "[MasterNode] [DapNodeStartStage] Node is now running and working, completing stage";
        completeStage();
    }
}

void DapNodeStartStage::onSecondWaitExpired()
{
    qWarning() << "[MasterNode] [DapNodeStartStage] Second wait timeout expired, node did not start after manual call within" << SECOND_WAIT_MS << "ms";
    cleanupTimersAndConnections();
    stopCreationMasterNode(22, "Node start timeout - failed to start node after manual call within 30 seconds");
}

void DapNodeStartStage::cleanupTimersAndConnections()
{
    if (m_initialWaitTimer)
    {
        m_initialWaitTimer->stop();
        delete m_initialWaitTimer;
        m_initialWaitTimer = nullptr;
    }
    
    if (m_secondWaitTimer)
    {
        m_secondWaitTimer->stop();
        delete m_secondWaitTimer;
        m_secondWaitTimer = nullptr;
    }
    
    disconnect(this);
}

void DapNodeStartStage::completeStage()
{
    if (m_stageCompleted)
    {
        qWarning() << "[MasterNode] [DapNodeStartStage] Stage completion already called, ignoring duplicate call";
        return;
    }
    
    m_stageCompleted = true;
    qInfo() << "[MasterNode] [DapNodeStartStage] Completing stage";
    cleanupTimersAndConnections();
    stageComplated();
}

void DapNodeStartStage::cencelRegistration()
{
    cleanupTimersAndConnections();
    DapAbstractMasterNodeCommand::cencelRegistration();
} 
