#include "DapNodeStopStage.h"
#include "Helpers/DapCommandInvocationHelper.h"
#include "handlers/Core/SessionRegistry.h"
#include "NodeGlobals.h"
#include "CellframeNodeQmlWrapper.h"
#include "Modules/DapModulesController.h"
#include "DapApplication.h"
#include <QDebug>

DapNodeStopStage::DapNodeStopStage()
    : DapAbstractMasterNodeCommand()
{
}

DapNodeStopStage::~DapNodeStopStage()
{
    cleanupTimerAndConnections();
}

void DapNodeStopStage::stopNodeAndWait(DapModulesController* modulesCtrl)
{
    m_stageCompleted = false;  // Initialize completion flag for this stage
    
    if (!modulesCtrl)
    {
        qWarning() << "[DapNodeStopStage] modulesCtrl is null";
        stopCreationMasterNode(23, "Failed to access modules controller");
        return;
    }
    
    m_modulesCtrl = modulesCtrl;
    
    auto dapApp = modulesCtrl->getDapApplication();
    if (!dapApp)
    {
        qWarning() << "[DapNodeStopStage] Failed to get DapApplication";
        stopCreationMasterNode(23, "Failed to access application instance");
        return;
    }
    
    m_nodeWrapper = dapApp->nodeWrapper();
    if (!m_nodeWrapper)
    {
        qWarning() << "[DapNodeStopStage] Failed to get CellframeNodeQmlWrapper";
        stopCreationMasterNode(23, "Failed to access node wrapper");
        return;
    }

    m_initialNodeState = m_nodeWrapper ? m_nodeWrapper->nodeRunning() : false;
    bool isNodeWorking = m_modulesCtrl->isNodeWorking();
    qInfo() << "[MasterNode] [DapNodeStopStage] Initial node state - running:" << m_initialNodeState << "working:" << isNodeWorking;

    if (!m_initialNodeState && !isNodeWorking)
    {
        qInfo() << "[MasterNode] [DapNodeStopStage] Node is already stopped and not working, completing stage";
        completeStage();
        return;
    }

    connect(m_nodeWrapper, &CellframeNodeQmlWrapper::nodeRunningChange, this, &DapNodeStopStage::onNodeRunningStatusChanged);
    connect(m_modulesCtrl, &DapModulesController::nodeWorkingChanged, this, &DapNodeStopStage::onNodeRunningStatusChanged);
    QVariantMap request = {{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};
    qInfo() << "[MasterNode] [DapNodeStopStage] Sending node restart command";
    RUN_COMMAND_WITH_SESSION_NO_CALLBACK("DapNodeRestart", request, CommandExecution::SessionRegistry::instance()->systemSession());   
    startWaitingTimer();
}

void DapNodeStopStage::onNodeRunningStatusChanged()
{
    if (!m_nodeWrapper) {
        qWarning() << "[MasterNode] [DapNodeStopStage] Node wrapper is null in status change handler";
        return;
    }
    
    if (!m_modulesCtrl) {
        qWarning() << "[MasterNode] [DapNodeStopStage] Modules controller is null in status change handler";
        return;
    }
    
    bool currentState = m_nodeWrapper->nodeRunning();
    bool isNodeWorking = m_modulesCtrl->isNodeWorking();
    qInfo() << "[MasterNode] [DapNodeStopStage] Node status changed - running:" << currentState << "working:" << isNodeWorking;
    
    // If node has stopped successfully (both not running and not working), complete stage
    if (!currentState && !isNodeWorking && m_initialNodeState)
    {
        qInfo() << "[MasterNode] [DapNodeStopStage] Node stopped and not working, completing stage";
        completeStage();
    }
}

void DapNodeStopStage::startWaitingTimer()
{
    if (m_waitTimer)
    {
        m_waitTimer->stop();
        delete m_waitTimer;
    }
    
    m_waitTimer = new QTimer(this);
    m_waitTimer->setSingleShot(true);
    m_waitTimer->setInterval(STOP_TIMEOUT_MS);
    
    connect(m_waitTimer, &QTimer::timeout, this, &DapNodeStopStage::onWaitTimeoutExpired);
    
    qInfo() << "[MasterNode] [DapNodeStopStage] Starting timeout timer for" << STOP_TIMEOUT_MS << "ms";
    m_waitTimer->start();
}

void DapNodeStopStage::onWaitTimeoutExpired()
{
    qWarning() << "[MasterNode] [DapNodeStopStage] Timeout expired, node did not stop within" << STOP_TIMEOUT_MS << "ms";
    cleanupTimerAndConnections();
    stopCreationMasterNode(21, "Node stop timeout - failed to stop node within 30 seconds");
}

void DapNodeStopStage::cleanupTimerAndConnections()
{
    if (m_waitTimer)
    {
        m_waitTimer->stop();
        delete m_waitTimer;
        m_waitTimer = nullptr;
    }
    disconnect(this);
}

void DapNodeStopStage::completeStage()
{
    if (m_stageCompleted)
    {
        qWarning() << "[MasterNode] [DapNodeStopStage] Stage completion already called, ignoring duplicate call";
        return;
    }
    
    m_stageCompleted = true;
    qInfo() << "[MasterNode] [DapNodeStopStage] Completing stage";
    cleanupTimerAndConnections();
    stageComplated();
}

void DapNodeStopStage::cencelRegistration()
{
    cleanupTimerAndConnections();
    DapAbstractMasterNodeCommand::cencelRegistration();
} 
