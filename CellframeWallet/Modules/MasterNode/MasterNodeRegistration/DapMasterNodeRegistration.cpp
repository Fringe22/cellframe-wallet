#include "NodeGlobals.h"
#include "DapMasterNodeRegistration.h"
#include "Modules/DapModulesController.h"
#include "Stages/DapNodeDelStage.h"
#include "Stages/DapSrvStakeInvalidateStage.h"
#include "Stages/DapUpdateConfigStage.h"
#include "Modules/MasterNode/MasterNodeCommand/DapWaitingPermission.h"
#include "Stages/DapStakeDelegate.h"
#include "Stages/DapNodeStopStage.h"
#include "Stages/DapNodeStartStage.h"
#include "DapCommonMethods.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include <QDebug>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <algorithm>

DapMasterNodeRegistration::DapMasterNodeRegistration(QObject *parent)
    : QObject(parent)
    , m_dataMasterNode(nullptr)
    , m_srvStakeInvalidate(new DapSrvStakeInvalidateStage())
    , m_waitingPermission(new DapWaitingPermission())
    , m_updateConfig(new DapUpdateConfigStage())
    , m_nodeDelStage(new DapNodeDelStage())
    , m_stakeDelegate(new DapStakeDelegate())
    , m_nodeStopStage(new DapNodeStopStage())
    , m_nodeStartStage(new DapNodeStartStage())
{
    auto setStageCallback = [this](DapAbstractMasterNodeCommand* stage)
    {
        stage->setStageComplatedCallback([this](){ stageComplated(); });
        stage->setNewDataCallback([this](const QString& key, const QVariant& data){
            m_dataMasterNode->setCurrentStartMasterValue(key, data);
            QString network = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString();
            if (m_updateModelCallback)
            {
                m_updateModelCallback(network);
            }
            m_dataMasterNode->saveCurrentRegistration();
        });
        stage->setStopCreationCallback([this](int code, const QString& message){ tryStopCreationMasterNode(code, message); });
        stage->setUpdateDataCallback([this](const QString& network, const QString& paramName, const QVariant& value){
            if(m_dataMasterNode->hasMasterNode(network))
            {
                QVariantMap nodeData = m_dataMasterNode->getMasterNode(network);
                nodeData[paramName] = value;
                m_dataMasterNode->updateMasterNode(network, nodeData);
                if (m_updateModelCallback)
                {
                    m_updateModelCallback(network);
                }
            }
        });
        stage->setSaveDataCallback([this]{
            m_dataMasterNode->saveMasterNodeBase();
        });
        stage->setRemoveDataCallback([this] (const QString& key){
            m_dataMasterNode->removeCurrentStartMasterValue(key);
        });
    };

    setStageCallback(m_stakeDelegate);
    setStageCallback(m_srvStakeInvalidate);
    setStageCallback(m_waitingPermission);
    setStageCallback(m_updateConfig);
    setStageCallback(m_nodeDelStage);
    setStageCallback(m_nodeStopStage);
    setStageCallback(m_nodeStartStage);
}

DapMasterNodeRegistration::~DapMasterNodeRegistration()
{
    qDebug() << "[DapMasterNodeRegistration] Destructor called";

    delete m_srvStakeInvalidate;
    delete m_waitingPermission;
    delete m_updateConfig;
    delete m_nodeDelStage;
    delete m_stakeDelegate;
    delete m_nodeStopStage;
    delete m_nodeStartStage;

}

void DapMasterNodeRegistration::setDataManager(DapMasterNodeDataManager* dataManager)
{
    if (dataManager != nullptr)
    {
        m_dataMasterNode = dataManager;
        qDebug() << "[DapMasterNodeRegistration] Data manager set successfully";
    }
    else
    {
        qWarning() << "[DapMasterNodeRegistration] Attempted to set null data manager";
    }
}

void DapMasterNodeRegistration::setModulesController(DapModulesController* modulesController)
{
    if (modulesController != nullptr)
    {
        m_modulesController = modulesController;
        qDebug() << "[DapMasterNodeRegistration] Modules controller set successfully";
    }
    else
    {
        qWarning() << "[DapMasterNodeRegistration] Attempted to set null modules controller";
    }
}

