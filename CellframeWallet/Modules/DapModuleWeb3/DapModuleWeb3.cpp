#include "DapModuleWeb3.h"

DapModuleWeb3::DapModuleWeb3(DapModulesController *parent)
    : DapAbstractModule(parent)
{
    initModule();
}

DapModuleWeb3::~DapModuleWeb3()
{
    // Clean up web3 controller
    if (m_web3Controll)
    {
        m_web3Controll->blockSignals(true);
        m_web3Controll->disconnect();
        delete m_web3Controll;
        m_web3Controll = nullptr;
    }
}

void DapModuleWeb3::initModule()
{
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
                                                return s_serviceCtrl->getDataManager();
                                           });

    m_web3Controll->setDataPathCallback([]{return Dap::WalletDefines::WalletStorage::DATA_PATH;});

    // Set certificate callbacks
    m_web3Controll->setCreateCertificateCallback([this](const QString& storage, QVariantMap& params, QStringList& commands)
                                                 {
                                                     createCertificateHelper(storage, params, commands);
                                                 });

    m_web3Controll->setCertificateDirectoriesCallback([this]() -> QStringList
                                                      {
                                                          return getCertificateDirectories();
                                                      });

    connect(m_web3Controll, &DapWebControllerForService::transactionsSuccessSignal, this, &DapModuleWeb3::webTransactionSuccessSignal);
    connect(m_web3Controll, &DapWebControll::web3ServerStartError, this, &DapModuleWeb3::web3ServerStartError);
    connect(m_web3Controll, &DapWebControllerForService::handshakeUserRequest, this, &DapModuleWeb3::quotaRequestReceived);

    // Channel req\rep for web 3 API
    connect(this, &DapModuleWeb3::webConnectRespond, m_web3Controll, &DapWebControll::rcvAccept);
    connect(m_web3Controll, &DapWebControllerForService::signalConnectRequest, this, [this] (QString site, int index) {
        emit rcvWebConenctRequest(site, index);
        s_serviceCtrl->getDataManager()->getWalletManager()->updateAllWallets();
    });
    
    // TODO: Connect to DapWebSecurityManager handshake signal to emit quotaRequestReceived
    // This should be connected when DapWebSecurityManager calls m_handshakeUserRequest callback
    // with handshakeData from processHandshakeRequest method
    // Example:
    // connect(securityManager, &DapWebSecurityManager::handshakeRequestSignal, this, [this](QString site, QVariant handshakeData, int index) {
    //     emit quotaRequestReceived(site, handshakeData, index);
    // });
}

QSet<DapWebControllerForService::Commands> DapModuleWeb3::getWeb3CommandFilter(const QString &nodeMode)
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

void DapModuleWeb3::createCertificateHelper(const QString& storage, QVariantMap& params, QStringList& commands) const
{
    if(((storage == "node" || storage.isEmpty()) && DapNodeMode::getNodeMode() != DapNodeMode::LOCAL)
        || (storage != "node" && !storage.isEmpty()))
    {
        params.insert(Dap::KeysParam::PATH_CERT, Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR);
        commands.removeFirst();
    }
}

QStringList DapModuleWeb3::getCertificateDirectories() const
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

void DapModuleWeb3::userHandshake(bool isOk, const QString &id)
{
    qDebug() << "[DapModuleWeb3] userHandshake called with isOk:" << isOk << "id:" << id.left(16) + "...";

    if (m_web3Controll)
    {
        m_web3Controll->userHandshake(isOk, id);
    }
    else
    {
        qWarning() << "[DapModuleWeb3] userHandshake: m_web3Controll is null";
    }
}
