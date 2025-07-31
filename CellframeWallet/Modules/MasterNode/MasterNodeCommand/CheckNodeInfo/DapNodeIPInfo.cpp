#include "DapNodeIPInfo.h"
#include "Helpers/CommandKeys.h"
#include <QJsonObject>

DapNodeIPInfo::DapNodeIPInfo()
    : DapNodeIPCommand()
    , m_currentIndex(0)
    , m_isFinished(true)
{
}

DapNodeIPInfo::~DapNodeIPInfo()
{
}

void DapNodeIPInfo::processNetworksInfo(const QList<DapExtendedNetworkInfo>& netInfo)
{
    if(netInfo.isEmpty())
    {
        qInfo() << "[DapNodeIPInfo] Empty network info list provided";
        finishProcessing();
        return;
    }
    
    QList<DapExtendedNetworkInfo> filteredNetInfo;
    for(const auto& network : netInfo)
    {
        if(!network.address.isEmpty())
        {
            filteredNetInfo.append(network);
        }
    }
    
    if(filteredNetInfo.isEmpty())
    {
        qInfo() << "[DapNodeIPInfo] No networks with address found";
        finishProcessing();
        return;
    }
    
    m_netsInformation = filteredNetInfo;
    m_currentIndex = 0;
    m_isFinished = false;
    m_resultInfo.clear();
    
    qInfo() << QString("[DapNodeIPInfo] Starting sequential processing of %1 networks with address").arg(filteredNetInfo.size());
    
    processNextNode();
}

void DapNodeIPInfo::processNextNode()
{
    if (m_currentIndex >= m_netsInformation.size())
    {
        qInfo() << QString("[DapNodeIPInfo] Finished processing all %1 networks").arg(m_netsInformation.size());
        finishProcessing();
        return;
    }
    
    const DapExtendedNetworkInfo& currentNetwork = m_netsInformation[m_currentIndex];
    
    qInfo() << QString("[DapNodeIPInfo] Processing network %1/%2: %3 - address: %4")
               .arg(m_currentIndex + 1)
               .arg(m_netsInformation.size())
               .arg(currentNetwork.networkName, currentNetwork.address);
    
    getNodeIP(currentNetwork.networkName, currentNetwork.address);
}

void DapNodeIPInfo::finishProcessing()
{
    m_isFinished = true;
    emit processingFinished();
}

void DapNodeIPInfo::nodeIPFound(const QJsonObject& nodeInfo)
{
    qInfo() << QString("[DapNodeIPInfo] Node IP found for network: %1").arg(m_networkName);
    
    m_resultInfo[m_networkName] = nodeInfo.toVariantMap();
    
    emit nodeIPReceived(nodeInfo);
    
    m_currentIndex++;
    processNextNode();
}

void DapNodeIPInfo::errorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapNodeIPInfo] Error %1: %2 for network: %3").arg(errorNumber).arg(message).arg(m_networkName);

    emit nodeIPError(errorNumber, message);
    
    m_currentIndex++;
    processNextNode();
}

void DapNodeIPInfo::nodeIPNotFound()
{
    qInfo() << QString("[DapNodeIPInfo] Node IP not found for network: %1").arg(m_networkName);
       
    m_currentIndex++;
    processNextNode();
} 
