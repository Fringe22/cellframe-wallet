#ifndef DAPMODULESRVDEX_H
#define DAPMODULESRVDEX_H

#include <QObject>
#include <QDebug>
#include <QTimer>
#include <QQmlContext>

#include "DapServiceController.h"
#include "../DapAbstractModule.h"
#include "../DapModulesController.h"
#include "DataManager/WalletsManager/DapWalletsManager.h"

#include "SrvDexDataWorker/SrvDexPairsWorker.h"
#include "SrvDexDataWorker/SrvDexOrderBookWorker.h"
#include "SrvDexDataWorker/SrvDexOrdersWorker.h"
#include "SrvDexDataWorker/SrvDexChartWorker.h"

#include "Models/SrvDexModel/SrvDexModels.h"
#include "Models/DapDexNetworkProxyModel.h"

/**
 * @brief Information about pending order in transaction queue
 */
struct PendingOrderInfo
{
    QString orderHash;      // Order hash (if known) or empty for new orders
    QString queueHash;      // Queue transaction hash
    QString txHash;         // Real mempool transaction hash (from node response)
    QString walletAddress;  // Wallet address that owns this pending order
    QString status;         // creating, removing, migrating
    QString tokenSell;      // Token being sold
    QString tokenBuy;       // Token being bought
    QString amount;         // Order amount (value from queue)
    QString rate;           // Order rate/price
    QString side;           // ask or bid
    QString unit;           // "buy" or "sell" — how amount is denominated
    qint64 timestamp = 0;   // When added to queue
    QString targetTab;      // Where to show: "active", "migration", "both"
    bool isFromMempool = false; // True if discovered from mempool (another device), incomplete data
};

/**
 * @brief Main module for SrvDex (DEX v2) GUI backend
 * 
 * This module provides data management and QML bindings for the new srv_dex API.
 * 
 * Data flow:
 * 1. Raw trades loaded via DapGetSrvDexHistoryCommand -mode trades
 * 2. Candles and prices built dynamically from trades
 * 3. Stats calculated from trades (price, volume, change)
 * 
 * Commands used:
 * - DapGetSrvDexPairsCommand for trading pairs
 * - DapGetSrvDexOrderBookCommand for orderbook data
 * - DapGetSrvDexOrdersCommand for orders list
 * - DapGetSrvDexHistoryCommand -mode trades for raw trade data
 * - DapGetSrvDexSlippageCommand for slippage calculation
 * - DapGetSrvDexTvlCommand for total value locked
 * - DapGetSrvDexSpreadCommand for spread data
 * - DapGetSrvDexVolumeCommand for volume data
 * - DapGetSrvDexStatusCommand for DEX status
 */
class DapModuleSrvDex : public DapAbstractModule
{
    Q_OBJECT

    // Current pair properties
    Q_PROPERTY(QString baseToken READ baseToken NOTIFY currentPairChanged)
    Q_PROPERTY(QString quoteToken READ quoteToken NOTIFY currentPairChanged)
    Q_PROPERTY(QString network READ network NOTIFY currentPairChanged)
    Q_PROPERTY(QString displayText READ displayText NOTIFY currentPairChanged)

    // Market data properties
    Q_PROPERTY(QString currentPrice READ currentPrice NOTIFY marketDataUpdated)
    Q_PROPERTY(QString priceChange READ priceChange NOTIFY marketDataUpdated)
    Q_PROPERTY(QString high24h READ high24h NOTIFY marketDataUpdated)
    Q_PROPERTY(QString low24h READ low24h NOTIFY marketDataUpdated)
    Q_PROPERTY(QString spread READ spread NOTIFY marketDataUpdated)
    Q_PROPERTY(QString tvl READ tvl NOTIFY marketDataUpdated)
    Q_PROPERTY(QString volumeBase READ volumeBase NOTIFY marketDataUpdated)

    // Order book properties
    Q_PROPERTY(QString bestAsk READ bestAsk NOTIFY orderBookUpdated)
    Q_PROPERTY(QString bestBid READ bestBid NOTIFY orderBookUpdated)

    // Filter properties
    Q_PROPERTY(QString networkFilter READ networkFilter WRITE setNetworkFilter NOTIFY networkFilterChanged)

    // Status properties
    Q_PROPERTY(bool isLoading READ isLoading NOTIFY loadingStateChanged)
    Q_PROPERTY(bool hasData READ hasData NOTIFY dataStateChanged)

