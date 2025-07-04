#pragma once

#include <QObject>
#include "DapAbstractMasterNodeCommand.h"
#include "DapServiceController.h"
#include "CheckNodeInfo/DapStakeListInfo.h"
#include "CheckNodeInfo/DapExtendedNetworkInfo.h"
#include "CheckNodeInfo/DapTxHistoryInfo.h"
#include "CheckNodeInfo/DapSrvStakeCheckInfo.h"

class DapCheckInfoNode : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapCheckInfoNode(DapServiceController *serviceController);
    ~DapCheckInfoNode();

    void checkInfo(const QList<NetworkInfo>& netInfo);

    void checkNodeInfo(const QString& network, const QString& nodeAddr);
    
    void checkTxHistoryInfo();
    
    void checkSrvStakeInfo();
    
    QMap<QString, QVariantMap> getResults() const { return m_stakeListInfo->getResults(); }
    QMap<QString, QVariantMap> getTxHistoryResults() const { return m_txHistoryInfo->getResults(); }
    QMap<QString, QVariantMap> getSrvStakeCheckResults() const { return m_srvStakeCheckInfo->getResults(); }

    const QList<DapExtendedNetworkInfo>& getNetInfo() const { return m_netInfo; }
signals:
    void nodeInfoReceived(const QJsonObject& nodeInfo);
    void nodeInfoError(int errorNumber, const QString& message);

private slots:
    void onStakeListErrorReceived(int errorNumber, const QString& message);
    void onStakeListProcessingFinished();
    void onTxHistoryErrorReceived(int errorNumber, const QString& message);
    void onTxHistoryProcessingFinished();
    void onSrvStakeCheckErrorReceived(int errorNumber, const QString& message);
    void onSrvStakeCheckProcessingFinished();
private:
    void addWalletName();
private:
    QPointer<DapServiceController> m_serviceController = nullptr;
    DapStakeListInfo* m_stakeListInfo = nullptr;
    DapTxHistoryInfo* m_txHistoryInfo = nullptr;
    DapSrvStakeCheckInfo* m_srvStakeCheckInfo = nullptr;

    QList<DapExtendedNetworkInfo> m_netInfo;
}; 
