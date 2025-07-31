#pragma once

#include <QObject>
#include "DapAbstractMasterNodeCommand.h"

class DapSrvStakeRewardCommand : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapSrvStakeRewardCommand();
    ~DapSrvStakeRewardCommand();

    void getReward(const QString& network, const QString& nodeAddr);
    
signals:
    void responseRequest(const QJsonObject& rewardInfo);
    void errorResponse(int errorNumber, const QString& message);
    
protected:
    virtual void rewardFound(const QJsonObject& rewardInfo);
    virtual void errorReceived(int errorNumber, const QString& message);
    virtual void rewardNotFound();
    
private slots:
    void respondReward(const QVariant &rcvData);
    
protected:
    QString m_networkName;
    QString m_nodeAddr;
}; 