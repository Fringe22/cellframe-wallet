#include "DapModulesController.h"

#include <QQmlContext>
#include <QDebug>

//***Modules***//
#include "DapApplication.h"
#include "Wallet/DapModuleWallet.h"
#include "Dex/DapModuleDexLightPanel.h"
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
#include "QrScanner/DapModuleQrScanner.h"
#include "Notifications/DapPlatformNotifier.h"
#include "Web3/Core/DapModuleWeb3.h"
#include "Browser/DapModuleBrowser.h"

#include "node_globals/NodeGlobals.h"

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
    
    // Create QR Scanner module
    addModule("qrScannerModule", new QrScanner::DapModuleQrScanner(this));
    
    // Initialize platform notifier (shared module for all notifications)
    auto* notifier = Dap::DapPlatformNotifier::instance();
    notifier->initialize();
    s_appEngine->rootContext()->setContextProperty("platformNotifier", notifier);
    
    // Create Web3 module
    auto* web3Module = new Web3::DapModuleWeb3(this);
    addModule("web3Module", web3Module);
    
    // Connect legacy HTTP API signals from DapServiceController to Web3 module
    connect(s_serviceCtrl, &DapServiceController::webConnectRespond, 
            web3Module, [web3Module](bool accept, int index) {
        web3Module->httpRespondToConnect(accept, index);
    });
    
    // Forward HTTP connect requests to DapServiceController for backward compatibility
    connect(web3Module, &Web3::DapModuleWeb3::httpConnectRequest,
            s_serviceCtrl, &DapServiceController::rcvWebConenctRequest);
    
    // Set frontend connected status
    web3Module->httpSetFrontendConnected(true);
    
    // Create Browser module for dApp browsing (Chrome Custom Tabs / Safari VC)
    auto* browserModule = new Browser::DapModuleBrowser(this);
    addModule("browserModule", browserModule);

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
