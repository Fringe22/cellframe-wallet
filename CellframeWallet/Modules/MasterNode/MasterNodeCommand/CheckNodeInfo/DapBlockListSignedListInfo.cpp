#include "DapBlockListSignedListInfo.h"
#include "../DapBlockListSignedListCommand.h"
#include "Helpers/CommandKeys.h"
#include <QJsonObject>
#include <QJsonDocument>

DapBlockListSignedListInfo::DapBlockListSignedListInfo(QObject *parent)
    : DapBlockListSignedListCommand(parent)
    , m_currentIndex(0)
    , m_isFinished(true)
{
}

void DapBlockListSignedListInfo::startCheckingBlockListSigned(const QList<DapExtendedNetworkInfo>& networkInfoList)
{
    if(networkInfoList.isEmpty())
    {
        qInfo() << "[DapBlockListSignedListInfo] Empty network info list provided";
        finishProcessing();
        return;
    }
    
    m_networkInfoList = networkInfoList;
    m_currentIndex = 0;
    m_isFinished = false;
    m_resultInfo.clear();
    
    qInfo() << QString("[DapBlockListSignedListInfo] Starting sequential processing of %1 networks")
               .arg(networkInfoList.size());
    
    processNextNode();
}

void DapBlockListSignedListInfo::processNextNode()
{
    while (m_currentIndex < m_networkInfoList.size())
    {
        const DapExtendedNetworkInfo& currentNetwork = m_networkInfoList[m_currentIndex];
        
        if (!currentNetwork.pKeyHash.isEmpty())
        {
            qInfo() << QString("[DapBlockListSignedListInfo] Processing network %1/%2: %3")
                       .arg(m_currentIndex + 1)
                       .arg(m_networkInfoList.size())
                       .arg(currentNetwork.networkName);
            
            getBlockListSigned(currentNetwork.networkName, currentNetwork.pKeyHash);
            return;
        }
        else
        {
            qInfo() << QString("[DapBlockListSignedListInfo] Skipping network %1: missing pKeyHash")
                       .arg(currentNetwork.networkName);
            m_currentIndex++;
        }
    }
    
    qInfo() << QString("[DapBlockListSignedListInfo] Finished processing all %1 networks")
               .arg(m_networkInfoList.size());
    finishProcessing();
}

void DapBlockListSignedListInfo::finishProcessing()
{
    m_isFinished = true;
    emit processingFinished();
}

void DapBlockListSignedListInfo::getBlockListSigned(const QString& network, const QString& pKeyHash)
{
    DapBlockListSignedListCommand::getBlockListSigned(network, pKeyHash);
}

void DapBlockListSignedListInfo::blockListSignedFound(const QJsonObject& blockListSignedInfo)
{
    qInfo() << QString("[DapBlockListSignedListInfo] Block list signed found for network %1")
               .arg(m_networkName);
    
    QVariantMap blockListSignedData;
    
    if (blockListSignedInfo.contains(Dap::JsonKeys::TOTAL_BLOCKS))
    {
        int totalBlocks = blockListSignedInfo[Dap::JsonKeys::TOTAL_BLOCKS].toInt();
        blockListSignedData[Dap::JsonKeys::TOTAL_BLOCKS] = totalBlocks;
        
        qInfo() << QString("[DapBlockListSignedListInfo] Network %1 has %2 total blocks")
                   .arg(m_networkName)
                   .arg(totalBlocks);
    }
    
    blockListSignedData[Dap::JsonKeys::NETWORK_NAME] = m_networkName;

    m_resultInfo[m_networkName] = blockListSignedData;
    
    qInfo() << QString("[DapBlockListSignedListInfo] Network %1 total blocks data saved")
               .arg(m_networkName);
    
    m_currentIndex++;
    processNextNode();
}

void DapBlockListSignedListInfo::errorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapBlockListSignedListInfo] Error %1: %2")
                  .arg(errorNumber)
                  .arg(message);

    emit blockListSignedInfoError(errorNumber, message);
    
    m_currentIndex++;
    processNextNode();
}

void DapBlockListSignedListInfo::blockListSignedNotFound()
{
    qInfo() << QString("[DapBlockListSignedListInfo] Block list signed not found for network %1")
               .arg(m_networkName);
    
    m_currentIndex++;
    processNextNode();
} 