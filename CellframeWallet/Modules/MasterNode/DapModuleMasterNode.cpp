#include "DapModuleMasterNode.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <qqmlcontext.h>
#include "../DapTypes/DapCoin.h"
#include "DataManager/DapDataManager.h"
#include "CellframeNode.h"
#include "handlers/Factory/DapTaskRunner.h"
#include "DapWalletPathDefines.h"

Q_DECLARE_METATYPE(QList<int>)

DapModuleMasterNode::DapModuleMasterNode(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_stakeDelegate(new DapStakeDelegate(s_serviceCtrl))
    , m_modulesCtrl(parent)
    , m_srvStakeInvalidate(new DapSrvStakeInvalidateStage(s_serviceCtrl))
    , m_waitingPermission(new DapWaitingPermission(s_serviceCtrl))
    , m_updateConfig(new DapUpdateConfigStage(s_serviceCtrl))
    , m_nodeDelStage(new DapNodeDelStage(s_serviceCtrl))
    , m_masterNodeModel(new DapGenericModel<MasterNodeItem>())
{
    auto setStageCallback = [this](DapAbstractMasterNodeCommand* stage)
    {
        stage->setStageComplatedCallback([this](){ stageComplated(); });
        stage->setNewDataCallback([this](const QString& key, const QVariant& data){
            m_currentStartMaster.insert(key, data);
            QString network = m_currentStartMaster.value(MasterNode::NETWORK_KEY).toString();
            updateModelByNetwork(network);
            saveCurrentRegistration();
        });
        stage->setStopCreationCallback([this](int code, const QString& message){ tryStopCreationMasterNode(code, message); });
    };
    setStageCallback(m_stakeDelegate);
    setStageCallback(m_srvStakeInvalidate);
    setStageCallback(m_waitingPermission);
    setStageCallback(m_updateConfig);
    setStageCallback(m_nodeDelStage);

    connect(s_serviceCtrl->getDataManager(), &DapDataManager::networkListChanged, this, &DapModuleMasterNode::networkListUpdateSlot);

    connect(m_modulesCtrl, &DapModulesController::nodeWorkingChanged, this, &DapModuleMasterNode::workNodeChanged);

    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("modelMasterNode", m_masterNodeModel);

    // TODO: for cleare nodes
//    clearMasterNodeBase();
//    clearCurrentRegistration();
//    clearStageList();

    loadFullStagesList();
    loadMasterNodeBase();
    loadStageList();
    loadCurrentRegistration();

    updateModel();

    if(getIsRegistrationNode())
    {
        m_isNeedStartRegistration = true;
    }

    connect(m_modulesCtrl, &DapModulesController::initDone, [this] ()
        {
            qDebug() << "[DapModuleMasterNode] initDone";
            updateStakeNode();
        });
}

void DapModuleMasterNode::cleareMasterNodeData()
{
    m_currentStartMaster.clear();
    m_masterNodes.clear();
    m_startStage.clear();
    clearMasterNodeBase();
    clearCurrentRegistration();
    clearStageList();
}

void DapModuleMasterNode::updateStakeNode()
{
    if(m_updateStakeData)
    {
        return;
    }
    m_updateStakeData = new DapUpdateStakeData(s_serviceCtrl);
    setStageCallback(m_updateStakeData);
    connect(m_updateStakeData, &DapAbstractMasterNodeCommand::finished, this, [this]
    {
        delete m_updateStakeData;
        m_updateStakeData = nullptr;

    });
    m_updateStakeData->tryUpdateStakeData(m_masterNodes);
}

void DapModuleMasterNode::setStageCallback(DapAbstractMasterNodeCommand* stage)
{
    stage->setStageComplatedCallback([this](){ stageComplated(); });
    stage->setNewDataCallback([this](const QString& key, const QVariant& data){
        m_currentStartMaster.insert(key, data);
        QString network = m_currentStartMaster.value(MasterNode::NETWORK_KEY).toString();
        updateModelByNetwork(network);
        saveCurrentRegistration();
    });
    stage->setStopCreationCallback([this](int code, const QString& message){ tryStopCreationMasterNode(code, message); });
    stage->setUpdateDataCallback([this](const QString& network, const QString& paramName, const QVariant& value){
        if(m_masterNodes.contains(network))
        {
            m_masterNodes[network][paramName] = value;
            updateModelByNetwork(network);
        }
    });
    stage->setSaveDataCallback([this]{
        saveMasterNodeBase();
    });
}

void DapModuleMasterNode::updateModel()
{
    QStringList netList = s_serviceCtrl->getDataManager()->getNetworkList();

    m_masterNodeModel->removeItemsByCondition([&netList](const MasterNodeItem& item)
                                              {
                                                  return !netList.contains(item.network) && !item.isRegNode && !item.isMaster;
                                              });

    QHash<QString, MasterNodeItem> existingItemsByNetwork;
    const auto& currentItems = m_masterNodeModel->getItems();
    for (const auto& item : currentItems)
    {
        existingItemsByNetwork[item.network] = item;
    }

    QList<MasterNodeItem> newItemsList;

    for (const QString& network : netList)
    {
        if (existingItemsByNetwork.contains(network))
        {
            newItemsList.append(existingItemsByNetwork[network]);
        }
        else
        {
            MasterNodeItem newItem = getNewItem(network);
            newItemsList.append(newItem);
        }
    }
    if(!newItemsList.isEmpty())
    {
        m_masterNodeModel->setItems(newItemsList);
    }
}

void DapModuleMasterNode::updateModelByNetwork(const QString& network)
{
    MasterNodeItem newItem = getNewItem(network);
    
    int existingIndex = getIndexByNetwork(network);
    
    if (existingIndex >= 0)
    {
        m_masterNodeModel->set(existingIndex, newItem);
    }
    else
    {
        m_masterNodeModel->add(newItem);
    }
}

void DapModuleMasterNode::updateItemCurrentModel(const QString &item, const QString &value)
{

}

MasterNodeItem DapModuleMasterNode::getNewItem(const QString &network)
{
    MasterNodeItem resultItem;
    resultItem.network = network;
    
    QVariantMap paramsNode;

    if(m_masterNodes.contains(network))
    {
        paramsNode = m_masterNodes[network];
        resultItem.isMaster = true;
    }
    else if(QString startNetworkName = m_currentStartMaster.value(MasterNode::NETWORK_KEY).toString(); startNetworkName == network)
    {
        resultItem.isRegNode = true;
        paramsNode = m_currentStartMaster;
    }

    if(!paramsNode.isEmpty())
    {    
        resultItem.publicKey = paramsNode.value(MasterNode::CERT_HASH_KEY).toString();
        resultItem.nodeAddress = paramsNode.value(MasterNode::NODE_ADDR_KEY).toString();
        resultItem.nodeIP = paramsNode.value(MasterNode::NODE_IP_KEY).toString();
        resultItem.nodePort = paramsNode.value(MasterNode::PORT_KEY).toString();
        resultItem.stakeAmount = paramsNode.value(MasterNode::STAKE_VALUE_KEY).toString() + " " + paramsNode.value(MasterNode::STAKE_TOKEN_KEY).toString();
        resultItem.stakeHash = paramsNode.value(MasterNode::STAKE_HASH_KEY).toString();
        resultItem.walletName = paramsNode.value(MasterNode::WALLET_NAME_KEY).toString();
        resultItem.walletAddr = paramsNode.value(MasterNode::WALLET_ADDR_KEY).toString();
    }
    return std::move(resultItem);
}

int DapModuleMasterNode::getIndexByNetwork(const QString &network)
{
    const auto& itemList = m_masterNodeModel->getItems();
    int result = -1;
    for(int i = 0; i < itemList.size(); i++)
    {
        if(itemList.at(i).network == network)
        {
            result = i;
            break;
        }
    }
    return result;
}

QString DapModuleMasterNode::getNetworkByIndex(int index)
{
    int size = m_masterNodeModel->size();
    if(index < size)
    {
        const auto& itemList = m_masterNodeModel->getItems();
        return itemList.at(index).network;
    }
    return QString();
}

bool DapModuleMasterNode::checkTokenName() const
{
    return !m_currentNetwork.isEmpty() && m_tokens.contains(m_currentNetwork);
}

QString DapModuleMasterNode::stakeTokenName() const
{
    return checkTokenName() ? m_tokens[m_currentNetwork].first : "-";
}

QString DapModuleMasterNode::mainTokenName() const
{
    return checkTokenName() ? m_tokens[m_currentNetwork].second : "-";
}

void DapModuleMasterNode::setCurrentNetwork(const QString& networkName)
{
    if(m_currentNetwork == networkName)
    {
        return;
    }
    m_currentNetwork = networkName;
    emit currentNetworkChanged();
    emit masterNodeChanged();
}

QString DapModuleMasterNode::currentWalletName() const
{
    if(m_currentIndexModel == -1 || m_masterNodeModel->size() >= m_currentIndexModel)
    {
        return QString();
    }
    const auto& itemList = m_masterNodeModel->getItems();
    QString walletName = itemList.at(m_currentIndexModel).walletName;

    return walletName;
}

int DapModuleMasterNode::startMasterNode(const QVariantMap& value)
{
    /// request code
    /// 0 - OK
    /// 1 - the previous wizard has not been created yet
    /// 2 - The certificate name is not specified correctly
    /// 3 - The certificate name is not appropriate.
    /// 4 - The wallet name is not specified.
    /// 5 - This wallet name was not found in the list of wallets.
    /// 6 - You need to unlock your wallet.
    /// 7 - The wallet must belong to the node.

    QString certName = value[MasterNode::CERT_NAME_KEY].toString();

    if(!certName.toLower().contains(QString(m_currentNetwork + '.').toLower()))
    {
        return 2;
    }
    certName.remove(QString(m_currentNetwork + '.'));
    certName = certName.trimmed();
    if(certName.isEmpty())
    {
        return 2;
    }

    bool isUploadCert = value[MasterNode::CERT_LOGIC_KEY].toString() == "uploadCertificate";
    if(isUploadCert)
    {
        if(m_certPath.isEmpty())
        {
            return 3;
        }
    }

    auto& walletsInfo = s_serviceCtrl->getDataManager()->getWalletManager()->getWalletsInfo();
    QString walletName = value[MasterNode::WALLET_NAME_KEY].toString();
    if(walletName.isEmpty())
    {
        return 4;
    }

    if(!walletsInfo.contains(walletName))
    {
        return 5;
    }

    if(walletsInfo.value(walletName).status == Dap::WalletStatus::NON_ACTIVE_KEY)
    {
        return 6;
    }

    if(!walletsInfo.value(walletName).isNodeWallet)
    {
        return 7;
    }

    bool isExistCert = value[MasterNode::CERT_LOGIC_KEY].toString() == "existingCertificate";
    if(isExistCert)
    {
        m_certPath = value[MasterNode::CERT_PATH_KEY].toString();
    }

    m_currentStartMaster = value;
    if(isUploadCert)
    {
        m_currentStartMaster.insert(MasterNode::CERT_PATH_KEY, m_certPath);
    }

    // TODO: if you need to make a fake dashboard for testing.
    // createDemoNode();

    // return 0;

    m_errorStage = -1;
    m_errorCode = -1;
    m_startStage = PATTERN_STAGE;
    setFullStageList(m_startStage);
    saveFullStagesList();
    updateModelByNetwork(m_currentNetwork);
    emit registrationNodeChanged();
    saveCurrentRegistration();
    saveStageList();

    createMasterNode();
    return 0;
}

void DapModuleMasterNode::createMasterNode()
{
    if(m_startStage.isEmpty())
    {
        return;
    }

    auto stage = m_startStage.first().first;
    qInfo() << "[Master node] Start stage: " << launchStageString(stage);

    switch(stage)
    {
    case LaunchStage::CHECK_PUBLIC_KEY:
    {
        QString logic = m_currentStartMaster[MasterNode::CERT_LOGIC_KEY].toString();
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
            tryGetInfoCertificate(m_currentStartMaster[MasterNode::CERT_PATH_KEY].toString(), "user");
        }
    }
    break;
    case LaunchStage::UPDATE_CONFIG:
        m_updateConfig->updateConfigForRegistration(m_currentStartMaster);
        break;
    case LaunchStage::RESTARTING_NODE:
        tryRestartNode();
        break;
    case LaunchStage::ADDINNG_NODE_DATA:
        addNode();
        break;
    case LaunchStage::SENDING_STAKE:
    {
        if(m_currentStartMaster.contains(MasterNode::QUEUE_HASH_KEY))
        {
            m_stakeDelegate->tryCheckStakeDelegate(m_currentStartMaster);
        }
        else
        {
            m_stakeDelegate->stakeDelegate(m_currentStartMaster);
        }
    }
        break;
    case LaunchStage::SEND_FORM:
        m_waitingPermission->startWaitingPermission(m_currentStartMaster);
        break;
    case LaunchStage::ORDER_VALIDATOR:
        createStakeOrder();
        break;
    case LaunchStage::BACK_STAKE:
        m_srvStakeInvalidate->stakeInvalidate(m_currentStartMaster);
        break;
    case LaunchStage::ORDER_REMOVE:
        // createStakeOrder();
        break;
    case LaunchStage::BACK_CONFIG:
        m_updateConfig->updateConfigForCancel(m_currentStartMaster, m_masterNodes);
        break;
    case LaunchStage::NODE_REMOVE:
        m_nodeDelStage->tryDeleteNode(m_currentStartMaster);
        break;
    default:
        break;
    }
}

