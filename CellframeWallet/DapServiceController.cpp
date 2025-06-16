#include "DapServiceController.h"
#include "DapWalletPathDefines.h"

#include "DataManager/DapDataManager.h"

/// Standard constructor.
/// @param apParent Parent.
DapServiceController::DapServiceController(QObject *apParent) : DapServiceControllerBase(apParent)
{

}

DapServiceController::~DapServiceController()
{
    disconnect();
    if(m_managerController) delete m_managerController;
    if(m_web3Controll) delete m_web3Controll;
    if(m_dapNotifyController) delete m_dapNotifyController;

    DapTransactionQueueController* controller = DapTransactionQueueController::getTransactionController();
    if(controller)
    {
        controller->deleteTransactionController();
    }
    for(auto* command: m_transceivers)
    {
        delete command;
    }
    m_transceivers.clear();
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

    m_web3Controll = new DapWebControllerForService(this);
    m_web3Controll->rcvFrontendConnectStatus(true);

    m_web3Controll->setAddTransactionParamsCallBack([](QVariantMap& paramsMap)
                                                       {
        paramsMap.insert(Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH);
    });
    m_web3Controll->setNodeModeCallback([]() -> QString { return DapNodeMode::getNodeModeString();});
    m_web3Controll->setUrlCallback([]() -> QString {return DapNodeMode::getNodeUrl();});
    m_web3Controll->setCommandFilterCallback([this]()
                                             {
        return getWeb3CommandFilter(DapNodeMode::getNodeModeString());
    });
    m_web3Controll->setDataManagerCallback([this]
    {
        return m_managerController;
    });

    m_web3Controll->setDataPathCallback([]{return Dap::WalletDefines::WalletStorage::DATA_PATH;});

    connect(m_web3Controll, &DapWebControllerForService::transactionsSuccessSignal, this, &DapServiceController::webTransactionSuccessSignal);

    // Channel req\rep for web 3 API
    connect(this, &DapServiceController::webConnectRespond, m_web3Controll, &DapWebControll::rcvAccept);
    connect(m_web3Controll, &DapWebControllerForService::signalConnectRequest, this, [this] (QString site, int index) {
        emit rcvWebConenctRequest(site, index);
        m_managerController->getWalletManager()->updateAllWallets();
    });

    qInfo() << "ServiceController started";
    emit onServiceStarted();

    DapTransactionQueueController* controller = DapTransactionQueueController::getTransactionController();
    controller->setPathToSaves(Dap::UiSdkDefines::DEFAULT_DATA_PATH);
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
    (void)QtConcurrent::run([this, asServiceName, args]{
        DapAbstractCommand * transceiver = m_transceivers[asServiceName];
        if(!transceiver)
        {
            qWarning()<<QString("Transceiver " + asServiceName + " was not found");
            return;
        }
        transceiver->replyToClient(args);
    });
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

QSet<DapWebControllerForService::Commands> DapServiceController::getWeb3CommandFilter(const QString &nodeMode)
{
    if(!m_web3Controll)
    {
        return{};
    }
    if(nodeMode == Dap::NodeMode::LOCAL_MODE)
    {
        return {};
    }

    return{DapWebControllerForService::Commands::NodeAdd
        ,DapWebControllerForService::Commands::CreateCertificate
        ,DapWebControllerForService::Commands::GetCertificates
        ,DapWebControllerForService::Commands::CreateOrderValidator
    };

}


template <typename ServiceType, typename... TArgs>
void DapServiceController::addServiceGeneric(const QString& name, const QString& signalName, TArgs... ctr_args)
{
    try {
        addService(name, signalName, new ServiceType(name, ctr_args...));
    }
    catch (std::runtime_error e) {
            qDebug() << "Can't instantinate command " << name << ": "<<e.what();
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

