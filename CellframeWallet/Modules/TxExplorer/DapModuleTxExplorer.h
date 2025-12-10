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

#include "Cache/TransactionHistoryCache.h"
#include "Queue/TransactionRequestQueue.h"
#include "Config/TxHistoryConfig.h"

class DapModuleTxExplorer : public DapAbstractModule
{
    Q_OBJECT

    using HistoryList = QList<HistoryItem>;

    // Legacy structure (deprecated, used for backward compatibility)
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
    Q_INVOKABLE void loadInitialHistory(bool isTxExplorer = false);
    Q_INVOKABLE void loadMoreHistory();
    Q_INVOKABLE void refreshHistory();
    
    // Configuration
    TxHistoryConfig* config() const { return m_config; }

signals:
    void updateHistoryModel();
    void transactionRemoved(const QVariant& rcvData);
    void historyLoadingStarted();
    void historyLoadingFinished();
    void historyLoadingProgress(int loaded, int total);

protected slots:
    virtual void setHistoryModel(const QVariant &rcvData);
    virtual void cleareData();
    void slotDataIsLoadReset();
    void slotFiltrNetworkAccept();
    void onRequestCompleted(const TransactionRequestQueue::RequestParams &params, 
                           const QVariant &data);
    void onRequestFailed(const TransactionRequestQueue::RequestParams &params, 
                        const QString &error);
    void onAllRequestsCompleted();

protected:
    bool updateModelBySaves();
    void updateHistoryByQueue(HistoryList& txList, const QString& walletName);
    HistoryItem getItemFromValue(const QJsonObject &value);
    void updateModelFromCache(const QString &walletName);

private slots:
    void slotUpdateData() override;
    void slotHistoryUpdate();
    void walletInfoChangedSlot(const QString& walletName, const QString& networkName);
    void deleteNetworksSlot(const QStringList& list);
    void onWalletChanged(const QString &newWalletName);

private:
    void updateModel(const QString walletName);
    void initConnect();
    DapWalletsManager *getWalletManager() const;
    QString getNewLastNetwork();

    HistoryList getFullList(const QString& walletName);
    void initOptimizedComponents();
    QStringList getActiveNetworks() const;
    bool isVerticalMode() const;

protected:
    QTimer *m_timerHistoryUpdate = nullptr;
    QTimer *m_alarmHistoryRequest = nullptr;
    DapHistoryProxyModel *m_historyProxyModel = nullptr;
    DapGenericModel<HistoryItem> *m_historyModel = nullptr;

    bool isSendReqeust{false};
    QString m_lastWalletName {""};
    QStringList m_lastNetworkName;

    QMap<QString, HistorySaves> m_listsWallets;

    TransactionHistoryCache *m_cache = nullptr;
    TransactionRequestQueue *m_requestQueue = nullptr;
    TxHistoryConfig *m_config = nullptr;
    bool m_isInitialLoadDone = false;
    
    /**
     * @brief Flag for using optimized loading
     * @details Default false - uses legacy logic.
     *          Enabled automatically when calling loadInitialHistory()/refreshHistory()
     *          or can be enabled manually via setUseOptimizedLoading(true)
     */
    bool m_useOptimizedLoading = false;
    
    /**
     * @brief Flag that module is fully initialized (initDone was called)
     * @details Protects against premature currentWalletChanged calls
     */
    bool m_isModuleInitialized = false;
    
    QTimer *m_walletRetryTimer = nullptr;
    QString m_pendingWalletName;
    int m_walletRetryCount = 0;
    static constexpr int MAX_WALLET_RETRIES = 30;
    static constexpr int WALLET_RETRY_INTERVAL_MS = 100;

    const int TIME_OUT_HISTORY_UPDATE = 60000;
    const int TIME_OUT_ALARM_HISTORY = 30000;
};
#endif // DAPMODULETXEXPLORER_H
