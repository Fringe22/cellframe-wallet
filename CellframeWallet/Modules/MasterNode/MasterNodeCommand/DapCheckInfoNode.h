#pragma once

#include <QObject>
#include "DapAbstractMasterNodeCommand.h"
#include "DapServiceController.h"
#include "CheckNodeInfo/DapStakeListInfo.h"
#include "CheckNodeInfo/DapExtendedNetworkInfo.h"
#include "CheckNodeInfo/DapTxHistoryInfo.h"

class DapCheckInfoNode : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapCheckInfoNode(DapServiceController *serviceController);
    ~DapCheckInfoNode();

    void checkInfo(const QList<NetworkInfo>& netInfo);

    void checkNodeInfo(const QString& network, const QString& nodeAddr);
    
    void checkTxHistoryInfo();
    
    QMap<QString, QVariantMap> getResults() const { return m_stakeListInfo->getResults(); }
    QMap<QString, QVariantMap> getTxHistoryResults() const { return m_txHistoryInfo->getResults(); }

    const QList<DapExtendedNetworkInfo>& getNetInfo() const { return m_netInfo; }
signals:
    void nodeInfoReceived(const QJsonObject& nodeInfo);
    void nodeInfoError(int errorNumber, const QString& message);

private slots:
    void onStakeListErrorReceived(int errorNumber, const QString& message);
    void onStakeListProcessingFinished();
    void onTxHistoryErrorReceived(int errorNumber, const QString& message);
    void onTxHistoryProcessingFinished();
private:
    void addWalletName();
private:
    QPointer<DapServiceController> m_serviceController = nullptr;
    DapStakeListInfo* m_stakeListInfo = nullptr;
    DapTxHistoryInfo* m_txHistoryInfo = nullptr;

    QList<DapExtendedNetworkInfo> m_netInfo;
}; 
