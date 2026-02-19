#include "DapModulesController.h"

#include <QQmlContext>
#include <QDebug>

//***Modules***//
#include "DapApplication.h"
#include "Wallet/DapModuleWallet.h"
#include "Dex/DapModuleDexLightPanel.h"
#include "SrvDex/DapModuleSrvDex.h"
#include "TxExplorer/DapModuleTxExplorer.h"
#include "Certificates/DapModuleCertificates.h"
#include "Tokens/DapModuleTokens.h"
#include "Console/DapModuleConsole.h"
#include "Logs/DapModuleLogs.h"
#include "Settings/DapModuleSettings.h"
#include "dApps/DapModuledApps.h"
#include "Diagnostics/DapModuleDiagnostics.h"
#include "Orders/DapModuleOrders.h"
#include "MasterNode/DapModuleMasterNode.h"
#include "Networks/DapModuleNetworks.h"

#include "NodeGlobals.h"

#include "Models/DapWalletListModel.h"

static DapAbstractWalletList * m_walletListModel = DapWalletListModel::global();

DapModulesController::DapModulesController(QQmlApplicationEngine *appEngine, DapServiceController* serviceController, DapApplication* dapApplication, int countRestart, QObject *parent)
    : QObject(parent)
    , s_serviceCtrl(serviceController)
    , m_dapApplication(dapApplication)
    , s_appEngine(appEngine)
    , m_transuctionsManager(DapTransactionUIManager::instance())
    , m_countRestart(countRestart)
{
    connect(s_serviceCtrl->getDataManager(), &DapDataManager::networkListChanged, this, &DapModulesController::readyReceiveData);
    connect(s_serviceCtrl->getNotifyController(), &DapNotifyController::sigNotifyTimeOut, this, &DapModulesController::notifyTimeOutSlot);
    connect(m_transuctionsManager, &DapTransactionUIManager::sendTransactionData, this, [this](const QVariantMap& rcvDats)
            {
        emit sendTransactionDataToUI(rcvDats);
    });

    m_transuctionsManager->setDataManger(s_serviceCtrl->getDataManager());

    initWorkers();
    initModules();

    isNodeInastalledUpdate();

    // If no networks available, emit initDone immediately
    // Keep m_firstDataLoad = false so readyReceiveData() can emit initDone again when networks appear
    if (s_serviceCtrl->getDataManager()->getNetworkList().isEmpty())
    {
        qDebug() << "[DapModulesController] No networks available - emitting initDone (will re-emit when networks appear)";
        emit initDone();
    }
}

DapModulesController::~DapModulesController()
{
    QMap<QString, DapAbstractModule*>::iterator it = m_listModules.begin();
    for(;it != m_listModules.end(); ++it)
        delete it.value();

    QMap<QString, QObject*>::iterator it_w = m_listWorkers.begin();
    for(;it_w != m_listWorkers.end(); ++it_w)
        delete it_w.value();

}

void DapModulesController::setNodeIsConnected(const bool &isConnected)
{
    if(isConnected != m_nodeIsConnected)
    {
        m_nodeIsConnected = isConnected;
        emit nodeIsConnectedChanged();

        if(DapNodeMode::getNodeMode()==DapNodeMode::LOCAL)
            isNodeInastalledUpdate();
    }
}

void DapModulesController::notifyTimeOutSlot()
{
    setIsNodeWorking(true);
}

void DapModulesController::slotNodeModeChange()
{
    emit sigNodeModeChagned();

    isNodeInastalledUpdate();

    // Reset first data load flag to allow re-initialization when networks appear
    m_firstDataLoad = false;

    // If no networks available after mode change, emit initDone to update UI
    // Keep m_firstDataLoad = false so that readyReceiveData() can emit initDone again when networks appear
    if (s_serviceCtrl->getDataManager()->getNetworkList().isEmpty())
    {
        qDebug() << "[DapModulesController] Mode changed, no networks - emitting initDone (will re-emit when networks appear)";
        emit initDone();
    }
}

