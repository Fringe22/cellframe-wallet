#pragma once

#include <QObject>
#include "../DapStakeListCommand.h"
// #include "DapNetworksTypes.h"
#include "NetworkManager/DapNetworksTypes.h"

class DapStakeListInfo : public DapStakeListCommand
{
    Q_OBJECT
public:
    DapStakeListInfo();
    ~DapStakeListInfo();

    void processNetworksInfo(const QList<NetworkInfo>& netInfo);

    QMap<QString, QVariantMap> getResults() const { return m_resultInfo; }

    bool isFinished() const { return m_isFinished; }

signals:
    void nodeInfoReceived(const QJsonObject& nodeInfo);
    void nodeInfoError(int errorNumber, const QString& message);
    void processingFinished();

protected:
    void nodeFound(const QJsonObject& nodeInfo) override;
    void errorReceived(int errorNumber, const QString& message) override;
    void nodeNotFound() override;
private:
    void processNextNode();
    void finishProcessing();

    QList<NetworkInfo> m_netsInformation = {};
    int m_currentIndex = 0;
    bool m_isFinished = true;

    QMap<QString, QVariantMap> m_resultInfo = {};
}; 
