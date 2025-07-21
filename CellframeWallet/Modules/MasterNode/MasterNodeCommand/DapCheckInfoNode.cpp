#include "DapCheckInfoNode.h"
#include "CheckNodeInfo/DapGetConfigData.h"
#include "CheckNodeInfo/DapStakeListInfo.h"
#include "CheckNodeInfo/DapWalletUpdateInfo.h"
#include "CheckNodeInfo/DapTxHistoryInfo.h"
#include "CheckNodeInfo/DapSrvStakeCheckInfo.h"
#include "CheckNodeInfo/DapNodeIPInfo.h"
#include "CheckNodeInfo/DapBlockCountListInfo.h"
#include "CheckNodeInfo/DapBlockListSignedListInfo.h"
#include "CheckNodeInfo/DapSrvStakeRewardInfo.h"
#include <algorithm>
#include <QMetaEnum>
#include <QDebug>

const QMap<DapCheckInfoNode::StackType, QList<DapCheckInfoNode::CommandType>> DapCheckInfoNode::COMMAND_STACKS = {
    {DapCheckInfoNode::StackType::FullData, {
                                                DapCheckInfoNode::CommandType::StakeList,
                                                DapCheckInfoNode::CommandType::WalletUpdate,
                                                DapCheckInfoNode::CommandType::TxHistory,
                                                DapCheckInfoNode::CommandType::SrvStakeCheck,
                                                DapCheckInfoNode::CommandType::NodeIP,
                                                DapCheckInfoNode::CommandType::BlockCount,
                                                DapCheckInfoNode::CommandType::BlockListSigned,
                                                DapCheckInfoNode::CommandType::SrvStakeReward
                                            }}
    ,
    {DapCheckInfoNode::StackType::Once, {
                                                DapCheckInfoNode::CommandType::StakeList,
                                                DapCheckInfoNode::CommandType::TxHistory,
                                                DapCheckInfoNode::CommandType::SrvStakeCheck,
                                                DapCheckInfoNode::CommandType::NodeIP,
                                                DapCheckInfoNode::CommandType::BlockCount,
                                                DapCheckInfoNode::CommandType::BlockListSigned,
                                                DapCheckInfoNode::CommandType::SrvStakeReward
                                        }}
};

DapCheckInfoNode::DapCheckInfoNode(DapServiceController *serviceController)
    : DapAbstractMasterNodeCommand()
    , m_serviceController(serviceController)
    , m_currentCommand(nullptr)
{
}

DapCheckInfoNode::~DapCheckInfoNode()
{
    deleteCurrentCommand();
}

void DapCheckInfoNode::checkInfo(const QList<NetworkInfo> &netInfo, StackType stackType)
{
    if(netInfo.isEmpty())
    {
        emit finished();
        return;
    }
    
    // Set updating state
    if (!m_isUpdating) {
        m_isUpdating = true;
        emit isUpdatingChanged();
    }
    
    m_netInfo.clear();
    m_resultList.clear();
    for(const auto& item: netInfo)
    {
        m_netInfo.append(item);
    }

    qInfo() << QString("[DapCheckInfoNode] Starting check for %1 networks").arg(netInfo.size());
    
    initializeCommandStack(stackType);

    startNextCommand();
}

void DapCheckInfoNode::checkNodeInfo(const QString& network, const QString& nodeAddr, StackType stackType)
{
    // Set updating state
    if (!m_isUpdating) {
        m_isUpdating = true;
        emit isUpdatingChanged();
    }
    
    QList<NetworkInfo> singleNode;
    NetworkInfo nodeInfo;
    nodeInfo.networkName = network;
    nodeInfo.address = nodeAddr;
    singleNode.append(nodeInfo);
    
    m_netInfo.clear();
    m_resultList.clear();
    m_netInfo.append(nodeInfo);
    
    initializeCommandStack(stackType);
    startNextCommand();
}