int DapMasterNodeRegistration::startMasterNode(const QVariantMap& value, const QString& currentNetwork, const QString& certPath)
{
    /// request code
    /// 0 - OK
    /// 1 - the previous wizard has not been created yet
    /// 2 - The certificate name is not specified correctly
    /// 3 - The certificate name is not appropriate.
    /// 4 -

    QString certName = value[MasterNode::CERT_NAME_KEY].toString();
    
    if(certName != certName.toLower())
    {
        return 2;
    }
    
    QString networkPrefix = QString(currentNetwork + '.').toLower();

    if(!certName.startsWith(networkPrefix) || certName.length() <= networkPrefix.length())
    {
        return 2;
    }
    
    QString certSuffix = certName.mid(networkPrefix.length()).trimmed();
    if(certSuffix.isEmpty())
    {
        return 2;
    }

    bool isUploadCert = value[MasterNode::CERT_LOGIC_KEY].toString() == "uploadCertificate";
    if(isUploadCert)
    {
        if(certPath.isEmpty())
        {
            return 3;
        }
    }

    bool isExistCert = value[MasterNode::CERT_LOGIC_KEY].toString() == "existingCertificate";
    if(isExistCert)
    {
        m_certPath = value[MasterNode::CERT_PATH_KEY].toString();
    }

    m_dataMasterNode->setCurrentStartMaster(value);
    if(isUploadCert)
    {
        m_dataMasterNode->setCurrentStartMasterValue(MasterNode::CERT_PATH_KEY, certPath);
    }
    
    // Duplicate wallet name and address to reward and stake wallet keys if they are empty
    QString walletName = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::WALLET_NAME_KEY).toString();
    QString walletAddress = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::WALLET_ADDR_KEY).toString();
    
    if (!walletName.isEmpty())
    {
        if (m_dataMasterNode->getCurrentStartMasterValue(MasterNode::REWARD_WALLET_NAME_KEY).toString().isEmpty())
        {
            m_dataMasterNode->setCurrentStartMasterValue(MasterNode::REWARD_WALLET_NAME_KEY, walletName);
            qInfo() << "[MasterNode] [DapMasterNodeRegistration] startMasterNode: duplicated walletName to rewardWalletName";
        }
        if (m_dataMasterNode->getCurrentStartMasterValue(MasterNode::STAKE_WALLET_NAME_KEY).toString().isEmpty())
        {
            m_dataMasterNode->setCurrentStartMasterValue(MasterNode::STAKE_WALLET_NAME_KEY, walletName);
            qInfo() << "[MasterNode] [DapMasterNodeRegistration] startMasterNode: duplicated walletName to stakeWalletName";
        }
    }
    
    if (!walletAddress.isEmpty())
    {
        if (m_dataMasterNode->getCurrentStartMasterValue(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString().isEmpty())
        {
            m_dataMasterNode->setCurrentStartMasterValue(MasterNode::REWARD_WALLET_ADDRESS_KEY, walletAddress);
            qInfo() << "[MasterNode] [DapMasterNodeRegistration] startMasterNode: duplicated walletAddress to rewardWalletAddress";
        }
        if (m_dataMasterNode->getCurrentStartMasterValue(MasterNode::STAKE_WALLET_ADDRESS_KEY).toString().isEmpty())
        {
            m_dataMasterNode->setCurrentStartMasterValue(MasterNode::STAKE_WALLET_ADDRESS_KEY, walletAddress);
            qInfo() << "[MasterNode] [DapMasterNodeRegistration] startMasterNode: duplicated walletAddress to stakeWalletAddress";
        }
    }

    // TODO: if you need to make a fake dashboard for testing.
    // createDemoNode();

    // return 0;

    m_dataMasterNode->setErrorStage(-1);
    m_dataMasterNode->setErrorCode(-1);
    m_dataMasterNode->setStartStage(PATTERN_STAGE);
    m_dataMasterNode->setFullStageList(PATTERN_STAGE);
    m_dataMasterNode->saveFullStagesList();
    if (m_updateModelCallback)
    {
        m_updateModelCallback(currentNetwork);
    }
    m_dataMasterNode->saveCurrentRegistration();
    m_dataMasterNode->saveStageList();

    createMasterNode();
    return 0;
}

void DapMasterNodeRegistration::createMasterNode()
{
    if(m_dataMasterNode->isStartStageEmpty())
    {
        return;
    }

    auto stage = m_dataMasterNode->getFirstStage().first;
    qInfo() << "[MasterNode] Start stage: " << launchStageString(stage);

    switch(stage)
    {
    case MasterNodeTypes::LaunchStage::CHECK_PUBLIC_KEY:
    {
        QString logic = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_LOGIC_KEY).toString();
        if(logic == "newCertificate")
        {
            createCertificate();
        }
        else if(logic == "uploadCertificate")
        {
            moveCertificate();
        }
        else if(logic == "existingCertificate")
        {
            tryGetInfoCertificate(m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_PATH_KEY).toString(), "user");
        }
    }
    break;
    case MasterNodeTypes::LaunchStage::UPDATE_CONFIG:
        m_updateConfig->updateConfigForRegistration(m_dataMasterNode->getCurrentStartMaster());
        break;
    case MasterNodeTypes::LaunchStage::RESTARTING_NODE:
        tryRestartNode();
        break;
    case MasterNodeTypes::LaunchStage::STOP_NODE:
        m_nodeStopStage->stopNodeAndWait(m_modulesController);
        break;
    case MasterNodeTypes::LaunchStage::START_NODE:
        m_nodeStartStage->startNodeAndWait(m_modulesController);
        break;
    case MasterNodeTypes::LaunchStage::ADDINNG_NODE_DATA:
        addNode();
        break;
    case MasterNodeTypes::LaunchStage::SENDING_STAKE:
    {       
        if(m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::QUEUE_HASH_KEY))
        {
            m_stakeDelegate->tryCheckStakeDelegate(m_dataMasterNode->getCurrentStartMaster());
        }
        else
        {
            if(!m_statusProcessingCallback)
            {
                tryStopCreationMasterNode(8, "Callback problem and we are calling the error failed to create a transaction.");
            }
            else
            {
                if(!m_statusProcessingCallback())
                {
                    tryStopCreationMasterNode(8, "The master node tab is not active yet and we are calling the error failed to create a transaction.");
                }
                else
                {
                    m_stakeDelegate->stakeDelegate(m_dataMasterNode->getCurrentStartMaster());
                }
            }
        }
    }
        break;
    case MasterNodeTypes::LaunchStage::SEND_FORM:
        m_waitingPermission->startWaitingPermission(m_dataMasterNode->getCurrentStartMaster());
        break;
    case MasterNodeTypes::LaunchStage::ORDER_VALIDATOR:
        createStakeOrder();
        break;
    case MasterNodeTypes::LaunchStage::BACK_STAKE:
        if(m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::QUEUE_INVALIDATE_HASH_KEY))
        {
            m_srvStakeInvalidate->checkStakeInvalidate(m_dataMasterNode->getCurrentStartMaster());
        }
        else
        {
            if(!m_statusProcessingCallback)
            {
                tryStopCreationMasterNode(8, "Callback problem and we are calling the error failed to create a transaction.");
            }
            else
            {
                if(!m_statusProcessingCallback())
                {
                    tryStopCreationMasterNode(8, "The master node tab is not active yet and we are calling the error failed to create a transaction.");
                }
                else
                {
                    m_srvStakeInvalidate->stakeInvalidate(m_dataMasterNode->getCurrentStartMaster());
                }
            }
        }
        break;
    case MasterNodeTypes::LaunchStage::ORDER_REMOVE:
        // createStakeOrder();
        break;
    case MasterNodeTypes::LaunchStage::BACK_CONFIG:
        m_updateConfig->updateConfigForCancel(m_dataMasterNode->getCurrentStartMaster(), m_dataMasterNode->getMasterNodes());
        break;
    case MasterNodeTypes::LaunchStage::NODE_REMOVE:
        m_nodeDelStage->tryDeleteNode(m_dataMasterNode->getCurrentStartMaster());
        break;
    default:
        break;
    }
}