int DapModuleMasterNode::creationStage() const
{
    if(m_startStage.isEmpty())
    {
        return -1;
    }
    return static_cast<int>(m_startStage.first().first);
}

void DapModuleMasterNode::saveStageList()
{
    QVariantList stageList;
    QVariantList indexList;
    for (const auto &stage : std::as_const(m_startStage))
    {
        stageList.append(static_cast<int>(stage.first));
        indexList.append(static_cast<int>(stage.second));
    }
    ConfigDataManger().getSettings()->setValue("startStageNode", QVariant::fromValue(stageList));
    ConfigDataManger().getSettings()->setValue("startIndexNode", QVariant::fromValue(indexList));

    qDebug() << "[DapModuleMasterNode] save start stages" <<ConfigDataManger().getSettings()->allKeys();
    qDebug() << "[DapModuleMasterNode] save start stages" <<ConfigDataManger().getSettings()->value("startStageNode").value<QList<int>>();

    ConfigDataManger().getSettings()->setValue("errorStageMasterNode", QVariant::fromValue(m_errorStage));
    ConfigDataManger().getSettings()->setValue("errorMessageMasterNode", QVariant::fromValue(m_errorCode));
}

void DapModuleMasterNode::saveFullStagesList()
{
    QVariantList stageList;
    QVariantList indexList;
    for (const auto &stage : std::as_const(m_currentFullStages))
    {
        stageList.append(static_cast<int>(stage.first));
        indexList.append(static_cast<int>(stage.second));
    }
    ConfigDataManger().getSettings()->setValue("currentFullStagesStageNode", QVariant::fromValue(stageList));
    ConfigDataManger().getSettings()->setValue("currentFullStagesIndexNode", QVariant::fromValue(indexList));

    qDebug() << "[DapModuleMasterNode] save fullStages" << ConfigDataManger().getSettings()->allKeys();
    qDebug() << "[DapModuleMasterNode] save fullStages" << ConfigDataManger().getSettings()->value("currentFullStagesStageNode").value<QList<int>>();
}