void DapCheckInfoNode::startNextCommand()
{
    if(m_commandStack.isEmpty())
    {
        qInfo() << "[DapCheckInfoNode] All commands completed";
        
        for(const auto& item: m_netInfo)
        {
            m_resultList.append(item);
        }
        m_netInfo.clear();
        
        // Reset updating state and stages
        if (m_isUpdating) {
            m_isUpdating = false;
            emit isUpdatingChanged();
        }
        m_currentStage = m_totalStages; // Set to completed
        emit currentStageChanged();
        
        qInfo() << QString("[DapCheckInfoNode] Final result contains %1 networks").arg(m_resultList.size());
        emit finished();
        return;
    }
    
    deleteCurrentCommand();
    
    m_currentCommandType = m_commandStack.pop();
    
    // Update current stage (stages are counted from 1)
    m_currentStage = m_totalStages - m_commandStack.size();
    emit currentStageChanged();
    emit currentCommandTypeChanged();
    
    QString commandName = commandTypeToString(m_currentCommandType);
    
    qInfo() << QString("[DapCheckInfoNode] Starting command: %1 (stage %2/%3, %4 remaining)")
               .arg(commandName)
               .arg(m_currentStage)
               .arg(m_totalStages)
               .arg(m_commandStack.size());
    
    moveUnusableNetworksToResult(m_currentCommandType);
    
    if(m_netInfo.isEmpty())
    {
        qInfo() << QString("[DapCheckInfoNode] No networks available for command %1, skipping").arg(commandName);
        startNextCommand();
        return;
    }
    
    createCommand(m_currentCommandType);
}

void DapCheckInfoNode::createCommand(CommandType type)
{
    QString commandName = commandTypeToString(type);
    qInfo() << QString("[DapCheckInfoNode] Creating %1 command for %2 networks")
               .arg(commandName)
               .arg(m_netInfo.size());
    
    switch(type)
    {
        case CommandType::StakeList:
        {
            auto* cmd = new DapStakeListInfo();
            m_currentCommand = cmd;
            
            connect(cmd, &DapStakeListInfo::nodeInfoError,
                    this, &DapCheckInfoNode::onCommandErrorReceived);
            connect(cmd, &DapStakeListInfo::processingFinished,
                    this, &DapCheckInfoNode::onCommandProcessingFinished);

            QList<NetworkInfo> netInfo;
            for(const auto& item: m_netInfo)
            {
                NetworkInfo info;
                info.networkName = item.networkName;
                info.address = item.address;
                netInfo.append(info);
            }
            cmd->processNetworksInfo(netInfo);
            break;
        }
        case CommandType::WalletUpdate:
        {
            auto* cmd = new DapWalletUpdateInfo(m_serviceController);
            m_currentCommand = cmd;
            
            connect(cmd, &DapWalletUpdateInfo::walletUpdateError,
                    this, &DapCheckInfoNode::onCommandErrorReceived);
            connect(cmd, &DapWalletUpdateInfo::processingFinished,
                    this, &DapCheckInfoNode::onCommandProcessingFinished);
            
            cmd->startWalletUpdate();
            break;
        }
        case CommandType::TxHistory:
        {
            auto* cmd = new DapTxHistoryInfo();
            m_currentCommand = cmd;
            
            connect(cmd, &DapTxHistoryInfo::txHistoryError,
                    this, &DapCheckInfoNode::onCommandErrorReceived);
            connect(cmd, &DapTxHistoryInfo::processingFinished,
                    this, &DapCheckInfoNode::onCommandProcessingFinished);
            
            cmd->processNetworksInfo(m_netInfo);
            break;
        }
        case CommandType::SrvStakeCheck:
        {
            auto* cmd = new DapSrvStakeCheckInfo();
            m_currentCommand = cmd;
            
            connect(cmd, &DapSrvStakeCheckInfo::srvStakeCheckError,
                    this, &DapCheckInfoNode::onCommandErrorReceived);
            connect(cmd, &DapSrvStakeCheckInfo::processingFinished,
                    this, &DapCheckInfoNode::onCommandProcessingFinished);
            
            cmd->processNetworksInfo(m_netInfo);
            break;
        }
        case CommandType::NodeIP:
        {
            auto* cmd = new DapNodeIPInfo();
            m_currentCommand = cmd;
            
            connect(cmd, &DapNodeIPInfo::nodeIPError,
                    this, &DapCheckInfoNode::onCommandErrorReceived);
            connect(cmd, &DapNodeIPInfo::processingFinished,
                    this, &DapCheckInfoNode::onCommandProcessingFinished);
            
            cmd->processNetworksInfo(m_netInfo);
            break;
        }
        case CommandType::BlockCount:
        {
            auto* cmd = new DapBlockCountListInfo();
            m_currentCommand = cmd;

            connect(cmd, &DapBlockCountListInfo::blockCountInfoError,
                    this, &DapCheckInfoNode::onCommandErrorReceived);
            connect(cmd, &DapBlockCountListInfo::processingFinished,
                    this, &DapCheckInfoNode::onCommandProcessingFinished);

            cmd->processNetworksInfo(m_netInfo);
            break;
        }
        case CommandType::BlockListSigned:
        {
            auto* cmd = new DapBlockListSignedListInfo();
            m_currentCommand = cmd;
            
            connect(cmd, &DapBlockListSignedListInfo::blockListSignedInfoError,
                    this, &DapCheckInfoNode::onCommandErrorReceived);
            connect(cmd, &DapBlockListSignedListInfo::processingFinished,
                    this, &DapCheckInfoNode::onCommandProcessingFinished);

            cmd->startCheckingBlockListSigned(m_netInfo);
            break;
        }
        case CommandType::SrvStakeReward:
        {
            auto* cmd = new DapSrvStakeRewardInfo();
            m_currentCommand = cmd;

            connect(cmd, &DapSrvStakeRewardInfo::rewardInfoError,
                    this, &DapCheckInfoNode::onCommandErrorReceived);
            connect(cmd, &DapSrvStakeRewardInfo::processingFinished,
                    this, &DapCheckInfoNode::onCommandProcessingFinished);

            cmd->processNetworksInfo(m_netInfo);
            break;
        }
    }
}

