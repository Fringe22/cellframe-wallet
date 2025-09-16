#include "DapSrvStakeCheckInfo.h"

DapSrvStakeCheckInfo::DapSrvStakeCheckInfo(QObject *parent)
    : DapSrvStakeCheckCommand(parent)
    , m_currentIndex(0)
    , m_isFinished(true)
{
}

DapSrvStakeCheckInfo::~DapSrvStakeCheckInfo()
{
}

void DapSrvStakeCheckInfo::processNetworksInfo(const QList<DapExtendedNetworkInfo>& networksInfo)
{
    if(networksInfo.isEmpty())
    {
        qInfo() << "[DapSrvStakeCheckInfo] Empty network info list provided";
        finishProcessing();
        return;
    }
    
    QList<DapExtendedNetworkInfo> filteredNetInfo;
    for(const auto& network : networksInfo)
    {
        if(!network.txHash.isEmpty())
        {
            filteredNetInfo.append(network);
        }
    }
    
    if(filteredNetInfo.isEmpty())
    {
        qInfo() << "[DapSrvStakeCheckInfo] No networks with txHash found";
        finishProcessing();
        return;
    }

    m_networksToProcess = filteredNetInfo;
    m_currentIndex = 0;
    m_isFinished = false;
    m_results.clear();
    
    qInfo() << QString("[DapSrvStakeCheckInfo] Starting sequential processing of %1 networks with txHash").arg(filteredNetInfo.size());
    
    processNextNetwork();
}

void DapSrvStakeCheckInfo::processNextNetwork()
{
    if (m_currentIndex >= m_networksToProcess.size())
    {
        qInfo() << QString("[DapSrvStakeCheckInfo] Finished processing all %1 networks").arg(m_networksToProcess.size());
        finishProcessing();
        return;
    }
    
    const DapExtendedNetworkInfo& currentNetwork = m_networksToProcess[m_currentIndex];
    
    qInfo() << QString("[DapSrvStakeCheckInfo] Processing network %1/%2: %3 - txHash: %4")
               .arg(m_currentIndex + 1)
               .arg(m_networksToProcess.size())
               .arg(currentNetwork.networkName)
               .arg(currentNetwork.txHash);
    
    getSrvStakeCheckData(currentNetwork.networkName, currentNetwork.txHash);
}

void DapSrvStakeCheckInfo::finishProcessing()
{
    m_isFinished = true;
    emit processingFinished();
}

void DapSrvStakeCheckInfo::srvStakeCheckFound(const QVariantMap& srvStakeData)
{
    qInfo() << QString("[DapSrvStakeCheckInfo] SrvStake check data found for network: %1").arg(m_networkName);
    
    m_results[m_networkName] = srvStakeData;
    
    emit srvStakeCheckReceived(srvStakeData);
    
    m_currentIndex++;
    processNextNetwork();
}

void DapSrvStakeCheckInfo::errorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapSrvStakeCheckInfo] Error %1: %2 for network: %3").arg(errorNumber).arg(message).arg(m_networkName);

    emit srvStakeCheckError(errorNumber, message);
    
    m_currentIndex++;
    processNextNetwork();
}

void DapSrvStakeCheckInfo::srvStakeCheckNotFound()
{
    qInfo() << QString("[DapSrvStakeCheckInfo] SrvStake check data not found for network: %1").arg(m_networkName);
       
    m_currentIndex++;
    processNextNetwork();
}


