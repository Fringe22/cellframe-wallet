#ifndef SRVDEXORDERBOOKWORKER_H
#define SRVDEXORDERBOOKWORKER_H

#include <QObject>
#include <QQmlContext>
#include <QJsonArray>
#include <QJsonObject>
#include <QJsonDocument>

#include "Models/SrvDexModel/SrvDexModels.h"

/**
 * @brief Worker class for managing SrvDex order book data
 * 
 * Handles orderbook data from DapGetSrvDexOrderBookCommand and provides
 * asks/bids data to QML.
 * 
 * Response format:
 * {
 *   "asks": [{ "price": "50.0", "volume_base": "19.0", "volume_quote": "950.0", "orders": 1 }],
 *   "bids": [{ "price": "0.025", "volume_base": "4000.0", "volume_quote": "100.0", "orders": 1 }],
 *   "best_ask": "50.0",
 *   "best_bid": "0.025",
 *   "spread": "49.975",
 *   "mid": "25.0125"
 * }
 */
class SrvDexOrderBookWorker : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QString bestAsk READ bestAsk NOTIFY orderBookUpdated)
    Q_PROPERTY(QString bestBid READ bestBid NOTIFY orderBookUpdated)
    Q_PROPERTY(QString spread READ spread NOTIFY orderBookUpdated)
    Q_PROPERTY(QString midPrice READ midPrice NOTIFY orderBookUpdated)
    Q_PROPERTY(int asksCount READ asksCount NOTIFY orderBookUpdated)
    Q_PROPERTY(int bidsCount READ bidsCount NOTIFY orderBookUpdated)
    Q_PROPERTY(double buyRatio READ buyRatio NOTIFY orderBookUpdated)
    Q_PROPERTY(double sellRatio READ sellRatio NOTIFY orderBookUpdated)

public:
    explicit SrvDexOrderBookWorker(QQmlContext *context, QObject *parent = nullptr);
    ~SrvDexOrderBookWorker();

    /**
     * @brief Update orderbook from JSON response
     * @param json JSON data from DapGetSrvDexOrderBookCommand
     */
    Q_INVOKABLE void updateFromJson(const QByteArray &json);

    /**
     * @brief Get ask at specific index
     */
    Q_INVOKABLE QVariantMap getAsk(int index) const;

    /**
     * @brief Get bid at specific index
     */
    Q_INVOKABLE QVariantMap getBid(int index) const;

    /**
     * @brief Set precision for price grouping
     */
    Q_INVOKABLE void setPrecision(double precision);

    /**
     * @brief Generate simulated orderbook for UI testing
     */

    // Models for QML
    SrvDexOrderBookModel* asksModel() const { return m_asksModel; }
    SrvDexOrderBookModel* bidsModel() const { return m_bidsModel; }

    // Property getters
    QString bestAsk() const { return m_bestAsk; }
    QString bestBid() const { return m_bestBid; }
    QString spread() const { return m_spread; }
    QString midPrice() const { return m_midPrice; }
    int asksCount() const { return m_asksModel->size(); }
    int bidsCount() const { return m_bidsModel->size(); }
    double buyRatio() const { return m_buyRatio; }
    double sellRatio() const { return m_sellRatio; }

public slots:
    void clear();
    void setCurrentPair(const QString &baseToken, const QString &quoteToken, const QString &network);

signals:
    void orderBookUpdated();

private:
    void parseOrders(const QJsonArray &orders, const QString &side, QList<SrvDexOrderBookItem> &items);
    void calculateDepth(QList<SrvDexOrderBookItem> &items);
    void calculateRatios();

private:
    QQmlContext *m_context;
    SrvDexOrderBookModel *m_asksModel;
    SrvDexOrderBookModel *m_bidsModel;

    QString m_bestAsk;
    QString m_bestBid;
    QString m_spread;
    QString m_midPrice;
    double m_buyRatio;
    double m_sellRatio;
    double m_precision;

    QString m_currentBaseToken;
    QString m_currentQuoteToken;
    QString m_currentNetwork;
};

#endif // SRVDEXORDERBOOKWORKER_H












