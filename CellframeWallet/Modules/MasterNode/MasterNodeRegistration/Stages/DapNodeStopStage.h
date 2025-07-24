#pragma once

#include <QObject>
#include <QTimer>
#include <QPointer>
#include "Modules/MasterNode/MasterNodeCommand/DapAbstractMasterNodeCommand.h"

class CellframeNodeQmlWrapper;
class DapModulesController;

class DapNodeStopStage : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapNodeStopStage();
    ~DapNodeStopStage();

    void stopNodeAndWait(DapModulesController* modulesCtrl);
    void cencelRegistration() override;

private slots:
    void onNodeRunningStatusChanged();
    void onWaitTimeoutExpired();

private:
    void startWaitingTimer();
    void cleanupTimerAndConnections();
    void completeStage();

private:
    QTimer* m_waitTimer = nullptr;
    QPointer<CellframeNodeQmlWrapper> m_nodeWrapper;
    DapModulesController* m_modulesCtrl = nullptr;
    bool m_initialNodeState = false;
    bool m_stageCompleted = false;
    
    static const int STOP_TIMEOUT_MS = 30000; // 30 seconds timeout
}; 
