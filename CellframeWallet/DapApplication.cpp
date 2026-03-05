#include "NodeGlobals.h"
#include "DapApplication.h"
#include "ConfigData/ConfigDataManger.h"
#include "DapWalletPathDefines.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "Helpers/DapCoinCalculator.h"
#include <QThreadPool>
#include "ConfigWorker/configworker.h"
#include "CellframeNodeQmlWrapper.h"
#include "CellframeNodeHttpClient.h"
#include "IPAddressHistoryManager.h"
#include "handlers/CertificateManager/DapCertificateCommands.h"
#include "handlers/CertificateManager/DapCertificateType.h"
#include "Modules/SrvDex/SrvDexDataWorker/SrvDexChartWorker.h"
#include "DataManager/DapDataManager.h"
#include "handlers/Factory/DapTaskRunner.h"
#include "DapCommandRegistrar.h"
#include "DapNotificationController.h"
#include <QFile>
#include <QDateTime>

using namespace Dap::WalletDefines;

DapApplication::DapApplication(QObject *parent)
    :QObject(parent)
{
    createPaths();
    // Commands are auto-registered via REGISTER_COMMAND_* macros in their .cpp files
}

DapApplication::~DapApplication()
{
    // Check if we're in graceful shutdown - if so, cleanup was already done
    ShutdownManager* shutdownManager = ShutdownManager::instance();
    if (shutdownManager->isShuttingDown()) {
        return;
    }
    
    // Stop thread pools before cleanup to prevent race conditions
    QThreadPool::globalInstance()->clear();
    QThreadPool::globalInstance()->waitForDone(500);
    
    // Use existing clearData method
    try {
        clearData();
    } catch (...) {
        // Ignore exceptions in destructor
    }
}

QQmlApplicationEngine *DapApplication::qmlEngine()
{
    return m_guiApp->qmlEngine();
}

void DapApplication::setClipboardText(const QString &text)
{
    m_guiApp->clipboard()->setText(text);
}

void DapApplication::registerQmlTypes()
{
    //register only enums
        qmlRegisterUncreatableType<DapCertificateType>("DapCertificateManager.Commands", 1, 0, "DapCertificateType"
                                                  , "Error create DapCertificateType");

    // Register SrvDexChartWorker for QML property access
    qmlRegisterUncreatableType<SrvDexChartWorker>("SrvDex", 1, 0, "SrvDexChartWorker"
                                                  , "SrvDexChartWorker is not creatable from QML");

    qmlRegisterSingletonType("DapCertificateManager.Commands", 1, 0, "DapCertificateCommands"
            , [](QQmlEngine *engine, QJSEngine *scriptEngine) -> QJSValue {
                    Q_UNUSED(engine)
                    QJSValue obj = scriptEngine->newObject();
                    obj.setProperty("statusOK", QJSValue(QString::fromStdString(DapCertificateCommands::statusOK())));
                    obj.setProperty("statusFAIL", QJSValue(QString::fromStdString(DapCertificateCommands::statusFAIL())));
                    return obj;
            });


    qmlRegisterType<QrCodeQuickItem>("Demlabs", 1, 0, "QrCodeQuickItem");
    
    // Register DapCoinCalculator for precise mathematical operations
    qmlRegisterType<DapCoinCalculator>("DapCoinCalculator", 1, 0, "DapCoinCalculator");

    // Register DapNotificationController as QML singleton
    qmlRegisterSingletonInstance("Notifications", 1, 0, "NotificationController",
                                  DapNotificationController::instance());

    // #region agent log
    { QFile f("/home/demlabs/Документы/Projects/cellframe-wallet/.cursor/debug.log"); if(f.open(QIODevice::Append)){f.write(("{\"hypothesisId\":\"H3\",\"location\":\"DapApplication.cpp:registerQmlTypes\",\"message\":\"QML singleton registered\",\"timestamp\":" + QString::number(QDateTime::currentMSecsSinceEpoch()) + "}\n").toUtf8()); f.close();} }
    // #endregion
    
    /// TODO Restore when you need the VPN tab. Fix the QNetworkAccessManager crash
    // qmlRegisterType<DapVPNOrdersController>("VPNOrdersController", 1,0, "VPNOrdersController");
}