void DapCheckInfoNode::deleteCurrentCommand()
{
    if(m_currentCommand)
    {
        m_currentCommand->deleteLater();
        m_currentCommand = nullptr;
    }
}



void DapCheckInfoNode::onCommandErrorReceived(int errorNumber, const QString& message)
{
    QString commandName = commandTypeToString(m_currentCommandType);
    
    qWarning() << QString("[DapCheckInfoNode] %1 Error %2: %3")
                  .arg(commandName)
                  .arg(errorNumber)
                  .arg(message);
    
    // Reset updating state and stages on error
    if (m_isUpdating) {
        m_isUpdating = false;
        emit isUpdatingChanged();
    }
    m_currentStage = 0;
    m_totalStages = 0;
    emit currentStageChanged();
    emit totalStagesChanged();
    
    emit nodeInfoError(errorNumber, message);
}

void DapCheckInfoNode::onCommandProcessingFinished()
{
    QString commandName = commandTypeToString(m_currentCommandType);
    
    qInfo() << QString("[DapCheckInfoNode] Command %1 finished, processing results").arg(commandName);
    
    processCommandResults(m_currentCommandType);
    
    qInfo() << QString("[DapCheckInfoNode] Results processed, starting next command");
    startNextCommand();
}

void DapCheckInfoNode::processCommandResults(CommandType type)
{
    switch(type)
    {
        case CommandType::StakeList:
        {
            auto* cmd = static_cast<DapStakeListInfo*>(m_currentCommand);
            auto stakeResult = cmd->getResults();

            for(auto& item: m_netInfo)
            {
                if(stakeResult.contains(item.networkName))
                {
                    item.addStakeData(stakeResult.value(item.networkName));
                    item.isActive = true;
                }
                item.addStakeData(DapGetConfigData::getMasterNodeData(item.networkName));
            }
            
            // addWalletName();
            break;
        }
        case CommandType::WalletUpdate:
        {
            qInfo() << "[DapCheckInfoNode] Wallet update stage completed";
            addWalletName();
            break;
        }
        case CommandType::TxHistory:
        {
            auto* cmd = static_cast<DapTxHistoryInfo*>(m_currentCommand);
            auto txHistoryResult = cmd->getResults();
            
            // Process items but keep them in m_netInfo for next commands
            for(auto& item: m_netInfo)
            {
                if(txHistoryResult.contains(item.networkName))
                {
                    item.addStakeData(txHistoryResult.value(item.networkName));
                }
            }
            addWalletName();
            break;
        }
        case CommandType::SrvStakeCheck:
        {
            auto* cmd = static_cast<DapSrvStakeCheckInfo*>(m_currentCommand);
            auto srvStakeResult = cmd->getResults();
            
            for(auto& item: m_netInfo)
            {
                if(srvStakeResult.contains(item.networkName))
                {
                    item.addStakeData(srvStakeResult.value(item.networkName));
                    item.isActive = true;
                }
            }
            break;
        }
        case CommandType::NodeIP:
        {
            auto* cmd = static_cast<DapNodeIPInfo*>(m_currentCommand);
            auto nodeIPResult = cmd->getResults();
            
            for(auto& item: m_netInfo)
            {
                if(nodeIPResult.contains(item.networkName))
                {
                    item.addStakeData(nodeIPResult.value(item.networkName));
                }
            }
            break;
        }
        case CommandType::BlockCount:
        {
            auto* cmd = static_cast<DapBlockCountListInfo*>(m_currentCommand);
            auto blockCountResult = cmd->getResults();

            for(auto& item: m_netInfo)
            {
                if(blockCountResult.contains(item.networkName))
                {
                    item.addStakeData(blockCountResult.value(item.networkName));
                }
            }
            break;
        }
        case CommandType::BlockListSigned:
        {
            auto* cmd = static_cast<DapBlockListSignedListInfo*>(m_currentCommand);
            auto blockListSignedResult = cmd->getResults();

            for(auto& item: m_netInfo)
            {
                if(blockListSignedResult.contains(item.networkName))
                {
                    item.addStakeData(blockListSignedResult.value(item.networkName));
                }
            }
            break;
        }
        case CommandType::SrvStakeReward:
        {
            auto* cmd = static_cast<DapSrvStakeRewardInfo*>(m_currentCommand);
            auto srvStakeRewardResult = cmd->getResults();

            for(auto& item: m_netInfo)
            {
                if(srvStakeRewardResult.contains(item.networkName))
                {
                    item.addStakeData(srvStakeRewardResult.value(item.networkName));
                }
            }
            break;
        }
    }
}