void DapModuleMasterNode::loadFullStagesList()
{
    QList<QPair<LaunchStage, int>> resultList;
    qDebug() << "[DapModuleMasterNode] load fullStages" << ConfigDataManger().getSettings()->value("currentFullStagesStageNode").value<QList<int>>();
    qDebug() << "[DapModuleMasterNode] load fullStages" << ConfigDataManger().getSettings()->value("currentFullStagesIndexNode").value<QList<int>>();
    QVariantList stageList = ConfigDataManger().getSettings()->value("currentFullStagesStageNode").toList();
    QVariantList indexList = ConfigDataManger().getSettings()->value("currentFullStagesIndexNode").toList();

    if(stageList.isEmpty() || stageList.size() != indexList.size())
    {
        return;
    }
    for (int i = 0; i < stageList.size(); i++)
    {
        if(!stageList[i].isValid() || !indexList[i].isValid())
        {
            continue;
        }
        resultList.append({static_cast<LaunchStage>(stageList[i].toInt()), indexList[i].toInt()});
    }

    setFullStageList(resultList);
}

void DapModuleMasterNode::clearFullStagesList()
{
    ConfigDataManger().getSettings()->remove("currentFullStagesStageNode");
    ConfigDataManger().getSettings()->remove("currentFullStagesIndexNode");
}

