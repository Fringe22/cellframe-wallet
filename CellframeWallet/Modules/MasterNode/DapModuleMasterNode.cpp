#include "DapModuleMasterNode.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <qqmlcontext.h>
#include "../DapTypes/DapCoin.h"
#include "DataManager/DapDataManager.h"
#include "CellframeNode.h"
#include "handlers/Factory/DapTaskRunner.h"
#include "MasterNodeRegistration/MasterNodeTypes.h"

Q_DECLARE_METATYPE(QList<int>)

DapModuleMasterNode::DapModuleMasterNode(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_modulesCtrl(parent)
    , m_checkNetworkInfo(new DapCheckInfoNode(s_serviceCtrl))
    , m_masterNodeModel(new DapGenericModel<MasterNodeItem>())
    , m_dataMasterNode(new DapMasterNodeDataManager())
    , m_registrationMasterNode(new DapMasterNodeRegistration())
{
    m_registrationMasterNode->setDataManager(m_dataMasterNode);
    
    m_registrationMasterNode->setUpdateModelCallback([this](const QString& network) {
        updateModelByNetwork(network);
    });
    m_registrationMasterNode->setCreateMasterNodeCallback([this]() {
        createMasterNode();
    });
    m_registrationMasterNode->setFinishRegistrationCallback([this]() {
        emit currentIndexModelChanged();
        networkListUpdateSlot();
        emit registrationNodeChanged();
        emit currentNetworkChanged();
    });
    m_registrationMasterNode->setCenceledRegistrationCallback([this]() {
        emit registrationNodeChanged();
        emit registrationCenceled();
    });
    m_registrationMasterNode->setErrorCreationCallback([this](int code) {
        emit errorCreation(code);
    });
    m_registrationMasterNode->setCreationStageChangedCallback([this]() {
        emit creationStageChanged();
    });
    m_registrationMasterNode->setMasterNodeCreatedCallback([this]() {
        emit masterNodeCreated();
    });
    
    connect(m_checkNetworkInfo, &DapCheckInfoNode::finished, this, &DapModuleMasterNode::checkInfoDataSlot);
    connect(s_serviceCtrl->getDataManager(), &DapDataManager::networkListChanged, this, &DapModuleMasterNode::networkListUpdateSlot);

    connect(m_modulesCtrl, &DapModulesController::nodeWorkingChanged, this, &DapModuleMasterNode::workNodeChanged);

    connect(m_registrationMasterNode, &DapMasterNodeRegistration::certMovedSignal, this, &DapModuleMasterNode::certMovedSignal);
    connect(m_registrationMasterNode, &DapMasterNodeRegistration::walletMovedSignal, this, &DapModuleMasterNode::walletMovedSignal);
    connect(m_registrationMasterNode, &DapMasterNodeRegistration::createdStakeOrder, this, &DapModuleMasterNode::createdStakeOrder);

    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("modelMasterNode", m_masterNodeModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("checkInfoNode", m_checkNetworkInfo);

    // Connect model signals to notify QML about data changes
    connect(m_masterNodeModel, &DapGenericModelBase::sigItemChanged, this, &DapModuleMasterNode::masterNodeModelDataChanged);
    connect(m_masterNodeModel, &DapGenericModelBase::sigItemAdded, this, &DapModuleMasterNode::masterNodeModelDataChanged);
    connect(m_masterNodeModel, &DapGenericModelBase::sigItemRemoved, this, &DapModuleMasterNode::masterNodeModelDataChanged);
    connect(m_masterNodeModel, &DapGenericModelBase::sigSizeChanged, this, &DapModuleMasterNode::masterNodeModelDataChanged);

    m_dataMasterNode->loadFullStagesList();
    m_dataMasterNode->loadMasterNodeBase();
    m_dataMasterNode->loadStageList();
    m_dataMasterNode->loadCurrentRegistration();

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

DapModuleMasterNode::~DapModuleMasterNode()
{
    qDebug() << "[DapModuleMasterNode] Destructor called";
    
    delete m_updateStakeData;
    delete m_checkNetworkInfo;

    delete m_masterNodeModel;
    delete m_dataMasterNode;
    delete m_registrationMasterNode;
}

void DapModuleMasterNode::cleareMasterNodeData()
{
    m_dataMasterNode->clearCurrentStartMaster();
    m_dataMasterNode->clearMasterNodes();
    m_dataMasterNode->clearStartStage();
    m_dataMasterNode->clearMasterNodeBase();
    m_dataMasterNode->clearCurrentRegistration();
    m_dataMasterNode->clearStageList();
}

void DapModuleMasterNode::updateStakeNode()
{
    if(m_updateStakeData)
    {
        return;
    }
    m_updateStakeData = new DapUpdateStakeData();
    setStageCallback(m_updateStakeData);
    connect(m_updateStakeData, &DapAbstractMasterNodeCommand::finished, this, [this]
            {
                delete m_updateStakeData;
                m_updateStakeData = nullptr;

            });
    m_updateStakeData->tryUpdateStakeData(m_dataMasterNode->getMasterNodes());
}

void DapModuleMasterNode::setStageCallback(DapAbstractMasterNodeCommand* stage)
{
    stage->setStageComplatedCallback([this](){ stageComplated(); });
    stage->setNewDataCallback([this](const QString& key, const QVariant& data){
        m_dataMasterNode->setCurrentStartMasterValue(key, data);
        QString network = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString();
        updateModelByNetwork(network);
        m_dataMasterNode->saveCurrentRegistration();
    });
    // stage->setStopCreationCallback([this](int code, const QString& message){ tryStopCreationMasterNode(code, message); });
    // stage->setUpdateDataCallback([this](const QString& network, const QString& paramName, const QVariant& value){
    //     if(m_dataMasterNode->hasMasterNode(network))
    //     {
    //         QVariantMap nodeData = m_dataMasterNode->getMasterNode(network);
    //         nodeData[paramName] = value;
    //         m_dataMasterNode->updateMasterNode(network, nodeData);
    //         updateModelByNetwork(network);
    //     }
    // });
    // stage->setSaveDataCallback([this]{
    //     m_dataMasterNode->saveMasterNodeBase();
    // });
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
    emit masterNodeModelDataChanged();
}

void DapModuleMasterNode::updateItemCurrentModel(const QString &item, const QString &value)
{

}

MasterNodeItem DapModuleMasterNode::getNewItem(const QString &network)
{
    MasterNodeItem resultItem;
    resultItem.network = network;
    
    QVariantMap paramsNode;

    if(m_dataMasterNode->hasMasterNode(network))
    {
        paramsNode = m_dataMasterNode->getMasterNode(network);
        resultItem.isMaster = true;
    }
    else if(QString startNetworkName = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString(); startNetworkName == network)
    {
        resultItem.isRegNode = true;
        paramsNode = m_dataMasterNode->getCurrentStartMaster();
    }

    if(!paramsNode.isEmpty())
    {
        // resultItem.publicKey = paramsNode.value(MasterNode::CERT_HASH_KEY).toString();
        resultItem.nodeAddress = paramsNode.value(MasterNode::NODE_ADDR_KEY).toString();
        resultItem.nodeIP = paramsNode.value(MasterNode::NODE_IP_KEY).toString();
        resultItem.nodePort = paramsNode.value(MasterNode::PORT_KEY).toString();
        resultItem.stakeAmount = paramsNode.value(MasterNode::STAKE_VALUE_KEY).toString() + " " + paramsNode.value(MasterNode::STAKE_TOKEN_KEY).toString();
        resultItem.stakeHash = paramsNode.value(MasterNode::STAKE_HASH_KEY).toString();
        
        // Additional fields for dataNodeUpdate
        resultItem.isActive = paramsNode.value(MasterNode::IS_ACTIVE_KEY).toBool();
        resultItem.pKeyHash = paramsNode.value(MasterNode::PKEY_HASH_KEY).toString();
        resultItem.effectiveValue = paramsNode.value(MasterNode::STAKE_EFFECTIVE_VALUE_KEY).toString();
        resultItem.relatedWeight = paramsNode.value(MasterNode::STAKE_RELATED_WEIGHT_KEY).toString();
        resultItem.sovereignAddr = paramsNode.value(MasterNode::SOVEREIGN_ADDR_KEY).toString();
        resultItem.sovereignTax = paramsNode.value(MasterNode::SOVEREIGN_TAX_KEY).toString();
        resultItem.stakeValue = paramsNode.value(MasterNode::STAKE_VALUE_KEY).toString();
        resultItem.txHash = paramsNode.value(MasterNode::TX_HASH_KEY).toString();
        resultItem.certName = paramsNode.value(MasterNode::CERT_NAME_KEY).toString();
        resultItem.nodeRole = paramsNode.value(MasterNode::NODE_ROLE_KEY).toString();
        resultItem.txSenderAddr = paramsNode.value(MasterNode::TX_SENDER_ADDR_KEY).toString();
        resultItem.txPublicKeyHash = paramsNode.value(MasterNode::TX_PUBLIC_KEY_HASH_KEY).toString();
        resultItem.txCoins = paramsNode.value(MasterNode::TX_COINS_KEY).toString();
        resultItem.srvStakeOrder = paramsNode.value(MasterNode::SRV_STAKE_ORDER_KEY).toString();
        resultItem.blocksCount = paramsNode.value(MasterNode::BLOCKS_COUNT_KEY).toString();
        resultItem.totalBlocks = paramsNode.value(MasterNode::TOTAL_BLOCKS_KEY).toString();
        resultItem.rewardsCoinsTotal = paramsNode.value(MasterNode::REWARDS_COINS_TOTAL_KEY).toString();
        resultItem.txTokenTicker = paramsNode.value(MasterNode::TX_TOKEN_TICKER_KEY).toString();
        resultItem.rewardWalletName = paramsNode.value(MasterNode::REWARD_WALLET_NAME_KEY).toString();
        resultItem.rewardWalletAddress = paramsNode.value(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString();
        resultItem.stakeWalletName = paramsNode.value(MasterNode::STAKE_WALLET_NAME_KEY).toString();
        resultItem.stakeWalletAddress = paramsNode.value(MasterNode::STAKE_WALLET_ADDRESS_KEY).toString();
        resultItem.nativeToken = m_tokens.value(network).second;

        resultItem.networksBlocks = paramsNode.value(MasterNode::BLOCKS_COUNT_KEY).toString();
        resultItem.nodeStatus = paramsNode.value(MasterNode::ACTIVE_KEY).toString() == "true" ? tr("active") : tr("no active");
        resultItem.availabilityOrder = paramsNode.value(MasterNode::SRV_STAKE_ORDER_KEY).toString();
        resultItem.nodePresence = paramsNode.value(MasterNode::NODE_IP_KEY).toString().isEmpty() ? tr("false") : tr("true");
    }
    return std::move(resultItem);
}

void DapModuleMasterNode::dataNodeUpdate(const DapExtendedNetworkInfo &info)
{
    if(!m_dataMasterNode)
    {
        return;
    }

    QString networkName = info.networkName;
    if(networkName.isEmpty())
    {
        qWarning() << "[DapModuleMasterNode][dataNodeUpdate] Network name is empty";
        return;
    }

    // Get existing network data or create new one
    QVariantMap networkData;
    if(m_dataMasterNode->hasMasterNode(networkName))
    {
        networkData = m_dataMasterNode->getMasterNode(networkName);
        qDebug() << QString("[DapModuleMasterNode][dataNodeUpdate] Updating existing network: %1").arg(networkName);
    }
    else
    {
        qDebug() << QString("[DapModuleMasterNode][dataNodeUpdate] Adding new network: %1").arg(networkName);
    }

    // Update basic network information
    networkData[MasterNode::NETWORK_KEY] = networkName;
    networkData[MasterNode::IS_ACTIVE_KEY] = info.isActive;
    networkData[MasterNode::NODE_ADDR_KEY] = info.address;

    // Update all other fields if they are not empty
    auto updateFieldIfNotEmpty = [&](const QString& value, const QString& key) {
        if(!value.isEmpty())
        {
            networkData[key] = value;
        }
    };
    updateFieldIfNotEmpty(info.rewardWalletName, MasterNode::REWARD_WALLET_NAME_KEY);
    updateFieldIfNotEmpty(info.rewardWalletAddress, MasterNode::REWARD_WALLET_ADDRESS_KEY);

    updateFieldIfNotEmpty(info.stakeWalletName, MasterNode::STAKE_WALLET_NAME_KEY);
    updateFieldIfNotEmpty(info.txSenderAddr, MasterNode::STAKE_WALLET_ADDRESS_KEY);

    // Fill REWARD keys from WALLET keys if REWARD keys are empty
    if (networkData.value(MasterNode::REWARD_WALLET_NAME_KEY).toString().isEmpty() && 
        !networkData.value(MasterNode::WALLET_NAME_KEY).toString().isEmpty())
    {
        networkData[MasterNode::REWARD_WALLET_NAME_KEY] = networkData.value(MasterNode::WALLET_NAME_KEY);
        qDebug() << "[DapModuleMasterNode] dataNodeUpdate: filled rewardWalletName from walletName for network" << networkName;
    }
    
    if (networkData.value(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString().isEmpty() && 
        !networkData.value(MasterNode::WALLET_ADDR_KEY).toString().isEmpty())
    {
        networkData[MasterNode::REWARD_WALLET_ADDRESS_KEY] = networkData.value(MasterNode::WALLET_ADDR_KEY);
        qDebug() << "[DapModuleMasterNode] dataNodeUpdate: filled rewardWalletAddress from walletAddress for network" << networkName;
    }
    
    // Fill PKEY_HASH from CERT_HASH if PKEY_HASH is empty
    if (networkData.value(MasterNode::PKEY_HASH_KEY).toString().isEmpty() && 
        !networkData.value(MasterNode::CERT_HASH_KEY).toString().isEmpty())
    {
        networkData[MasterNode::PKEY_HASH_KEY] = networkData.value(MasterNode::CERT_HASH_KEY);
        qDebug() << "[DapModuleMasterNode] dataNodeUpdate: filled pkeyHash from certHash for network" << networkName;
    }

    updateFieldIfNotEmpty(info.pKeyHash, MasterNode::PKEY_HASH_KEY);
    updateFieldIfNotEmpty(info.effectiveValue, MasterNode::STAKE_EFFECTIVE_VALUE_KEY);
    updateFieldIfNotEmpty(info.relatedWeight, MasterNode::STAKE_RELATED_WEIGHT_KEY);
    updateFieldIfNotEmpty(info.sovereignAddr, MasterNode::SOVEREIGN_ADDR_KEY);
    updateFieldIfNotEmpty(info.sovereignTax, MasterNode::SOVEREIGN_TAX_KEY);
    updateFieldIfNotEmpty(info.stakeValue, MasterNode::STAKE_VALUE_KEY);
    updateFieldIfNotEmpty(info.txHash, MasterNode::TX_HASH_KEY);
    updateFieldIfNotEmpty(info.rewardWalletAddress, MasterNode::REWARD_WALLET_ADDRESS_KEY);
    updateFieldIfNotEmpty(info.certName, MasterNode::CERT_NAME_KEY);
    updateFieldIfNotEmpty(info.nodeRole, MasterNode::NODE_ROLE_KEY);
    updateFieldIfNotEmpty(info.txSenderAddr, MasterNode::TX_SENDER_ADDR_KEY);
    updateFieldIfNotEmpty(info.txPublicKeyHash, MasterNode::TX_PUBLIC_KEY_HASH_KEY);
    updateFieldIfNotEmpty(info.txCoins, MasterNode::TX_COINS_KEY);
    updateFieldIfNotEmpty(info.txHash, MasterNode::STAKE_HASH_KEY);
    updateFieldIfNotEmpty(info.blocksCount, MasterNode::BLOCKS_COUNT_KEY);
    updateFieldIfNotEmpty(info.totalBlocks, MasterNode::TOTAL_BLOCKS_KEY);
    updateFieldIfNotEmpty(info.rewardsCoinsTotal, MasterNode::REWARDS_COINS_TOTAL_KEY);
    updateFieldIfNotEmpty(info.txTokenTicker, MasterNode::TX_TOKEN_TICKER_KEY);
    updateFieldIfNotEmpty(info.nodeIp, MasterNode::NODE_IP_KEY);
    updateFieldIfNotEmpty(info.nodePort, MasterNode::PORT_KEY);
    updateFieldIfNotEmpty(info.active, MasterNode::ACTIVE_KEY);
    updateFieldIfNotEmpty(info.srvStakeOrder, MasterNode::SRV_STAKE_ORDER_KEY);

    // Debug output for active field
    qDebug() << QString("[DapModuleMasterNode][dataNodeUpdate] Active value: '%1'").arg(info.active);

    // Set node presence based on IP availability - consistent with getNewItem
    networkData[MasterNode::NODE_IP_KEY] = info.nodeIp;

    // Update or add the network data
    if(m_dataMasterNode->hasMasterNode(networkName))
    {
        m_dataMasterNode->updateMasterNode(networkName, networkData);
    }
    else
    {
        m_dataMasterNode->addMasterNode(networkName, networkData);
    }

    // Save data to persistent storage
    m_dataMasterNode->saveMasterNodeBase();

    // Update the model to reflect changes
    updateModelByNetwork(networkName);

    qDebug() << QString("[DapModuleMasterNode][dataNodeUpdate] Successfully updated network: %1").arg(networkName);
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

void DapModuleMasterNode::updateCurrentWallet()
{
    if(!statusProcessing())
    {
        return;
    }

    QString walletName;
    if(m_dataMasterNode->hasMasterNode(m_currentNetwork))
    {
        auto infoNode = m_dataMasterNode->getMasterNode(m_currentNetwork);
        walletName = infoNode.value(MasterNode::WALLET_NAME_KEY).toString();
    }
    else if(!m_dataMasterNode->getCurrentStartMaster().isEmpty())
    {
        auto infoNode = m_dataMasterNode->getCurrentStartMaster();
        walletName = infoNode.value(MasterNode::WALLET_NAME_KEY).toString();
    }
    if(!walletName.isEmpty())
    {
        int index = s_serviceCtrl->getDataManager()->getWalletManager()->getIndexWallet(walletName);
        if(index == -1)
        {
            return;
        }
        s_serviceCtrl->getDataManager()->getWalletManager()->setCurrentWallet({index, walletName});
    }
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
    updateCurrentWallet();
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
    QString walletName = itemList.at(m_currentIndexModel).rewardWalletName;

    return walletName;
}

int DapModuleMasterNode::startMasterNode(const QVariantMap& value)
{
    // Delegate to registration class
    return m_registrationMasterNode->startMasterNode(value, m_currentNetwork, m_certPath);
}

void DapModuleMasterNode::createMasterNode()
{
    // Delegate to registration class
    m_registrationMasterNode->createMasterNode();
}

int DapModuleMasterNode::creationStage() const
{
    if(m_dataMasterNode->isStartStageEmpty())
    {
        return -1;
    }
    return static_cast<int>(m_dataMasterNode->getFirstStage().first);
}

void DapModuleMasterNode::stageComplated()
{
    if(!m_dataMasterNode->isStartStageEmpty())
    {
        m_dataMasterNode->removeFirstStage();
        m_dataMasterNode->saveStageList();
    }
    else
    {
        qWarning() << "Unexpectedly, the stage stack is empty";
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
            emit masterNodeCreated();
        }
    }
    else
    {
        emit creationStageChanged();
    }
}

void DapModuleMasterNode::clearCertificate()
{
    setCertName("-");
    setSignature("-");
}

void DapModuleMasterNode::networkListUpdateSlot()
{
    updateModel();

    if(m_currentNetwork.isEmpty())
    {
        QString network;
        if(!m_dataMasterNode->getCurrentStartMaster().isEmpty())
        {
            network = m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString();
        }
        if(network.isEmpty())
        {
            if(!m_dataMasterNode->getMasterNodes().isEmpty())
            {
                network = m_dataMasterNode->getMasterNodes().first().value(MasterNode::NETWORK_KEY).toString();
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

void DapModuleMasterNode::workNodeChanged()
{
    if(m_dataMasterNode->isStartStageEmpty())
    {
        return;
    }

    bool isNodeWork = m_modulesCtrl->isNodeWorking();

    if(isNodeWork && m_dataMasterNode->getFirstStage().first == MasterNodeTypes::LaunchStage::RESTARTING_NODE)
    {
        stageComplated();
    }
    else if(isNodeWork && m_dataMasterNode->getErrorStage() == -1 &&
             m_isNeedStartRegistration && m_dataMasterNode->getFirstStage().first != MasterNodeTypes::LaunchStage::RESTARTING_NODE)
    {
        m_isNeedStartRegistration = false;
        createMasterNode();
    }
}

void DapModuleMasterNode::checkInfoDataSlot()
{
    auto info = m_checkNetworkInfo->getNetInfo();

    for(const auto& item: info)
    {
        if(item.isActive)
        {
            dataNodeUpdate(item);
        }
    }
}

void DapModuleMasterNode::createStakeOrderForMasterNode(const QString& fee, const QString& certName)
{
    m_registrationMasterNode->createStakeOrderForMasterNode(fee, certName);
}

QString DapModuleMasterNode::getMasterNodeDataByNetwork(const QString& network, const QString& key)
{
    if(m_dataMasterNode->hasMasterNode(network))
    {
        QVariantMap nodeData = m_dataMasterNode->getMasterNode(network);
        if(nodeData.contains(key))
        {
            return nodeData[key].toString();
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
    if(m_dataMasterNode->isStartStageEmpty())
    {
        return false;
    }
    return m_dataMasterNode->getFirstStage().first == MasterNodeTypes::LaunchStage::SEND_FORM;
}

bool DapModuleMasterNode::isMasterNode() const
{
    if(m_currentNetwork.isEmpty())
    {
        return false;
    }
    return m_dataMasterNode->hasMasterNode(m_currentNetwork);
}

void DapModuleMasterNode::finishRegistration()
{
    // Delegate to registration class
    m_registrationMasterNode->finishRegistration();
    emit currentIndexModelChanged();
    networkListUpdateSlot();
    emit registrationNodeChanged();
    emit currentNetworkChanged();
}

void DapModuleMasterNode::cenceledRegistration()
{
    // Delegate to registration class
    m_registrationMasterNode->cenceledRegistration();
    emit registrationNodeChanged();
    emit registrationCenceled();
}

void DapModuleMasterNode::createDemoNode()
{
    m_dataMasterNode->setCurrentStartMasterValue(MasterNode::CERT_NAME_KEY, "0xB236424A551FDE2170ACACE905582B7772234C029C621A023EC04DC6C22B74C2");
    m_dataMasterNode->setCurrentStartMasterValue(MasterNode::STAKE_HASH_KEY, "0xF01C34E60F4BF387EBC07451F988BA07EB8EAAE9B184870A16BF495E53523764");
    m_dataMasterNode->setCurrentStartMasterValue(MasterNode::NODE_ADDR_KEY, "8343::1E4B::428B::101A");
    finishRegistration();
}

QString DapModuleMasterNode::getMasterNodeData(const QString& key)
{
    if(m_dataMasterNode->hasMasterNode(m_currentNetwork))
    {
        QVariantMap nodeData = m_dataMasterNode->getMasterNode(m_currentNetwork);
        if(nodeData.contains(key))
        {
            return nodeData[key].toString();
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
    for(const auto& item: m_dataMasterNode->getFullStageList())
    {
        result.append(item.first);
    }
    return result;
}

bool DapModuleMasterNode::isUploadCertificate()
{
    if(m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::CERT_LOGIC_KEY))
    {
        return m_dataMasterNode->getCurrentStartMasterValue(MasterNode::CERT_LOGIC_KEY).toString() == "uploadCertificate";
    }
    return false;
}

int DapModuleMasterNode::getCurrentStage()
{
    if(m_dataMasterNode->isStartStageEmpty())
    {
        return 0;
    }
    return static_cast<int>(m_dataMasterNode->getFirstStage().second);
}

void DapModuleMasterNode::cencelRegistration()
{
    if(!m_currentNetwork.isEmpty() && m_dataMasterNode->hasMasterNode(m_currentNetwork))
    {
        m_dataMasterNode->setCurrentStartMaster(m_dataMasterNode->getMasterNode(m_currentNetwork));
        m_dataMasterNode->removeMasterNode(m_currentNetwork);
        
        m_dataMasterNode->removeNetworkFromStorage(m_currentNetwork);
        
        updateModelByNetwork(m_currentNetwork);
        emit currentIndexModelChanged();       
        emit registrationNodeChanged();
        emit currentNetworkChanged();
    }
    
    // Delegate to registration class
    m_registrationMasterNode->cencelRegistration();
    emit isStartRegistrationChanged();
    emit registrationNodeChanged();
}

void DapModuleMasterNode::continueRegistrationNode()
{
    m_dataMasterNode->setErrorStage(-1);
    m_dataMasterNode->setErrorCode(-1);
    emit errorCreation();
    createMasterNode();
}

void DapModuleMasterNode::updateCurrentNetworkInfo()
{
    if(m_currentNetwork.isEmpty())
    {
        qWarning() << "[DapModuleMasterNode] Current network is empty, cannot update network info";
        return;
    }

    if(!m_checkNetworkInfo)
    {
        qWarning() << "[DapModuleMasterNode] CheckNetworkInfo is not initialized";
        return;
    }

    // Check if current network is a master node
    if(!m_dataMasterNode->hasMasterNode(m_currentNetwork))
    {
        qWarning() << QString("[DapModuleMasterNode] Current network '%1' is not a master node, skipping update")
                      .arg(m_currentNetwork);
        return;
    }

    // Get all networks info
    auto allNetworksInfo = s_serviceCtrl->getDataManager()->getNetworkManager()->getNetsInfo();
    
    // Filter for current network only
    QList<NetworkInfo> currentNetworkInfo;
    for(const auto& networkInfo : allNetworksInfo)
    {
        if(networkInfo.networkName == m_currentNetwork)
        {
            currentNetworkInfo.append(networkInfo);
            qInfo() << QString("[DapModuleMasterNode] Found network info for '%1': address=%2, state=%3")
                       .arg(m_currentNetwork)
                       .arg(networkInfo.address)
                       .arg(networkInfo.networkState);
            break; // Only one network needed
        }
    }

    if(currentNetworkInfo.isEmpty())
    {
        qWarning() << QString("[DapModuleMasterNode] No network info found for current network: %1")
                      .arg(m_currentNetwork);
        return;
    }

    qInfo() << QString("[DapModuleMasterNode] Starting network info update for current network: %1")
               .arg(m_currentNetwork);
    
    // Start check for current network only
    m_checkNetworkInfo->checkInfo(currentNetworkInfo, DapCheckInfoNode::StackType::Once);
}

QVariant DapModuleMasterNode::getDataRegistration(const QString& nameData) const
{
    if(m_dataMasterNode->hasCurrentStartMasterKey(nameData))
    {
        return m_dataMasterNode->getCurrentStartMasterValue(nameData);
    }
    return QVariant();
}

QString DapModuleMasterNode::getMasterNodeCertName()
{
    return getMasterNodeData(MasterNode::CERT_NAME_KEY);
}

void DapModuleMasterNode::setFullStageList(const QList<QPair<MasterNodeTypes::LaunchStage, int> > &stages)
{
    m_dataMasterNode->setFullStageList(stages);
    emit fullStageListUpdate();
}

QString DapModuleMasterNode::getStageString(MasterNodeTypes::LaunchStage stage) const
{
    QMetaEnum metaEnum = QMetaEnum::fromType<MasterNodeTypes::LaunchStage>();
    return metaEnum.valueToKey(static_cast<int>(stage));
}

QString DapModuleMasterNode::launchStageString(MasterNodeTypes::LaunchStage value)
{
    QMetaEnum metaEnum = QMetaEnum::fromType<MasterNodeTypes::LaunchStage>();
    return metaEnum.valueToKey(static_cast<int>(value));
}

void DapModuleMasterNode::setStatusProcessing(bool status)
{
    DapAbstractModule::setStatusProcessing(status);
    updateCurrentWallet();

    if(!m_isFirstShow && status)
    {
        auto netinfo  = s_serviceCtrl->getDataManager()->getNetworkManager()->getNetsInfo();
        m_checkNetworkInfo->checkInfo(netinfo);
        m_isFirstShow = true;
    }

}
