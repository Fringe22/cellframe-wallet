#include "DapServiceController.h"
#include "DapWalletPathDefines.h"
#include <QDebug>
#include <QPointer>

#include "DataManager/DapDataManager.h"
#include "DataManager/NodeConfig.h"
#include "NodeGlobals.h"
#include "handlers/Dispatcher/AppCommandDispatcher.h"
#include "handlers/Core/SessionRegistry.h"
#include "TransactionModule/CommandRouter.h"

/// Standard constructor.
/// @param apParent Parent.
DapServiceController::DapServiceController(QObject *apParent) : DapServiceControllerBase(apParent)
{

}

DapServiceController::~DapServiceController()
{
    try {
        // Block all signals first to prevent any callbacks during cleanup
        blockSignals(true);
        
        // Disconnect all signals to prevent Qt from trying to deliver signals during destruction
        disconnect();
        
        // Explicitly delete all commands
        for (auto it = m_transceivers.begin(); it != m_transceivers.end(); ++it) {
            DapAbstractCommand* command = it.value();
            
            if (command) {
                // Disconnect the command first
                command->blockSignals(true);
                command->disconnect();
                
                // Delete the command
                delete command;
            }
        }
        
        // Clear the map
        m_transceivers.clear();
        
        // Clean up other members
        if (m_managerController) {
            m_managerController->blockSignals(true);
            m_managerController->disconnect();
            // Note: m_managerController is usually managed elsewhere, just disconnect
        }
        
        if (m_dapNotifyController) {
            m_dapNotifyController->blockSignals(true);
            m_dapNotifyController->disconnect();
            // Note: m_dapNotifyController is usually managed elsewhere, just disconnect
        }
        
        // Web3 HTTP controller now handled by Web3::HttpProtocol in DapModuleWeb3
        
        // Clean up transaction queue controller (singleton)
        DapTransactionQueueController* controller = DapTransactionQueueController::getTransactionController();
        if (controller) {
            controller->blockSignals(true);
            controller->disconnect();
            controller->deleteTransactionController();
        }
        
    } catch (const std::exception& e) {
        qCritical() << "[DapServiceController] Exception in destructor:" << e.what();
    } catch (...) {
        qCritical() << "[DapServiceController] Unknown exception in destructor";
    }
}

void DapServiceController::run()
{
    DapConfigReader configReader;

    if(m_transceivers.isEmpty())
    {
        registerCommand();
    }

    m_dapNotifyController = new DapNotifyController();
    m_managerController =  new DapDataManager();
    m_managerController->setNotifyController(m_dapNotifyController);
    m_managerController->setDataPathCallback([](){return Dap::WalletDefines::WalletStorage::DATA_PATH;});
    // NOTE: configureService() is called from DapApplication::setNodeMode() 
    // AFTER node mode and RPC addresses are loaded from config
    // NodeConfig is set in configureService() via setNodeConfig()
    // HTTP Web3 API handled by Web3::HttpProtocol in DapModuleWeb3

    qInfo() << "ServiceController started";
    emit onServiceStarted();

    // Initialize queue controller but defer loading until Web3 sessions are ready
    // Queue loading happens in DapModulesController after Web3 module initializes
    DapTransactionQueueController* controller = DapTransactionQueueController::getTransactionController();
    controller->setDataManager(m_managerController);  // Set DataManager for nodeConfig access
    controller->setPathToSaves(Dap::WalletDefines::WalletStorage::DATA_PATH, true);  // deferLoading = true
    if(!controller)
    {
        qWarning() << "DapTransactionQueueController have a problem";
        return;
    }
    // NOTE: onInit() is called from DapModulesController after Web3 sessions are loaded
    
}

/// Disconnect all signals
void DapServiceController::disconnectAll()
{
    disconnect(this, 0, 0, 0);
}

void DapServiceController::requestToService(const QString &asServiceName, const QVariant &args)
{
    // Convert args to QVariantMap for dispatcher
    QVariantMap params;
    if (args.canConvert<QVariantMap>()) {
        params = args.toMap();
    } else if (args.canConvert<QStringList>()) {
        // Legacy format: QStringList args - convert to map
        QStringList argsList = args.toStringList();
        params["args"] = argsList;
    } else {
        params["value"] = args;
    }
    
    // Execute through dispatcher with UI session (legacy QML calls)
    // Result will be emitted through the signal connected in addService
    QPointer<DapServiceController> self = this;
    QString commandName = asServiceName;
    
    CommandExecution::AppCommandDispatcher::instance()->dispatch(
        CommandExecution::CommandRequest::forUI(asServiceName, params,
            [self, commandName](const QVariant& result) {
                if (!self) return;
                
                // Find and emit the registered signal for this command
                DapAbstractCommand* transceiver = self->m_transceivers.value(commandName, nullptr);
                if (transceiver) {
                    // Emit dataGetedSignal which triggers the connected signal (e.g., rcvDictionary)
                    emit transceiver->dataGetedSignal(result);
                }
            }));
}