void DapModuleMasterNode::stageComplated()
{
    if(!m_startStage.isEmpty())
    {
        m_startStage.removeFirst();
        saveStageList();
    }
    else
    {
        qWarning() << "Unexpectedly, the stage stack is empty";
        return;
    }

    createMasterNode();

    if(m_startStage.isEmpty())
    {
        if(m_currentStartMaster.contains(MasterNode::MASTER_NODE_TO_CENCEL_KEY))
        {
            cenceledRegistration();
        }
        else
        {
            finishRegistration();
            emit masterNodeCreated();
        }
    }
    else
    {
        emit creationStageChanged();
    }
}

void DapModuleMasterNode::loadStageList()
{
    m_errorStage = ConfigDataManger().getSettings()->value("errorStageMasterNode").value<int>();
    m_errorCode = ConfigDataManger().getSettings()->value("errorMessageMasterNode").value<int>();

    QList<QPair<LaunchStage, int>> resultList;
    QVariantList stageList = ConfigDataManger().getSettings()->value("startStageNode").toList();//value<QList<int>>();
    QVariantList indexList = ConfigDataManger().getSettings()->value("startIndexNode").toList();// value<QList<int>>();
    if(stageList.size() != indexList.size())
    {
        return;
    }
    for (int i = 0; i < stageList.size(); i++)
    {
        resultList.append({static_cast<LaunchStage>(stageList[i].toInt()), indexList[i].toInt()});
    }

    qDebug() << "[Master node] [loadStageList] stage size: " << resultList.size();
    if(resultList.size())
    {
        qDebug() << "[Master node] [loadStageList] first stage " << launchStageString(resultList.first().first);
    }

    m_startStage = resultList;
}

void DapModuleMasterNode::clearStageList()
{
    ConfigDataManger().getSettings()->remove("startStageNode");
    ConfigDataManger().getSettings()->remove("startIndexNode");
    ConfigDataManger().getSettings()->remove("errorStageMasterNode");
}

void DapModuleMasterNode::saveCurrentRegistration()
{
    ConfigDataManger().getSettings()->setValue("currentStartMaster", QVariant::fromValue(m_currentStartMaster));
}

void DapModuleMasterNode::loadCurrentRegistration()
{
    m_currentStartMaster = ConfigDataManger().getSettings()->value("currentStartMaster").toMap();
}

void DapModuleMasterNode::clearCurrentRegistration()
{
    ConfigDataManger().getSettings()->remove("currentStartMaster");
}

void DapModuleMasterNode::saveMasterNodeBase()
{
    auto configManager = ConfigDataManger();
    auto* settings = configManager.getSettings();
    settings->beginGroup("masterNodes");

    for (auto it = m_masterNodes.constBegin(); it != m_masterNodes.constEnd(); ++it) {
        const QString& key = it.key();
        const QVariantMap& valueMap = it.value();

        settings->beginGroup(key);
        for (auto vIt = valueMap.constBegin(); vIt != valueMap.constEnd(); ++vIt) {
            settings->setValue(vIt.key(), vIt.value());
        }
        settings->endGroup();
    }

    settings->endGroup();
}

void DapModuleMasterNode::loadMasterNodeBase()
{
    QMap<QString, QVariantMap> nodes;
    auto configManager = ConfigDataManger();
    auto* settings = configManager.getSettings();
    settings->beginGroup("masterNodes");

    QStringList groups = settings->childGroups();
    for (const QString& group : std::as_const(groups)) {
        settings->beginGroup(group);

        QVariantMap valueMap;
        QStringList keys = settings->allKeys();
        for (const QString& key : std::as_const(keys)) {
            valueMap.insert(key, settings->value(key));
        }

        nodes.insert(group, valueMap);
        settings->endGroup();
    }

    settings->endGroup();

    m_masterNodes = std::move(nodes);
    if(!m_masterNodes.isEmpty())
    {
        qDebug() << "[Master node] load master node. There are configured master nodes. Networks: " << m_masterNodes.keys();
    }
}

void DapModuleMasterNode::clearMasterNodeBase()
{
    ConfigDataManger().getSettings()->remove("masterNodes");
}

void DapModuleMasterNode::removeNetworkFromStorage(const QString& network)
{
    if (network.isEmpty())
    {
        qWarning() << "[DapModuleMasterNode] Cannot remove network from storage: network name is empty";
        return;
    }

    auto configManager = ConfigDataManger();
    auto* settings = configManager.getSettings();
    
    // Remove the specific network group from settings
    settings->beginGroup("masterNodes");
    settings->remove(network);
    settings->endGroup();
    
    qInfo() << "[DapModuleMasterNode] Removed network" << network << "from storage";
}

void DapModuleMasterNode::createCertificate()
{
    if(!m_currentStartMaster.contains(MasterNode::CERT_NAME_KEY) || !m_currentStartMaster.contains(MasterNode::CERT_SIGN_KEY))
    {
        qWarning() << "[DapModuleMasterNode] There is no certificate name or signature.";
        tryStopCreationMasterNode(0, "There is no certificate name or signature.");
        return;
    }
    qInfo() << "[DapModuleMasterNode] [Creating a master node] A " << m_currentStartMaster[MasterNode::CERT_NAME_KEY].toString() << " certificate is being created";
    QVariantMap request = {{Dap::KeysParam::CERT_NAME, m_currentStartMaster[MasterNode::CERT_NAME_KEY].toString()}
                           ,{Dap::KeysParam::SIGN_CERT, m_currentStartMaster[MasterNode::CERT_SIGN_KEY].toString()}
                           ,{Dap::KeysParam::CATEGORY_CERT, Dap::CategoryCert::PUBLIC}};

    DapTaskRunner::run("CreateCertificateCommand", request, this, &DapModuleMasterNode::respondCreateCertificate);
}

void DapModuleMasterNode::getHashCertificate(const QString& certName)
{
    QVariantMap request = {{Dap::KeysParam::CERT_NAME, m_currentStartMaster[MasterNode::CERT_NAME_KEY].toString()}};

    DapTaskRunner::run("PkeyShowCommand", request, this, &DapModuleMasterNode::respondPkeyShow);
}

