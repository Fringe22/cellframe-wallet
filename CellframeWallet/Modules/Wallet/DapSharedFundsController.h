#ifndef DAPSHAREDFUNDSCONTROLLER_H
#define DAPSHAREDFUNDSCONTROLLER_H

#include <QObject>
#include <QVariantMap>
#include <QVariant>
#include <QTimer>
#include "../../Models/DapSharedFundsModel.h"
#include "../../Models/DapSharedFundsProxyModel.h"
#include "DapServiceController.h"

class DapSharedFundsController : public QObject
{
    Q_OBJECT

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

    // Selected shared fund management
    Q_INVOKABLE void setSelectedSharedFund(const QString &txHash, const QString &network);
    Q_INVOKABLE void clearSelectedSharedFund();

private:
    // Private method for soft update of selected fund
    void softUpdateSelectedSharedFund();

signals:
    // Shared Funds Response Signals (only for user actions)
    void sigSharedHold(const QVariant &result);
    void sigSharedRefill(const QVariant &result);
    void sigSharedTake(const QVariant &result);
    void sigSharedSign(const QVariant &result);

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

public slots:
    // Network changes handler
    void onNetworkListChanged();

private:
    DapServiceController *s_serviceCtrl = nullptr;
    DapSharedFundsModel *m_sharedFundsModel = nullptr;
    DapSharedFundsProxyModel *m_sharedFundsProxyModel = nullptr;
    QTimer *m_updateTimer = nullptr;

    bool m_isTabActive = false;
    bool m_isFirstUpdateAfterActivation = true;
    QMultiMap<QString, QString> m_pendingDetailRequests;

    // Selected shared fund model for QML (contains single item)
    DapSharedFundsModel *m_selectedSharedFundModel = nullptr;
};

#endif // DAPSHAREDFUNDSCONTROLLER_H
