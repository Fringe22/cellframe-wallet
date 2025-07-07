#pragma once

#include <QObject>
#include "DapAbstractMasterNodeCommand.h"
#include "DapServiceController.h"
#include "CheckNodeInfo/DapStakeListInfo.h"
#include "CheckNodeInfo/DapExtendedNetworkInfo.h"
#include "CheckNodeInfo/DapTxHistoryInfo.h"
#include "CheckNodeInfo/DapSrvStakeCheckInfo.h"
#include "CheckNodeInfo/DapNodeIPInfo.h"
#include "CheckNodeInfo/DapBlockCountListInfo.h"
#include "CheckNodeInfo/DapBlockListSignedListInfo.h"
#include "CheckNodeInfo/DapSrvStakeRewardInfo.h"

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
    
    void checkNodeIPInfo();
    
    void checkBlockCountInfo();
    
    void checkBlockListSignedInfo();
    
    void checkSrvStakeRewardInfo();
    
    QMap<QString, QVariantMap> getResults() const { return m_stakeListInfo->getResults(); }
    QMap<QString, QVariantMap> getTxHistoryResults() const { return m_txHistoryInfo->getResults(); }
    QMap<QString, QVariantMap> getSrvStakeCheckResults() const { return m_srvStakeCheckInfo->getResults(); }
    QMap<QString, QVariantMap> getNodeIPResults() const { return m_nodeIPInfo->getResults(); }
    QMap<QString, QVariantMap> getBlockCountResults() const { return m_blockCountListInfo->getResults(); }
    QMap<QString, QVariantMap> getBlockListSignedResults() const { return m_blockListSignedListInfo->getResults(); }
    QMap<QString, QVariantMap> getSrvStakeRewardResults() const { return m_srvStakeRewardInfo->getResults(); }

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
    void onNodeIPErrorReceived(int errorNumber, const QString& message);
    void onNodeIPProcessingFinished();
    void onBlockCountErrorReceived(int errorNumber, const QString& message);
    void onBlockCountProcessingFinished();
    void onBlockListSignedErrorReceived(int errorNumber, const QString& message);
    void onBlockListSignedProcessingFinished();
    void onSrvStakeRewardErrorReceived(int errorNumber, const QString& message);
    void onSrvStakeRewardProcessingFinished();
private:
    void addWalletName();
private:
    QPointer<DapServiceController> m_serviceController = nullptr;
    DapStakeListInfo* m_stakeListInfo = nullptr;
    DapTxHistoryInfo* m_txHistoryInfo = nullptr;
    DapSrvStakeCheckInfo* m_srvStakeCheckInfo = nullptr;
    DapNodeIPInfo* m_nodeIPInfo = nullptr;
    DapBlockCountListInfo* m_blockCountListInfo = nullptr;
    DapBlockListSignedListInfo* m_blockListSignedListInfo = nullptr;
    DapSrvStakeRewardInfo* m_srvStakeRewardInfo = nullptr;

    QList<DapExtendedNetworkInfo> m_netInfo;
}; 