void DapMasterNodeRegistration::createCertificate()
{
    auto currentStartMaster = m_dataMasterNode->getCurrentStartMaster();
    if(!currentStartMaster.contains(MasterNode::CERT_NAME_KEY) || !currentStartMaster.contains(MasterNode::CERT_SIGN_KEY))
    {
        qWarning() << "[DapModuleMasterNode] There is no certificate name or signature.";
        tryStopCreationMasterNode(0, "There is no certificate name or signature.");
        return;
    }
    qInfo() << "[DapModuleMasterNode] [Creating a master node] A " << currentStartMaster[MasterNode::CERT_NAME_KEY].toString() << " certificate is being created";
    QVariantMap request = {{Dap::KeysParam::CERT_NAME, currentStartMaster[MasterNode::CERT_NAME_KEY].toString()}
                           ,{Dap::KeysParam::SIGN_CERT, currentStartMaster[MasterNode::CERT_SIGN_KEY].toString()}
                           ,{Dap::KeysParam::CATEGORY_CERT, Dap::CategoryCert::PUBLIC}};

    AppCommandRunner::runWithSession("CreateCertificateCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapMasterNodeRegistration::respondCreateCertificate);
}

void DapMasterNodeRegistration::getHashCertificate(const QString& certName)
{
    QVariantMap request = {{Dap::KeysParam::CERT_NAME, m_dataMasterNode->getCurrentStartMaster().value(MasterNode::CERT_NAME_KEY).toString()}};

    AppCommandRunner::runWithSession("PkeyShowCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapMasterNodeRegistration::respondPkeyShow);
}

// Individual certificate command slots - separated logic from old respondCreateCertificate

void DapMasterNodeRegistration::respondGetCertificateList(const QVariant &rcvData)
{
    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

    QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
    if(document.isNull() || document.isEmpty())
    {
        return;
    }
    QJsonObject replyObj = document.object();
    auto data = replyObj["data"].toObject();

    // Original logic for command == 1 (GetCertificateList)
    // Add specific logic if needed for certificate list handling
}

void DapMasterNodeRegistration::respondCreateCertificate(const QVariant &rcvData)
{
    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

    QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
    if(document.isNull() || document.isEmpty())
    {
        return;
    }
    QJsonObject replyObj = document.object();
    auto data = replyObj["data"].toObject();

    auto checkStatus = [&]() ->bool
    {
        if(replyObj.contains("status"))
        {
            if(replyObj["status"].toString() == "OK")
            {
                return true;
            }
        }
        return false;
    };

    if(m_dataMasterNode->isStartStageEmpty() || m_dataMasterNode->getFirstStage().first != MasterNodeTypes::CHECK_PUBLIC_KEY)
    {
        return;
    }

    if(!checkStatus())
    {
        tryStopCreationMasterNode(11, "Couldn't create a certificate.");
        return;
    }

    if(data.contains("completeBaseName") && data["completeBaseName"].toString() == m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString())
    {
        getHashCertificate(m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString());
    }
}

void DapMasterNodeRegistration::respondDumpCertificate(const QVariant &rcvData)
{
    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

    QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
    if(document.isNull() || document.isEmpty())
    {
        return;
    }
    QJsonObject replyObj = document.object();
    auto data = replyObj["data"].toObject();

    // Original logic for command == 3 (DumpCertificate)
    bool isExistCert = false;
    if(m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::CERT_LOGIC_KEY))
    {
        isExistCert = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_LOGIC_KEY).toString() == "existingCertificate";
    };

    QString name;
    if(data.contains("name"))
    {
        name = data["name"].toString();
    }
    if(!name.isEmpty() && name == m_certName && data.contains("signature"))
    {
        m_signature = data["signature"].toString();

        // If request was from module, notify through callback
        if(m_isModuleCertificateRequest && m_signatureUpdatedCallback)
        {
            m_signatureUpdatedCallback(m_signature);
            m_isModuleCertificateRequest = false; // Reset flag
        }

        if(isExistCert)
        {
            m_dataMasterNode->setCurrentStartMasterValue(MasterNode::CERT_SIGN_KEY, data["signature"].toString());
            getHashCertificate(m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString());
        }
    }
    else
    {
        if(isExistCert)
        {
            tryStopCreationMasterNode(0, "There is no certificate name or signature");
        }
    }
}