void DapCheckInfoNode::addWalletName()
{
    if(!m_serviceController)
    {
        return;
    }
    auto& walletsInfo = m_serviceController->getDataManager()->getWalletManager()->getWalletsInfo();
    
    for(auto& netItem : m_netInfo)
    {
        for(const auto& walletName : walletsInfo.keys())
        {
            const auto& walletInfo = walletsInfo[walletName];
            for(const auto& networkName : walletInfo.walletInfo.keys())
            {
                const auto& networkInfo = walletInfo.walletInfo[networkName];
                
                if(!netItem.txSenderAddr.isEmpty() && netItem.stakeWalletName.isEmpty() && 
                   networkInfo.address == netItem.txSenderAddr)
                {
                    netItem.stakeWalletName = walletInfo.walletName;
                    qInfo() << QString("[DapCheckInfoNode] Found stake wallet name '%1' for address '%2'")
                               .arg(netItem.stakeWalletName, netItem.txSenderAddr);
                }
                
                if(!netItem.rewardWalletAddress.isEmpty() && netItem.rewardWalletName.isEmpty() &&
                   networkInfo.address == netItem.rewardWalletAddress)
                {
                    netItem.rewardWalletName = walletInfo.walletName;
                    qInfo() << QString("[DapCheckInfoNode] Found reward wallet name '%1' for address '%2'")
                               .arg(netItem.rewardWalletName, netItem.rewardWalletAddress);
                }
            }

            if(!netItem.stakeWalletName.isEmpty() && !netItem.rewardWalletName.isEmpty())
                break;
        }
    }
}

