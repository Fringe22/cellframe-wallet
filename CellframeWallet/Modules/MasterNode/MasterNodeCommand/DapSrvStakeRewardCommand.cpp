#include "DapSrvStakeRewardCommand.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "NodeGlobals.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include "CommandKeys.h"

DapSrvStakeRewardCommand::DapSrvStakeRewardCommand()
    : DapAbstractMasterNodeCommand()
{
}

DapSrvStakeRewardCommand::~DapSrvStakeRewardCommand()
{
}

void DapSrvStakeRewardCommand::getReward(const QString &network, const QString &nodeAddr)
{
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, network},
                          {Dap::KeysParam::ADDR, nodeAddr},
                          {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};
    
    m_networkName = network;
    m_nodeAddr = nodeAddr;
    
    AppCommandRunner::runWithSession("DapGetRewardCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapSrvStakeRewardCommand::respondReward);
}

void DapSrvStakeRewardCommand::respondReward(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    
    if (replyObj.contains("error"))
    {
        qWarning() << "[MasterNode] [DapSrvStakeRewardCommand] Error message: " << replyObj["error"].toString();
        errorReceived(14, "[respondReward] " + replyObj["error"].toString());
        return;
    }
    
    if (replyObj["result"].isNull())
    {
        errorReceived(14, "[respondReward] The result is empty in the response.");
        return;
    }
    
    QJsonObject result = replyObj["result"].toObject();
    
    QString networkName = result.value("networkName").toString();
    QString nodeAddr = result.value("nodeAddr").toString();
    
    if (networkName != m_networkName || nodeAddr != m_nodeAddr)
    {
        qDebug() << "[MasterNode] [DapSrvStakeRewardCommand] Network or node address mismatch";
        return;
    }
    
    if (result.contains(Dap::JsonKeys::REWARD_COINS_TOTAL) ||
        result.contains(Dap::JsonKeys::REWARD_LIST))
    {
        QJsonObject rewardInfo;
        rewardInfo.insert("networkName", networkName);
        rewardInfo.insert("nodeAddr", nodeAddr);

        if (result.contains(Dap::JsonKeys::VALIDATOR_ADDR))
        {
            rewardInfo.insert(Dap::JsonKeys::VALIDATOR_ADDR, result.value(Dap::JsonKeys::VALIDATOR_ADDR));
        }
        if (result.contains(Dap::JsonKeys::REWARD_COINS_TOTAL))
        {
            rewardInfo.insert(Dap::JsonKeys::REWARD_COINS_TOTAL, result.value(Dap::JsonKeys::REWARD_COINS_TOTAL));
        }
        if (result.contains(Dap::JsonKeys::REWARD_VALUE_TOTAL))
        {
            rewardInfo.insert(Dap::JsonKeys::REWARD_VALUE_TOTAL, result.value(Dap::JsonKeys::REWARD_VALUE_TOTAL));
        }
        if (result.contains(Dap::JsonKeys::REWARD_LIST))
        {
            rewardInfo.insert(Dap::JsonKeys::REWARD_LIST, result.value(Dap::JsonKeys::REWARD_LIST));
        }
        
        rewardFound(rewardInfo);
    }
    else
    {
        rewardNotFound();
    }
}

void DapSrvStakeRewardCommand::rewardFound(const QJsonObject& rewardInfo)
{
    emit responseRequest(rewardInfo);
}

void DapSrvStakeRewardCommand::errorReceived(int errorNumber, const QString& message)
{
    emit errorResponse(errorNumber, message);
}

void DapSrvStakeRewardCommand::rewardNotFound()
{
    qInfo() << QString("[MasterNode] The reward info for node %1 was not found").arg(m_nodeAddr);
} 