    // Workers access for QML
    Q_PROPERTY(SrvDexPairsWorker* pairsWorker READ pairsWorker CONSTANT)
    Q_PROPERTY(SrvDexChartWorker* chartWorker READ chartWorker CONSTANT)
    Q_PROPERTY(SrvDexOrderBookWorker* orderBookWorker READ orderBookWorker CONSTANT)
    Q_PROPERTY(SrvDexOrdersWorker* ordersWorker READ ordersWorker CONSTANT)

    // Filtered network model for DEX (excludes hidden networks)
    Q_PROPERTY(DapDexNetworkProxyModel* dexNetworkModel READ dexNetworkModel CONSTANT)

public:
    explicit DapModuleSrvDex(DapModulesController *parent = nullptr);
    ~DapModuleSrvDex();

    // Request methods for QML
    Q_INVOKABLE void requestPairs();
    Q_INVOKABLE void requestOrderBook();
    Q_INVOKABLE void requestAllOrders();
    Q_INVOKABLE void requestMyOrders(const QString &seller);
    Q_INVOKABLE void requestOrderHistory(const QString &address = QString());
    Q_INVOKABLE void requestMigrationOrders(const QString &ownerAddr);
    Q_INVOKABLE void resetWalletData();
    Q_INVOKABLE void requestTrades();
    Q_INVOKABLE void requestChartHistory(const QString &timeframe = "1h");
    Q_INVOKABLE void requestMoreChartHistory(qint64 beforeTs);
    Q_INVOKABLE void requestSlippage(const QString &pair, const QString &value, 
                                      const QString &side, const QString &unit);
    Q_INVOKABLE void requestTvl(const QString &token = QString());
    Q_INVOKABLE void requestSpread();
    Q_INVOKABLE void requestVolume();
    Q_INVOKABLE void requestStatus();
    Q_INVOKABLE void requestOrderDetails(const QString &orderHash);

    // Transaction methods (using DapTxSrvDex* commands with -unsigned CLI)
    // side and rate are informational params stored in queue for pending order display
    Q_INVOKABLE void createOrder(const QString &wallet, const QString &tokenSell, 
                                  const QString &tokenBuy, const QString &value, 
                                  const QString &rate, const QString &fee,
                                  const QString &side = QString(),
                                  const QString &fillPolicy = "any",
                                  const QString &minFillValue = "");
    Q_INVOKABLE void removeOrder(const QString &wallet, const QString &orderHash, 
                                  const QString &fee,
                                  const QString &tokenSell = QString(),
                                  const QString &tokenBuy = QString(),
                                  const QString &rate = QString(),
                                  const QString &side = QString());
    Q_INVOKABLE void updateOrder(const QString &wallet, const QString &orderHash, 
                                  const QString &value, const QString &fee);
    Q_INVOKABLE void purchaseOrder(const QString &wallet, const QString &orderHash, 
                                    const QString &value, const QString &fee,
                                    const QString &tokenSell = QString(),
                                    const QString &tokenBuy = QString(),
                                    const QString &rate = QString(),
                                    const QString &side = QString(),
                                    const QString &unit = QString(),
                                    bool leftoverEnabled = false,
                                    const QString &leftoverRate = QString());
    Q_INVOKABLE void purchaseMulti(const QString &wallet, const QString &orderHashes, 
                                    const QString &value, const QString &fee,
                                    const QString &unit = QString(),
                                    bool leftoverEnabled = false,
                                    const QString &leftoverRate = QString());
    Q_INVOKABLE void purchaseAuto(const QString &wallet, const QString &tokenSell, 
                                   const QString &tokenBuy, const QString &value,
                                   const QString &fee, const QString &side = QString(),
                                   const QString &rate = QString(),
                                   const QString &unit = QString(),
                                   const QString &minRate = QString(),
                                   bool leftoverEnabled = false,
                                   const QString &leftoverRate = QString());
    Q_INVOKABLE void cancelAllBySeller(const QString &wallet, const QString &seller,
                                        const QString &pair, const QString &fee,
                                        const QString &side, int limit = 0);
    
