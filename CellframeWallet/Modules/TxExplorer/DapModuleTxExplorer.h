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

protected:
    bool updateModelBySaves();
    void updateHistoryByQueue(HistoryList& txList, const QString& walletName);

private slots:
    void slotUpdateData() override;
    void onHistoryDataChanged(const QString& walletName, const HistoryList& history);
    void onNewTransactionsFound(const QString& walletName, const QString& address, int newCount);
    void walletInfoChangedSlot(const QString& walletName, const QString& networkName);
    void deleteNetworksSlot(const QStringList& list);

private:
    void updateModel(const QString& walletName);
    void initConnect();
    void initCacheManager();
    void updateWalletAddresses();
    void setIsUpdating(bool updating);
    bool isHorizontalMode() const;
    QStringList getCurrentNetworks() const;
    DapWalletsManager *getWalletManager() const;

protected:
    DapHistoryCacheManager* m_cacheManager = nullptr;
    DapHistoryProxyModel *m_historyProxyModel = nullptr;
    DapTxHistoryModel *m_historyModel = nullptr;
    bool m_isUpdating = false;
    bool m_isLoadingMore = false;  // Flag for pagination loading (set in moreUpdate, reset in setIsUpdating)

    // Cache for last known addresses to avoid redundant updates
    QList<DapHistoryCacheManager::WalletAddressInfo> m_lastAddresses;
};

#endif // DAPMODULETXEXPLORER_H