void DapCheckInfoNode::initializeCommandStack(StackType stackType)
{
    if (!COMMAND_STACKS.contains(stackType))
    {
        qWarning() << QString("[DapCheckInfoNode] Unknown stack type: %1").arg(static_cast<int>(stackType));
        
        // Reset updating state and stages on error
        if (m_isUpdating) {
            m_isUpdating = false;
            emit isUpdatingChanged();
        }
        m_currentStage = 0;
        m_totalStages = 0;
        emit currentStageChanged();
        emit totalStagesChanged();
        
        emit finished();
        return;
    }

    QList<CommandType> commandSequence = COMMAND_STACKS.value(stackType);
    QList<CommandType> reversedSequence = commandSequence;
    std::reverse(reversedSequence.begin(), reversedSequence.end());
    m_commandStack = QStack<CommandType>(reversedSequence);
    
    // Initialize stage tracking
    m_totalStages = commandSequence.size();
    m_currentStage = 0;
    emit totalStagesChanged();
    emit currentStageChanged();
    
    QString stackName = stackTypeToString(stackType);
    
    qInfo() << QString("[DapCheckInfoNode] Initialized command stack '%1' with %2 commands")
               .arg(stackName)
               .arg(m_commandStack.size());
}

QString DapCheckInfoNode::commandTypeToString(CommandType type)
{
    return QMetaEnum::fromType<DapCheckInfoNode::CommandType>().valueToKey(static_cast<int>(type));
}

QString DapCheckInfoNode::stackTypeToString(StackType type)
{
    return QMetaEnum::fromType<DapCheckInfoNode::StackType>().valueToKey(static_cast<int>(type));
}

void DapCheckInfoNode::startDataUpdate()
{
    if (!m_isUpdating) {
        m_isUpdating = true;
        emit isUpdatingChanged();
        qInfo() << "[DapCheckInfoNode] Data update started manually";
    }
}

void DapCheckInfoNode::stopDataUpdate()
{
    if (m_isUpdating) {
        m_isUpdating = false;
        emit isUpdatingChanged();
        m_currentStage = 0;
        m_totalStages = 0;
        emit currentStageChanged();
        emit totalStagesChanged();
        qInfo() << "[DapCheckInfoNode] Data update stopped manually";
    }
}

void DapCheckInfoNode::moveUnusableNetworksToResult(CommandType type)
{
    QString commandName = commandTypeToString(type);
    int initialCount = m_netInfo.size();
    
    auto it = m_netInfo.begin();
    while(it != m_netInfo.end())
    {
        bool hasRequiredData = false;

        switch(type)
        {
            case CommandType::StakeList:
                hasRequiredData = !it->networkName.isEmpty() && !it->address.isEmpty();
                break;
                
            case CommandType::WalletUpdate:
                hasRequiredData = !it->networkName.isEmpty();
                break;
                
            case CommandType::TxHistory:
                hasRequiredData = !it->networkName.isEmpty() && !it->txHash.isEmpty();
                break;
                
            case CommandType::SrvStakeCheck:
                hasRequiredData = !it->networkName.isEmpty() && !it->txHash.isEmpty();
                break;
                
            case CommandType::NodeIP:
                hasRequiredData = !it->networkName.isEmpty() && !it->address.isEmpty();
                break;
                
            case CommandType::BlockCount:
                hasRequiredData = !it->networkName.isEmpty() && !it->address.isEmpty();
                break;
                
            case CommandType::BlockListSigned:
                hasRequiredData = !it->networkName.isEmpty() && !it->pKeyHash.isEmpty();
                break;
                
            case CommandType::SrvStakeReward:
                hasRequiredData = !it->networkName.isEmpty() && !it->address.isEmpty();
                break;
        }
        
        if(hasRequiredData)
        {
            ++it;
        }
        else
        {
            qDebug() << QString("[DapCheckInfoNode] Moving network '%1' to result - missing required data for %2")
                        .arg(it->networkName, commandName);
            
            m_resultList.append(*it);
            it = m_netInfo.erase(it);
        }
    }
    
    int finalCount = m_netInfo.size();
    int movedCount = initialCount - finalCount;
    
    if(movedCount > 0)
    {
        qInfo() << QString("[DapCheckInfoNode] Command %1: %2 networks remain for processing (%3 moved to results)")
                   .arg(commandName)
                   .arg(finalCount)
                   .arg(movedCount);
    }
    else
    {
        qDebug() << QString("[DapCheckInfoNode] All %1 networks suitable for %2")
                    .arg(finalCount)
                    .arg(commandName);
    }
}
