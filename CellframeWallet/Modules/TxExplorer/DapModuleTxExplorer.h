#ifndef DAPMODULETXEXPLORER_H
#define DAPMODULETXEXPLORER_H

#include <QObject>
#include <QDebug>

#include "../DapModulesController.h"
#include "DataManager/WalletsManager/DapWalletsManager.h"
#include "models/generic/DapGenericModel.h"
#include "models/transactionHistory/HistoryItemStruct.h"

#include "Models/DapHistoryProxyModel.h"
#include <QMutableListIterator>

namespace CommandExecution {
    class IExecutionSession;
}

class DapModuleTxExplorer : public DapAbstractModule
{
    Q_OBJECT

    using HistoryList = QList<HistoryItem>;
    struct HistorySaves
    {
        ///  network
        QMap<QString, QByteArray> testCash;
        ///  network  history
        QMap<QString, HistoryList> history;
    };
public:
    explicit DapModuleTxExplorer(DapModulesController * modulesCtrl);

    Q_INVOKABLE void updateHistory();
    Q_INVOKABLE void tryRemoveTransactions(const QVariant& transactions);
signals:
    void updateHistoryModel();
    void transactionRemoved(const QVariant& rcvData);
protected slots:
    virtual void setHistoryModel(const QVariant &rcvData);
    virtual void cleareData();
    void slotDataIsLoadReset();
    void slotFiltrNetworkAccept();
protected:
    bool updateModelBySaves();
    void updateHistoryByQueue(HistoryList& txList, const QString& walletName);
    HistoryItem getItemFromValue(const QJsonObject &value);
private slots:
    void slotUpdateData() override;
    void slotHistoryUpdate();
    void walletInfoChangedSlot(const QString& walletName, const QString& networkName);
    void deleteNetworksSlot(const QStringList& list);
private:
    void executeUpdateHistory(CommandExecution::IExecutionSession* session);
    void updateModel(const QString walletName);
    void initConnect();
    DapWalletsManager *getWalletManager() const;
    QString getNewLastNetwork();

    HistoryList getFullList(const QString& walletName);
protected:
    QTimer *m_timerHistoryUpdate = nullptr;
    QTimer *m_alarmHistoryRequest = nullptr;
    DapHistoryProxyModel *m_historyProxyModel = nullptr;
    // DapHistoryModel *m_historyModel = nullptr;
    DapGenericModel<HistoryItem> *m_historyModel = nullptr;


    bool isSendReqeust{false};
    QString m_lastWalletName {""};
    QStringList m_lastNetworkName;

    QMap<QString, HistorySaves> m_listsWallets;

    const int TIME_OUT_HISTORY_UPDATE = 60000;
    const int TIME_OUT_ALARM_HISTORY = 30000;
};
#endif // DAPMODULETXEXPLORER_H