    // Migration commands for legacy xchange orders
    Q_INVOKABLE void migrateOrder(const QString &wallet, const QString &orderHash,
                                   const QString &rate, const QString &fee,
                                   const QString &tokenSell = QString(),
                                   const QString &tokenBuy = QString(),
                                   const QString &side = QString());
    Q_INVOKABLE void cancelXchangeOrder(const QString &wallet, const QString &orderHash,
                                         const QString &fee,
                                         const QString &tokenSell = QString(),
                                         const QString &tokenBuy = QString(),
                                         const QString &rate = QString(),
                                         const QString &side = QString());
    Q_INVOKABLE void findMatches(const QString &orderHash, const QString &walletAddress);
    
    // Pending orders management
    Q_INVOKABLE QVariantList getPendingOrders() const;
    Q_INVOKABLE QString getPendingStatus(const QString &orderHash) const;
    Q_INVOKABLE bool hasPendingOrders() const;

    // Current pair management
    Q_INVOKABLE void setCurrentPair(const QString &baseToken, 
                                     const QString &quoteToken, 
                                     const QString &network);
    Q_INVOKABLE void setCurrentPairByIndex(int index);

    // Utility methods for QML
    Q_INVOKABLE QString invertPrice(const QString &price);
    Q_INVOKABLE QString calculateTotal(const QString &price, const QString &amount);
    Q_INVOKABLE QString calculateAmount(const QString &total, const QString &price);
    Q_INVOKABLE bool isValidNumber(const QString &value);
    Q_INVOKABLE QString stringDivideBy100(const QString &value);

    // Property getters
    QString baseToken() const;
    QString quoteToken() const;
    QString network() const;
    QString displayText() const;
    QString currentPrice() const;
    QString priceChange() const;
    QString high24h() const;
    QString low24h() const;
    QString spread() const;
    QString tvl() const;
    QString volumeBase() const;
    QString bestAsk() const;
    QString bestBid() const;
    QString networkFilter() const { return m_networkFilter; }
    bool isLoading() const { return m_isLoading; }
    bool hasData() const { return m_hasData; }

    // Worker access for advanced QML integration
    SrvDexPairsWorker* pairsWorker() const { return m_pairsWorker; }
    SrvDexOrderBookWorker* orderBookWorker() const { return m_orderBookWorker; }
    SrvDexOrdersWorker* ordersWorker() const { return m_ordersWorker; }
    SrvDexChartWorker* chartWorker() const { return m_chartWorker; }
    DapDexNetworkProxyModel* dexNetworkModel() const { return m_dexNetworkModel; }

public slots:
    void setNetworkFilter(const QString &network);
    Q_INVOKABLE void refreshAllData();
    Q_INVOKABLE void clearAllData();
    Q_INVOKABLE void pauseUpdates();
    Q_INVOKABLE void resumeUpdates();
    void setStatusProcessing(bool status) override;

signals:
    void allDataCleared();
    void currentPairChanged();
    void marketDataUpdated();
    void orderBookUpdated();
    void ordersUpdated();
    void historyUpdated();
    void slippageCalculated(const QVariantMap &result);
    void tvlUpdated(const QString &value);
    void spreadUpdated();
    void volumeUpdated();
    void statusUpdated(const QVariantMap &status);
    void networkFilterChanged();
    void loadingStateChanged();
    void dataStateChanged();
    void errorOccurred(const QString &error);

    // Transaction signals
    void orderCreated(const QVariantMap &result);
    void orderRemoved(const QVariantMap &result);
    void orderUpdated(const QVariantMap &result);
    void purchaseCompleted(const QVariantMap &result);
    void cancelAllCompleted(const QVariantMap &result);
    void transactionError(const QString &operation, const QString &error);
    
    // Migration signals
    void orderMigrated(const QVariantMap &result);
    void xchangeOrderCancelled(const QVariantMap &result);
    void migrateOrderCompleted(const QVariantMap &result);
    void migrateOrderError(const QString &error);
    void cancelXchangeOrderCompleted(const QVariantMap &result);
    void cancelXchangeOrderError(const QString &error);
    void findMatchesCompleted(const QString &orderHash, const QVariantList &matches);
    
    // Order details signal
    void orderDetailsReceived(const QString &orderHash, const QVariantList &events);
    
