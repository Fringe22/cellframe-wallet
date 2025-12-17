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

    struct HistorySaves
    {
        QMap<QString, QByteArray> testCash;
        QMap<QString, HistoryList> history;
    };

public:
    explicit DapModuleTxExplorer(DapModulesController * modulesCtrl);
    ~DapModuleTxExplorer() override;

    Q_PROPERTY(bool txExplorerActive READ txExplorerActive WRITE setTxExplorerActive NOTIFY txExplorerActiveChanged)
    bool txExplorerActive() const { return m_txExplorerActive; }
    Q_INVOKABLE void setTxExplorerActive(bool active);

    Q_PROPERTY(bool historyLoading READ historyLoading NOTIFY historyLoadingChanged)
    bool historyLoading() const { return m_historyLoading; }

    // Used by QML to keep the overlay visible until the first item is rendered (or emptiness is confirmed).
    Q_PROPERTY(bool historyEmptyConfirmed READ historyEmptyConfirmed NOTIFY historyEmptyConfirmedChanged)
    bool historyEmptyConfirmed() const { return m_historyEmptyConfirmed; }

    // Total transaction count for active wallet (proxied from cache)
    Q_PROPERTY(int historyTotalCount READ historyTotalCount NOTIFY historyTotalCountChanged)
    int historyTotalCount() const;
    
    // Auto-refresh control
    Q_PROPERTY(bool autoRefreshEnabled READ isAutoRefreshEnabled WRITE setAutoRefreshEnabled NOTIFY autoRefreshEnabledChanged)
    bool isAutoRefreshEnabled() const;
    Q_INVOKABLE void setAutoRefreshEnabled(bool enabled);

    Q_INVOKABLE void updateHistory();
    Q_INVOKABLE void tryRemoveTransactions(const QVariant& transactions);
    Q_INVOKABLE void loadInitialHistory(bool isTxExplorer = false);
    Q_INVOKABLE void loadMoreHistory();
    Q_INVOKABLE void refreshHistory();
    
    TxHistoryConfig* config() const { return m_config; }

signals:
    void updateHistoryModel();
    void transactionRemoved(const QVariant& rcvData);
    void historyLoadingStarted();
    void historyLoadingFinished();
    void historyLoadingProgress(int loaded, int total);
    void txExplorerActiveChanged();
    void historyLoadingChanged();
    void historyEmptyConfirmedChanged();
    void historyTotalCountChanged(int count);
    void autoRefreshEnabledChanged(bool enabled);

protected slots:
    virtual void setHistoryModel(const QVariant &rcvData);
    virtual void cleareData();
    void slotDataIsLoadReset();
    void slotFiltrNetworkAccept();
    
    // Cache signals handlers (new API)
    void onCacheHistoryUpdated(const QString &walletName);
    void onCacheNetworkRequestFinished(const QString &networkName, bool success);
    void onCacheAllRequestsCompleted();
    void onCacheLoadingChanged(bool loading);
    void onCacheTotalCountChanged(int count);
    void onCacheErrorOccurred(const QString &walletName, const QString &networkName, const QString &error);
    
    // Legacy queue handlers (to be removed)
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
    
    void updateModelIncremental(const HistoryList &newTransactions);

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

    void loadInitialHistoryForWallet(const QString &walletName, bool isTxExplorer);
    void refreshHistoryForWallet(const QString &walletName);
    
    // New API helpers
    void setupCacheContext(const QString &walletName);
    void connectCacheSignals();

    void beginHistoryLoadingForWallet(const QString &walletName);
    void finishHistoryLoadingForWalletIfCurrent(const QString &walletName);
    void scheduleFinishHistoryLoadingForWalletIfReady(const QString &walletName, bool allowEmpty, const char *reason);
    void setHistoryLoadingInternal(bool loading, const QString &walletName);
    void setHistoryEmptyConfirmedInternal(bool confirmed, const QString &walletName, const char *reason);

    bool m_historyLoading = false;
    QString m_historyLoadingWalletName;
    bool m_historyEmptyConfirmed = false;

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
    TxHistoryConfig *m_config = nullptr;
    bool m_isInitialLoadDone = false;
    
    /**
     * @brief Flag that module is fully initialized (initDone was called)
     * @details Protects against premature currentWalletChanged calls
     */
    bool m_isModuleInitialized = false;
    
    /**
     * @brief Wallet name for which requests are currently loading
     * @details Used to prevent updating model with wrong wallet data
     *          if user switches wallet during loading
     */
    QString m_loadingWalletName;
    
    /**
     * @brief Counter for wallet change reloads
     * @details Prevents infinite reload loop if user rapidly switches wallets
     */
    int m_walletChangeReloadCount = 0;
    static constexpr int MAX_WALLET_CHANGE_RELOADS = 3;
    
    /**
     * @brief Counter for refresh retries when addresses not ready
     */
    int m_refreshRetryCount = 0;
    static constexpr int MAX_REFRESH_RETRIES = 10;
    static constexpr int REFRESH_RETRY_INTERVAL_MS = 200;
    
    /**
     * @brief Counter for auto-pagination batches
     * @details Used for logging progress and detecting infinite loops
     */
    int m_autoPaginationCount = 0;
    int m_lastLoadedCount = 0;
    bool m_isBackgroundPagination = false;
    
    QTimer *m_walletRetryTimer = nullptr;
    QString m_pendingWalletName;
    int m_walletRetryCount = 0;
    static constexpr int MAX_WALLET_RETRIES = 30;
    static constexpr int WALLET_RETRY_INTERVAL_MS = 100;
    
    int m_networkRetryCount = 0;
    static constexpr int MAX_NETWORK_RETRIES = 10;
    static constexpr int NETWORK_RETRY_INTERVAL_MS = 500;
    
    bool m_currentLoadingIsTxExplorer = false;

    bool m_txExplorerActive = false;

    const int TIME_OUT_HISTORY_UPDATE = 60000;
    const int TIME_OUT_ALARM_HISTORY = 30000;
};
#endif // DAPMODULETXEXPLORER_H
