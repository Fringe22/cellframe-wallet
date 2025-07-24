#include "DapMasterNodeDataManager.h"
#include "ConfigData/ConfigDataManger.h"
#include "../DapMasterNodeKeys.h"
#include <QDebug>

DapMasterNodeDataManager::DapMasterNodeDataManager(QObject *parent)
    : QObject(parent)
    , m_errorStage(-1)
    , m_errorCode(-1)
{
}

DapMasterNodeDataManager::~DapMasterNodeDataManager()
{
}

// ========================================
// m_startStage management
// ========================================

QList<QPair<MasterNodeTypes::LaunchStage, int>> DapMasterNodeDataManager::getStartStage() const
{
    return m_startStage;
}

bool DapMasterNodeDataManager::isStartStageEmpty() const
{
    return m_startStage.isEmpty();
}

int DapMasterNodeDataManager::getStartStageSize() const
{
    return m_startStage.size();
}

QPair<MasterNodeTypes::LaunchStage, int> DapMasterNodeDataManager::getFirstStage() const
{
    if (m_startStage.isEmpty())
    {
        return {MasterNodeTypes::CHECK_PUBLIC_KEY, -1};
    }
    return m_startStage.first();
}

void DapMasterNodeDataManager::setStartStage(const QList<QPair<MasterNodeTypes::LaunchStage, int>>& stages)
{
    m_startStage = stages;
    emit startStageChanged();
}

void DapMasterNodeDataManager::addStage(const QPair<MasterNodeTypes::LaunchStage, int>& stage)
{
    m_startStage.append(stage);
    emit startStageChanged();
}

void DapMasterNodeDataManager::addStages(const QList<QPair<MasterNodeTypes::LaunchStage, int>>& stages)
{
    m_startStage.append(stages);
    emit startStageChanged();
}

void DapMasterNodeDataManager::clearStartStage()
{
    m_startStage.clear();
    emit startStageChanged();
}

void DapMasterNodeDataManager::removeFirstStage()
{
    if (!m_startStage.isEmpty())
    {
        m_startStage.removeFirst();
        emit startStageChanged();
    }
}

// ========================================
// m_masterNodes management
// ========================================

QMap<QString, QVariantMap> DapMasterNodeDataManager::getMasterNodes() const
{
    return m_masterNodes;
}

QVariantMap DapMasterNodeDataManager::getMasterNode(const QString& network) const
{
    return m_masterNodes.value(network);
}

QStringList DapMasterNodeDataManager::getMasterNodeNetworks() const
{
    return m_masterNodes.keys();
}

bool DapMasterNodeDataManager::hasMasterNode(const QString& network) const
{
    return m_masterNodes.contains(network);
}

int DapMasterNodeDataManager::getMasterNodesCount() const
{
    return m_masterNodes.size();
}

void DapMasterNodeDataManager::setMasterNodes(const QMap<QString, QVariantMap>& masterNodes)
{
    m_masterNodes = masterNodes;
    emit masterNodesChanged();
}

void DapMasterNodeDataManager::setMasterNode(const QString& network, const QVariantMap& data)
{
    m_masterNodes[network] = data;
    emit masterNodesChanged();
}

void DapMasterNodeDataManager::addMasterNode(const QString& network, const QVariantMap& data)
{
    if (!m_masterNodes.contains(network))
    {
        m_masterNodes[network] = data;
        emit masterNodesChanged();
    }
}

void DapMasterNodeDataManager::updateMasterNode(const QString& network, const QVariantMap& data)
{
    if (m_masterNodes.contains(network))
    {
        m_masterNodes[network] = data;
        emit masterNodesChanged();
    }
}

void DapMasterNodeDataManager::removeMasterNode(const QString& network)
{
    if (m_masterNodes.remove(network) > 0)
    {
        emit masterNodesChanged();
    }
}

void DapMasterNodeDataManager::clearMasterNodes()
{
    m_masterNodes.clear();
    emit masterNodesChanged();
}

// ========================================
// m_currentStartMaster management
// ========================================

QVariantMap DapMasterNodeDataManager::getCurrentStartMaster() const
{
    return m_currentStartMaster;
}

