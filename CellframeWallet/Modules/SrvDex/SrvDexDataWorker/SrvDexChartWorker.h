#ifndef SRVDEXCHARTWORKER_H
#define SRVDEXCHARTWORKER_H

#include <QObject>
#include <QQmlContext>
#include <QJsonArray>
#include <QJsonObject>
#include <QJsonDocument>
#include <QTimer>
#include <QHash>

#include "Models/SrvDexModel/SrvDexModels.h"
#include "Models/SrvDexModel/SrvDexTradeItem.h"

/**
 * @brief Worker class for managing SrvDex chart data from raw trades
 * 
 * Data flow:
 * 1. Raw trades loaded via updateTrades() from API (-mode trades)
 * 2. Trades stored in QHash for fast O(1) lookup by txHash
 * 3. Candles and prices built dynamically from trades
 * 4. Stats calculated from trades (price, volume, change)
 * 
 * Trades API response format:
 * {
 *   "trades": [
 *     {
 *       "ts": 1765196496,
 *       "ts_str": "Mon, 08 Dec 2025 19:21:36 +0700",
 *       "price": 100.0,
 *       "base": 5.0,
 *       "quote": 500.0,
 *       "tx_hash": "0xF50849F47001CF87...",
 *       "prev_tail": "0x67C5712B179CF285...",
 *       "type": "market"
 *     }
 *   ]
 * }
 */
class SrvDexChartWorker : public QObject
{
    Q_OBJECT

    // Current price properties (calculated from trades)
    Q_PROPERTY(QString currentPrice READ currentPrice NOTIFY statsUpdated)
    Q_PROPERTY(QString priceChange READ priceChange NOTIFY statsUpdated)
    Q_PROPERTY(QString high24h READ high24h NOTIFY statsUpdated)
    Q_PROPERTY(QString low24h READ low24h NOTIFY statsUpdated)
    Q_PROPERTY(QString volumeBase READ volumeBase NOTIFY statsUpdated)
    Q_PROPERTY(QString volumeQuote READ volumeQuote NOTIFY statsUpdated)
    // Full precision values for tooltips (no rounding/abbreviation)
    Q_PROPERTY(QString high24hFull READ high24hFull NOTIFY statsUpdated)
    Q_PROPERTY(QString low24hFull READ low24hFull NOTIFY statsUpdated)
    Q_PROPERTY(QString volumeBaseFull READ volumeBaseFull NOTIFY statsUpdated)
    Q_PROPERTY(QString volumeQuoteFull READ volumeQuoteFull NOTIFY statsUpdated)
    Q_PROPERTY(int tradesCount READ tradesCount NOTIFY statsUpdated)
    Q_PROPERTY(bool isPriceUp READ isPriceUp NOTIFY statsUpdated)

    // Chart properties
    Q_PROPERTY(QString chartType READ chartType WRITE setChartType NOTIFY chartTypeChanged)
    Q_PROPERTY(QString timeframe READ timeframe WRITE setTimeframe NOTIFY timeframeChanged)
    Q_PROPERTY(int candlesCount READ candlesCount NOTIFY historyUpdated)

    // Price range
    Q_PROPERTY(double priceMin READ priceMin NOTIFY historyUpdated)
    Q_PROPERTY(double priceMax READ priceMax NOTIFY historyUpdated)

    // Inverted chart (swap base/quote)
    Q_PROPERTY(bool isInverted READ isInverted NOTIFY invertedChanged)

public:
    explicit SrvDexChartWorker(QQmlContext *context, QObject *parent = nullptr);
    ~SrvDexChartWorker();

    /**
     * @brief Update from trades response (-mode trades)
     * @param json JSON from DapGetSrvDexHistoryCommand with mode=trades
     */
    Q_INVOKABLE void updateTrades(const QByteArray &json);

    /**
     * @brief Get candle data at index for QML
     */
    Q_INVOKABLE QVariantMap getCandleAt(int index) const;

    /**
     * @brief Get price point at index for line chart
     */
    Q_INVOKABLE QVariantMap getPriceAt(int index) const;

    /**
     * @brief Get visible candles data in ONE call (optimized for large datasets)
     * Returns: { candles: [...], priceMin, priceMax, volumeMax }
     */
    Q_INVOKABLE QVariantMap getVisibleRange(int startIndex, int count) const;

    /**
     * @brief Get oldest candle timestamp (for lazy loading)
     */
    Q_INVOKABLE qint64 oldestTimestamp() const;

    /**
     * @brief Get newest candle timestamp
     */
    Q_INVOKABLE qint64 newestTimestamp() const;
    
    /**
     * @brief Get newest trade timestamp (for incremental loading)
     */
    qint64 newestTradeTimestamp() const;

    /**
     * @brief Check if more history can be loaded
     */
    Q_INVOKABLE bool canLoadMoreHistory() const;

    /**
     * @brief Toggle chart inversion (swap base/quote prices)
     */
    Q_INVOKABLE void toggleInverted();