void DapModuleMasterNode::addNode()
{
    QString nodeMade = Dap::NodeMode::LOCAL_MODE;
    QVariantMap request = {{Dap::KeysParam::NODE_MODE_KEY, nodeMade}
                           ,{Dap::KeysParam::NETWORK_NAME, m_currentStartMaster[MasterNode::NETWORK_KEY].toString()}
                           ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    DapTaskRunner::run("DapAddNodeCommand", request, this, &DapModuleMasterNode::addedNode);
}

void DapModuleMasterNode::createStakeOrder()
{
    if(!m_currentStartMaster.contains(MasterNode::FEE_KEY))
    {
        tryStopCreationMasterNode(7, "The value of the desired commission was not found.");
        return;
    }
    Dap::Coin feeCoin(m_currentStartMaster[MasterNode::FEE_KEY].toString());
    QString feeDatoshi = feeCoin.toDatoshiString();
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, m_currentStartMaster[MasterNode::NETWORK_KEY].toString()}
                            ,{Dap::KeysParam::FEE, feeDatoshi}
                            ,{Dap::KeysParam::CERT_NAME, m_currentStartMaster[MasterNode::CERT_NAME_KEY].toString()}
                            ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    DapTaskRunner::run("DapCreateStakeOrder", request, this, &DapModuleMasterNode::respondCreatedStakeOrder);
}

void DapModuleMasterNode::createStakeOrderForMasterNode(const QString& fee, const QString& certName)
{
    Dap::Coin feeCoin(fee);
    QString feeDatoshi = feeCoin.toDatoshiString();
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, m_currentNetwork}
                            ,{Dap::KeysParam::FEE, feeDatoshi}
                            ,{Dap::KeysParam::CERT_NAME, certName}
                            ,{Dap::KeysParam::FROM, MasterNode::MASTER_NODE_KEY}
                            ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    DapTaskRunner::run("DapCreateStakeOrder", request, this, &DapModuleMasterNode::respondCreatedStakeOrder);
}

void DapModuleMasterNode::getInfoNode()
{
    if(!m_isNetworkStatusRequest)
    {
        m_isNetworkStatusRequest = true;
        QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, m_currentStartMaster[MasterNode::NETWORK_KEY].toString()}
                           ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

        DapTaskRunner::run("DapGetNetworkStatusCommand", request, this, &DapModuleMasterNode::respondNetworkStatus);
    }
}

void DapModuleMasterNode::getNodeLIst()
{
    if(!m_isNodeListRequest)
    {
        m_isNodeListRequest = true;
        QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::LOCAL ? Dap::NodeMode::LOCAL_MODE : Dap::NodeMode::REMOTE_MODE;
        QVariantMap request = {{Dap::KeysParam::NODE_MODE_KEY, nodeMode}
                           ,{Dap::KeysParam::NETWORK_NAME, m_currentStartMaster[MasterNode::NETWORK_KEY].toString()}
                           ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

        DapTaskRunner::run("DapNodeListCommand", request, this, &DapModuleMasterNode::respondNodeListCommand);
    }
}

void DapModuleMasterNode::getInfoCertificate()
{
    QVariantMap request;

    DapTaskRunner::run("GetCertificateListCommand", request, this, &DapModuleMasterNode::respondGetCertificateList);
}

void DapModuleMasterNode::moveCertificate(const QString& path)
{
    if(path.isEmpty())
    {
        QVariantMap request = {{Dap::KeysParam::CERT_NAME, m_currentStartMaster[MasterNode::CERT_NAME_KEY].toString()}
                               ,{Dap::KeysParam::PATH_CERT, m_currentStartMaster[MasterNode::CERT_PATH_KEY].toString()}};
        DapTaskRunner::run("CopyCertificateCommand", request, this, &DapModuleMasterNode::respondMoveCertificate);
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
            DapTaskRunner::run("CopyCertificateCommand", request, this, &DapModuleMasterNode::respondMoveCertificate);
        }
        else
        {
            qDebug() << "[DapModuleMasterNode] [moveCertificate] The path to the certificate is specified incorrectly.";
            emit certMovedSignal(0);
        }
    }
}

void DapModuleMasterNode::moveWallet(const QString& path)
{
    auto wallet = parsePath(path, false);
    if(!wallet.first.isEmpty() && !wallet.second.isEmpty())
    {
        qDebug() << "[DapModuleMasterNode] [moveWallet] We are trying to move the wallet.";
        m_walletMovedKeyRequest = true;
        QVariantMap request = {{Dap::KeysParam::WALLET_NAME, wallet.first}
                               ,{Dap::KeysParam::PATH_WALLETS_FROM, wallet.second}
                               ,{Dap::KeysParam::PATH_WALLETS_TO, Dap::WalletDefines::WalletStorage::WALLET_PATH}};
        DapTaskRunner::run("DapMoveWalletCommand", request, this, &DapModuleMasterNode::respondMoveWalletCommand);
    }
    else
    {
        qDebug() << "[DapModuleMasterNode] [moveWallet] The path to the wallet is specified incorrectly.";
        emit walletMovedSignal(0);
    }
}

void DapModuleMasterNode::dumpCertificate(const QString& type)
{
    QVariantMap request = {{Dap::KeysParam::CERT_NAME, m_certName}
                           ,{Dap::KeysParam::PATH_CERT, m_certPath}
                           ,{Dap::KeysParam::CATEGORY_CERT, type}};

    DapTaskRunner::run("DumpCertificateCommand", request, this, &DapModuleMasterNode::respondDumpCertificate);
}