void DapServiceController::updateModulesData()
{
    if(m_managerController)
    {
        m_managerController->updateManagersByUrl();
    }
    emit sigUpdateData();
}

void DapServiceController::addService(const QString& name, const QString& signalName, DapAbstractCommand* commandService)
{
    if(m_transceivers.contains(name))
    {
        qWarning()<<QString("service with name " + name + " already exist");
        return;
    }

    connect(commandService, &DapAbstractCommand::dataGetedSignal, [signalName, this] (const QVariant& reply)
    {
        for (int idx = 0; idx < metaObject()->methodCount(); ++idx)
        {
            const QMetaMethod method = metaObject()->method(idx);
            if (method.methodType() == QMetaMethod::Signal && method.name() == signalName)
            {
                metaObject()->method(idx).invoke(this, Q_ARG(QVariant, reply));
            }
        }
    });

    qDebug() << "Init handler class: " << name;
    m_transceivers.insert(name, commandService);
}

// getWeb3CommandFilter removed - command filtering now handled by Web3::HttpProtocol


template <typename ServiceType, typename... TArgs>
void DapServiceController::addServiceGeneric(const QString& name, const QString& signalName, TArgs... ctr_args)
{
    try {
        addService(name, signalName, new ServiceType(name, ctr_args...));
    }
    catch (std::runtime_error e) {
            qWarning() << "Can't instantinate command " << name << ": "<<e.what();
    }
}

/// Register command.
void DapServiceController::registerCommand()
{
    addServiceGeneric<DapDictionaryCommand,                 QObject*>("DapDictionaryCommand",                      "rcvDictionary",                         nullptr);


}

void DapServiceController::configureService()
{
    // Create NodeConfig from current global DapNodeMode settings
    NodeConfig config;
    config.nodeUrl = DapNodeMode::getNodeUrl();
    config.nodeMode = DapNodeMode::getNodeModeString();
    
    if(m_managerController)
    {
        // Set NodeConfig before configureManagers - this is the central source for SDK
        m_managerController->setNodeConfig(config);
        
        // CRITICAL: Initialize CommandRouter BEFORE configureManagers!
        // configureManagers() creates WalletsManagerNode which connects to signals
        // that can immediately trigger command dispatch via AppCommandDispatcher.
        // CommandRouter::initialize() sets up handlers in AppCommandDispatcher.
        CommandRouter::instance()->initialize(m_managerController);
        
        m_managerController->configureManagers(DapNodeMode::getNodeModeString(), Dap::WalletDefines::WalletStorage::WALLET_PATH,
                                                                                    Dap::WalletDefines::WalletStorage::WALLET_NODE_PATH);
    }
    if(m_dapNotifyController)
    {
        m_dapNotifyController->init(config);
    }
}

void DapServiceController::forceStopAllCommands()
{
    // Iterate through all registered commands and call forceStopAllOperations
    for (auto it = m_transceivers.begin(); it != m_transceivers.end(); ++it) {
        DapAbstractCommand* command = it.value();
        
        if (command) {
            command->forceStopAllOperations();
        }
    }
}

void DapServiceController::createCertificateHelper(const QString& storage, QVariantMap& params, QStringList& commands) const
{
    if(((storage == "node" || storage.isEmpty()) && DapNodeMode::getNodeMode() != DapNodeMode::LOCAL)
        || (storage != "node" && !storage.isEmpty()))
    {
        params.insert(Dap::KeysParam::PATH_CERT, Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR);
        commands.removeFirst();
    }
}

QStringList DapServiceController::getCertificateDirectories() const
{
    // Use the same logic as DapModuleCertificates::certificateDirectories
    QStringList result;
    
    if (DapNodeMode::getNodeMode() == DapNodeMode::LOCAL) {
        result.append(Dap::UiSdkDefines::CellframeNode::DEFAULT_CA_DIR);
        result.append(Dap::UiSdkDefines::CellframeNode::SHARE_CA_DIR);
    }
    
    result.append(Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR);
    result.append(Dap::WalletDefines::WalletStorage::SHARE_CA_DIR);
    
    qDebug() << "[DapServiceController] Certificate directories:" << result;
    return result;
}

