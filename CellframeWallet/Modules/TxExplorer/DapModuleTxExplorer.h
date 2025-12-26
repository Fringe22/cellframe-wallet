#ifndef DAPMODULETXEXPLORER_H
#define DAPMODULETXEXPLORER_H

#include <QObject>
#include <QDebug>

#include "../DapModulesController.h"
#include "DataManager/WalletsManager/DapWalletsManager.h"
#include "DapTxHistoryModel.h"

#include "Models/DapHistoryProxyModel.h"
#include "DapHistoryCacheManager.h"
#include <QMutableListIterator>

namespace CommandExecution {
    class IExecutionSession;
}

class DapModuleTxExplorer : public DapAbstractModule
{
    Q_OBJECT

    using HistoryList = QList<HistoryItem>;

    Q_PROPERTY(bool isUpdating READ isUpdating NOTIFY isUpdatingChanged)
    Q_PROPERTY(bool isLoadingMore READ isLoadingMore NOTIFY isLoadingMoreChanged)
    Q_PROPERTY(bool hasMoreData READ hasMoreData NOTIFY hasMoreDataChanged)

public:
    explicit DapModuleTxExplorer(DapModulesController * modulesCtrl);

    Q_INVOKABLE void updateHistory();
    Q_INVOKABLE void moreUpdate();  // Load next portion of history (pagination)
    Q_INVOKABLE void tryRemoveTransactions(const QVariant& transactions);

    bool isUpdating() const { return m_isUpdating; }
    bool isLoadingMore() const;
    bool hasMoreData() const;

signals:
    void updateHistoryModel();
    void transactionRemoved(const QVariant& rcvData);
    void isUpdatingChanged();
    void isLoadingMoreChanged();
    void hasMoreDataChanged();

protected slots:
    virtual void cleareData();
    void slotDataIsLoadReset();
    void slotFiltrNetworkAccept();
    virtual void setHistoryModel(const QVariant &rcvData);

protected:
    bool updateModelBySaves();
    void updateHistoryByQueue(HistoryList& txList, const QString& walletName);

private slots:
    void slotUpdateData() override;
    void onHistoryDataChanged(const QString& walletName, const HistoryList& history);
    void onNewTransactionsFound(const QString& walletName, const QString& address, int newCount);
    void walletInfoChangedSlot(const QString& walletName, const QString& networkName);
    void deleteNetworksSlot(const QStringList& list);
    void slotHistoryUpdate();

private:
    void executeUpdateHistory(CommandExecution::IExecutionSession* session);
    void updateModel(const QString& walletName);
    void initConnect();
    void initCacheManager();
    void updateWalletAddresses();
    void setIsUpdating(bool updating);
    bool isHorizontalMode() const;
    QStringList getCurrentNetworks() const;
    DapWalletsManager *getWalletManager() const;
    HistoryItem getItemFromValue(const QJsonObject &value);
    HistoryList getFullList(const QString &walletName);
    QString getNewLastNetwork();

protected:
    DapHistoryCacheManager* m_cacheManager = nullptr;
    DapHistoryProxyModel *m_historyProxyModel = nullptr;
    DapTxHistoryModel *m_historyModel = nullptr;
    bool m_isUpdating = false;
    bool m_isLoadingMore = false;  // Flag for pagination loading (set in moreUpdate, reset in setIsUpdating)

    // Cache for last known addresses to avoid redundant updates
    QList<DapHistoryCacheManager::WalletAddressInfo> m_lastAddresses;

    // Timer-based history update members
    QTimer *m_timerHistoryUpdate = new QTimer(this);
    QTimer *m_alarmHistoryRequest = new QTimer(this);
    QString m_lastWalletName;
    QStringList m_lastNetworkName;
    bool isSendReqeust = false;
    
    // Storage for wallet history data
    struct HistorySaves {
        QMap<QString, QByteArray> testCash;  // network -> cached raw response
        QMap<QString, HistoryList> history;  // network -> history items
    };
    QMap<QString, HistorySaves> m_listsWallets;

    static const int TIME_OUT_HISTORY_UPDATE = 30000;
    static const int TIME_OUT_ALARM_HISTORY = 60000;
};

#endif // DAPMODULETXEXPLORER_H
