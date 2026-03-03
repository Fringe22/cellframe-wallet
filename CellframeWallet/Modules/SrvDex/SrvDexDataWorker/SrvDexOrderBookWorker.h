#ifndef SRVDEXORDERBOOKWORKER_H
#define SRVDEXORDERBOOKWORKER_H

#include <QObject>
#include <QQmlContext>
#include <QJsonArray>
#include <QJsonObject>
#include <QJsonDocument>
#include <QStringList>

#include "Models/SrvDexModel/SrvDexModels.h"
#include "Helpers/DapCoinCalculator.h"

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
    Q_PROPERTY(QStringList precisionSteps READ precisionSteps NOTIFY precisionStepsChanged)
    Q_PROPERTY(QString currentPrecision READ currentPrecision NOTIFY currentPrecisionChanged)
    Q_PROPERTY(int currentPrecisionIndex READ currentPrecisionIndex NOTIFY currentPrecisionChanged)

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
     * @brief Set precision for price grouping (string version for QML)
     */
    Q_INVOKABLE void setCurrentPrecision(const QString &precision);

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
    QStringList precisionSteps() const { return m_precisionSteps; }
    QString currentPrecision() const { return m_currentPrecision; }
    int currentPrecisionIndex() const { return m_currentPrecisionIndex; }

public slots:
    void clear();
    void setCurrentPair(const QString &baseToken, const QString &quoteToken, const QString &network);

signals:
    void orderBookUpdated();
    void precisionStepsChanged();
    void currentPrecisionChanged();

private:
    void parseOrders(const QJsonArray &orders, const QString &side, QList<SrvDexOrderBookItem> &items);
    void calculateDepth(QList<SrvDexOrderBookItem> &items);
    void calculateRatios();
    
    // Precision calculation methods
    int getOrderOfMagnitude(const QString &price);
    QString powerOfTenString(int power);
    QString fiveTimesPowerOfTenString(int power);
    void calculatePrecisionSteps();
    QString roundPrice(const QString &price, const QString &precision);
    void groupOrdersByPrecision();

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

    QString m_currentBaseToken;
    QString m_currentQuoteToken;
    QString m_currentNetwork;

    // Precision grouping
    QStringList m_precisionSteps;
    QString m_currentPrecision;
    int m_currentPrecisionIndex;
    
    // Raw orders (before grouping)
    QList<SrvDexOrderBookItem> m_rawAsks;
    QList<SrvDexOrderBookItem> m_rawBids;
    
    // Optimization: cache to avoid redundant regrouping
    QString m_lastGroupedPrecision;
    int m_lastAsksCount = 0;
    int m_lastBidsCount = 0;
    QString m_lastFirstAskPrice;
    QString m_lastFirstBidPrice;
};

#endif // SRVDEXORDERBOOKWORKER_H
