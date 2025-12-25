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
     * @brief Get order by hash
     */
    Q_INVOKABLE QVariantMap getOrder(const QString &hash) const;

    // Models for QML
    SrvDexOrderModel* allOrdersModel() const { return m_allOrdersModel; }
    SrvDexOrderModel* myOrdersModel() const { return m_myOrdersModel; }
    SrvDexOrderModel* historyModel() const { return m_historyModel; }

    // Property getters
    int allOrdersCount() const { return m_allOrdersModel->size(); }
    int myOrdersCount() const { return m_myOrdersModel->size(); }
    int historyCount() const { return m_historyModel->size(); }
    int asksCount() const { return m_asksCount; }
    int bidsCount() const { return m_bidsCount; }
    QString sideFilter() const { return m_sideFilter; }

public slots:
    void clear();
    void setCurrentPair(const QString &baseToken, const QString &quoteToken, const QString &network);
    void setSideFilter(const QString &side);

signals:
    void allOrdersUpdated();
    void myOrdersUpdated();
    void historyUpdated();
    void sideFilterChanged();

private:
    void parseOrders(const QByteArray &json, QList<SrvDexOrderItem> &items);
    void applyFiltersToModel(const QList<SrvDexOrderItem> &source, SrvDexOrderModel *model);
    QString formatDate(qint64 timestamp) const;

private:
    QQmlContext *m_context;
    
    // Three separate models
    SrvDexOrderModel *m_allOrdersModel;
    SrvDexOrderModel *m_myOrdersModel;
    SrvDexOrderModel *m_historyModel;
    
    // Raw data storage
    QList<SrvDexOrderItem> m_allOrdersRaw;
    QList<SrvDexOrderItem> m_myOrdersRaw;
    QList<SrvDexOrderItem> m_historyRaw;

    int m_asksCount;
    int m_bidsCount;

    QString m_currentBaseToken;
    QString m_currentQuoteToken;
    QString m_currentNetwork;
    QString m_sideFilter;
};

#endif // SRVDEXORDERSWORKER_H








