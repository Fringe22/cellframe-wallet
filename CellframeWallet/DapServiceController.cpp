#include "DapServiceController.h"
#include "DapWalletPathDefines.h"
#include <QDebug>

#include "DataManager/DapDataManager.h"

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
    m_managerController->setUrlCallback([this](){return DapNodeMode::getNodeUrl();});
    configureService();

    qInfo() << "ServiceController started";
    emit onServiceStarted();

    DapTransactionQueueController* controller = DapTransactionQueueController::getTransactionController();
    controller->setPathToSaves(Dap::WalletDefines::WalletStorage::DATA_PATH);
    if(!controller)
    {
        qWarning() << "DapTransactionQueueController have a problem";
        return;
    }
    controller->onInit();
    
}

/// Disconnect all signals
void DapServiceController::disconnectAll()
{
    disconnect(this, 0, 0, 0);
}

void DapServiceController::requestToService(const QString &asServiceName, const QVariant &args)
{
    if(!m_transceivers.contains(asServiceName))
    {
        qWarning()<<QString("Command " + asServiceName + " was not found");
        return;
    }
    
    // Create a deep copy of args to avoid shared data issues in QtConcurrent
    QVariant argsCopy = args;
    
    (void)QtConcurrent::run([this, asServiceName, argsCopy]{
        DapAbstractCommand * transceiver = m_transceivers[asServiceName];
        if(!transceiver)
        {
            qWarning()<<QString("Transceiver " + asServiceName + " was not found");
            return;
        }
        transceiver->replyToClient(argsCopy);
    });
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
    if(m_managerController)
    {
        m_managerController->configureManagers(DapNodeMode::getNodeModeString(), this, Dap::WalletDefines::WalletStorage::WALLET_PATH,
                                                                                    Dap::WalletDefines::WalletStorage::WALLET_NODE_PATH);
    }
    if(m_dapNotifyController)
    {
        m_dapNotifyController->init();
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

