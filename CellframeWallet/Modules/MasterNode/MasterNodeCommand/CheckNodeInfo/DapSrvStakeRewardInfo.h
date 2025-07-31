#pragma once

#include <QObject>
#include "../DapSrvStakeRewardCommand.h"
#include "DapExtendedNetworkInfo.h"
class DapSrvStakeRewardInfo : public DapSrvStakeRewardCommand
{
    Q_OBJECT
public:
    DapSrvStakeRewardInfo();
    ~DapSrvStakeRewardInfo();

    void processNetworksInfo(const QList<DapExtendedNetworkInfo>& networkInfoList);

    QMap<QString, QVariantMap> getResults() const { return m_resultInfo; }

    bool isFinished() const { return m_isFinished; }

signals:
    void rewardInfoReceived(const QJsonObject& rewardInfo);
    void rewardInfoError(int errorNumber, const QString& message);
    void processingFinished();

protected:
    void rewardFound(const QJsonObject& rewardInfo) override;
    void errorReceived(int errorNumber, const QString& message) override;
    void rewardNotFound() override;
    
private:
    void processNextNode();
    void finishProcessing();

    QList<DapExtendedNetworkInfo> m_networkInfoList = {};
    int m_currentIndex = 0;
    bool m_isFinished = true;

    QMap<QString, QVariantMap> m_resultInfo = {};
}; 