bool DapModuleMasterNode::tryGetInfoCertificate(const QString& filePath, const QString& type)
{
    auto cert = parsePath(filePath);
    setCertName(cert.first);
    m_certPath = cert.second;
    dumpCertificate(type);
    return true;
}

void DapModuleMasterNode::clearCertificate()
{
    setCertName("-");
    setSignature("-");
}

void DapModuleMasterNode::tryRestartNode()
{
    QVariantMap request = {{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    DapTaskRunner::run("DapNodeRestart", request);
}

void DapModuleMasterNode::respondCreatedStakeOrder(const QVariant &rcvData)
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
        qWarning() << "[DapModuleMasterNode] [respondCreatedStakeOrder] Problems getting data from the team.";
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
        qInfo() << "-------A commission payment order has been created.-----";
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

// Individual certificate command slots - separated logic from old respondCreateCertificate

void DapModuleMasterNode::respondGetCertificateList(const QVariant &rcvData)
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

void DapModuleMasterNode::respondCreateCertificate(const QVariant &rcvData)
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

    // Original logic for command == 2 (CreateCertificate)
    if(m_startStage.isEmpty() || m_startStage.first().first != LaunchStage::CHECK_PUBLIC_KEY)
    {
        return;
    }

    if(!checkStatus())
    {
        tryStopCreationMasterNode(11, "Couldn't create a certificate.");
        return;
    }

    if(data.contains("completeBaseName") && data["completeBaseName"].toString() == m_currentStartMaster[MasterNode::CERT_NAME_KEY].toString())
    {
        getHashCertificate(m_currentStartMaster[MasterNode::CERT_NAME_KEY].toString());
        return;
    }
}

void DapModuleMasterNode::respondDumpCertificate(const QVariant &rcvData)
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
    if(m_currentStartMaster.contains(MasterNode::CERT_LOGIC_KEY))
    {
        isExistCert = m_currentStartMaster[MasterNode::CERT_LOGIC_KEY].toString() == "existingCertificate";
    };

    QString name;
    if(data.contains("name"))
    {
        name = data["name"].toString();
    }
    if(!name.isEmpty() && name == m_certName && data.contains("signature"))
    {
        setSignature(data["signature"].toString());

        if(isExistCert)
        {
            m_currentStartMaster[MasterNode::CERT_SIGN_KEY] = data["signature"].toString();
            getHashCertificate(m_currentStartMaster[MasterNode::CERT_NAME_KEY].toString());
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

void DapModuleMasterNode::respondPkeyShow(const QVariant &rcvData)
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

    // Original logic for command == 10 (PkeyShow)
    if(m_startStage.isEmpty() || m_startStage.first().first != LaunchStage::CHECK_PUBLIC_KEY)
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
        m_currentStartMaster.insert(MasterNode::CERT_HASH_KEY, hash);
        QString network = m_currentStartMaster.value(MasterNode::NETWORK_KEY).toString();
        updateModelByNetwork(network);
        saveCurrentRegistration();
        stageComplated();
        return;
    }
}

void DapModuleMasterNode::respondMoveCertificate(const QVariant &rcvData)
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

    // Original logic for command == 11 (MoveCertificate)
    if(m_certMovedKeyRequest)
    {
        m_certMovedKeyRequest = false;
        emit certMovedSignal(checkStatus());
        return;
    }

    if(m_startStage.isEmpty() || m_startStage.first().first != LaunchStage::CHECK_PUBLIC_KEY)
    {
        return;
    }

    if(!checkStatus())
    {
        tryStopCreationMasterNode(13, "couldn't copy the file.");
        return;
    }

    if(data.contains("fileName") && data["fileName"].toString() == m_currentStartMaster[MasterNode::CERT_NAME_KEY].toString())
    {
        getHashCertificate(m_currentStartMaster[MasterNode::CERT_NAME_KEY].toString());
        return;
    }
}

void DapModuleMasterNode::addedNode(const QVariant &rcvData)
{
    QJsonDocument document = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject resultObject = document.object();

    if(resultObject.contains(Dap::JsonKeys::RESULT_KEY))
    {
        QString result = resultObject.value(Dap::JsonKeys::RESULT_KEY).toString();
        if(result == "successfully")
        {
            qInfo() << "----The node has been added.-----";
            getInfoNode();
            return;
        }
    }
    tryStopCreationMasterNode(17, "I couldn't add a node.");
}

void DapModuleMasterNode::respondNetworkStatus(const QVariant &rcvData)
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
            qWarning() << "The data of the net info team has changed" << replyObj;
            return;
        }

        QString network = replyObj["name"].toString();
        if(network == m_currentStartMaster[MasterNode::NETWORK_KEY].toString())
        {
            qInfo() << "-----The address of the node was received.------";
            m_currentStartMaster.insert(MasterNode::NODE_ADDR_KEY, replyObj[MasterNode::NODE_ADDR_KEY].toString());
            QString network = m_currentStartMaster.value(MasterNode::NETWORK_KEY).toString();
            updateModelByNetwork(network);
            saveCurrentRegistration();
            m_isNetworkStatusRequest = false;
            getNodeLIst();
            return;
        }
        qWarning() << "[DapModuleMasterNode] [respondNetworkStatus] An unexpected situation has occurred and the node address has not been received.";
        tryStopCreationMasterNode( 14, "Other problems.");
    }
}

void DapModuleMasterNode::respondNodeListCommand(const QVariant &rcvData)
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
            qInfo() << "The list of nodes has not been received. Message:" << error;
            tryStopCreationMasterNode(15, "The list of nodes has not been received.");
            return;
        }

        auto resultArr = replyObj["result"].toArray();
        auto addr = m_currentStartMaster[MasterNode::NODE_ADDR_KEY].toString();
        for(const auto& itemValue: std::as_const(resultArr))
        {
            QJsonObject item = itemValue.toObject();
            if(item.contains("node address") && item["node address"].toString() == addr)
            {
                m_currentStartMaster.insert(MasterNode::NODE_ADDED_KEY, true);
                stageComplated();
                return;
            }
        }
        tryStopCreationMasterNode(16, "Your node was not found in the list.");
     }
}

