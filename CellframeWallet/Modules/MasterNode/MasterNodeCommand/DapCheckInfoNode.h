#pragma once

#include <QObject>
#include "DapAbstractMasterNodeCommand.h"
#include "DapServiceController.h"
#include "CheckNodeInfo/DapStakeListInfo.h"

class DapCheckInfoNode : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapCheckInfoNode(DapServiceController *serviceController);
    ~DapCheckInfoNode();

    void checkInfo(const QList<NetworkInfo>& netInfo);

    void checkNodeInfo(const QString& network, const QString& nodeAddr);
    
    QMap<QString, QVariantMap> getResults() const { return m_stakeListInfo->getResults(); }

signals:
    void nodeInfoReceived(const QJsonObject& nodeInfo);
    void nodeInfoError(int errorNumber, const QString& message);

private slots:
    void onNodeFound(const QJsonObject& nodeInfo);
    void onErrorReceived(int errorNumber, const QString& message);
    void onProcessingFinished();

private:
    DapStakeListInfo* m_stakeListInfo = nullptr;
}; 
