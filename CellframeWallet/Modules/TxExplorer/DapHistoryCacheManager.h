#ifndef DAPHISTORYCACHEMANAGER_H
#define DAPHISTORYCACHEMANAGER_H

#include <QObject>
#include <QTimer>
#include <QMap>
#include <QHash>
#include <QByteArray>
#include <functional>

#include "models/transactionHistory/HistoryItemStruct.h"
#include "DataManager/WalletInfo.h"

/**
 * @brief The DapHistoryCacheManager class
 * 
 * Manages transaction history caching with automatic periodic updates.
 * This class is responsible for:
 * - Fetching transaction history from the network
 * - Caching history data per wallet address
 * - Detecting new transactions by tx_hash
 * - Notifying listeners when history data changes
 * 
 * Cache is keyed by wallet address (not wallet name) to handle
 * cases where wallet names may collide.
 */
class DapHistoryCacheManager : public QObject
{
    Q_OBJECT

public:
    using HistoryList = QList<HistoryItem>;

    /**
     * @brief Information about a wallet address for caching
     */
    struct WalletAddressInfo
    {
        QString walletName;
        QString network;
        QString address;
    };

    /**
     * @brief Cache data for a single address
     */
    struct AddressCacheData
    {
        QString walletName;
        QString network;
        int count = 0;          // Cached transaction count
        int lastOffset = -1;    // -1 = no requests yet, otherwise offset + received - 1
        bool isFullyLoaded = false;  // true when all history is loaded for this address

        // Storage by tx_hash for fast duplicate detection
        QHash<QString, HistoryItem> historyByHash;

        // Get sorted history list (by date descending)
        HistoryList getSortedHistory() const
        {
            HistoryList list = historyByHash.values();
            std::sort(list.begin(), list.end(),
                      [](const HistoryItem& a, const HistoryItem& b)
                      {
                          return a.date_to_secs > b.date_to_secs;
                      });
            return list;
        }
    };

    // Callback types for dependency injection
    using WalletInfoGetter = std::function<CommonWallet::WalletInfo(const QString&)>;
    using CurrentWalletGetter = std::function<QString()>;
    using CurrentNetworkGetter = std::function<QString()>;

    explicit DapHistoryCacheManager(QObject* parent = nullptr);
    ~DapHistoryCacheManager();

    // Dependency injection setters
    void setWalletInfoGetter(WalletInfoGetter getter);
    void setCurrentWalletGetter(CurrentWalletGetter getter);
    void setCurrentNetworkGetter(CurrentNetworkGetter getter);

    void setWalletAddresses(const QString& walletName, const QList<WalletAddressInfo>& addresses);

    void setPaginationParams(int limit, int offset);

    // Node mode change notification
    void onNodeModeChanged();

    // Control methods
    void requestUpdate();
    void requestMoreHistory();  // Request next portion of history (pagination)
    void clearCache();
    void clearCacheForAddress(const QString& address);
    void deleteNetworks(const QStringList& networks);

    // Data access
    HistoryList getFullHistory(const QString& walletName) const;
    HistoryList getHistoryForAddress(const QString& address) const;
    bool hasCachedData(const QString& walletName) const;
    bool hasCachedDataForAddress(const QString& address) const;
    bool hasMoreData(const QString& walletName) const;
    bool isMoreUpdateMode() const { return m_isMoreUpdateMode; }
    
    // Stop all pending updates and timers
    void stopAllUpdates();

signals:
    void historyDataChanged(const QString& walletName, const HistoryList& history);

    void newTransactionsFound(const QString& walletName,
                              const QString& address,
                              int newCount);

    void cacheCleared();
    void dataLoadStateChanged(bool isLoaded);
    void historyUpdateCompleted();
    void moreHistoryLoaded(const QString& walletName, int loadedCount);

private slots:
    void onTimerHistoryUpdate();
    void onAlarmTimeout();
    void processHistoryResponse(const QVariant& rcvData);

private:
    // Helper methods
    void requestNextAddress();
    HistoryItem parseHistoryItem(const QJsonObject& value);
    void startUpdateTimer();
    void stopUpdateTimer();

private:
    // Timers
    QTimer* m_timerHistoryUpdate = nullptr;
    QTimer* m_alarmHistoryRequest = nullptr;

    // Cache storage: address -> AddressCacheData
    QHash<QString, AddressCacheData> m_addressCache;

    // Current session state
    QString m_currentWalletName;
    QList<WalletAddressInfo> m_currentAddresses;
    int m_currentAddressIndex = 0;
    bool m_isRequestInProgress = false;

    // Pagination parameters
    int m_limit = TIMER_UPDATE_LIMIT;
    int m_offset = 0;

    // Callbacks for external data
    WalletInfoGetter m_walletInfoGetter;
    CurrentWalletGetter m_currentWalletGetter;
    CurrentNetworkGetter m_currentNetworkGetter;

    // Mode flag for pagination
    bool m_isMoreUpdateMode = false;  // true when loading more history via moreUpdate

    // Constants
    static constexpr int TIME_OUT_HISTORY_UPDATE = 60000;  // 60 seconds
    static constexpr int TIME_OUT_ALARM_HISTORY = 30000;   // 30 seconds
    static constexpr int TIMER_UPDATE_LIMIT = 15;   // Limit for timer-based updates
    static constexpr int MORE_UPDATE_LIMIT = 50;    // Limit for pagination (moreUpdate)
};

#endif // DAPHISTORYCACHEMANAGER_H