void DapApplication::createPaths()
{
    QDir dirApp(WalletStorage::STORAGE_PATH);
    QDir dirLogs(WalletStorage::LOG_PATH);
    QDir dirDapps(WalletStorage::DAPPS_PATH);
    QDir dirDappsDownload(WalletStorage::DAPPS_DOWNLOAD_PATH);
    QDir dirData(WalletStorage::DATA_PATH);
    QDir dirDataWallet(WalletStorage::WALLET_PATH);
#if !defined(Q_OS_IOS) && !defined(Q_OS_ANDROID)
    QDir dirDataWalletNode(WalletStorage::WALLET_NODE_PATH);
#endif

    if(!dirApp.exists())dirApp.mkpath(".");
    if(!dirLogs.exists()) dirLogs.mkpath(".");
    if(!dirDapps.exists()) dirDapps.mkpath(".");
    if(!dirDappsDownload.exists()) dirDappsDownload.mkpath(".");
    if(!dirData.exists()) dirData.mkpath(".");
    if(!dirDataWallet.exists()) dirDataWallet.mkpath(".");
#if !defined(Q_OS_IOS) && !defined(Q_OS_ANDROID)
    if(!dirDataWalletNode.exists()) dirDataWalletNode.mkpath(".");
#endif

    qDebug()<<"App Data Dirs";
    qDebug()<<"Logs       - " << dirLogs.path();
    qDebug()<<"Dapps      - " << dirDapps.path();
    qDebug()<<"Data       - " << dirData.path();
    qDebug()<<"Wallet     - " << dirDataWallet.path();
#if !defined(Q_OS_IOS) && !defined(Q_OS_ANDROID)
    qDebug()<<"WalletNode - " << dirDataWalletNode.path();
#endif
}

void DapApplication::setRPCAddress(const QString& address)
{
    if(address == QString::fromStdString(DapNodeMode::getRPCAddress()))
    {
        return;
    }

    if(DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::REMOTE)
    {
        if(address.contains("dev.rpc.cellframe.net") || address.contains("rpc.cellframe.net"))
        {
            qWarning() << "WARNING: An attempt to set a public address for trusted mode.";
            return;
        }

        ConfigDataManger().getSettings()->setValue("rpc_address_remote", address);
        DapNodeMode::setRPCAddressRemote(address.toStdString());

        // Add to IP address history
        if(m_ipHistoryManager) {
            m_ipHistoryManager->addToHistory(address);
        }

        // If system was not Ready (waiting for address), start polling now
        if (!DapNodeMode::isReady() && !address.isEmpty()) {
            qInfo() << "[DapApplication] RPC address configured, starting polling";
            DapNodeMode::setReadinessState(DapNodeMode::ReadinessState::Ready);
            if (m_serviceController && m_serviceController->getDataManager()) {
                m_serviceController->getDataManager()->startPolling();
            }
        }

        if(m_modulesController) m_modulesController->updateModulesData();
        if(m_serviceController) m_serviceController->updateModulesData();
    }
}

void DapApplication::resetRPCAddress()
{
    ConfigDataManger().getSettings()->setValue("rpc_address_light", "rpc.cellframe.net");
    ConfigDataManger().getSettings()->setValue("rpc_address_remote", "");
    DapNodeMode::resetRPCAddress();

    if(m_modulesController) m_modulesController->updateModulesData();
    if(m_serviceController) m_serviceController->updateModulesData();
}