void DapMasterNodeRegistration::respondPkeyShow(const QVariant &rcvData)
{
    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

    QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
    if(document.isNull() || document.isEmpty())
    {
        return;
    }
    QJsonObject replyObj = document.object();
    auto data = replyObj["data"].toObject();

    auto checkStatus = [&]() ->bool
    {
        if(replyObj.contains("status"))
        {
            if(replyObj["status"].toString() == "OK")
            {
                return true;
            }
        }
        return false;
    };

    if(m_dataMasterNode->isStartStageEmpty() || m_dataMasterNode->getFirstStage().first != MasterNodeTypes::CHECK_PUBLIC_KEY)
    {
        return;
    }

    if(!checkStatus())
    {
        tryStopCreationMasterNode(12, "The public key of the certificate was not found.");
        return;
    }
    QString certName, hash;
    if(data.contains("fileName"))
    {
        certName = data["fileName"].toString();
    }
    if(data.contains("hash"))
    {
        hash = data["hash"].toString();
    }
    if(!certName.isEmpty() && !hash.isEmpty())
    {
        hash = hash.trimmed();
        m_dataMasterNode->setCurrentStartMasterValue(MasterNode::CERT_HASH_KEY, hash);
        QString network = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString();
        if (m_updateModelCallback)
        {
            m_updateModelCallback(network);
        }
        m_dataMasterNode->saveCurrentRegistration();
        stageComplated();
        return;
    }
}

void DapMasterNodeRegistration::respondMoveCertificate(const QVariant &rcvData)
{
    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

    QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
    if(document.isNull() || document.isEmpty())
    {
        return;
    }
    QJsonObject replyObj = document.object();
    auto data = replyObj["data"].toObject();

    auto checkStatus = [&]() ->bool
    {
        if(replyObj.contains("status"))
        {
            if(replyObj["status"].toString() == "OK")
            {
                return true;
            }
        }
        return false;
    };

    if(m_certMovedKeyRequest)
    {
        m_certMovedKeyRequest = false;
        emit certMovedSignal(checkStatus());
        return;
    }

    if(m_dataMasterNode->isStartStageEmpty() || m_dataMasterNode->getFirstStage().first != MasterNodeTypes::CHECK_PUBLIC_KEY)
    {
        return;
    }

    if(!checkStatus())
    {
        tryStopCreationMasterNode(13, "couldn't copy the file.");
        return;
    }

    if(data.contains("fileName") && data["fileName"].toString() == m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString())
    {
        getHashCertificate(m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString());
        return;
    }
}

void DapMasterNodeRegistration::addNode()
{
    QString nodeMade = Dap::NodeMode::LOCAL_MODE;
    QVariantMap request = {{Dap::KeysParam::NODE_MODE_KEY, nodeMade}
                           ,{Dap::KeysParam::NETWORK_NAME, m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString()}
                           ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    AppCommandRunner::runWithSession("DapAddNodeCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapMasterNodeRegistration::addedNode);
}

void DapMasterNodeRegistration::createStakeOrder()
{
    if(!m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::FEE_KEY))
    {
        tryStopCreationMasterNode(7, "The value of the desired commission was not found.");
        return;
    }
    Dap::Coin feeCoin(m_dataMasterNode->getCurrentStartMasterValue(MasterNode::FEE_KEY).toString().toStdString());
    QString feeDatoshi = QString::fromStdString(feeCoin.toDatoshiString());
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString()}
                            ,{Dap::KeysParam::FEE, feeDatoshi}
                            ,{Dap::KeysParam::CERT_NAME, m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString()}
                            ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    AppCommandRunner::runUI("DapCreateStakeOrder", request, this, &DapMasterNodeRegistration::respondCreatedStakeOrder);
}

void DapMasterNodeRegistration::createStakeOrderForMasterNode(const QString& fee, const QString& certName)
{
    Dap::Coin feeCoin(fee.toStdString());
    QString feeDatoshi = QString::fromStdString(feeCoin.toDatoshiString());
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString()}
                            ,{Dap::KeysParam::FEE, feeDatoshi}
                            ,{Dap::KeysParam::CERT_NAME, certName}
                            ,{Dap::KeysParam::FROM, MasterNode::MASTER_NODE_KEY}
                            ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    AppCommandRunner::runUI("DapCreateStakeOrder", request, this, &DapMasterNodeRegistration::respondCreatedStakeOrder);
}

void DapMasterNodeRegistration::getInfoNode()
{
    if(!m_isNetworkStatusRequest)
    {
        m_isNetworkStatusRequest = true;
        QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString()}
                           ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

        AppCommandRunner::runWithSession("DapGetNetworkStatusCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapMasterNodeRegistration::respondNetworkStatus);
    }
}

