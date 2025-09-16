#pragma once

#include <QObject>
#include <QTimer>
#include <QPointer>
#include "Modules/MasterNode/MasterNodeCommand/DapAbstractMasterNodeCommand.h"

class CellframeNodeQmlWrapper;
class DapModulesController;

class DapNodeStartStage : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapNodeStartStage();
    ~DapNodeStartStage();

    void startNodeAndWait(DapModulesController* modulesCtrl);
    void cencelRegistration() override;

private slots:
    void onNodeRunningStatusChanged();
    void onNodeWorkingChanged();
    void onInitialWaitExpired();
    void onSecondWaitExpired();

private:
    void startInitialWaitTimer();
    void startSecondWaitTimer();
    void cleanupTimersAndConnections();
    void completeStage();

private:
    QTimer* m_initialWaitTimer = nullptr;
    QTimer* m_secondWaitTimer = nullptr;
    QPointer<CellframeNodeQmlWrapper> m_nodeWrapper;
    DapModulesController* m_modulesCtrl = nullptr;
    bool m_nodeStartCalled = false;
    bool m_waitingForMasterNode = false;
    bool m_stageCompleted = false;
    
    static const int INITIAL_WAIT_MS = 20000;  // 20 seconds initial wait
    static const int SECOND_WAIT_MS = 300000;   // 300 seconds after manual start
}; 