void DapModuleMasterNode::networkListUpdateSlot()
{
    updateModel();

    if(m_currentNetwork.isEmpty())
    {
        QString network;
        if(!m_currentStartMaster.isEmpty())
        {
            network = m_currentStartMaster.value(MasterNode::NETWORK_KEY).toString();
        }
        if(network.isEmpty())
        {
            if(!m_masterNodes.isEmpty())
            {
                network = m_masterNodes.first().value(MasterNode::NETWORK_KEY).toString();
            }
        }
        if(network.isEmpty())
        {
            if(!m_masterNodeModel->isEmpty())
            {
                network = getNetworkByIndex(0);
            }
        }
        int currentIndex = getIndexByNetwork(network);
        setCurrentNetwork(network);
        setCurrentIndexModel(currentIndex);
    }
    else
    {
        int currentIndex = getIndexByNetwork(m_currentNetwork);
        if( currentIndex == -1)
        {
            if(!m_masterNodeModel->isEmpty())
            {
                QString network = getNetworkByIndex(0);
                setCurrentNetwork(network);
            }
        }
        else
        {
            if(currentIndex != m_currentIndexModel)
            {
                setCurrentIndexModel(currentIndex);
            }
        }
    }
}

void DapModuleMasterNode::tryStopCreationMasterNode(int code, const QString& message)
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
    qDebug() << "[DapModuleMasterNode] The node registration operation was interrupted. " << message;

    if(!m_startStage.isEmpty())
    {
        m_errorStage = m_startStage.first().second;
        m_errorCode = code;
        saveStageList();

        emit errorCreation(code);
    }
}

void DapModuleMasterNode::workNodeChanged()
{
    if(m_startStage.isEmpty())
    {
        return;
    }

    bool isNodeWork = m_modulesCtrl->isNodeWorking();

    if(isNodeWork && m_startStage.first().first == LaunchStage::RESTARTING_NODE)
    {
        stageComplated();
    }
    else if(isNodeWork && m_errorStage == -1 &&
               m_isNeedStartRegistration && m_startStage.first().first != LaunchStage::RESTARTING_NODE)
    {
        m_isNeedStartRegistration = false;
        createMasterNode();
    }
}

void DapModuleMasterNode::respondMoveWalletCommand(const QVariant &rcvData)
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
            qInfo() << "There were problems when transferring the wallet.";
        }
        else if(replyObj.contains("result"))
        {
            emit walletMovedSignal(1);
            qInfo() << "It was possible to transfer the wallet.";
        }
    }
}

QString DapModuleMasterNode::getMasterNodeDataByNetwork(const QString& network, const QString& key)
{
    if(m_masterNodes.contains(network))
    {
        if(m_masterNodes[network].contains(key))
        {
            return m_masterNodes[network][key].toString();
        }
    }
    return {};
}

void DapModuleMasterNode::setCertName(const QString& name)
{
    m_certName = name;
    emit certNameChanged();
}

void DapModuleMasterNode::setSignature(const QString& signature)
{
    m_signature = signature;
    emit signatureChanged();
}

bool DapModuleMasterNode::isSandingDataStage() const
{
    if(m_startStage.isEmpty())
    {
        return false;
    }
    return m_startStage.first().first == LaunchStage::SEND_FORM;
}

bool DapModuleMasterNode::isMasterNode() const
{
    if(m_currentNetwork.isEmpty())
    {
        return false;
    }
    return m_masterNodes.contains(m_currentNetwork);
}

void DapModuleMasterNode::finishRegistration()
{
    QString network = m_currentStartMaster[MasterNode::NETWORK_KEY].toString();
    if(m_masterNodes.contains(network))
    {
        qWarning() << "For some reason, you have already recorded a master node on this network. network: " << network;
        return;
    }
    m_masterNodes.insert(network, m_currentStartMaster);
    m_currentStartMaster.clear();
    emit currentIndexModelChanged();
    saveMasterNodeBase();

    clearCurrentRegistration();
    clearStageList();
    clearFullStagesList();
    networkListUpdateSlot();
    emit registrationNodeChanged();
    emit currentNetworkChanged();
    qInfo() << "Master Node created!!!!!!!!!!!";
}

void DapModuleMasterNode::cenceledRegistration()
{
    m_startStage.clear();
    m_stakeDelegate->cencelRegistration();
    m_waitingPermission->cencelRegistration();
    m_errorStage = -1;
    m_errorCode = -1;
    m_currentStartMaster.clear();
    clearStageList();
    clearCurrentRegistration();
    clearFullStagesList();
    emit errorCreation();
    emit registrationNodeChanged();
    emit registrationCenceled();
    qInfo() << "Master Node cenceled";
}

void DapModuleMasterNode::createDemoNode()
{
    m_currentStartMaster.insert(MasterNode::CERT_NAME_KEY, "0xB236424A551FDE2170ACACE905582B7772234C029C621A023EC04DC6C22B74C2");
    m_currentStartMaster.insert(MasterNode::STAKE_HASH_KEY, "0xF01C34E60F4BF387EBC07451F988BA07EB8EAAE9B184870A16BF495E53523764");
    m_currentStartMaster.insert(MasterNode::NODE_ADDR_KEY, "8343::1E4B::428B::101A");
    finishRegistration();
}

