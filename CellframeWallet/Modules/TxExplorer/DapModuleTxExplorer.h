#ifndef DAPMODULETXEXPLORER_H
#define DAPMODULETXEXPLORER_H

#include <QObject>
#include <QDebug>

#include "../DapModulesController.h"
#include "DataManager/WalletsManager/DapWalletsManager.h"
#include "models/generic/DapGenericModel.h"
#include "models/transactionHistory/HistoryItemStruct.h"

#include "Models/DapHistoryProxyModel.h"
#include "DapHistoryCacheManager.h"
#include <QMutableListIterator>

class DapModuleTxExplorer : public DapAbstractModule
{
    Q_OBJECT

    using HistoryList = QList<HistoryItem>;

public:
    explicit DapModuleTxExplorer(DapModulesController * modulesCtrl);

    Q_INVOKABLE void updateHistory();
    Q_INVOKABLE void tryRemoveTransactions(const QVariant& transactions);

signals:
    void updateHistoryModel();
    void transactionRemoved(const QVariant& rcvData);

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
    void walletInfoChangedSlot(const QString& walletName, const QString& networkName);
    void deleteNetworksSlot(const QStringList& list);

private:
    void updateModel(const QString& walletName);
    void initConnect();
    void initCacheManager();
    DapWalletsManager *getWalletManager() const;

protected:
    DapHistoryCacheManager* m_cacheManager = nullptr;
    DapHistoryProxyModel *m_historyProxyModel = nullptr;
    DapGenericModel<HistoryItem> *m_historyModel = nullptr;
};

#endif // DAPMODULETXEXPLORER_H
