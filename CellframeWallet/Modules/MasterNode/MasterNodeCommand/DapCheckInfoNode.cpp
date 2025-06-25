#include "DapCheckInfoNode.h"

DapCheckInfoNode::DapCheckInfoNode(DapServiceController *serviceController)
    : DapAbstractMasterNodeCommand()
    , m_stakeListInfo(new DapStakeListInfo())
{
    // Connect signals from DapStakeListInfo to our slots
    connect(m_stakeListInfo, &DapStakeListInfo::nodeInfoReceived, 
            this, &DapCheckInfoNode::onNodeFound);
    connect(m_stakeListInfo, &DapStakeListInfo::nodeInfoError, 
            this, &DapCheckInfoNode::onErrorReceived);
    connect(m_stakeListInfo, &DapStakeListInfo::processingFinished, 
            this, &DapCheckInfoNode::onProcessingFinished);
}

DapCheckInfoNode::~DapCheckInfoNode()
{
    if (m_stakeListInfo)
    {
        delete m_stakeListInfo;
        m_stakeListInfo = nullptr;
    }
}

void DapCheckInfoNode::checkInfo(const QList<NetworkInfo> &netInfo)
{
    if(netInfo.isEmpty())
    {
        emit finished();
        return;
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

void DapCheckInfoNode::onNodeFound(const QJsonObject& nodeInfo)
{
    qInfo() << QString("[DapCheckInfoNode] Node found in network");
    emit nodeInfoReceived(nodeInfo);
}

void DapCheckInfoNode::onErrorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapCheckInfoNode] Error %1: %2").arg(errorNumber).arg(message);
    emit nodeInfoError(errorNumber, message);
}

void DapCheckInfoNode::onProcessingFinished()
{
    qInfo() << QString("[DapCheckInfoNode] All nodes processing finished");
    emit finished();
}