QString DapModuleMasterNode::getMasterNodeData(const QString& key)
{
    if(m_masterNodes.contains(m_currentNetwork))
    {
        if(m_masterNodes[m_currentNetwork].contains(key))
        {
            return m_masterNodes[m_currentNetwork][key].toString();
        }
        qDebug() << QString("[DapModuleMasterNode][getNodeData] Key %1 was not found. Network: ").arg(key).arg(m_currentNetwork);
        return QString();
    }
    qDebug() << QString("[DapModuleMasterNode][getNodeData] Network %1 is not registered").arg(m_currentNetwork);
    return QString();
}

QPair<QString, QString> DapModuleMasterNode::parsePath(const QString& filePath, bool isCert)
{
    qDebug() << "[DapModuleMasterNode] Selected file: " << filePath;

    QString tmpFilePath = filePath;
#if defined(Q_OS_WIN)
    tmpFilePath.remove("file:///");
#else
    tmpFilePath.remove("file://");
#endif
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
        qDebug() << "[DapModuleMasterNode] unidentified file path";
        return {};
    }
    QString name = match.captured(1);
    return {name, tmpFilePath};
}

QList<int> DapModuleMasterNode::getFullStepsLoader() const
{
    QList<int> result;
    for(const auto& item: m_currentFullStages)
    {
        result.append(item.first);
    }
    return result;
}

bool DapModuleMasterNode::isUploadCertificate()
{
    if(m_currentStartMaster.contains(MasterNode::CERT_LOGIC_KEY))
    {
        return m_currentStartMaster[MasterNode::CERT_LOGIC_KEY].toString() == "uploadCertificate";
    }
    return false;
}

int DapModuleMasterNode::getCurrentStage()
{
    if(m_startStage.isEmpty())
    {
        return 0;
    }
    return static_cast<int>(m_startStage.first().second);
}

void DapModuleMasterNode::cencelRegistration()
{
    if(!m_currentNetwork.isEmpty() && m_masterNodes.contains(m_currentNetwork))
    {
        m_currentStartMaster = m_masterNodes.value(m_currentNetwork);
        m_masterNodes.remove(m_currentNetwork);
        
        removeNetworkFromStorage(m_currentNetwork);
        
        updateModelByNetwork(m_currentNetwork);
        emit currentIndexModelChanged();       
        emit registrationNodeChanged();
        emit currentNetworkChanged();
    }
    if(!m_currentStartMaster.contains(MasterNode::MASTER_NODE_TO_CENCEL_KEY))
    {
        if(!m_startStage.isEmpty())
        {
            qInfo() << "[MasterNode] Cancellation occurs at the stage:" << getStageString(m_startStage.first().first);
        }

        m_currentStartMaster.insert(MasterNode::MASTER_NODE_TO_CENCEL_KEY, true);
        emit isStartRegistrationChanged();
        QList<QPair<LaunchStage, int>> newStages;

        int count = 0;
        if(m_currentStartMaster.contains(MasterNode::ORDER_HASH_KEY))
        {
            newStages.append({LaunchStage::ORDER_REMOVE, count});
            count++;
        }
        if(m_currentStartMaster.contains(MasterNode::NODE_ADDED_KEY))
        {
            newStages.append({LaunchStage::NODE_REMOVE, count});
            count++;
        }

        auto stageIterator = std::find_if(m_startStage.begin(), m_startStage.end(), [](const QPair<LaunchStage, int>& value){
            return LaunchStage::UPDATE_CONFIG == value.first;
        });
        if(stageIterator == m_startStage.end())
        {
            newStages.append({LaunchStage::BACK_CONFIG, count});
            count++;
        }
        if(m_currentStartMaster.contains(MasterNode::STAKE_HASH_KEY))
        {
            newStages.append({LaunchStage::BACK_STAKE, count});
            count++;
        }
        if(!newStages.isEmpty())
        {
            newStages.append({LaunchStage::RESTARTING_NODE, count});
        }
        else
        {
            cenceledRegistration();
            return;
        }

        m_startStage.clear();
        m_startStage = newStages;
        setFullStageList(m_startStage);
        saveFullStagesList();

        m_errorStage = -1;
        m_errorCode = -1;
        emit registrationNodeChanged();
        saveCurrentRegistration();
        saveStageList();

        createMasterNode();
    }
    else
    {
        if(!m_startStage.isEmpty())
        {
            qInfo() << "[MasterNode] Ignoring occurs at the stage:" << getStageString(m_startStage.first().first);
        }
        qInfo() << "[MasterNode] Registration Information: " << m_currentStartMaster;
        stageComplated();
    }

}

void DapModuleMasterNode::continueRegistrationNode()
{
    m_errorStage = -1;
    m_errorCode = -1;
    emit errorCreation();
    createMasterNode();
}

QVariant DapModuleMasterNode::getDataRegistration(const QString& nameData) const
{
    if(m_currentStartMaster.contains(nameData))
    {
        return m_currentStartMaster[nameData];
    }
    return QVariant();
}

QString DapModuleMasterNode::getMasterNodeCertName()
{
    return getMasterNodeData(MasterNode::CERT_NAME_KEY);
}

void DapModuleMasterNode::setFullStageList(const QList<QPair<LaunchStage, int> > &stages)
{
    m_currentFullStages = stages;
    emit fullStageListUpdate();
}

QString DapModuleMasterNode::getStageString(LaunchStage stage) const
{
    QMetaEnum metaEnum = QMetaEnum::fromType<DapModuleMasterNode::LaunchStage>();
    return metaEnum.valueToKey(stage);
}

QString DapModuleMasterNode::launchStageString(LaunchStage value)
{
    const QMetaObject &metaObject = DapModuleMasterNode::staticMetaObject;
    int index = metaObject.indexOfEnumerator("LaunchStage");
    QMetaEnum metaEnum = metaObject.enumerator(index);
    return metaEnum.valueToKey(value);
}
