#include "DapCheckInfoNode.h"
#include "CheckNodeInfo/DapGetConfigData.h"

DapCheckInfoNode::DapCheckInfoNode(DapServiceController *serviceController)
    : DapAbstractMasterNodeCommand()
    , m_serviceController(serviceController)
    , m_stakeListInfo(new DapStakeListInfo())
    , m_txHistoryInfo(new DapTxHistoryInfo())
    , m_srvStakeCheckInfo(new DapSrvStakeCheckInfo())
{
    connect(m_stakeListInfo, &DapStakeListInfo::nodeInfoError,
            this, &DapCheckInfoNode::onStakeListErrorReceived);
    connect(m_stakeListInfo, &DapStakeListInfo::processingFinished, 
            this, &DapCheckInfoNode::onStakeListProcessingFinished);
            
    connect(m_txHistoryInfo, &DapTxHistoryInfo::txHistoryError,
            this, &DapCheckInfoNode::onTxHistoryErrorReceived);
    connect(m_txHistoryInfo, &DapTxHistoryInfo::processingFinished, 
            this, &DapCheckInfoNode::onTxHistoryProcessingFinished);
            
    connect(m_srvStakeCheckInfo, &DapSrvStakeCheckInfo::srvStakeCheckError,
            this, &DapCheckInfoNode::onSrvStakeCheckErrorReceived);
    connect(m_srvStakeCheckInfo, &DapSrvStakeCheckInfo::processingFinished, 
            this, &DapCheckInfoNode::onSrvStakeCheckProcessingFinished);
}

DapCheckInfoNode::~DapCheckInfoNode()
{
    if (m_stakeListInfo)
    {
        delete m_stakeListInfo;
        m_stakeListInfo = nullptr;
    }
    if (m_txHistoryInfo)
    {
        delete m_txHistoryInfo;
        m_txHistoryInfo = nullptr;
    }
    if (m_srvStakeCheckInfo)
    {
        delete m_srvStakeCheckInfo;
        m_srvStakeCheckInfo = nullptr;
    }
}

void DapCheckInfoNode::checkInfo(const QList<NetworkInfo> &netInfo)
{
    if(netInfo.isEmpty())
    {
        emit finished();
        return;
    }
    m_netInfo.clear();
    for(const auto& item: netInfo)
    {
        m_netInfo.append(item);
    }

    qInfo() << QString("[DapCheckInfoNode] Starting check for %1 networks").arg(netInfo.size());
    
    m_stakeListInfo->processNetworksInfo(netInfo);
}

void DapCheckInfoNode::checkNodeInfo(const QString& network, const QString& nodeAddr)
{
    QList<NetworkInfo> singleNode;
    NetworkInfo nodeInfo;
    nodeInfo.networkName = network;
    nodeInfo.address = nodeAddr;
    singleNode.append(nodeInfo);
    
    m_stakeListInfo->processNetworksInfo(singleNode);
}

void DapCheckInfoNode::checkTxHistoryInfo()
{
    if(m_netInfo.isEmpty())
    {
        qInfo() << "[DapCheckInfoNode] No extended network info available for tx history check";
        return;
    }
    
    qInfo() << QString("[DapCheckInfoNode] Starting tx history check for %1 networks").arg(m_netInfo.size());
    
    m_txHistoryInfo->processNetworksInfo(m_netInfo);
}

void DapCheckInfoNode::checkSrvStakeInfo()
{
    if(m_netInfo.isEmpty())
    {
        qInfo() << "[DapCheckInfoNode] No extended network info available for srv stake check";
        return;
    }
    
    bool hasTxHash = false;
    for(const auto& item: m_netInfo)
    {
        if(!item.txHash.isEmpty())
        {
            hasTxHash = true;
            break;
        }
    }
    
    if(!hasTxHash)
    {
        qInfo() << "[DapCheckInfoNode] No networks with txHash found, skipping srv stake check";
        emit finished();
        return;
    }
    
    qInfo() << QString("[DapCheckInfoNode] Starting srv stake check for %1 networks").arg(m_netInfo.size());
    
    m_srvStakeCheckInfo->processNetworksInfo(m_netInfo);
}

void DapCheckInfoNode::onStakeListErrorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapCheckInfoNode] Error %1: %2").arg(errorNumber).arg(message);
    emit nodeInfoError(errorNumber, message);
}

void DapCheckInfoNode::onTxHistoryErrorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapCheckInfoNode] Tx History Error %1: %2").arg(errorNumber).arg(message);
    emit nodeInfoError(errorNumber, message);
}

void DapCheckInfoNode::onSrvStakeCheckErrorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapCheckInfoNode] Srv Stake Check Error %1: %2").arg(errorNumber).arg(message);
    emit nodeInfoError(errorNumber, message);
}

void DapCheckInfoNode::onTxHistoryProcessingFinished()
{
    qInfo() << QString("[DapCheckInfoNode] All tx history processing finished");
    auto txHistoryResult = m_txHistoryInfo->getResults();
    
    for(auto& item: m_netInfo)
    {
        if(txHistoryResult.contains(item.networkName))
        {
            item.addStakeData(txHistoryResult.value(item.networkName));
        }
    }
    addWalletName();
    
    // After wallet name resolution, start srv stake check
    checkSrvStakeInfo();
}

void DapCheckInfoNode::onSrvStakeCheckProcessingFinished()
{
    qInfo() << QString("[DapCheckInfoNode] All srv stake check processing finished");
    auto srvStakeResult = m_srvStakeCheckInfo->getResults();
    for(auto& item: m_netInfo)
    {
        if(srvStakeResult.contains(item.networkName))
        {
            item.addStakeData(srvStakeResult.value(item.networkName));
            item.isActive = true;
        }
    }
    emit finished();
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

void DapCheckInfoNode::onStakeListProcessingFinished()
{
    qInfo() << QString("[DapCheckInfoNode] All nodes processing finished");
    auto stakeResult = m_stakeListInfo->getResults();
    for(auto& item: m_netInfo)
    {
        if(stakeResult.contains(item.networkName))
        {
            item.addStakeData(stakeResult.value(item.networkName));
            item.isActive = true;
        }
        item.addStakeData(DapGetConfigData::getMasterNodeData(item.networkName));
    }

    bool hasTxHash = false;
    for(const auto& item: m_netInfo)
    {
        if(!item.txHash.isEmpty())
        {
            hasTxHash = true;
            break;
        }
    }
    
    if(hasTxHash)
    {
        qInfo() << "[DapCheckInfoNode] Starting tx history processing";
        checkTxHistoryInfo();
    }
    else
    {
        qInfo() << "[DapCheckInfoNode] No networks with txHash found, skipping tx history and srv stake check";
        emit finished();
    }
}

