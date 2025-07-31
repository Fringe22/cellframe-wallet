#include "DapBlockCountListInfo.h"
#include "Helpers/CommandKeys.h"
#include <QJsonObject>
#include <QJsonDocument>

DapBlockCountListInfo::DapBlockCountListInfo()
    : DapBlockCountListCommand()
    , m_currentIndex(0)
    , m_isFinished(true)
{
}

DapBlockCountListInfo::~DapBlockCountListInfo()
{
}

void DapBlockCountListInfo::processNetworksInfo(const QList<DapExtendedNetworkInfo>& netInfo)
{
    if(netInfo.isEmpty())
    {
        qInfo() << "[DapBlockCountListInfo] Empty network info list provided";
        finishProcessing();
        return;
    }
    
    m_netsInformation = netInfo;
    m_currentIndex = 0;
    m_isFinished = false;
    m_resultInfo.clear();
    
    qInfo() << QString("[DapBlockCountListInfo] Starting sequential processing of %1 networks")
               .arg(netInfo.size());
    
    processNextNode();
}

void DapBlockCountListInfo::processNextNode()
{
    if (m_currentIndex >= m_netsInformation.size())
    {
        qInfo() << QString("[DapBlockCountListInfo] Finished processing all %1 networks")
                   .arg(m_netsInformation.size());
        finishProcessing();
        return;
    }
    
    const DapExtendedNetworkInfo& currentNetwork = m_netsInformation[m_currentIndex];
    
    qInfo() << QString("[DapBlockCountListInfo] Processing network %1/%2: %3")
               .arg(m_currentIndex + 1)
               .arg(m_netsInformation.size())
               .arg(currentNetwork.networkName);
    
    getBlockCount(currentNetwork.networkName, currentNetwork.address);
}

void DapBlockCountListInfo::finishProcessing()
{
    m_isFinished = true;
    emit processingFinished();
}

void DapBlockCountListInfo::blockCountFound(const QJsonObject& blockCountInfo)
{
    qInfo() << QString("[DapBlockCountListInfo] Block count found for network %1")
               .arg(m_networkName);
    
    QVariantMap blockCountData;
    
    // Process the standardized response from DapBlockCountCommand
    if (blockCountInfo.contains(Dap::JsonKeys::NETWORK_NAME))
    {
        blockCountData[Dap::JsonKeys::NETWORK_NAME] = blockCountInfo[Dap::JsonKeys::NETWORK_NAME].toString();
    }
    
    if (blockCountInfo.contains(Dap::JsonKeys::BLOCKS_COUNT))
    {
        int blocksCount = blockCountInfo[Dap::JsonKeys::BLOCKS_COUNT].toInt();
        blockCountData[Dap::JsonKeys::BLOCKS_COUNT] = blocksCount;
        
        qInfo() << QString("[DapBlockCountListInfo] Network %1 has %2 blocks")
                   .arg(m_networkName)
                   .arg(blocksCount);
    }
    
    // Also store any additional data
    for (auto it = blockCountInfo.begin(); it != blockCountInfo.end(); ++it)
    {
        QString key = it.key();
        QJsonValue value = it.value();
        
        if (key != Dap::JsonKeys::NETWORK_NAME && key != Dap::JsonKeys::BLOCKS_COUNT) // Avoid duplicates
        {
            if (value.isDouble())
            {
                blockCountData[key] = value.toDouble();
            }
            else if (value.isString())
            {
                blockCountData[key] = value.toString();
            }
            else
            {
                blockCountData[key] = value.toVariant();
            }
        }
    }

    m_resultInfo[m_networkName] = blockCountData;
    
    m_currentIndex++;
    processNextNode();
}

void DapBlockCountListInfo::errorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapBlockCountListInfo] Error %1: %2")
                  .arg(errorNumber)
                  .arg(message);

    m_currentIndex++;
    processNextNode();
}

void DapBlockCountListInfo::blockCountNotFound()
{
    qInfo() << QString("[DapBlockCountListInfo] Block count not found for network %1")
               .arg(m_networkName);
       
    m_currentIndex++;
    processNextNode();
} 