void DapApplication::setNodeMode(const int &mode)
{
    qInfo() << "[DapApplication] setNodeMode called with mode:" << mode 
            << "(LOCAL=0, REMOTE=1, LIGHT=2)";
    ConfigDataManger().getSettings()->setValue("node_mode", mode);
    DapNodeMode::setNodeMode((DapNodeMode::NodeMode)mode);
    if(m_serviceController)
    {
        m_serviceController->configureService();

        // If system is already Ready (mode changed at runtime), restart polling
        if (DapNodeMode::isReady() && m_serviceController->getDataManager()) {
            m_serviceController->getDataManager()->startPolling();
        }

        if((DapNodeMode::getNodeMode() == DapNodeMode::LOCAL || DapNodeMode::getNodeMode() == DapNodeMode::REMOTE) && !m_commandHelper)
        {
            m_commandHelper = new CommandHelperController(m_serviceController->getDataManager(), this);
        }
    }

    setContextProperties();
    emit nodeModeChanged();
}

void DapApplication::setDontShowNodeModeFlag(bool isDontShow)
{
    m_dontShowNodeModeFlag = isDontShow;
    ConfigDataManger().getSettings()->setValue("dontShowNodeModeFlag", m_dontShowNodeModeFlag);
}

void DapApplication::setGuiApp(DapGuiApplication *guiApp)
{
    ConfigDataManger().getSettings()->setValue("rpc_address_light", "rpc.cellframe.net");

    // Initialize IP address history manager
    m_ipHistoryManager = new IPAddressHistoryManager(this);

    m_guiApp = guiApp;
    m_engine = guiApp->qmlEngine();

    // Set RPC addresses BEFORE creating service controller and setting node mode.
    // configureService() creates network managers that immediately start requesting,
    // so the URL must be available before that happens.
    DapNodeMode::setRPCAddressLight(ConfigDataManger().getSettings()->value("rpc_address_light", "rpc.cellframe.net").toString().toStdString());
    DapNodeMode::setRPCAddressRemote(ConfigDataManger().getSettings()->value("rpc_address_remote", "").toString().toStdString());

    m_serviceController = new DapServiceController();
    m_serviceController->run();

    // Register all commands BEFORE setNodeMode(), because configureService()
    // triggers configureManagers() which immediately dispatches commands
    DapCommandRegistrar::registerAllCommands();

    m_dontShowNodeModeFlag = ConfigDataManger().getSettings()->value("dontShowNodeModeFlag", false).toBool();
    int configNodeMode = ConfigDataManger().getSettings()->value("node_mode", DapNodeMode::LIGHT).toInt();
    qInfo() << "[DapApplication] Read node_mode from config:" << configNodeMode;
    setNodeMode(configNodeMode);
    setRPCAddress(DapNodeMode::getNodeUrl());
    
    dateWorker = new DateWorker(this);
    m_nodeWrapper = new CellframeNodeQmlWrapper(qmlEngine());
    // DapModulesController initializes CommandRouter and calls DapCommandRegistrar::registerAllCommands()
    m_modulesController = new DapModulesController(qmlEngine(), m_serviceController, this, m_countRestart);
    connect(this, &DapApplication::nodeModeChanged, m_modulesController, &DapModulesController::slotNodeModeChange);

    initMigrateWallets();

    registerQmlTypes();

    // Initialize notification controller
    DapNotificationController::instance()->initialize(
        Dap::WalletDefines::WalletStorage::DATA_PATH);

    // #region agent log
    { QFile f("/home/demlabs/Документы/Projects/cellframe-wallet/.cursor/debug.log"); if(f.open(QIODevice::Append)){f.write(("{\"hypothesisId\":\"H2b\",\"location\":\"DapApplication.cpp:setGuiApp\",\"message\":\"NotificationController initialized from DapApplication\",\"timestamp\":" + QString::number(QDateTime::currentMSecsSinceEpoch()) + "}\n").toUtf8()); f.close();} }
    // #endregion
    
    // === Mark system as Ready and start polling ===
    // IMPORTANT: This must happen AFTER DapModulesController is created,
    // because it initializes CommandRouter which sets up
    // AppCommandDispatcher with NodeConfigProvider.
    // Only start polling if we have a valid nodeUrl (LOCAL mode always has "local", 
    // REMOTE/LIGHT modes need configured address)
    QString nodeUrl = DapNodeMode::getNodeUrl();
    if (!nodeUrl.isEmpty()) {
        DapNodeMode::setReadinessState(DapNodeMode::ReadinessState::Ready);
        if (m_serviceController && m_serviceController->getDataManager()) {
            m_serviceController->getDataManager()->startPolling();
        }
    } else {
        qWarning() << "[DapApplication] Cannot start polling: nodeUrl is empty. "
                   << "Mode:" << DapNodeMode::getNodeModeString()
                   << "Please configure RPC address for REMOTE mode.";
        // System remains NotInitialized until address is configured
    }
}