void DapModulesController::readyReceiveData()
{
    if(!m_firstDataLoad)
    {
        m_firstDataLoad = true;
        emit initDone();
    }
}

void DapModulesController::initModules()
{
    addModule("walletModule", new DapModuleWallet(this));
    addModule("dexModule", new DapModuleDexLightPanel(this));
    addModule("srvDexModule", new DapModuleSrvDex(this));
    addModule("txExplorerModule", new DapModuleTxExplorer(this));
    addModule("settingsModule", new DapModuleSettings(this));
    addModule("networksModule", new DapModuleNetworks(this));
    addModule("dAppsModule", new DApps::DapModuledApps(this));
    addModule("tokensModule", new DapModuleTokens(this));
    addModule("certificatesModule", new DapModuleCertificates(this));
    addModule("consoleModule", new DapModuleConsole(this));
    addModule("logsModule", new DapModuleLog(this));
    addModule("diagnosticsModule", new DapModuleDiagnostics(this));
    addModule("ordersModule", new DapModuleOrders(this));
    addModule("nodeMasterModule", new DapModuleMasterNode(this));

    s_appEngine->rootContext()->setContextProperty("diagnosticNodeModel", DapDiagnosticModel::global());
    s_appEngine->rootContext()->setContextProperty("modulesController", this);
}

void DapModulesController::initWorkers()
{
    addWorker("dateWorker", new DateWorker(this));
    addWorker("stringWorker", new StringWorker(this));
    addWorker("mathWorker", new MathWorker(this));
}

void DapModulesController::addModule(const QString &key, DapAbstractModule *p_module)
{
    m_listModules.insert(key, p_module);
    s_appEngine->rootContext()->setContextProperty(key, p_module);
    p_module->setName(key);
}

void DapModulesController::addWorker(const QString &key, QObject *p_worker)
{
    m_listWorkers.insert(key, p_worker);
    s_appEngine->rootContext()->setContextProperty(key, p_worker);
}

DapAbstractModule *DapModulesController::getModule(const QString &key)
{
    if (!m_listModules.contains(key))
        return nullptr;
    else
        return m_listModules.value(key);
}

void DapModulesController::cleareProgressInfo()
{
    m_networksLoadProgress.clear();
    nodeLoadProgressJson = QJsonArray();
    setNodeLoadProgress(0);
}

void DapModulesController::isNodeInastalledUpdate()
{
    auto* appController = getDapApplication();

    Q_ASSERT_X(appController, "DapModulesController::isNodeInastalledUpdate", "DapApplication pointer is null");

    auto* wrapper = appController->nodeWrapper();
    Q_ASSERT_X(wrapper, "DapModulesController::isNodeInastalledUpdate", "CellframeNodeQmlWrapper pointer is null");

    bool installed = wrapper->nodeInstalled();
    if(installed != m_isNodeInstalled)
    {
        m_isNodeInstalled = installed;
        emit isNodeInstalledChanged();
    }
}

void DapModulesController::setIsNodeWorking(bool isWorking)
{
    if(m_isNodeWorking == isWorking)
        return;

    if(isWorking)
    {
        cleareProgressInfo();
        qInfo()<<"[NODE LOADED]";
    }
    m_isNodeWorking = isWorking;

    emit nodeWorkingChanged();
}

void DapModulesController::setNodeLoadProgress(int progress)
{
    if(m_nodeLoadProgress != progress && !m_isNodeWorking)
        qInfo()<<"[NODE LOADING PERCENT] - " << m_nodeLoadProgress << " %";

    m_nodeLoadProgress = progress;
    emit nodeLoadProgressChanged();
}

void DapModulesController::setCurrentNetwork(const QString& name)
{
    m_currentNetworkName = name;
    ConfigDataManger().getSettings()->setValue("networkName", name);
    emit currentNetworkChanged(name);
}

void DapModulesController::userTransactionApproved(bool isApprove)
{
    if(m_transuctionsManager)
    {
        m_transuctionsManager->userTransactionApproved(isApprove);
        emit transactionApproved(isApprove);
        return;
    }
    emit transactionApproved(false);
}
