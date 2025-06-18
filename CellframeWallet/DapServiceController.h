#ifndef DAPSERVICECONTROLLER_H
#define DAPSERVICECONTROLLER_H

#include <QObject>
#include <QGenericArgument>
#include <QQmlEngine>
#include <QJSEngine>
#include <QVector>
#include <algorithm>
#include <QDataStream>
#include <QJsonDocument>
#include <QThread>
#include <QtConcurrent/QtConcurrent>
#include "NotifyController/DapNotifyController.h"

#include "dapconfigreader.h"
#include "json.h"

#include "DapTransactionQueueController.h"


#include "serviceClient/DapServiceClient.h"

#include "DapAbstractCommand.h"

#include "DapWebControllerForService.h"

#include "DapDictionaryCommand.h"





#include "DapServiceControllerBase.h"

class DapServiceController : public DapServiceControllerBase
{
    Q_OBJECT
public:
    void run();
    explicit DapServiceController(QObject *apParent = nullptr);
    ~DapServiceController();

    Q_INVOKABLE void disconnectAll();

    void requestToService(const QString& asServiceName, const QVariant &args = QVariant()) override;

    DapDataManager* getDataManager() const override {return m_managerController; }
    DapNotifyController* getNotifyController() const override {return m_dapNotifyController; }

    void updateModulesData() {emit sigUpdateData();}

    void configureService();
    
    /// Force stop all background operations in all commands immediately (called during shutdown)
    void forceStopAllCommands();

private slots:
    void registerCommand();

private:
    void addService(const QString& name, const QString& signalName, DapAbstractCommand* commandService);

    template <typename ServiceType, typename... TArgs>
    void addServiceGeneric(const QString& name, const QString& signalName, TArgs... ctr_args);
    QSet<DapWebControllerForService::Commands> getWeb3CommandFilter(const QString& nodeMode);
private:
    DapNotifyController      *m_dapNotifyController  = nullptr;
    DapDataManager* m_managerController = nullptr;
    DapWebControllerForService *m_web3Controll = nullptr;

    QMap<QString, DapAbstractCommand*> m_transceivers;

signals:
    void webConnectRespond(bool accept, int index);
    void rcvWebConenctRequest(QString site, int index);

    void onServiceStarted();

    void sigUpdateData();
    void nodeParamChanged();

///------RCV HANDLERS SIGNALS------///
    /*Wallet*/
    void walletCreated(const QVariant& wallet);
    void walletRemoved(const QVariant& wallet);
    void walletInfoReceived(const QVariant& walletInfo);
    void walletReceived(const QVariant& wallet);
    void moveWalletCommandReceived(const QVariant& rcvData);
    void passwordCreated(const QVariant& rcvData);
    void rcvActivateOrDeactivateReply(const QVariant& rcvData);
    void walletAddressReceived(const QVariant& walletAddresses);
    void rcvWalletListByPath(const QVariant& rcvData);

    /*Xchange*/
    void rcvXchangeTxList(const QVariant& rcvData);
    void rcvXchangeCreate(const QVariant& rcvData);
    void rcvXchangeRemove(const QVariant& rcvData);
    void rcvXchangeOrderPurchase(const QVariant& rcvData);
    void rcvXchangeOrderList(const QVariant& rcvData);
    void rcvXchangeTokenPair(const QVariant& rcvData);
    void rcvXchangeTokenPriceAverage(const QVariant& rcvData);
    void rcvXchangeTokenPriceHistory(const QVariant& rcvData);

    /*Voting*/
    void rcvVoitingCreateCommand(const QVariant& rcvData);
    void rcvVoitingVoteCommand(const QVariant& rcvData);
    void rcvVoitingListCommand(const QVariant& rcvData);
    void rcvVoitingDumpCommand(const QVariant& rcvData);

    /*Stake*/
    void rcvStakeLockHoldCommand(const QVariant& rcvData);
    void rcvStakeLockTakeCommand(const QVariant& rcvData);
    void rcvSrvStakeInvalidate(const QVariant& rcvData);
    void rcvSrvStakeRemove(const QVariant& rcvData);
    void createdStakeOrder(const QVariant& order);
    void srvStakeDelegateCreated(const QVariant& aResult);

    /*Network*/
    void networksListReceived(const QVariant& networksList);
    void networkStatusReceived(const QVariant& networkStatus);
    void newTargetNetworkStateReceived(const QVariant& targetStateString);
    void rcvNetIdCommand(const QVariant& rcvData);
    void networkStatesListReceived(const QVariant& networksStateList);

    /*Transaction*/
    void rcvCreateJsonTransactionCommand(const QVariant& rcvData);
    void rcvTransactionListCommand(const QVariant& rcvData);
    void rcvTransactionsInfoQueueCommand(const QVariant& rcvData);
    void rcvCheckQueueTransaction(const QVariant& rcvData);
    void transactionRemoved(const QVariant& rcvData);
    void transactionInfoReceived(const QVariant& rcvData);
    void transactionCreated(const QVariant& aResult);
    void rcvTXCondCreateCommand(const QVariant& rcvData);
    void rcvFee(const QVariant& rcvData);
    void rcvTxCreated(const QVariant& rcvData);

    /*Node*/
    void nodeRestart();
    void rcvAddNode(const QVariant& rcvData);
    void rcvNodeListCommand(const QVariant& rcvData);
    void rcvNodeDumpCommand(const QVariant& rcvData);
    void rcvGetNodeIPCommand(const QVariant& rcvData);
    void rcvGetNodeStatus(const QVariant& rcvData);
    void rcvNodeDel(const QVariant& rcvData);

    /*Mempool*/
    void rcvMempoolCheckCommand(const QVariant& rcvData);
    void rcvMempoolListCommand(const QVariant& rcvData);
    //    void mempoolProcessed(const QVariant& aResult);

    /*Token*/
    void tokensListReceived(const QVariant& tokensResult);
    void signalTokensListReceived(const QVariant& tokensResult);
    void responseEmissionToken(const QVariant& resultEmission);
    void responseDeclToken(const QVariant& resultDecl);

    /*Order*/
    void ordersListReceived(const QVariant& ordersInfo);
    void createdVPNOrder(const QVariant& order);

    /*Certificate*/
    void certificateManagerOperationResult(const QVariant& result);

    /*History*/
    void allWalletHistoryReceived(const QVariant& walletHistory);

    /*Other*/
    void logUpdated(const QVariant& logs);
    void historyExecutedCmdReceived(const QVariant& aHistory);
    void versionControllerResult(const QVariant& versionResult);
    void cmdRunned(const QVariant& asAnswer);
    void dapWebConnectRequest(const QVariant& rcvData);
    void rcvDictionary(const QVariant& rcvData);
    void rcvRemoveResult(const QVariant& rcvData);
    void exportLogs(const QVariant& rcvData);
    void queueUpdated();
    void rcvGetListKeysCommand(const QVariant& rcvData);
    void rcvLedgerTxHashCommand(const QVariant& rcvData);
    void rcvGetServiceLimitsCommand(const QVariant& rcvData);
    void rcvWebBlockList(const QVariant& rcvData);
    void rcvMigrateWallets(const QVariant& rcvData);

    /*Master node*/
    void rcvOrderCreateStaker(const QVariant& rcvData);
    void rcvCreateOrderValidator(const QVariant& rcvData);
};

#endif // DAPSERVICECONTROLLER_H