QVariant DapMasterNodeDataManager::getCurrentStartMasterValue(const QString& key) const
{
    return m_currentStartMaster.value(key);
}

bool DapMasterNodeDataManager::hasCurrentStartMasterKey(const QString& key) const
{
    return m_currentStartMaster.contains(key);
}

QStringList DapMasterNodeDataManager::getCurrentStartMasterKeys() const
{
    return m_currentStartMaster.keys();
}

void DapMasterNodeDataManager::setCurrentStartMaster(const QVariantMap& data)
{
    m_currentStartMaster = data;
    emit currentStartMasterChanged();
}

void DapMasterNodeDataManager::setCurrentStartMasterValue(const QString& key, const QVariant& value)
{
    m_currentStartMaster[key] = value;
    
    if (key == MasterNode::WALLET_NAME_KEY && !value.toString().isEmpty())
    {
        if (m_currentStartMaster.value(MasterNode::REWARD_WALLET_NAME_KEY).toString().isEmpty())
        {
            m_currentStartMaster[MasterNode::REWARD_WALLET_NAME_KEY] = value;
            qDebug() << "[MasterNode] [DapMasterNodeDataManager] setCurrentStartMasterValue: duplicated walletName to rewardWalletName";
        }
        if (m_currentStartMaster.value(MasterNode::STAKE_WALLET_NAME_KEY).toString().isEmpty())
        {
            m_currentStartMaster[MasterNode::STAKE_WALLET_NAME_KEY] = value;
            qDebug() << "[MasterNode] [DapMasterNodeDataManager] setCurrentStartMasterValue: duplicated walletName to stakeWalletName";
        }
    }
    
    if (key == MasterNode::WALLET_ADDR_KEY && !value.toString().isEmpty())
    {
        if (m_currentStartMaster.value(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString().isEmpty())
        {
            m_currentStartMaster[MasterNode::REWARD_WALLET_ADDRESS_KEY] = value;
            qDebug() << "[MasterNode] [DapMasterNodeDataManager] setCurrentStartMasterValue: duplicated walletAddress to rewardWalletAddress";
        }
        if (m_currentStartMaster.value(MasterNode::STAKE_WALLET_ADDRESS_KEY).toString().isEmpty())
        {
            m_currentStartMaster[MasterNode::STAKE_WALLET_ADDRESS_KEY] = value;
            qDebug() << "[MasterNode] [DapMasterNodeDataManager] setCurrentStartMasterValue: duplicated walletAddress to stakeWalletAddress";
        }
    }
    
    if (key == MasterNode::CERT_HASH_KEY && !value.toString().isEmpty())
    {
        if (m_currentStartMaster.value(MasterNode::PKEY_HASH_KEY).toString().isEmpty())
        {
            m_currentStartMaster[MasterNode::PKEY_HASH_KEY] = value;
            qDebug() << "[MasterNode] [DapMasterNodeDataManager] setCurrentStartMasterValue: duplicated certHash to pkeyHash";
        }
    }
    
    emit currentStartMasterChanged();
}

void DapMasterNodeDataManager::removeCurrentStartMasterValue(const QString &key)
{
            qDebug() << QString("[MasterNode] The %1 value for the %2 key is being deleted").arg(m_currentStartMaster.value(key).toString(), key);
    m_currentStartMaster.remove(key);
    emit currentStartMasterChanged();
}

void DapMasterNodeDataManager::addCurrentStartMasterData(const QVariantMap& data)
{
    for (auto it = data.constBegin(); it != data.constEnd(); ++it)
    {
        m_currentStartMaster[it.key()] = it.value();
    }
    
    if (data.contains(MasterNode::WALLET_NAME_KEY) && !data.value(MasterNode::WALLET_NAME_KEY).toString().isEmpty())
    {
        if (m_currentStartMaster.value(MasterNode::REWARD_WALLET_NAME_KEY).toString().isEmpty())
        {
            m_currentStartMaster[MasterNode::REWARD_WALLET_NAME_KEY] = data.value(MasterNode::WALLET_NAME_KEY);
            qDebug() << "[MasterNode] [DapMasterNodeDataManager] addCurrentStartMasterData: duplicated walletName to rewardWalletName";
        }
        if (m_currentStartMaster.value(MasterNode::STAKE_WALLET_NAME_KEY).toString().isEmpty())
        {
            m_currentStartMaster[MasterNode::STAKE_WALLET_NAME_KEY] = data.value(MasterNode::WALLET_NAME_KEY);
            qDebug() << "[MasterNode] [DapMasterNodeDataManager] addCurrentStartMasterData: duplicated walletName to stakeWalletName";
        }
    }
    
    if (data.contains(MasterNode::WALLET_ADDR_KEY) && !data.value(MasterNode::WALLET_ADDR_KEY).toString().isEmpty())
    {
        if (m_currentStartMaster.value(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString().isEmpty())
        {
            m_currentStartMaster[MasterNode::REWARD_WALLET_ADDRESS_KEY] = data.value(MasterNode::WALLET_ADDR_KEY);
            qDebug() << "[MasterNode] [DapMasterNodeDataManager] addCurrentStartMasterData: duplicated walletAddress to rewardWalletAddress";
        }
        if (m_currentStartMaster.value(MasterNode::STAKE_WALLET_ADDRESS_KEY).toString().isEmpty())
        {
            m_currentStartMaster[MasterNode::STAKE_WALLET_ADDRESS_KEY] = data.value(MasterNode::WALLET_ADDR_KEY);
            qDebug() << "[MasterNode] [DapMasterNodeDataManager] addCurrentStartMasterData: duplicated walletAddress to stakeWalletAddress";
        }
    }
    
    if (data.contains(MasterNode::CERT_HASH_KEY) && !data.value(MasterNode::CERT_HASH_KEY).toString().isEmpty())
    {
        if (m_currentStartMaster.value(MasterNode::PKEY_HASH_KEY).toString().isEmpty())
        {
            m_currentStartMaster[MasterNode::PKEY_HASH_KEY] = data.value(MasterNode::CERT_HASH_KEY);
            qDebug() << "[MasterNode] [DapMasterNodeDataManager] addCurrentStartMasterData: duplicated certHash to pkeyHash";
        }
    }
    
    emit currentStartMasterChanged();
}

void DapMasterNodeDataManager::clearCurrentStartMaster()
{
    m_currentStartMaster.clear();
    emit currentStartMasterChanged();
}

// ========================================
// Error state management
// ========================================

int DapMasterNodeDataManager::getErrorStage() const
{
    return m_errorStage;
}

int DapMasterNodeDataManager::getErrorCode() const
{
    return m_errorCode;
}

void DapMasterNodeDataManager::setErrorStage(int stage)
{
    m_errorStage = stage;
    emit errorStateChanged();
}

void DapMasterNodeDataManager::setErrorCode(int code)
{
    m_errorCode = code;
    emit errorStateChanged();
}

void DapMasterNodeDataManager::clearErrors()
{
    m_errorStage = -1;
    m_errorCode = -1;
    emit errorStateChanged();
}

// ========================================
// Save/Load methods
// ========================================

void DapMasterNodeDataManager::saveStageList()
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

    qDebug() << "[MasterNode] [DapMasterNodeDataManager] save start stages" << ConfigDataManger().getSettings()->allKeys();
    qDebug() << "[MasterNode] [DapMasterNodeDataManager] save start stages" << ConfigDataManger().getSettings()->value("startStageNode").value<QList<int>>();

    ConfigDataManger().getSettings()->setValue("errorStageMasterNode", QVariant::fromValue(m_errorStage));
    ConfigDataManger().getSettings()->setValue("errorMessageMasterNode", QVariant::fromValue(m_errorCode));
}

void DapMasterNodeDataManager::loadStageList()
{
    m_errorStage = ConfigDataManger().getSettings()->value("errorStageMasterNode").value<int>();
    m_errorCode = ConfigDataManger().getSettings()->value("errorMessageMasterNode").value<int>();

    QList<QPair<MasterNodeTypes::LaunchStage, int>> resultList;
    QVariantList stageList = ConfigDataManger().getSettings()->value("startStageNode").toList();
    QVariantList indexList = ConfigDataManger().getSettings()->value("startIndexNode").toList();
    
    if(stageList.size() != indexList.size())
    {
        return;
    }
    
    for (int i = 0; i < stageList.size(); i++)
    {
        resultList.append({static_cast<MasterNodeTypes::LaunchStage>(stageList[i].toInt()), indexList[i].toInt()});
    }

    qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadStageList stage size: " << resultList.size();
    if(resultList.size())
    {
        qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadStageList first stage " << resultList.first().first;
    }

    m_startStage = resultList;
    emit startStageChanged();
    emit errorStateChanged();
}

void DapMasterNodeDataManager::clearStageList()
{
    ConfigDataManger().getSettings()->remove("startStageNode");
    ConfigDataManger().getSettings()->remove("startIndexNode");
    ConfigDataManger().getSettings()->remove("errorStageMasterNode");
    ConfigDataManger().getSettings()->remove("errorMessageMasterNode");
    
    // Also clear from memory
    m_startStage.clear();
    m_errorStage = -1;
    m_errorCode = -1;
    
    emit startStageChanged();
    emit errorStateChanged();
}

void DapMasterNodeDataManager::saveMasterNodeBase()
{
    auto configManager = ConfigDataManger();
    auto* settings = configManager.getSettings();
    settings->beginGroup("masterNodes");

    for (auto it = m_masterNodes.constBegin(); it != m_masterNodes.constEnd(); ++it) 
    {
        const QString& key = it.key();
        const QVariantMap& valueMap = it.value();

        settings->beginGroup(key);
        for (auto vIt = valueMap.constBegin(); vIt != valueMap.constEnd(); ++vIt) 
        {
            settings->setValue(vIt.key(), vIt.value());
        }
        settings->endGroup();
    }

    settings->endGroup();
}

void DapMasterNodeDataManager::loadMasterNodeBase()
{
    QMap<QString, QVariantMap> nodes;
    auto configManager = ConfigDataManger();
    auto* settings = configManager.getSettings();
    settings->beginGroup("masterNodes");

    QStringList groups = settings->childGroups();
    for (const QString& group : std::as_const(groups)) 
    {
        settings->beginGroup(group);

        QVariantMap valueMap;
        QStringList keys = settings->allKeys();
        for (const QString& key : std::as_const(keys)) 
        {
            valueMap.insert(key, settings->value(key));
        }

        // Check if REWARD_WALLET_NAME_KEY and REWARD_WALLET_ADDRESS_KEY are empty
        // If so, fill them from WALLET_NAME_KEY and WALLET_ADDR_KEY
        if (valueMap.value(MasterNode::REWARD_WALLET_NAME_KEY).toString().isEmpty() && 
            !valueMap.value(MasterNode::WALLET_NAME_KEY).toString().isEmpty())
        {
            valueMap.insert(MasterNode::REWARD_WALLET_NAME_KEY, valueMap.value(MasterNode::WALLET_NAME_KEY));
                            qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadMasterNodeBase: filled rewardWalletName from walletName for network" << group;
        }
        
        if (valueMap.value(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString().isEmpty() && 
            !valueMap.value(MasterNode::WALLET_ADDR_KEY).toString().isEmpty())
        {
            valueMap.insert(MasterNode::REWARD_WALLET_ADDRESS_KEY, valueMap.value(MasterNode::WALLET_ADDR_KEY));
                            qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadMasterNodeBase: filled rewardWalletAddress from walletAddress for network" << group;
        }
        
        // Check if STAKE_WALLET_NAME_KEY and STAKE_WALLET_ADDRESS_KEY are empty
        // If so, fill them from WALLET_NAME_KEY and WALLET_ADDR_KEY  
        if (valueMap.value(MasterNode::STAKE_WALLET_NAME_KEY).toString().isEmpty() && 
            !valueMap.value(MasterNode::WALLET_NAME_KEY).toString().isEmpty())
        {
            valueMap.insert(MasterNode::STAKE_WALLET_NAME_KEY, valueMap.value(MasterNode::WALLET_NAME_KEY));
                            qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadMasterNodeBase: filled stakeWalletName from walletName for network" << group;
        }
        
        if (valueMap.value(MasterNode::STAKE_WALLET_ADDRESS_KEY).toString().isEmpty() && 
            !valueMap.value(MasterNode::WALLET_ADDR_KEY).toString().isEmpty())
        {
            valueMap.insert(MasterNode::STAKE_WALLET_ADDRESS_KEY, valueMap.value(MasterNode::WALLET_ADDR_KEY));
                            qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadMasterNodeBase: filled stakeWalletAddress from walletAddress for network" << group;
        }
        
        // Reverse duplication: from REWARD_WALLET_* to STAKE_WALLET_* and base WALLET_* if they are empty
        if (valueMap.value(MasterNode::STAKE_WALLET_NAME_KEY).toString().isEmpty() && 
            !valueMap.value(MasterNode::REWARD_WALLET_NAME_KEY).toString().isEmpty())
        {
            valueMap.insert(MasterNode::STAKE_WALLET_NAME_KEY, valueMap.value(MasterNode::REWARD_WALLET_NAME_KEY));
                            qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadMasterNodeBase: filled stakeWalletName from rewardWalletName for network" << group;
        }
        
        if (valueMap.value(MasterNode::STAKE_WALLET_ADDRESS_KEY).toString().isEmpty() && 
            !valueMap.value(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString().isEmpty())
        {
            valueMap.insert(MasterNode::STAKE_WALLET_ADDRESS_KEY, valueMap.value(MasterNode::REWARD_WALLET_ADDRESS_KEY));
                            qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadMasterNodeBase: filled stakeWalletAddress from rewardWalletAddress for network" << group;
        }
        
        if (valueMap.value(MasterNode::WALLET_NAME_KEY).toString().isEmpty() && 
            !valueMap.value(MasterNode::REWARD_WALLET_NAME_KEY).toString().isEmpty())
        {
            valueMap.insert(MasterNode::WALLET_NAME_KEY, valueMap.value(MasterNode::REWARD_WALLET_NAME_KEY));
                            qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadMasterNodeBase: filled walletName from rewardWalletName for network" << group;
        }
        
        if (valueMap.value(MasterNode::WALLET_ADDR_KEY).toString().isEmpty() && 
            !valueMap.value(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString().isEmpty())
        {
            valueMap.insert(MasterNode::WALLET_ADDR_KEY, valueMap.value(MasterNode::REWARD_WALLET_ADDRESS_KEY));
                            qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadMasterNodeBase: filled walletAddress from rewardWalletAddress for network" << group;
        }
        
        // Check if PKEY_HASH_KEY is empty and fill it from CERT_HASH_KEY
        if (valueMap.value(MasterNode::PKEY_HASH_KEY).toString().isEmpty() && 
            !valueMap.value(MasterNode::CERT_HASH_KEY).toString().isEmpty())
        {
            valueMap.insert(MasterNode::PKEY_HASH_KEY, valueMap.value(MasterNode::CERT_HASH_KEY));
                            qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadMasterNodeBase: filled pkeyHash from certHash for network" << group;
        }

        nodes.insert(group, valueMap);
        settings->endGroup();
    }

    settings->endGroup();

    m_masterNodes = std::move(nodes);
    if(!m_masterNodes.isEmpty())
    {
        qDebug() << "[MasterNode] [DapMasterNodeDataManager] load master node. There are configured master nodes. Networks: " << m_masterNodes.keys();
        
        // Save data to persist the duplicated keys
        saveMasterNodeBase();
    }
    emit masterNodesChanged();
}

void DapMasterNodeDataManager::clearMasterNodeBase()
{
    ConfigDataManger().getSettings()->remove("masterNodes");
}

void DapMasterNodeDataManager::removeNetworkFromStorage(const QString& network)
{
    if (network.isEmpty())
    {
        qWarning() << "[MasterNode] [DapMasterNodeDataManager] Cannot remove network from storage: network name is empty";
        return;
    }

    auto configManager = ConfigDataManger();
    auto* settings = configManager.getSettings();
    
    // Remove the specific network group from settings
    settings->beginGroup("masterNodes");
    settings->remove(network);
    settings->endGroup();
    
    // Also remove from memory
    m_masterNodes.remove(network);
    
    qInfo() << "[MasterNode] [DapMasterNodeDataManager] Removed network" << network << "from storage and memory";
    emit masterNodesChanged();
}

void DapMasterNodeDataManager::saveCurrentRegistration()
{
    ConfigDataManger().getSettings()->setValue("currentStartMaster", QVariant::fromValue(m_currentStartMaster));
}

void DapMasterNodeDataManager::loadCurrentRegistration()
{
    m_currentStartMaster = ConfigDataManger().getSettings()->value("currentStartMaster").toMap();
    
    // Check and duplicate wallet data if needed
    bool needSave = false;
    
    // Duplicate WALLET_NAME_KEY to REWARD_WALLET_NAME_KEY if empty
    if (m_currentStartMaster.value(MasterNode::REWARD_WALLET_NAME_KEY).toString().isEmpty() && 
        !m_currentStartMaster.value(MasterNode::WALLET_NAME_KEY).toString().isEmpty())
    {
        m_currentStartMaster[MasterNode::REWARD_WALLET_NAME_KEY] = m_currentStartMaster.value(MasterNode::WALLET_NAME_KEY);
        qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadCurrentRegistration: filled rewardWalletName from walletName";
        needSave = true;
    }
    
    // Duplicate WALLET_ADDR_KEY to REWARD_WALLET_ADDRESS_KEY if empty
    if (m_currentStartMaster.value(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString().isEmpty() && 
        !m_currentStartMaster.value(MasterNode::WALLET_ADDR_KEY).toString().isEmpty())
    {
        m_currentStartMaster[MasterNode::REWARD_WALLET_ADDRESS_KEY] = m_currentStartMaster.value(MasterNode::WALLET_ADDR_KEY);
        qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadCurrentRegistration: filled rewardWalletAddress from walletAddress";
        needSave = true;
    }
    
    // Duplicate WALLET_NAME_KEY to STAKE_WALLET_NAME_KEY if empty
    if (m_currentStartMaster.value(MasterNode::STAKE_WALLET_NAME_KEY).toString().isEmpty() && 
        !m_currentStartMaster.value(MasterNode::WALLET_NAME_KEY).toString().isEmpty())
    {
        m_currentStartMaster[MasterNode::STAKE_WALLET_NAME_KEY] = m_currentStartMaster.value(MasterNode::WALLET_NAME_KEY);
        qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadCurrentRegistration: filled stakeWalletName from walletName";
        needSave = true;
    }
    
    // Duplicate WALLET_ADDR_KEY to STAKE_WALLET_ADDRESS_KEY if empty
    if (m_currentStartMaster.value(MasterNode::STAKE_WALLET_ADDRESS_KEY).toString().isEmpty() && 
        !m_currentStartMaster.value(MasterNode::WALLET_ADDR_KEY).toString().isEmpty())
    {
        m_currentStartMaster[MasterNode::STAKE_WALLET_ADDRESS_KEY] = m_currentStartMaster.value(MasterNode::WALLET_ADDR_KEY);
        qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadCurrentRegistration: filled stakeWalletAddress from walletAddress";
        needSave = true;
    }
    
    // Reverse duplication: from REWARD_WALLET_* to STAKE_WALLET_* and base WALLET_* if they are empty
    if (m_currentStartMaster.value(MasterNode::STAKE_WALLET_NAME_KEY).toString().isEmpty() && 
        !m_currentStartMaster.value(MasterNode::REWARD_WALLET_NAME_KEY).toString().isEmpty())
    {
        m_currentStartMaster[MasterNode::STAKE_WALLET_NAME_KEY] = m_currentStartMaster.value(MasterNode::REWARD_WALLET_NAME_KEY);
        qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadCurrentRegistration: filled stakeWalletName from rewardWalletName";
        needSave = true;
    }
    
    if (m_currentStartMaster.value(MasterNode::STAKE_WALLET_ADDRESS_KEY).toString().isEmpty() && 
        !m_currentStartMaster.value(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString().isEmpty())
    {
        m_currentStartMaster[MasterNode::STAKE_WALLET_ADDRESS_KEY] = m_currentStartMaster.value(MasterNode::REWARD_WALLET_ADDRESS_KEY);
        qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadCurrentRegistration: filled stakeWalletAddress from rewardWalletAddress";
        needSave = true;
    }
    
    if (m_currentStartMaster.value(MasterNode::WALLET_NAME_KEY).toString().isEmpty() && 
        !m_currentStartMaster.value(MasterNode::REWARD_WALLET_NAME_KEY).toString().isEmpty())
    {
        m_currentStartMaster[MasterNode::WALLET_NAME_KEY] = m_currentStartMaster.value(MasterNode::REWARD_WALLET_NAME_KEY);
        qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadCurrentRegistration: filled walletName from rewardWalletName";
        needSave = true;
    }
    
    if (m_currentStartMaster.value(MasterNode::WALLET_ADDR_KEY).toString().isEmpty() && 
        !m_currentStartMaster.value(MasterNode::REWARD_WALLET_ADDRESS_KEY).toString().isEmpty())
    {
        m_currentStartMaster[MasterNode::WALLET_ADDR_KEY] = m_currentStartMaster.value(MasterNode::REWARD_WALLET_ADDRESS_KEY);
        qDebug() << "[MasterNode] [DapMasterNodeDataManager] loadCurrentRegistration: filled walletAddress from rewardWalletAddress";
        needSave = true;
    }
    
    // Save changes if any duplication was performed
    if (needSave)
    {
        saveCurrentRegistration();
    }
    
    emit currentStartMasterChanged();
}

void DapMasterNodeDataManager::clearCurrentRegistration()
{
    ConfigDataManger().getSettings()->remove("currentStartMaster");
    
    // Also clear from memory
    m_currentStartMaster.clear();
    
    emit currentStartMasterChanged();
}

// ========================================
// Save/Load all data at once
// ========================================

void DapMasterNodeDataManager::saveAllData()
{
    saveStageList();
    saveMasterNodeBase();
    saveCurrentRegistration();
    saveFullStagesList();
}

void DapMasterNodeDataManager::loadAllData()
{
    loadStageList();
    loadMasterNodeBase();
    loadCurrentRegistration();
    loadFullStagesList();
}

void DapMasterNodeDataManager::clearAllData()
{
    clearStageList();
    clearMasterNodeBase();
    clearCurrentRegistration();
    clearFullStagesList();
    
    m_startStage.clear();
    m_masterNodes.clear();
    m_currentStartMaster.clear();
    m_currentFullStages.clear();
    m_errorStage = -1;
    m_errorCode = -1;
    
    emit startStageChanged();
    emit masterNodesChanged();
    emit currentStartMasterChanged();
    emit fullStageListChanged();
    emit errorStateChanged();
}

// ========================================
// Full stages list management
// ========================================

QList<QPair<MasterNodeTypes::LaunchStage, int>> DapMasterNodeDataManager::getFullStageList() const
{
    return m_currentFullStages;
}

void DapMasterNodeDataManager::setFullStageList(const QList<QPair<MasterNodeTypes::LaunchStage, int>>& stages)
{
    m_currentFullStages = stages;
    emit fullStageListChanged();
}

void DapMasterNodeDataManager::saveFullStagesList()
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

    qDebug() << "[MasterNode] [DapMasterNodeDataManager] save fullStages" << ConfigDataManger().getSettings()->allKeys();
    qDebug() << "[MasterNode] [DapMasterNodeDataManager] save fullStages" << ConfigDataManger().getSettings()->value("currentFullStagesStageNode").value<QList<int>>();
}

void DapMasterNodeDataManager::loadFullStagesList()
{
    QList<QPair<MasterNodeTypes::LaunchStage, int>> resultList;
    qDebug() << "[MasterNode] [DapMasterNodeDataManager] load fullStages" << ConfigDataManger().getSettings()->value("currentFullStagesStageNode").value<QList<int>>();
    qDebug() << "[MasterNode] [DapMasterNodeDataManager] load fullStages" << ConfigDataManger().getSettings()->value("currentFullStagesIndexNode").value<QList<int>>();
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
        resultList.append({static_cast<MasterNodeTypes::LaunchStage>(stageList[i].toInt()), indexList[i].toInt()});
    }

    setFullStageList(resultList);
}

void DapMasterNodeDataManager::clearFullStagesList()
{
    ConfigDataManger().getSettings()->remove("currentFullStagesStageNode");
    ConfigDataManger().getSettings()->remove("currentFullStagesIndexNode");
    
    // Also clear from memory
    m_currentFullStages.clear();
    
    emit fullStageListChanged();
} 
