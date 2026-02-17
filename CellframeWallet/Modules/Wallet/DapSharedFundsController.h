#ifndef DAPSHAREDFUNDSCONTROLLER_H
#define DAPSHAREDFUNDSCONTROLLER_H

#include <QObject>
#include <QVariantMap>
#include <QVariant>
#include <QTimer>
#include "../../Models/DapSharedFundsModel.h"
#include "../../Models/DapSharedFundsProxyModel.h"
#include "../../Models/DapSharedFundsWaitingOperationsModel.h"
#include "../../Models/DapSharedFundsWaitingOperationsProxyModel.h"
#include "DapServiceController.h"
#include <QQueue>

class DapModuleWallet;

namespace CommandExecution {
    class IExecutionSession;
}

class DapSharedFundsController : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int pendingCountForSelected READ pendingCountForSelected NOTIFY pendingCountForSelectedChanged)

    struct requestInfoShared
    {
        QString hash = "";
        QString network = "";
    };

public:
    explicit DapSharedFundsController(DapServiceController *serviceCtrl, QObject *parent = nullptr);
    ~DapSharedFundsController();

    // Shared Funds Methods
    Q_INVOKABLE void sharedHold(const QVariantMap &args);
    Q_INVOKABLE void sharedRefill(const QVariantMap &args);
    Q_INVOKABLE void sharedTake(const QVariantMap &args);
    Q_INVOKABLE void sharedSign(const QVariantMap &args);
    Q_INVOKABLE void sharedInfo(const QVariantMap &args);
    Q_INVOKABLE void sharedList(const QVariantMap &args);

    Q_INVOKABLE void smartUpdateWalletsSharedFunds();
    Q_INVOKABLE void updateSelectedWalletKeyData();

    // Timer control methods
    Q_INVOKABLE void startAutoUpdate();
    Q_INVOKABLE void stopAutoUpdate();
    Q_INVOKABLE void setUpdateInterval(int seconds);

    // Tab activation methods
    Q_INVOKABLE void activateTab();
    Q_INVOKABLE void deactivateTab();
    Q_INVOKABLE void forceFullUpdate();

    // Getter for the model
    DapSharedFundsModel *getSharedFundsModel() const { return m_sharedFundsModel; }
    DapSharedFundsProxyModel *getSharedFundsProxyModel() const { return m_sharedFundsProxyModel; }
    DapSharedFundsModel *getSelectedSharedFundModel() const { return m_selectedSharedFundModel; }
    DapSharedFundsWaitingOperationsModel *getWaitingOperationsModel() const { return m_waitingOpsModel; }
    DapSharedFundsWaitingOperationsProxyModel *getWaitingOperationsProxyModel() const { return m_waitingOpsProxyModel; }

    // Selected shared fund management
    Q_INVOKABLE void setSelectedSharedFund(const QString &txHash, const QString &network);
    Q_INVOKABLE void clearSelectedSharedFund();

    // Waiting operations management
    void updateWaitingOperations(const QString &sharedFundHash, const QStringList &operationHashes);
    Q_INVOKABLE void loadWaitingOperationDetailsForUser(const QString &userPublicKeyHash);

    // Waiting operations filtering
    Q_INVOKABLE void setWaitingOperationsUserFilter(const QString &userPublicKeyHash);
    Q_INVOKABLE void setWaitingOperationsTxFilter(const QString &txHash);
    Q_INVOKABLE void setWaitingOperationsShowOnlyUser(bool showOnly);

    // Focused refresh of a single waiting operation by hash (exposed to QML)
    Q_INVOKABLE void refreshWaitingOperationDetails(const QString &operationHash);

    int pendingCountForSelected() const;

public slots:
    // Network changes handler
    void onNetworkListChanged();

signals:
    // Shared Funds Response Signals (only for user actions)
    void sigSharedHold(const QVariant &result);
    void sigSharedRefill(const QVariant &result);
    void sigSharedTake(const QVariant &result);
    void sigSharedSign(const QVariant &result);

    // Waiting operations are handled automatically through model updates
    void pendingCountForSelectedChanged();

private slots:
    // Shared Funds Response Slots
    void rcvSharedHold(const QVariant &rcvData);
    void rcvSharedRefill(const QVariant &rcvData);
    void rcvSharedTake(const QVariant &rcvData);
    void rcvSharedSign(const QVariant &rcvData);
    void rcvSharedInfo(const QVariant &rcvData);
    void rcvSharedList(const QVariant &rcvData);

    // Timer slots
    void onUpdateTimer();

    // Model change handlers for soft update
    void onAccountDetailsUpdated(const QString &txHash, const QString &network,
                                 const QVariantMap &details);

private:
    // Private method for soft update of selected fund
    void softUpdateSelectedSharedFund();

    // Waiting operations private methods
    QStringList getOwnerHashesFromSharedFund(const QString &sharedFundHash) const;
    QString getNetworkForSharedFund(const QString &sharedFundHash) const;
    int getRequiredSignatures(const QString &sharedFundHash) const;
    void onMempoolCheckReceived(const QString &operationHash, const QString &network, const QVariant &data);
    void updateOperationWithDetails(const QString &operationHash, const QVariantMap &operationData, const QStringList &signedKeys);
    void updateExistingOperation(const QString &sharedFundHash, const QString &operationHash);
    void createNewWaitingOperation(const QString &sharedFundHash, const QString &operationHash, const QString &network);
    void requestOperationDetails(const QString &operationHash);

    void sendWalletRequest();
    void sendInfoRequest();

    // Session-aware command execution
    void executeSharedList(const QVariantMap &args, CommandExecution::IExecutionSession* session);
    void executeSharedInfo(const QVariantMap &args, CommandExecution::IExecutionSession* session);
private:
    DapServiceController *s_serviceCtrl = nullptr;
    DapSharedFundsModel *m_sharedFundsModel = nullptr;
    DapSharedFundsProxyModel *m_sharedFundsProxyModel = nullptr;
    DapSharedFundsWaitingOperationsModel *m_waitingOpsModel = nullptr;
    DapSharedFundsWaitingOperationsProxyModel *m_waitingOpsProxyModel = nullptr;
    QTimer *m_updateTimer = nullptr;

    bool m_isTabActive = false;
    bool m_isFirstUpdateAfterActivation = true;
    QMultiMap<QString, QString> m_pendingDetailRequests;

    // Selected shared fund model for QML (contains single item)
    DapSharedFundsModel *m_selectedSharedFundModel = nullptr;

    // Current operation being requested
    QString m_currentOperationHash;
    QString m_currentNetwork;

    QQueue<QString> m_walletRequestConteiner = {};
    bool m_isRequestWallet = false;
    QQueue<requestInfoShared> m_infoRequestConteiner = {};
    bool m_isRequestInfo = false;

};

#endif // DAPSHAREDFUNDSCONTROLLER_H