    // Pending orders signal
    void pendingOrdersChanged();

protected slots:
    void onPairsResponse(const QVariant &rcvData);
    void onOrderBookResponse(const QVariant &rcvData);
    void onAllOrdersResponse(const QVariant &rcvData);
    void onMyOrdersResponse(const QVariant &rcvData);
    void onOrderHistoryResponse(const QVariant &rcvData);
    void onOrderSummaryAsSellerResponse(const QVariant &rcvData);
    void onTradeHistoryResponse(const QVariant &rcvData);
    void onMigrationOrdersResponse(const QVariant &rcvData);
    void onTradesResponse(const QVariant &rcvData);
    void onSlippageResponse(const QVariant &rcvData);
    void onTvlResponse(const QVariant &rcvData);
    void onSpreadResponse(const QVariant &rcvData);
    void onVolumeResponse(const QVariant &rcvData);
    void onStatusResponse(const QVariant &rcvData);
    void onOrderDetailsResponse(const QVariant &rcvData);

    // Transaction response handlers
    void onCreateOrderResponse(const QVariant &rcvData);
    void onRemoveOrderResponse(const QVariant &rcvData);
    void onUpdateOrderResponse(const QVariant &rcvData);
    void onPurchaseResponse(const QVariant &rcvData);
    void onPurchaseMultiResponse(const QVariant &rcvData);
    void onPurchaseAutoResponse(const QVariant &rcvData);
    void onCancelAllResponse(const QVariant &rcvData);
    void onMigrateOrderResponse(const QVariant &rcvData);
    void onCancelXchangeOrderResponse(const QVariant &rcvData);
    void onFindMatchesResponse(const QVariant &rcvData);

private slots:
    void slotUpdateData() override;
    void onCurrentPairChanged();
    void onQueueUpdated(const QString &walletAddr);

private:
    void addPendingOrder(const QString &queueHash, const QString &status,
                         const QString &orderHash = QString(),
                         const QString &tokenSell = QString(),
                         const QString &tokenBuy = QString(),
                         const QString &amount = QString(),
                         const QString &rate = QString(),
                         const QString &side = QString());
    void removePendingOrder(const QString &queueHash);
    void updatePendingOrdersFromQueue();
    void cleanupConfirmedPendingOrders();
    void syncPendingOrdersToWorker();

private:
    void resetTradeHistoryContext(const QString &address);
    void refreshTradeHistory();
    void initWorkers();
    void initTimers();
    void updateWorkersCurrentPair();
    void setLoading(bool loading);
    void setHasData(bool hasData);
    QByteArray extractResultJson(const QVariant &data);
    CommonWallet::WalletInfo getWalletInfo(const QString &walletName);

private:
    // Workers
    SrvDexPairsWorker *m_pairsWorker;
    SrvDexOrderBookWorker *m_orderBookWorker;
    SrvDexOrdersWorker *m_ordersWorker;
    SrvDexChartWorker *m_chartWorker;

    // Filtered network model for DEX
    DapDexNetworkProxyModel *m_dexNetworkModel;

    // Slippage result model (single item)
    SrvDexSlippageModel *m_slippageModel;

    // Timers for auto-update
    QTimer *m_pairsUpdateTimer;
    QTimer *m_orderBookUpdateTimer;
    QTimer *m_chartUpdateTimer;

    // State
    QString m_lastNodeMode;  // Track node mode to detect mode switch on activation
    QString m_networkFilter;
    QString m_tvl;
    QString m_high24h;
    QString m_low24h;
    QString m_currentTradeHistoryAddress;
    QString m_currentMyOrdersAddress;  // Track current address for My orders requests
    QString m_currentMigrationAddress; // Track current address for migration orders
    QString m_pendingOrderDetailsHash; // Track order hash for details request
    QString m_pendingFindMatchesHash;  // Track order hash for find_matches request
    bool m_isLoading;
    bool m_hasData;
    
    // Incremental trades loading
    qint64 m_newestTradeTimestamp = 0;  // For incremental updates (-from parameter)
    QString m_currentTradesPair;        // Track pair for trades cache invalidation

    // Update intervals (ms)
    static const int PAIRS_UPDATE_INTERVAL = 60000;      // 1 minute
    static const int ORDERBOOK_UPDATE_INTERVAL = 10000;  // 10 seconds
    static const int MARKET_RATE_UPDATE_INTERVAL = 3000; // 3 seconds
    static const int CHART_UPDATE_INTERVAL = 10000;      // 10 seconds
    
    // Current chart timeframe for refresh (must match QML default in DexGraph.qml)
    QString m_currentChartTimeframe = "1D";
    
    // Pending orders tracking (queueHash -> PendingOrderInfo)
    QMap<QString, PendingOrderInfo> m_pendingOrders;
};

#endif // DAPMODULESRVDEX_H












