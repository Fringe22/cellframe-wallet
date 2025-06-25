#include "DapStakeListInfo.h"
#include "Helpers/CommandKeys.h"
#include <QJsonObject>

DapStakeListInfo::DapStakeListInfo()
    : DapStakeListCommand()
    , m_currentIndex(0)
    , m_isFinished(true)
{
}

DapStakeListInfo::~DapStakeListInfo()
{
}

void DapStakeListInfo::processNetworksInfo(const QList<NetworkInfo>& netInfo)
{
    if(netInfo.isEmpty())
    {
        qInfo() << "[DapStakeListInfo] Empty network info list provided";
        finishProcessing();
        return;
    }
    
    m_netsInformation = netInfo;
    m_currentIndex = 0;
    m_isFinished = false;
    m_resultInfo.clear();
    
    qInfo() << QString("[DapStakeListInfo] Starting sequential processing of %1 nodes").arg(netInfo.size());
    
    processNextNode();
}

void DapStakeListInfo::processNextNode()
{
    if (m_currentIndex >= m_netsInformation.size())
    {
        qInfo() << QString("[DapStakeListInfo] Finished processing all %1 nodes").arg(m_netsInformation.size());
        finishProcessing();
        return;
    }
    
    const NetworkInfo& currentNode = m_netsInformation[m_currentIndex];
    
    qInfo() << QString("[DapStakeListInfo] Processing node %1/%2: %3 - %4")
               .arg(m_currentIndex + 1)
               .arg(m_netsInformation.size())
               .arg(currentNode.networkName)
               .arg(currentNode.address);
    
    getListKeys(currentNode.networkName, currentNode.address);
}

void DapStakeListInfo::finishProcessing()
{
    m_isFinished = true;
    emit processingFinished();
}

void DapStakeListInfo::nodeFound(const QJsonObject& nodeInfo)
{
    qInfo() << QString("[DapStakeListInfo] Node found in network");
    
    QVariantMap nodeData;
    
    for (auto it = nodeInfo.begin(); it != nodeInfo.end(); ++it)
    {
        QString key = it.key();
        QJsonValue value = it.value();
        
        nodeData[key] = value.toString();
    }

    QString nodeAddr = nodeInfo.value(Dap::JsonKeys::NODE_ADDR).toString();
    if (!nodeAddr.isEmpty())
    {
        m_resultInfo[nodeAddr] = nodeData;
        qInfo() << QString("[DapStakeListInfo] Saved node info for address: %1").arg(nodeAddr);
    }
    else
    {
        qWarning() << "[DapStakeListInfo] Node address is empty, cannot save to result info";
    }
    
    m_currentIndex++;
    processNextNode();
}

void DapStakeListInfo::errorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapStakeListInfo] Error %1: %2").arg(errorNumber).arg(message);

    m_currentIndex++;
    processNextNode();
}

void DapStakeListInfo::nodeNotFound()
{
    qInfo() << QString("[DapStakeListInfo] Node not found in network");
       
    m_currentIndex++;
    processNextNode();
}