void DapApplication::initMigrateWallets()
{
#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS)
    if(m_serviceController)
    {
        qDebug() << "[DapApplication] initMigrateWallets";
        QVariantMap request = {{Dap::KeysParam::PATH_WALLETS_FROM, Dap::CommonKeys::DEFAULT}
                              ,{Dap::KeysParam::PATH_WALLETS_TO, Dap::WalletDefines::WalletStorage::WALLET_NODE_PATH}};
        // System command - no UI approval needed, runs at startup
        AppCommandRunner::runSystem("DapMigrateWalletsCommand", request);
    }
#endif
}

void DapApplication::stopServices()
{
    // Force abort all active HTTP operations
    CellframeNodeHttpClient::forceAbortAllOperations();
    
    // Stop all commands
    if(m_serviceController) {
        m_serviceController->forceStopAllCommands();
        m_serviceController->disconnect();
        m_serviceController->blockSignals(true);
        m_serviceController->setProperty("shuttingDown", true);
    }
    
    // Stop controllers
    if(m_modulesController) {
        m_modulesController->disconnect();
        m_modulesController->blockSignals(true);
        m_modulesController->setProperty("shuttingDown", true);
    }
    
    if(m_commandHelper) {
        m_commandHelper->disconnect();
        m_commandHelper->blockSignals(true);
        m_commandHelper->setProperty("shuttingDown", true);
    }
    
    // Shutdown DapTaskRunner thread pool: clear pending, wait for running
    DapTaskRunner::shutdown(100);

    // Clean up Qt resources
    QThreadPool::globalInstance()->clear();
    QThreadPool::globalInstance()->waitForDone(100);
    
    // Process remaining events
    for (int i = 0; i < 5; ++i) {
        QCoreApplication::processEvents();
        QCoreApplication::sendPostedEvents();
    }
}

void DapApplication::clearData()
{
    // Prevent multiple clearData calls
    static bool alreadyCleared = false;
    if (alreadyCleared) {
        return;
    }
    alreadyCleared = true;
    
    // Clean up in proper order
    if(m_commandHelper) {
        m_commandHelper->disconnect();
        delete m_commandHelper;
        m_commandHelper = nullptr;
    }

    if(dateWorker) {
        dateWorker->disconnect();
        delete dateWorker;
        dateWorker = nullptr;
    }
    
    if(m_nodeWrapper) {
        m_nodeWrapper->disconnect();
        delete m_nodeWrapper;
        m_nodeWrapper = nullptr;
    }
    
    if(m_ipHistoryManager) {
        m_ipHistoryManager->disconnect();
        delete m_ipHistoryManager;
        m_ipHistoryManager = nullptr;
    }
    
    if(m_modulesController) {
        m_modulesController->disconnect();
        delete m_modulesController;
        m_modulesController = nullptr;
    }
    
    if(m_serviceController) {
        m_serviceController->disconnect();
        delete m_serviceController;
        m_serviceController = nullptr;
    }

    m_engine = nullptr;
    m_guiApp = nullptr;
}

void DapApplication::setContextProperties()
{
    m_engine->rootContext()->setContextProperty("app", this);

    if(m_commandHelper)
    {
        m_engine->rootContext()->setContextProperty("commandHelperController", m_commandHelper);
    }
    if(m_serviceController)
    {
        m_engine->rootContext()->setContextProperty("dapServiceController", m_serviceController);
        m_engine->rootContext()->setContextProperty("dapNotifyController", m_serviceController->getNotifyController());
    }
    if(m_ipHistoryManager)
    {
        m_engine->rootContext()->setContextProperty("ipHistoryManager", m_ipHistoryManager);
    }
}