    /**
     * @brief Smart elide for price display: truncate long decimal strings to fit maxLength chars
     * For numbers >= 1: trims decimal digits from the end
     * For numbers < 1 with many leading zeros: uses "0.0…" + significant digits
     */
    Q_INVOKABLE QString smartElide(const QString &value, int maxLength) const;

    // Models for QML
    SrvDexCandleModel* candlesModel() const { return m_candlesModel; }
    SrvDexPriceModel* pricesModel() const { return m_pricesModel; }

    // Property getters
    QString currentPrice() const { return m_currentPrice; }
    QString priceChange() const { return m_priceChange; }
    QString high24h() const { return m_high24h; }
    QString low24h() const { return m_low24h; }
    QString volumeBase() const { return m_volumeBase; }
    QString volumeQuote() const { return m_volumeQuote; }
    QString high24hFull() const { return m_high24hFull; }
    QString low24hFull() const { return m_low24hFull; }
    QString volumeBaseFull() const { return m_volumeBaseFull; }
    QString volumeQuoteFull() const { return m_volumeQuoteFull; }
    int tradesCount() const { return m_rawTrades.size(); }
    bool isPriceUp() const { return m_isPriceUp; }

    QString chartType() const { return m_chartType; }
    QString timeframe() const { return m_timeframe; }
    int candlesCount() const { return m_candlesModel->size(); }

    double priceMin() const { return m_priceMin; }
    double priceMax() const { return m_priceMax; }
    bool isInverted() const { return m_isInverted; }

public slots:
    void clear();
    void setCurrentPair(const QString &baseToken, const QString &quoteToken, const QString &network);
    void setChartType(const QString &type);
    void setTimeframe(const QString &timeframe);

signals:
    void statsUpdated();
    void historyUpdated();
    void chartTypeChanged();
    void timeframeChanged();
    void invertedChanged();

private:
    // Recalculate all stats from accumulated trades
    void recalculateStats();
    
    // Format value to max 6 characters with smart rounding
    static QString formatCompact6(double value);
    
    // Expand JS scientific notation (e.g. "1e-18") to full decimal string
    static QString expandScientificNotation(const QString &input);
    
    // Format volume: >= 10K shows as "10.1234K", otherwise compact 6
    static QString formatVolume(double value);
    
    // Full precision double to string (trailing zeros stripped)
    static QString formatFullPrecision(double value);
    
    // Build candles from raw trades for current timeframe
    void buildCandlesFromTrades();
    
    // Build line chart prices from raw trades
    void buildPricesFromTrades();
    
    // Calculate price range for chart scaling
    void calculatePriceRange();
    
    // Convert timeframe string to bucket seconds
    int timeframeToBucket(const QString &timeframe) const;
    
    // Check if new candle interval started and update live candle
    void checkNewCandleInterval();
    
    // Update live (last) candle dynamically within current interval
    void updateLiveCandle();
    
    // Incremental candle update (only affected candles)
    void updateCandlesIncremental(const QList<SrvDexTradeItem> &newTrades);
    
    // Ensure live candle exists for current time interval
    void ensureLiveCandle();
    
    // Schedule timer to fire at next interval boundary (synced with unix time)
    void scheduleNextIntervalTimer();
    
    // Convert timestamp to candle start time (calendar-aligned for month/year)
    qint64 timestampToCandleTime(qint64 ts) const;
    
    // Get next candle start time (calendar-aware)
    qint64 getNextCandleTime(qint64 currentCandleTime) const;

private:
    QQmlContext *m_context;
    
    // Raw trades storage - fast O(1) lookup by txHash
    QHash<QString, SrvDexTradeItem> m_rawTrades;
    
    // Chart models for QML (GenericModel)
    SrvDexCandleModel *m_candlesModel;
    SrvDexPriceModel *m_pricesModel;
    
    // Timer for live candle updates (10 seconds)
    QTimer *m_liveCandleTimer;
    
    // Current candle end timestamp (for detecting new interval)
    qint64 m_currentCandleEndTime = 0;
    
    // Current candle interval in seconds
    int m_currentBucket;

    // Stats data (calculated from trades)
    QString m_currentPrice;
    QString m_priceChange;
    QString m_high24h;
    QString m_low24h;
    QString m_volumeBase;
    QString m_volumeQuote;
    // Full precision strings for tooltips
    QString m_high24hFull;
    QString m_low24hFull;
    QString m_volumeBaseFull;
    QString m_volumeQuoteFull;
    bool m_isPriceUp = true;
    double m_previousPrice = 0.0;

    // Chart settings
    QString m_chartType;    // "candle" or "line"
    QString m_timeframe;    // "1h", "4h", "1d", etc.

    // Price range for chart scaling
    double m_priceMin;
    double m_priceMax;

    // Current pair info
    QString m_currentBaseToken;
    QString m_currentQuoteToken;
    QString m_currentNetwork;

    // Chart inversion (swap base/quote)
    bool m_isInverted = false;
};

#endif // SRVDEXCHARTWORKER_H





