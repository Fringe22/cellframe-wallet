#ifndef SRVDEXORDERSWORKER_H
#define SRVDEXORDERSWORKER_H

#include <QObject>
#include <QQmlContext>
#include <QJsonArray>
#include <QJsonObject>
#include <QJsonDocument>

#include "Models/SrvDexModel/SrvDexModels.h"

// Forward declaration
struct PendingOrderInfo;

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
    Q_PROPERTY(int orderHistoryCount READ orderHistoryCount NOTIFY orderHistoryUpdated)
    Q_PROPERTY(int tradeHistoryCount READ tradeHistoryCount NOTIFY tradeHistoryUpdated)
    Q_PROPERTY(int migrationOrdersCount READ migrationOrdersCount NOTIFY migrationOrdersUpdated)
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
     * @brief Update order history from seller summary response (-view summary)
     */
    Q_INVOKABLE void updateSellerSummary(const QByteArray &json);

    /**
     * @brief Update trade history from events response (-view events -buyer)
     */
    Q_INVOKABLE void updateTradeHistory(const QByteArray &json);

    /**
     * @brief Update migration orders from srv_xchange orders response
     */
    Q_INVOKABLE void updateMigrationOrders(const QByteArray &json);

    /**
     * @brief Update pending orders from transaction queue
     */
    void updatePendingOrders(const QList<PendingOrderInfo> &pendingOrders);

    /**
     * @brief Clear trade history (hard reset), used on wallet/pair change
     */
    Q_INVOKABLE void clearTradeHistory();
    Q_INVOKABLE void clearMyOrders();
    Q_INVOKABLE void clearWalletData();
    Q_INVOKABLE void clearMigrationOrders();

    /**
     * @brief Get order by hash
     */
    Q_INVOKABLE QVariantMap getOrder(const QString &hash) const;

    // Raw data access (for cancel_all pending expansion)
    const QList<SrvDexOrderItem>& myOrdersRaw() const { return m_myOrdersRaw; }

    // Models for QML
    SrvDexOrderModel* allOrdersModel() const { return m_allOrdersModel; }
    SrvDexOrderModel* myOrdersModel() const { return m_myOrdersModel; }
    SrvDexOrderModel* historyModel() const { return m_historyModel; }
    SrvDexOrderHistoryModel* orderHistoryModel() const { return m_orderHistoryModel; }
    SrvDexTradeHistoryModel* tradeHistoryModel() const { return m_tradeHistoryModel; }
    SrvXchangeOrderModel* migrationOrdersModel() const { return m_migrationOrdersModel; }

    // Property getters
    int allOrdersCount() const { return m_allOrdersModel->size(); }
    int myOrdersCount() const { return m_myOrdersModel->size(); }
    int historyCount() const { return m_historyModel->size(); }
    int orderHistoryCount() const { return m_orderHistoryModel->size(); }
    int tradeHistoryCount() const { return m_tradeHistoryModel->size(); }
    int migrationOrdersCount() const { return m_migrationOrdersModel->size(); }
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
    void orderHistoryUpdated();
    void tradeHistoryUpdated();
    void migrationOrdersUpdated();
    void sideFilterChanged();

private:
    void parseOrders(const QByteArray &json, QList<SrvDexOrderItem> &items);
    void applyFiltersToModel(const QList<SrvDexOrderItem> &source, SrvDexOrderModel *model);
    QList<SrvDexOrderItem> buildMyOrdersCombined() const;
    void parseSummary(const QByteArray &json, QList<SrvDexOrderHistoryItem> &outList);
    void parseTradeEvents(const QByteArray &json, QList<SrvDexTradeHistoryItem> &outList);
    void parseMigrationOrders(const QByteArray &json, QList<SrvXchangeOrderItem> &outList);
    void updateOrderHistoryModel();
    void updateTradeHistoryModel();
    QString formatDate(qint64 timestamp) const;

private:
    QQmlContext *m_context;
    
    // Separate models
    SrvDexOrderModel *m_allOrdersModel;
    SrvDexOrderModel *m_myOrdersModel;
    SrvDexOrderModel *m_historyModel;
    SrvDexOrderHistoryModel *m_orderHistoryModel;    // Order history from -view summary -seller
    SrvDexTradeHistoryModel *m_tradeHistoryModel;    // Trade history from -view events -buyer
    SrvXchangeOrderModel *m_migrationOrdersModel;    // Legacy srv_xchange orders for migration
    
    // Raw data storage
    QList<SrvDexOrderItem> m_allOrdersRaw;
    QList<SrvDexOrderItem> m_myOrdersRaw;
    QList<SrvDexOrderItem> m_historyRaw;
    QList<SrvDexOrderHistoryItem> m_sellerSummaryRaw;  // Summary from -view summary -seller
    QList<SrvDexTradeHistoryItem> m_tradeHistoryRaw;   // Trade history from -view events -buyer
    QList<SrvDexOrderItem> m_pendingOrdersRaw;         // Pending orders from transaction queue
    QList<SrvXchangeOrderItem> m_migrationOrdersRaw;   // Migration orders raw data

    int m_asksCount;
    int m_bidsCount;

    QString m_currentBaseToken;
    QString m_currentQuoteToken;
    QString m_currentNetwork;
    QString m_sideFilter;
};

#endif // SRVDEXORDERSWORKER_H








