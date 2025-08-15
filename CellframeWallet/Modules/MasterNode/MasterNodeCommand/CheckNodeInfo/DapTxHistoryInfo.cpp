#include "DapTxHistoryInfo.h"
#include "Helpers/CommandKeys.h"
#include <QJsonObject>

DapTxHistoryInfo::DapTxHistoryInfo()
    : DapTxHistoryCommand()
    , m_currentIndex(0)
    , m_isFinished(true)
{
}

DapTxHistoryInfo::~DapTxHistoryInfo()
{
}

void DapTxHistoryInfo::processNetworksInfo(const QList<DapExtendedNetworkInfo>& netInfo)
{
    if(netInfo.isEmpty())
    {
        qInfo() << "[DapTxHistoryInfo] Empty network info list provided";
        finishProcessing();
        return;
    }
    
    QList<DapExtendedNetworkInfo> filteredNetInfo;
    for(const auto& network : netInfo)
    {
        if(!network.txHash.isEmpty())
        {
            filteredNetInfo.append(network);
        }
    }
    
    if(filteredNetInfo.isEmpty())
    {
        qInfo() << "[DapTxHistoryInfo] No networks with txHash found";
        finishProcessing();
        return;
    }
    
    m_netsInformation = filteredNetInfo;
    m_currentIndex = 0;
    m_isFinished = false;
    m_resultInfo.clear();
    
    qInfo() << QString("[DapTxHistoryInfo] Starting sequential processing of %1 networks with txHash").arg(filteredNetInfo.size());
    
    processNextTxHistory();
}

void DapTxHistoryInfo::processNextTxHistory()
{
    if (m_currentIndex >= m_netsInformation.size())
    {
        qInfo() << QString("[DapTxHistoryInfo] Finished processing all %1 networks").arg(m_netsInformation.size());
        finishProcessing();
        return;
    }
    
    const DapExtendedNetworkInfo& currentNetwork = m_netsInformation[m_currentIndex];
    
    qInfo() << QString("[DapTxHistoryInfo] Processing network %1/%2: %3 - txHash: %4")
               .arg(m_currentIndex + 1)
               .arg(m_netsInformation.size())
               .arg(currentNetwork.networkName)
               .arg(currentNetwork.txHash);
    
    getTxHistory(currentNetwork.networkName, currentNetwork.txHash);
}

void DapTxHistoryInfo::finishProcessing()
{
    m_isFinished = true;
    emit processingFinished();
}

void DapTxHistoryInfo::txHistoryFound(const QJsonObject& txHistory)
{
    qInfo() << QString("[DapTxHistoryInfo] Transaction history found for network: %1").arg(m_networkName);
    
    m_resultInfo[m_networkName] = txHistory.toVariantMap();
    
    emit txHistoryReceived(txHistory);
    
    m_currentIndex++;
    processNextTxHistory();
}

void DapTxHistoryInfo::errorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapTxHistoryInfo] Error %1: %2 for network: %3").arg(errorNumber).arg(message).arg(m_networkName);

    emit txHistoryError(errorNumber, message);
    
    m_currentIndex++;
    processNextTxHistory();
}

void DapTxHistoryInfo::txHistoryNotFound()
{
    qInfo() << QString("[DapTxHistoryInfo] Transaction history not found for network: %1").arg(m_networkName);
       
    m_currentIndex++;
    processNextTxHistory();
} 
