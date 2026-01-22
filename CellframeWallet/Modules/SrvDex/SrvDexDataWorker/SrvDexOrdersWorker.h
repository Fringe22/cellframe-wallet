#ifndef SRVDEXORDERSWORKER_H
#define SRVDEXORDERSWORKER_H

#include <QObject>
#include <QQmlContext>
#include <QJsonArray>
#include <QJsonObject>
#include <QJsonDocument>

#include "Models/SrvDexModel/SrvDexModels.h"

/**
 * @brief Worker class for managing SrvDex orders list
 * 
 * Handles orders data from DapGetSrvDexOrdersCommand and provides
 * data to QML for Orders table.
 * 
 * Has 3 separate models:
 * - allOrdersModel: all orders on the exchange
 * - myOrdersModel: orders filtered by seller address
 * - historyModel: order history (closed trades)
 */
class SrvDexOrdersWorker : public QObject
{
    Q_OBJECT

    Q_PROPERTY(int allOrdersCount READ allOrdersCount NOTIFY allOrdersUpdated)
    Q_PROPERTY(int myOrdersCount READ myOrdersCount NOTIFY myOrdersUpdated)
    Q_PROPERTY(int historyCount READ historyCount NOTIFY historyUpdated)
    Q_PROPERTY(int tradeHistoryCount READ tradeHistoryCount NOTIFY tradeHistoryUpdated)
    Q_PROPERTY(int orderHistoryCount READ orderHistoryCount NOTIFY orderHistoryUpdated)
    Q_PROPERTY(int asksCount READ asksCount NOTIFY allOrdersUpdated)
    Q_PROPERTY(int bidsCount READ bidsCount NOTIFY allOrdersUpdated)
    Q_PROPERTY(QString sideFilter READ sideFilter WRITE setSideFilter NOTIFY sideFilterChanged)

public:
    explicit SrvDexOrdersWorker(QQmlContext *context, QObject *parent = nullptr);
    ~SrvDexOrdersWorker();

    /**
     * @brief Update all orders from JSON response
     */
    Q_INVOKABLE void updateAllOrders(const QByteArray &json);

    /**
     * @brief Update my orders from JSON response
     */
    Q_INVOKABLE void updateMyOrders(const QByteArray &json);

    /**
     * @brief Update history from JSON response
     */
    Q_INVOKABLE void updateHistory(const QByteArray &json);

    /**
     * @brief Update trade history from seller trades response
     */
    Q_INVOKABLE void updateSellerTrades(const QByteArray &json);

    /**
     * @brief Update trade history from buyer trades response
     */
    Q_INVOKABLE void updateBuyerTrades(const QByteArray &json);

    /**
     * @brief Clear trade history (hard reset), used on wallet/pair change
     */
    Q_INVOKABLE void clearTradeHistory();
    Q_INVOKABLE void clearMyOrders();
    Q_INVOKABLE void clearWalletData();

    /**
     * @brief Get order by hash
     */
    Q_INVOKABLE QVariantMap getOrder(const QString &hash) const;

    /**
     * @brief Get all events for a specific order (for popup details)
     */
    Q_INVOKABLE QVariantList getOrderEvents(const QString &orderRoot) const;

    /**
     * @brief Update filled_pct for a specific order from order details response
     */
    Q_INVOKABLE void updateOrderFilledPct(const QString &orderRoot, int filledPct);

    /**
     * @brief Get list of order roots that need filled_pct update
     */
    QStringList getPendingOrderRoots() const { return m_pendingOrderRoots; }

    /**
     * @brief Clear pending order roots after requesting details
     */
    void clearPendingOrderRoots() { m_pendingOrderRoots.clear(); }

    // Models for QML
    SrvDexOrderModel* allOrdersModel() const { return m_allOrdersModel; }
    SrvDexOrderModel* myOrdersModel() const { return m_myOrdersModel; }
    SrvDexOrderModel* historyModel() const { return m_historyModel; }
    SrvDexTradeHistoryModel* tradeHistoryModel() const { return m_tradeHistoryModel; }
    SrvDexOrderHistoryModel* orderHistoryModel() const { return m_orderHistoryModel; }

    // Property getters
    int allOrdersCount() const { return m_allOrdersModel->size(); }
    int myOrdersCount() const { return m_myOrdersModel->size(); }
    int historyCount() const { return m_historyModel->size(); }
    int tradeHistoryCount() const { return m_tradeHistoryModel->size(); }
    int orderHistoryCount() const { return m_orderHistoryModel->size(); }
    int asksCount() const { return m_asksCount; }
    int bidsCount() const { return m_bidsCount; }
    QString sideFilter() const { return m_sideFilter; }

    // Current pair getters (for checking if pair changed)
    QString currentBaseToken() const { return m_currentBaseToken; }
    QString currentQuoteToken() const { return m_currentQuoteToken; }
    QString currentNetwork() const { return m_currentNetwork; }

public slots:
    void clear();
    void setCurrentPair(const QString &baseToken, const QString &quoteToken, const QString &network);
    void setSideFilter(const QString &side);

signals:
    void allOrdersUpdated();
    void myOrdersUpdated();
    void historyUpdated();
    void tradeHistoryUpdated();
    void orderHistoryUpdated();
    void sideFilterChanged();
    void orderDetailsNeeded(const QStringList &orderRoots);  // Request details for these orders

private:
    void parseOrders(const QByteArray &json, QList<SrvDexOrderItem> &items);
    void applyFiltersToModel(const QList<SrvDexOrderItem> &source, SrvDexOrderModel *model);
    void parseTradeHistory(const QByteArray &json, const QString &role, QList<SrvDexTradeHistoryItem> &outList);
    void mergeAndUpdateTradeHistory();
    void aggregateOrderHistory();
    QString formatDate(qint64 timestamp) const;

private:
    QQmlContext *m_context;
    
    // Separate models
    SrvDexOrderModel *m_allOrdersModel;
    SrvDexOrderModel *m_myOrdersModel;
    SrvDexOrderModel *m_historyModel;
    SrvDexTradeHistoryModel *m_tradeHistoryModel;
    SrvDexOrderHistoryModel *m_orderHistoryModel;  // Aggregated orders
    
    // Raw data storage
    QList<SrvDexOrderItem> m_allOrdersRaw;
    QList<SrvDexOrderItem> m_myOrdersRaw;
    QList<SrvDexOrderItem> m_historyRaw;
    QList<SrvDexTradeHistoryItem> m_sellerTradesRaw;
    QList<SrvDexTradeHistoryItem> m_buyerTradesRaw;
    QList<SrvDexTradeHistoryItem> m_mergedTradesRaw;  // Merged for event lookup

    int m_asksCount;
    int m_bidsCount;

    QString m_currentBaseToken;
    QString m_currentQuoteToken;
    QString m_currentNetwork;
    QString m_sideFilter;
    
    // Flags to track if both responses received before merging
    bool m_buyerResponseReceived = false;
    bool m_sellerResponseReceived = false;
    
    // Order roots pending filled_pct update
    QStringList m_pendingOrderRoots;
    
    // Set of order_roots that already have final status (completed/cancelled/partial)
    // Don't request details for these again
    QSet<QString> m_loadedOrderRoots;
};

#endif // SRVDEXORDERSWORKER_H








