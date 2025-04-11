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

#include "TransactionQueue/DapTransactionQueueController.h"


#include "serviceClient/DapServiceClient.h"
//from ui
#include "chain/wallet/DapServiceClientMessage.h"

#include "handlers/DapAbstractCommand.h"

#include "DapWebControllerForService.h"

#include "handlers/DapActivateClientCommand.h"
#include "handlers/DapCertificateManagerCommands.h"
#include "handlers/DapUpdateLogsCommand.h"
#include "handlers/DapCreateWalletCommand.h"
#include "handlers/DapCreateWalletNodeCommand.h"
#include "handlers/DapRemoveWalletCommand.h"
#include "handlers/DapGetWalletInfoCommand.h"
#include "handlers/DapGetNetworkStatusCommand.h"
#include "handlers/DapNetworkGoToCommand.h"
#include "handlers/DapGetListNetworksCommand.h"
#include "handlers/DapExportLogCommand.h"
#include "handlers/DapGetWalletAddressCommand.h"
#include "handlers/DapMempoolProcessCommand.h"
#include "handlers/DapGetWalletHistoryCommand.h"
#include "handlers/DapRunCmdCommand.h"
#include "handlers/DapGetHistoryExecutedCmdCommand.h"
#include "handlers/DapSaveHistoryExecutedCmdCommand.h"
#include "handlers/DapGetListOrdersCommand.h"
#include "handlers/DapGetNetworksStateCommand.h"
#include "handlers/DapNetworkSingleSyncCommand.h"
#include "handlers/DapGetListWalletsAppCommand.h"
#include "handlers/DapGetListWalletsNodeCommand.h"
#include "handlers/DapNodeConfigController.h"
#include "handlers/DapVersionController.h"
#include "handlers/DapGetListTokensCommand.h"
#include "handlers/DapTokenEmissionCommand.h"
#include "handlers/DapTokenDeclCommand.h"
#include "handlers/DapGetXchangeTxList.h"
#include "handlers/DapGetXchangeOrdersList.h"
#include "handlers/DapGetXchangeTokenPair.h"
#include "handlers/DapGetXchangeTokenPriceAverage.h"
#include "handlers/DapGetXchangeTokenPriceHistory.h"
#include "handlers/DapDictionaryCommand.h"
#include "handlers/DapWalletActivateOrDeactivateCommand.h"
#include "handlers/DapNodeRestart.h"
#include "handlers/DapRemoveChainsOrGdbCommand.h"
#include "handlers/DapGetFeeCommand.h"
#include "handlers/DapCreatePassForWallet.h"
#include "handlers/DapCreateVPNOrder.h"
#include "handlers/DapRemoveTransactionsQueueCommand.h"
#include "handlers/DapCheckTransactionsQueueCommand.h"
#include "handlers/DapAddNodeCommand.h"
#include "handlers/DapCheckQueueTransactionCommand.h"
#include "handlers/DapNodeListCommand.h"
#include "handlers/MempoolCheckCommand.h"
#include "handlers/DapCreateStakeOrder.h"
#include "handlers/DapGetListKeysCommand.h"
#include "handlers/DapMoveWalletCommand.h"
#include "handlers/DapNetIdCommand.h"
#include "handlers/DapGetOnceWalletInfoCommand.h"
#include "handlers/DapMempoolListCommand.h"
#include "handlers/DapTransactionListCommand.h"
#include "handlers/DapLedgerTxHashCommand.h"
#include "handlers/DapNodeDumpCommand.h"
#include "handlers/DapGetNodeIPCommand.h"
#include "handlers/DapGetServiceLimitsCommand.h"
#include "handlers/DapVoitingListCommand.h"
#include "handlers/DapVoitingDumpCommand.h"

#include "handlers/Transactions/NodeCommand/DapCreateTransactionCommand.h"
#include "handlers/Transactions/NodeCommand/DapOrderCreateStakerCommand.h"
#include "handlers/Transactions/NodeCommand/DapTXCondCreateCommand.h"
#include "handlers/Transactions/NodeCommand/DapCreateJsonTransactionCommand.h"
#include "handlers/Transactions/NodeCommand/DapSrvStakeDelegateCommand.h"
#include "handlers/Transactions/NodeCommand/DapStakeLockHoldCommand.h"
#include "handlers/Transactions/NodeCommand/DapStakeLockTakeCommand.h"
#include "handlers/Transactions/NodeCommand/DapSrvStakeInvalidate.h"
#include "handlers/Transactions/NodeCommand/DapVoitingCreateCommand.h"
#include "handlers/Transactions/NodeCommand/DapVoitingVoteCommand.h"
#include "handlers/Transactions/NodeCommand/DapXchangeOrderCreate.h"
#include "handlers/Transactions/NodeCommand/DapXchangeOrderRemove.h"
#include "handlers/Transactions/NodeCommand/DapXchangeOrderPurchase.h"
#include "handlers/DapTransactionsInfoQueueCommand.h"
#include "handlers/DapNodeDel.h"
#include "handlers/DapSrvStakeRemove.h"
#include "handlers/DapMigrateWalletsCommand.h"

#include "handlers/Transactions/Commands/DapTxCreate.h"
#include "handlers/Transactions/Commands/DapTxDexOrderCreate.h"
#include "handlers/Transactions/Commands/DapTxStakeLock.h"
#include "handlers/Transactions/Commands/DapTxStakeTake.h"
#include "handlers/Transactions/Commands/DapTxVoting.h"
#include "handlers/Transactions/Commands/DapTxCond.h"
#include "handlers/Transactions/Commands/DapTxVote.h"
#include "handlers/Transactions/Commands/DapTxStakeInvalidate.h"
#include "handlers/Transactions/Commands/DapTxStakeDelegate.h"
#include "handlers/Transactions/Commands/DapTxJson.h"
#include "handlers/Transactions/Commands/DapTxDexPurchase.h"
#include "handlers/Transactions/Commands/DapTxDexOrderRemove.h"
#include "handlers/Transactions/Commands/DapTxOrderStaker.h"

#include "handlers/Web3Commands/DapGetListWalletManager.h"
#include "handlers/Web3Commands/DapGetListNetworkManager.h"
#include "handlers/stackCommand/DapCommandStackManager.h"

#include "handlers/DapCreateOrderValidatorCommand.h"
// #include "handlers/stackCommand/DapOrderCreateStakerCommandStack.h"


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

    Q_INVOKABLE void tryRemoveTransactions(const QVariant& transactions);

    DapDataManager* getDataManager() const override {return m_managerController; }
    DapNotifyController* getNotifyController() const override {return m_dapNotifyController; }

    void updateModulesData() {emit sigUpdateData();}

    void setNodeParam(const QString& nodeMode, const QString& url = "");
    const QString& getNodeMode() const { return m_nodeMode; }
    const QString& getNodeUrl() const override { return m_nodeUrl; }
private slots:
    void registerCommand();

private:
    void addService(const QString& name, const QString& signalName, DapAbstractCommand* commandService);

    template <typename ServiceType, typename... TArgs>
    void addServiceGeneric(const QString& name, const QString& signalName, TArgs... ctr_args);

    void initAdditionalParamrtrsService();
    void configureManagers();
private:
    DapNotifyController      *m_dapNotifyController  = nullptr;
    DapDataManager* m_managerController = nullptr;
    DapWebControllerForService *m_web3Controll = nullptr;

    QMap<QString, DapAbstractCommand*> m_transceivers;

    QString m_nodeMode = "";
    QString m_nodeUrl = "";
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
