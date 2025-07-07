#include "DapSrvStakeRewardInfo.h"
#include "Helpers/CommandKeys.h"
#include <QJsonArray>
#include <QJsonObject>

DapSrvStakeRewardInfo::DapSrvStakeRewardInfo()
    : DapSrvStakeRewardCommand()
    , m_currentIndex(0)
    , m_isFinished(true)
{
}

DapSrvStakeRewardInfo::~DapSrvStakeRewardInfo()
{
}

void DapSrvStakeRewardInfo::processNetworksInfo(const QList<DapExtendedNetworkInfo>& networkInfoList)
{
    if (networkInfoList.isEmpty())
    {
        qInfo() << "[DapSrvStakeRewardInfo] Empty network info list provided";
        finishProcessing();
        return;
    }
    
    m_networkInfoList = networkInfoList;
    m_currentIndex = 0;
    m_isFinished = false;
    m_resultInfo.clear();
    
    qInfo() << QString("[DapSrvStakeRewardInfo] Starting sequential processing of %1 networks")
               .arg(networkInfoList.size());
    
    processNextNode();
}

void DapSrvStakeRewardInfo::processNextNode()
{
    if (m_currentIndex >= m_networkInfoList.size())
    {
        qInfo() << QString("[DapSrvStakeRewardInfo] Finished processing all %1 networks")
                   .arg(m_networkInfoList.size());
        finishProcessing();
        return;
    }
    
    const DapExtendedNetworkInfo& currentNetwork = m_networkInfoList[m_currentIndex];
    
    qInfo() << QString("[DapSrvStakeRewardInfo] Processing network %1/%2: %3 - %4")
               .arg(m_currentIndex + 1)
               .arg(m_networkInfoList.size())
               .arg(currentNetwork.networkName)
               .arg(currentNetwork.address);
    
    getReward(currentNetwork.networkName, currentNetwork.address);
}

void DapSrvStakeRewardInfo::finishProcessing()
{
    m_isFinished = true;
    emit processingFinished();
}

void DapSrvStakeRewardInfo::rewardFound(const QJsonObject& rewardInfo)
{
    qInfo() << QString("[DapSrvStakeRewardInfo] Reward info found for network %1")
               .arg(rewardInfo.value("networkName").toString());
    
    QVariantMap rewardData;
    
    if (rewardInfo.contains(Dap::JsonKeys::REWARDS_COINS_TOTAL))
    {
        rewardData[Dap::JsonKeys::REWARDS_COINS_TOTAL] = 
            rewardInfo.value(Dap::JsonKeys::REWARDS_COINS_TOTAL).toString();
    }
    
    rewardData["networkName"] = rewardInfo.value("networkName").toString();
    rewardData["nodeAddr"] = rewardInfo.value("nodeAddr").toString();

    m_resultInfo[m_networkName] = rewardData;
    
    m_currentIndex++;
    processNextNode();
}

void DapSrvStakeRewardInfo::errorReceived(int errorNumber, const QString& message)
{
    qWarning() << QString("[DapSrvStakeRewardInfo] Error %1: %2").arg(errorNumber).arg(message);

    m_currentIndex++;
    processNextNode();
}

void DapSrvStakeRewardInfo::rewardNotFound()
{
    qInfo() << QString("[DapSrvStakeRewardInfo] Reward info not found for network %1")
               .arg(m_networkName);
    
    m_currentIndex++;
    processNextNode();
} 