void DapMasterNodeRegistration::getNodeLIst()
{
    if(!m_isNodeListRequest)
    {
        m_isNodeListRequest = true;
        QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::LOCAL ? Dap::NodeMode::LOCAL_MODE : Dap::NodeMode::REMOTE_MODE;
        QVariantMap request = {{Dap::KeysParam::NODE_MODE_KEY, nodeMode}
                           ,{Dap::KeysParam::NETWORK_NAME, m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString()}
                           ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

        AppCommandRunner::runWithSession("DapNodeListCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapMasterNodeRegistration::respondNodeListCommand);
    }
}

void DapMasterNodeRegistration::getInfoCertificate()
{
    QVariantMap request;

    AppCommandRunner::runWithSession("GetCertificateListCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapMasterNodeRegistration::respondGetCertificateList);
}

void DapMasterNodeRegistration::moveCertificate(const QString& path)
{
    if(path.isEmpty())
    {
        QVariantMap request = {{Dap::KeysParam::CERT_NAME, m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString()}
                               ,{Dap::KeysParam::PATH_CERT, m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_PATH_KEY).toString()}};
        AppCommandRunner::runWithSession("MoveCertificateCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapMasterNodeRegistration::respondMoveCertificate);
    }
    else
    {
        auto cert = parsePath(path);
        if(!cert.first.isEmpty() && !cert.second.isEmpty())
        {
            qDebug() << "[DapModuleMasterNode] [moveCertificate] We are trying to move the certificate.";
            m_certMovedKeyRequest = true;
            QVariantMap request = {{Dap::KeysParam::CERT_NAME, cert.first}
                                   ,{Dap::KeysParam::PATH_CERT, cert.second}};
            AppCommandRunner::runWithSession("MoveCertificateCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapMasterNodeRegistration::respondMoveCertificate);
        }
        else
        {
            qDebug() << "[DapModuleMasterNode] [moveCertificate] The path to the certificate is specified incorrectly.";
            emit certMovedSignal(0);
        }
    }
}

void DapMasterNodeRegistration::moveWallet(const QString& path)
{
    auto wallet = parsePath(path, false);
    if(!wallet.first.isEmpty() && !wallet.second.isEmpty())
    {
        qDebug() << "[DapMasterNodeRegistration] [moveWallet] We are trying to move the wallet.";
        m_walletMovedKeyRequest = true;

        QVariantMap moveWalletParams;
        moveWalletParams[Dap::KeysParam::WALLET_NAME] = wallet.first;
        moveWalletParams[Dap::KeysParam::WALLET_PATH] = wallet.second;
        AppCommandRunner::runWithSession("DapMoveWalletCommand", moveWalletParams, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapMasterNodeRegistration::respondMoveWalletCommand);
    }
    else
    {
        qDebug() << "[DapMasterNodeRegistration] [moveWallet] The path to the wallet is specified incorrectly.";
        emit walletMovedSignal(0);
    }
}

void DapMasterNodeRegistration::dumpCertificate(const QString& type)
{
    QVariantMap request = {{Dap::KeysParam::CERT_NAME, m_certName}
                           ,{Dap::KeysParam::PATH_CERT, m_certPath}
                           ,{Dap::KeysParam::CATEGORY_CERT, type}};

    AppCommandRunner::runWithSession("DumpCertificateCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapMasterNodeRegistration::respondDumpCertificate);
}

bool DapMasterNodeRegistration::tryGetInfoCertificate(const QString& filePath, const QString& type)
{
    auto cert = parsePath(filePath);
    m_certName = cert.first;
    m_certPath = cert.second;
    dumpCertificate(type);
    return true;
}

bool DapMasterNodeRegistration::tryGetInfoCertificateFromModule(const QString& filePath, const QString& type)
{
    m_isModuleCertificateRequest = true;
    auto cert = parsePath(filePath);
    m_certName = cert.first;
    m_certPath = cert.second;
    dumpCertificate(type);
    return true;
}

void DapMasterNodeRegistration::tryRestartNode()
{
    if(m_modulesController)
    {
        connect(m_modulesController, &DapModulesController::nodeWorkingChanged, this, &DapMasterNodeRegistration::workNodeChanged);
    }

    QVariantMap request = {{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    AppCommandRunner::runWithSession("DapNodeRestart", request, CommandExecution::SessionRegistry::instance()->systemSession());
}

void DapMasterNodeRegistration::respondCreatedStakeOrder(const QVariant &rcvData)
{
    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

    QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
    if(document.isNull() || document.isEmpty())
    {
        return;
    }
    QJsonObject replyObj = document.object();
    bool fromMasterNode = replyObj.contains("from") && replyObj["from"].toString() == MasterNode::MASTER_NODE_KEY;

    if(!replyObj.contains("success"))
    {
        qWarning() << "[DapMasterNodeRegistration] [respondCreatedStakeOrder] Problems getting data from the team.";
        if(fromMasterNode)
        {
            emit createdStakeOrder(false);
        }
        else
        {
            tryStopCreationMasterNode(14, "Problems getting data from the team.");
        }
        return;
    }

    if(replyObj["success"].toBool())
    {
        qInfo() << "[MasterNode] A commission payment order has been created";
        if(fromMasterNode)
        {
            emit createdStakeOrder(true);
        }
        else
        {
            stageComplated();
        }
    }
    else
    {
        if(fromMasterNode)
        {
            emit createdStakeOrder(false);
        }
        else
        {
            tryStopCreationMasterNode(10, "The commission payment order has not been created.");
        }
    }
}

// void DapMasterNodeRegistration::respondCreateCertificate(const QVariant &rcvData)
// {
//     auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

//     QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
//     if(document.isNull() || document.isEmpty())
//     {
//         return;
//     }
//     QJsonObject replyObj = document.object();

//     if(!replyObj.contains("command"))
//     {
//         qDebug() << "[MasterNode] Unexpected response from the service. There is no command block";
//         return;
//     }
//     int command = replyObj["command"].toInt();
//     auto data = replyObj["data"].toObject();

//     auto checkStatus = [&]() ->bool
//     {
//         if(replyObj.contains("status"))
//         {
//             if(replyObj["status"].toString() == "OK")
//             {
//                 return true;
//             }
//         }
//         return false;
//     };

//     if(command == 2)
//     {
//         if(m_dataMasterNode->isStartStageEmpty() || m_dataMasterNode->getFirstStage().first != MasterNodeTypes::CHECK_PUBLIC_KEY)
//         {
//             return;
//         }

//         if(!checkStatus())
//         {
//             tryStopCreationMasterNode(11, "Couldn't create a certificate.");
//             return;
//         }

//         if(data.contains("completeBaseName") && data["completeBaseName"].toString() == m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString())
//         {
//             getHashCertificate(m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString());
//             return;
//         }
//     }
//     else if(command == 3)
//     {
//         bool isExistCert = false;
//         if(m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::CERT_LOGIC_KEY))
//         {
//             isExistCert = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_LOGIC_KEY).toString() == "existingCertificate";
//         };

//         QString name;
//         if(data.contains("name"))
//         {
//             name = data["name"].toString();
//         }
//         if(!name.isEmpty() && name == m_certName && data.contains("signature"))
//         {
//             m_signature = data["signature"].toString();

//             if(isExistCert)
//             {
//                 m_dataMasterNode->setCurrentStartMasterValue(MasterNode::CERT_SIGN_KEY, data["signature"].toString());
//                 getHashCertificate(m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString());
//             }
//         }
//         else
//         {
//             if(isExistCert)
//             {
//                 tryStopCreationMasterNode(0, "There is no certificate name or signature");
//             }
//         }
//     }
//     else if(command == 10)
//     {
//         if(m_dataMasterNode->isStartStageEmpty() || m_dataMasterNode->getFirstStage().first != MasterNodeTypes::CHECK_PUBLIC_KEY)
//         {
//             return;
//         }

//         if(!checkStatus())
//         {
//             tryStopCreationMasterNode(12, "The public key of the certificate was not found.");
//             return;
//         }
//         QString certName, hash;
//         if(data.contains("fileName"))
//         {
//             certName = data["fileName"].toString();
//         }
//         if(data.contains("hash"))
//         {
//             hash = data["hash"].toString();
//         }
//         if(!certName.isEmpty() && !hash.isEmpty())
//         {
//             hash = hash.trimmed();
//             m_dataMasterNode->setCurrentStartMasterValue(MasterNode::CERT_HASH_KEY, hash);
//             QString network = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString();
//             if (m_updateModelCallback)
//             {
//                 m_updateModelCallback(network);
//             }
//             m_dataMasterNode->saveCurrentRegistration();
//             stageComplated();
//             return;
//         }
//     }
//     if(command == 11)
//     {
//         if(m_certMovedKeyRequest)
//         {
//             m_certMovedKeyRequest = false;
//             emit certMovedSignal(checkStatus());
//             return;
//         }

//         if(m_dataMasterNode->isStartStageEmpty() || m_dataMasterNode->getFirstStage().first != MasterNodeTypes::CHECK_PUBLIC_KEY)
//         {
//             return;
//         }

//         if(!checkStatus())
//         {
//             tryStopCreationMasterNode(13, "couldn't copy the file.");
//             return;
//         }

//         if(data.contains("fileName") && data["fileName"].toString() == m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString())
//         {
//             getHashCertificate(m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_NAME_KEY).toString());
//             return;
//         }
//     }
// }

void DapMasterNodeRegistration::addedNode(const QVariant &rcvData)
{
    QJsonDocument document = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject resultObject = document.object();

    if(resultObject.contains(Dap::JsonKeys::RESULT_KEY))
    {
        QString result = resultObject.value(Dap::JsonKeys::RESULT_KEY).toString();
        if(result == "successfully")
        {
            qInfo() << "[MasterNode] The node has been added";
            getInfoNode();
            return;
        }
    }
    tryStopCreationMasterNode(17, "I couldn't add a node.");
}

void DapMasterNodeRegistration::respondNetworkStatus(const QVariant &rcvData)
{
    if(m_isNetworkStatusRequest)
    {
        auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

        QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
        if(document.isNull() || document.isEmpty())
        {
            return;
        }
        QJsonObject replyObj = document.object();
        if(!replyObj.contains("name") || !replyObj.contains(MasterNode::NODE_ADDR_KEY))
        {
            tryStopCreationMasterNode( 2, "Other problems. Contact customer support.");
            qWarning() << "[MasterNode] The data of the net info team has changed" << replyObj;
            return;
        }

        QString network = replyObj["name"].toString();
        if(network == m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString())
        {
            qInfo() << "[MasterNode] The address of the node was received";
            m_dataMasterNode->setCurrentStartMasterValue(MasterNode::NODE_ADDR_KEY, replyObj[MasterNode::NODE_ADDR_KEY].toString());
            QString network = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString();
            if (m_updateModelCallback)
            {
                m_updateModelCallback(network);
            }
            m_dataMasterNode->saveCurrentRegistration();
            m_isNetworkStatusRequest = false;
            getNodeLIst();
            return;
        }
        qWarning() << "[DapMasterNodeRegistration] [respondNetworkStatus] An unexpected situation has occurred and the node address has not been received.";
        tryStopCreationMasterNode( 14, "Other problems.");
    }
}

void DapMasterNodeRegistration::respondNodeListCommand(const QVariant &rcvData)
{
    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

    QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
    if(document.isNull() || document.isEmpty())
    {
        return;
    }
    if(m_isNodeListRequest)
    {

        auto replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
        QJsonObject replyObj = replyDoc.object();
        m_isNodeListRequest = false;
        if(replyObj.contains("error"))
        {
            auto error = replyObj["error"].toString();
            qInfo() << "[MasterNode] The list of nodes has not been received. Message:" << error;
            tryStopCreationMasterNode(15, "The list of nodes has not been received.");
            return;
        }

        auto resultArr = replyObj["result"].toArray();
        auto addr = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NODE_ADDR_KEY).toString();
        for(const auto& itemValue: std::as_const(resultArr))
        {
            QJsonObject item = itemValue.toObject();
            if(item.contains("node address") && item["node address"].toString() == addr)
            {
                m_dataMasterNode->setCurrentStartMasterValue(MasterNode::NODE_ADDED_KEY, true);
                stageComplated();
                return;
            }
        }
        tryStopCreationMasterNode(16, "Your node was not found in the list.");
     }
}

void DapMasterNodeRegistration::respondMoveWalletCommand(const QVariant &rcvData)
{
    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

    QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
    if(document.isNull() || document.isEmpty())
    {
        return;
    }
    if(m_walletMovedKeyRequest)
    {
        m_walletMovedKeyRequest = false;
        QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
        QJsonObject replyObj = replyDoc.object();

        if(replyObj.contains("error"))
        {
            emit walletMovedSignal(0);
            qInfo() << "[MasterNode] There were problems when transferring the wallet";
        }
        else if(replyObj.contains("result"))
        {
            emit walletMovedSignal(1);
            qInfo() << "[MasterNode] It was possible to transfer the wallet";
        }
    }
}

QPair<QString, QString> DapMasterNodeRegistration::parsePath(const QString& filePath, bool isCert)
{
    qDebug() << "[DapMasterNodeRegistration] Selected file: " << filePath;

    QString tmpFilePath = filePath;
    tmpFilePath.remove("file://");
    QRegularExpression regular;
    if(isCert)
    {
        regular = QRegularExpression(R"(\/([a-zA-Z0-9.-_][^\/]+).dcert)");
    }
    else
    {
        regular = QRegularExpression(R"(\/([a-zA-Z0-9.-_][^\/]+).dwallet)");
    }
    QRegularExpressionMatch match = regular.match(tmpFilePath);
    if (!match.hasMatch())
    {
        qDebug() << "[DapMasterNodeRegistration] unidentified file path";
        return {};
    }
    QString name = match.captured(1);
    return {name, tmpFilePath};
}

QString DapMasterNodeRegistration::launchStageString(MasterNodeTypes::LaunchStage value)
{
    QMetaEnum metaEnum = QMetaEnum::fromType<MasterNodeTypes::LaunchStage>();
    return metaEnum.valueToKey(static_cast<int>(value));
}

void DapMasterNodeRegistration::stageComplated()
{
    if(!m_dataMasterNode->isStartStageEmpty())
    {
        m_dataMasterNode->removeFirstStage();
        m_dataMasterNode->saveStageList();
    }
    else
    {
        qWarning() << "[MasterNode] Unexpectedly, the stage stack is empty";
        return;
    }

    createMasterNode();

    if(m_dataMasterNode->isStartStageEmpty())
    {
        if(m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::MASTER_NODE_TO_CENCEL_KEY))
        {
            cenceledRegistration();
        }
        else
        {
            finishRegistration();
        }
    }
    else
    {
        if (m_creationStageChangedCallback)
        {
            m_creationStageChangedCallback();
        }
    }
}

void DapMasterNodeRegistration::tryStopCreationMasterNode(int code, const QString& message)
{
    // The logic of stopping the node.
    /// errors
    /// 0 - There is no certificate name or signature.
    /// 1 - An empty value was specified for freezing m-tokens.
    /// 2 - Other problems. Contact customer support.
    /// 3 - No stake delegate hash found in the mempool.
    /// 4 - No stake delegate hash found in the queue.
    /// 5 - There are node configuration problems.
    /// 6 - The transaction may have failed.
    /// 7 - The value of the desired commission was not found.
    /// 8 - The transaction was not created.
    /// 9 - There was a problem with the detention of tokens, we need to make another attempt.
    /// 10 - The commission payment order has not been created.
    /// 11 - Couldn't create a certificate
    /// 12 - The public key of the certificate was not found.
    /// 13 - couldn't copy the file.
    /// 14 - Other problems.
    /// 15 - The list of nodes has not been received.
    /// 16 - Your node was not found in the list.
    /// 17 - I couldn't add a node.
    /// 18 - I couldn't deleted a node.
    /// 19 - There was a problem with the return of tokens.
    /// 20 - No stake invalidate hash found in the mempool.
    /// 21 - Node stop timeout - failed to stop node within 30 seconds.
    /// 22 - Node start timeout - failed to start node within 30 seconds.
    /// 23 - Failed to access application instance or node wrapper.
    qDebug() << "[DapMasterNodeRegistration] The node registration operation was interrupted. " << message;

    if(!m_dataMasterNode->isStartStageEmpty())
    {
        m_dataMasterNode->setErrorStage(m_dataMasterNode->getFirstStage().second);
        m_dataMasterNode->setErrorCode(code);
        m_dataMasterNode->saveStageList();

        if (m_errorCreationCallback)
        {
            m_errorCreationCallback(code);
        }
    }
}

void DapMasterNodeRegistration::setUpdateModelCallback(std::function<void(const QString&)> callback)
{
    m_updateModelCallback = callback;
}


void DapMasterNodeRegistration::setFinishRegistrationCallback(std::function<void (const QString &)> callback)
{
    m_finishRegistrationCallback = callback;
}

void DapMasterNodeRegistration::setCenceledRegistrationCallback(std::function<void()> callback)
{
    m_cenceledRegistrationCallback = callback;
}

void DapMasterNodeRegistration::setErrorCreationCallback(std::function<void(int)> callback)
{
    m_errorCreationCallback = callback;
}

void DapMasterNodeRegistration::setCreationStageChangedCallback(std::function<void()> callback)
{
    m_creationStageChangedCallback = callback;
}

void DapMasterNodeRegistration::setStatusProcessingCallback(std::function<bool()> callback)
{
    m_statusProcessingCallback = callback;
}

void DapMasterNodeRegistration::setSignatureUpdatedCallback(std::function<void(const QString&)> callback)
{
    m_signatureUpdatedCallback = callback;
}

void DapMasterNodeRegistration::cenceledRegistration()
{
    m_dataMasterNode->clearStartStage();
    m_stakeDelegate->cencelRegistration();
    m_waitingPermission->cencelRegistration();
    m_dataMasterNode->setErrorStage(-1);
    m_dataMasterNode->setErrorCode(-1);
    m_dataMasterNode->clearCurrentStartMaster();
    m_dataMasterNode->clearStageList();
    m_dataMasterNode->clearCurrentRegistration();
    m_dataMasterNode->clearFullStagesList();
    
    if (m_errorCreationCallback)
    {
        m_errorCreationCallback(-1);
    }
    if (m_cenceledRegistrationCallback)
    {
        m_cenceledRegistrationCallback();
    }
    
    qInfo() << "[DapMasterNodeRegistration] Master Node cenceled";
}

void DapMasterNodeRegistration::cencelRegistration()
{
    if(!m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::MASTER_NODE_TO_CENCEL_KEY))
    {
        if(!m_dataMasterNode->isStartStageEmpty())
        {
            qInfo() << "[DapMasterNodeRegistration] Cancellation occurs at the stage:" << launchStageString(m_dataMasterNode->getFirstStage().first);
        }

        m_dataMasterNode->setCurrentStartMasterValue(MasterNode::MASTER_NODE_TO_CENCEL_KEY, true);
        
        QList<QPair<MasterNodeTypes::LaunchStage, int>> newStages;

        int count = 0;
        if(m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::ORDER_HASH_KEY))
        {
            newStages.append({MasterNodeTypes::ORDER_REMOVE, count});
            count++;
        }
        if(m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::NODE_ADDED_KEY))
        {
            newStages.append({MasterNodeTypes::NODE_REMOVE, count});
            count++;
        }

        auto stageIterator = std::find_if(m_dataMasterNode->getStartStage().begin(), m_dataMasterNode->getStartStage().end(), [](const QPair<MasterNodeTypes::LaunchStage, int>& value){
            return MasterNodeTypes::UPDATE_CONFIG == value.first;
        });
        if(stageIterator == m_dataMasterNode->getStartStage().end())
        {
            newStages.append({MasterNodeTypes::BACK_CONFIG, count});
            count++;
        }
        if(m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::STAKE_HASH_KEY))
        {
            newStages.append({MasterNodeTypes::BACK_STAKE, count});
            count++;
        }
        if(!newStages.isEmpty())
        {
            newStages.append({MasterNodeTypes::STOP_NODE, count});
            count++;
            newStages.append({MasterNodeTypes::START_NODE, count});
        }
        else
        {
            cenceledRegistration();
            return;
        }

        m_dataMasterNode->setStartStage(newStages);
        m_dataMasterNode->setFullStageList(newStages);
        m_dataMasterNode->saveFullStagesList();

        m_dataMasterNode->setErrorStage(-1);
        m_dataMasterNode->setErrorCode(-1);
        m_dataMasterNode->saveCurrentRegistration();
        m_dataMasterNode->saveStageList();

        createMasterNode();
    }
    else
    {
        if(!m_dataMasterNode->isStartStageEmpty())
        {
            qInfo() << "[DapMasterNodeRegistration] Ignoring occurs at the stage:" << launchStageString(m_dataMasterNode->getFirstStage().first);
        }
        qInfo() << "[DapMasterNodeRegistration] Registration Information: " << m_dataMasterNode->getCurrentStartMaster();
        stageComplated();
    }
}

void DapMasterNodeRegistration::finishRegistration()
{
    QString network = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString();
    if(m_dataMasterNode->hasMasterNode(network))
    {
        qWarning() << "[DapMasterNodeRegistration] For some reason, you have already recorded a master node on this network. network: " << network;
        return;
    }
    m_dataMasterNode->addMasterNode(network, m_dataMasterNode->getCurrentStartMaster());
    m_dataMasterNode->clearCurrentStartMaster();
    m_dataMasterNode->saveMasterNodeBase();

    m_dataMasterNode->clearCurrentRegistration();
    m_dataMasterNode->clearStageList();
    m_dataMasterNode->clearFullStagesList();
    
    if (m_finishRegistrationCallback)
    {
        m_finishRegistrationCallback(network);
    }
    
    qInfo() << "[DapMasterNodeRegistration] Master Node created!!!!!!!!!!!";
}

void DapMasterNodeRegistration::workNodeChanged()
{
    if(m_dataMasterNode->isStartStageEmpty())
    {
        return;
    }

    bool isNodeWork = m_modulesController->isNodeWorking();

    if(isNodeWork && m_dataMasterNode->getFirstStage().first == MasterNodeTypes::LaunchStage::RESTARTING_NODE)
    {
        stageComplated();
    }
    else if(isNodeWork && m_dataMasterNode->getErrorStage() == -1 &&
             !m_dataMasterNode->isStartStageEmpty() && m_dataMasterNode->getFirstStage().first != MasterNodeTypes::LaunchStage::RESTARTING_NODE)
    {
        createMasterNode();
    }
}

