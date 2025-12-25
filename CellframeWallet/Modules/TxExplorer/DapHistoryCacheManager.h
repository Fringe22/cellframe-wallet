#ifndef DAPHISTORYCACHEMANAGER_H
#define DAPHISTORYCACHEMANAGER_H

#include <QObject>
#include <QTimer>
#include <QMap>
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
 * - Caching history data per wallet/network
 * - Notifying listeners when history data changes
 * 
 * Minimal interface design - only requires wallet info getter callback
 * and emits signals when data changes.
 */
class DapHistoryCacheManager : public QObject
{
    Q_OBJECT

public:
    using HistoryList = QList<HistoryItem>;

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

    // Wallet/network change notifications
    void setCurrentWallet(const QString& walletName);
    void onNodeModeChanged();

    // Control methods
    void requestUpdate();
    void clearCache();
    void clearCacheForWallet(const QString& walletName);
    void deleteNetworks(const QStringList& networks);

    // Data access
    HistoryList getFullHistory(const QString& walletName) const;
    bool hasCachedData(const QString& walletName) const;
    bool hasCachedDataForNetwork(const QString& walletName, const QString& network) const;

signals:
    /**
     * @brief Emitted when history data changes for a wallet
     * @param walletName The wallet whose history changed
     * @param history The updated history list (sorted by date descending)
     */
    void historyDataChanged(const QString& walletName, const HistoryList& history);

    /**
     * @brief Emitted when cache is cleared
     */
    void cacheCleared();

    /**
     * @brief Emitted when data loading state changes
     * @param isLoaded true if data is loaded
     */
    void dataLoadStateChanged(bool isLoaded);

    /**
     * @brief Emitted when history update cycle completes for current wallet
     */
    void historyUpdateCompleted();

private slots:
    void onTimerHistoryUpdate();
    void onAlarmTimeout();
    void processHistoryResponse(const QVariant& rcvData);

private:
    // Internal cache structure
    struct HistorySaves
    {
        // network -> raw response bytes (for change detection)
        QMap<QString, QByteArray> responseCache;
        // network -> parsed history
        QMap<QString, HistoryList> history;
    };

    // Helper methods
    void requestNextNetwork();
    QString getNextNetworkToUpdate();
    HistoryItem parseHistoryItem(const QJsonObject& value);
    void startUpdateTimer();
    void stopUpdateTimer();

private:
    // Timers
    QTimer* m_timerHistoryUpdate = nullptr;
    QTimer* m_alarmHistoryRequest = nullptr;

    // Cache storage: walletName -> HistorySaves
    QMap<QString, HistorySaves> m_walletCache;

    // Current state
    QString m_currentWalletName;
    QStringList m_processedNetworks;
    bool m_isRequestInProgress = false;

    // Callbacks for external data
    WalletInfoGetter m_walletInfoGetter;
    CurrentWalletGetter m_currentWalletGetter;
    CurrentNetworkGetter m_currentNetworkGetter;

    // Constants
    static constexpr int TIME_OUT_HISTORY_UPDATE = 60000;  // 60 seconds
    static constexpr int TIME_OUT_ALARM_HISTORY = 30000;   // 30 seconds
};

#endif // DAPHISTORYCACHEMANAGER_H


