#include "SrvDexChartWorker.h"
#include "DapCoin.h"
#include <QDebug>
#include <QDateTime>
#include <algorithm>
#include <cmath>
#include <limits>

SrvDexChartWorker::SrvDexChartWorker(QQmlContext *context, QObject *parent)
    : QObject(parent)
    , m_context(context)
    , m_candlesModel(new SrvDexCandleModel(this))
    , m_pricesModel(new SrvDexPriceModel(this))
    , m_liveCandleTimer(new QTimer(this))
    , m_currentCandleEndTime(0)
    , m_currentBucket(86400)  // Default to 1D (must match QML default in DexGraph.qml)
    , m_chartType("candle")
    , m_timeframe("1D")       // Default to 1D (must match QML default in DexGraph.qml)
    , m_priceMin(0.0)
    , m_priceMax(0.0)
{
    if (m_context)
    {
        m_context->setContextProperty("srvDexCandlesModel", m_candlesModel);
        m_context->setContextProperty("srvDexPricesModel", m_pricesModel);
    }
    
    // Timer for live candle updates - every 10 seconds
    connect(m_liveCandleTimer, &QTimer::timeout, this, &SrvDexChartWorker::checkNewCandleInterval);
}

SrvDexChartWorker::~SrvDexChartWorker()
{
    m_liveCandleTimer->stop();
}

void SrvDexChartWorker::updateTrades(const QByteArray &json)
{
    // Validate bucket matches timeframe (sanity check)
    int expectedBucket = timeframeToBucket(m_timeframe);
    if (m_currentBucket != expectedBucket)
    {
        qWarning() << "[SrvDexChartWorker] Bucket mismatch, fixing:" 
                   << m_currentBucket << "->" << expectedBucket;
        m_currentBucket = expectedBucket;
    }
    
    QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isNull())
    {
        qWarning() << "[SrvDexChartWorker] Invalid trades JSON";
        return;
    }

    QJsonObject rootObj = doc.object();
    
    // Handle result wrapper
    QJsonObject resultObj;
    if (rootObj.contains("result"))
    {
        QJsonValue resultValue = rootObj.value("result");
        if (resultValue.isArray() && !resultValue.toArray().isEmpty())
        {
            resultObj = resultValue.toArray().at(0).toObject();
        }
        else if (resultValue.isObject())
        {
            resultObj = resultValue.toObject();
        }
    }
    else
    {
        resultObj = rootObj;
    }

    // Parse trades array
    QJsonArray tradesArray = resultObj.value("trades").toArray();
    
    if (tradesArray.isEmpty())
    {
        // Emit signals even on empty trades so QML knows loading is complete
        emit historyUpdated();
        emit statsUpdated();
        return;
    }
    
    // Add new trades to hash (accumulate, no clear)
    QList<SrvDexTradeItem> newTrades;
    
    for (const QJsonValue &tradeValue : tradesArray)
    {
        QJsonObject tradeObj = tradeValue.toObject();
        
        QString txHash = tradeObj.value("tx_hash").toString();
        
        // Skip known anomalous trade (price=0.95 outlier) - raiden network only
        if (m_currentNetwork == "raiden" && 
            txHash == "0xC34C3C9A419772F80B34232430272A062CB2F4ABCC1983F0FF6FDC388DED1E7B")
        {
            continue;
        }
        
        // Check if trade exists and has valid data
        bool needsUpdate = !m_rawTrades.contains(txHash);
        if (!needsUpdate && m_rawTrades.value(txHash).price == 0.0)
        {
            // Existing trade has zero price - needs re-parsing
            needsUpdate = true;
        }
        
        if (needsUpdate)
        {
            SrvDexTradeItem trade;
            trade.ts = tradeObj.value("ts").toVariant().toLongLong();
            trade.tsStr = tradeObj.value("ts_str").toString();
            
            // Handle price/base/quote as either number or string
            QJsonValue priceVal = tradeObj.value("price");
            QJsonValue baseVal = tradeObj.value("base");
            QJsonValue quoteVal = tradeObj.value("quote");
            
            // Store original price string for precise Dap::Coin conversion
            trade.priceStr = priceVal.isString()
                ? priceVal.toString()
                : QString::number(priceVal.toDouble(), 'f', 18);
            trade.price = priceVal.isString() 
                ? priceVal.toString().toDouble() 
                : priceVal.toDouble();
            trade.base = baseVal.isString() 
                ? baseVal.toString().toDouble() 
                : baseVal.toDouble();
            trade.quote = quoteVal.isString() 
                ? quoteVal.toString().toDouble() 
                : quoteVal.toDouble();
            
            trade.txHash = txHash;
            trade.prevTail = tradeObj.value("prev_tail").toString();
            trade.type = tradeObj.value("type").toString();
            
            m_rawTrades.insert(txHash, trade);
            newTrades.append(trade);
        }
    }
    
    // Recalculate stats from all accumulated trades
    recalculateStats();
    
    // First time or bucket changed - full rebuild
    if (m_candlesModel->size() == 0)
    {
        buildCandlesFromTrades();
        // Create empty candle for CURRENT interval if no trades exist
        ensureLiveCandle();
        buildPricesFromTrades();
        
        // Set up timer end time for first load
        if (m_candlesModel->size() > 0)
        {
            qint64 currentTime = QDateTime::currentSecsSinceEpoch();
            qint64 currentCandleStart = timestampToCandleTime(currentTime);
            m_currentCandleEndTime = getNextCandleTime(currentCandleStart);
        }
    }
    else if (!newTrades.isEmpty())
    {
        // Incremental update - only process new trades
        updateCandlesIncremental(newTrades);
        // Ensure live candle exists for current interval
        ensureLiveCandle();
    }
    
    // Update linear price graph from candles
    buildPricesFromTrades();
    
    // Calculate price range for chart
    calculatePriceRange();
    
    emit historyUpdated();
    
    // Schedule timer synced with next interval boundary
    scheduleNextIntervalTimer();
}

QString SrvDexChartWorker::formatCompact6(double value)
{
    if (value <= 0.0)
        return QStringLiteral("0.0");

    qint64 intVal = static_cast<qint64>(value);
    QString intStr = QString::number(intVal);
    int intLen = intStr.length();

    // More than 6 digits — abbreviate
    if (intLen > 6)
    {
        if (value >= 1e6)
            return QString("%1M").arg(QString::number(value / 1e6, 'f', 1));
        return QString("%1K").arg(QString::number(value / 1e3, 'f', 1));
    }

    // 6 digits — no room for decimals
    if (intLen >= 6)
        return intStr;

    // Remaining chars for decimals (minus 1 for dot)
    int decimals = 6 - intLen - 1;
    if (decimals <= 0)
        return intStr;

    QString str = QString::number(value, 'f', decimals);

    // Strip trailing zeros, keep at least ".X"
    while (str.endsWith('0') && !str.endsWith(".0"))
        str.chop(1);

    return str;
}

QString SrvDexChartWorker::formatFullPrecision(double value)
{
    if (value <= 0.0)
        return QStringLiteral("0.0");

    QString str = QString::number(value, 'f', 18);
    // Strip trailing zeros, keep at least ".X"
    while (str.endsWith('0') && !str.endsWith(".0"))
        str.chop(1);
    return str;
}

QString SrvDexChartWorker::formatVolume(double value)
{
    if (value <= 0.0)
        return QStringLiteral("0.0");

    if (value >= 10000.0)
    {
        QString str = QString::number(value / 1000.0, 'f', 4);
        // Strip trailing zeros, keep at least ".X"
        while (str.endsWith('0') && !str.endsWith(".0"))
            str.chop(1);
        return str + "K";
    }

    return formatCompact6(value);
}

QString SrvDexChartWorker::expandScientificNotation(const QString &input)
{
    int eIdx = input.indexOf('e', 0, Qt::CaseInsensitive);
    if (eIdx == -1)
        return input;

    QString mantissaStr = input.left(eIdx);
    int exponent = input.mid(eIdx + 1).toInt();

    // Handle negative mantissa
    bool negative = mantissaStr.startsWith('-');
    if (negative)
        mantissaStr = mantissaStr.mid(1);

    // Split mantissa at decimal point
    int dotIdx = mantissaStr.indexOf('.');
    QString intDigits, decDigits;
    if (dotIdx >= 0)
    {
        intDigits = mantissaStr.left(dotIdx);
        decDigits = mantissaStr.mid(dotIdx + 1);
    }
    else
    {
        intDigits = mantissaStr;
    }

    // All digits without decimal point
    QString allDigits = intDigits + decDigits;

    // New decimal position after exponent shift
    int decimalPos = intDigits.length() + exponent;

    QString result;
    if (decimalPos <= 0)
    {
        // Number is 0.000...digits
        result = QStringLiteral("0.");
        for (int i = 0; i < -decimalPos; ++i)
            result.append('0');
        result.append(allDigits);
    }
    else if (decimalPos >= allDigits.length())
    {
        // Number is digits000...0.0
        result = allDigits;
        for (int i = allDigits.length(); i < decimalPos; ++i)
            result.append('0');
        result.append(QStringLiteral(".0"));
    }
    else
    {
        // Decimal point within the digits
        result = allDigits.left(decimalPos) + QStringLiteral(".") + allDigits.mid(decimalPos);
    }

    if (negative)
        result.prepend('-');

    return result;
}

QString SrvDexChartWorker::smartElide(const QString &value, int maxLength) const
{
    if (value.isEmpty() || maxLength <= 0)
        return value;

    // Expand scientific notation if present (pure string manipulation)
    QString input = value;
    if (input.contains('e', Qt::CaseInsensitive))
    {
        input = expandScientificNotation(input);
    }

    // Truncate to max 18 decimal digits (datoshi precision) before Dap::Coin
    int dotPos = input.indexOf('.');
    if (dotPos >= 0 && (input.length() - dotPos - 1) > 18)
    {
        input = input.left(dotPos + 1 + 18);
    }

    // Drop negative values (prices can't be negative)
    if (input.startsWith('-'))
    {
        return QStringLiteral("0.0");
    }

    // Normalize through Dap::Coin for clean representation
    Dap::Coin coin(input.toStdString());
    QString normalized = QString::fromStdString(coin.toCoinsString());

    // Strip trailing zeros but keep at least "X.0"
    if (normalized.contains('.'))
    {
        while (normalized.endsWith('0') && !normalized.endsWith(QStringLiteral(".0")))
            normalized.chop(1);
    }

    // If fits — return as-is
    if (normalized.length() <= maxLength)
        return normalized;

    // Split at decimal point
    int dotIndex = normalized.indexOf('.');
    if (dotIndex == -1)
    {
        // Pure integer, too long — truncate with ellipsis
        if (normalized.length() > maxLength)
            return normalized.left(maxLength - 1) + QChar(0x2026);
        return normalized;
    }

    QString intPart = normalized.left(dotIndex);
    QString decPart = normalized.mid(dotIndex + 1);

    // === Number >= 1: significant info is in the integer part, trim decimals ===
    if (intPart != QStringLiteral("0"))
    {
        // If integer part alone exceeds maxLength, truncate with ellipsis
        if (intPart.length() >= maxLength)
            return intPart.left(maxLength - 1) + QChar(0x2026);

        // Trim decimal part to fit
        int remainingForDec = maxLength - intPart.length() - 1; // -1 for '.'
        if (remainingForDec <= 0)
            return intPart;

        return intPart + QStringLiteral(".") + decPart.left(remainingForDec);
    }

    // === Number < 1: significant digits after leading zeros ===
    int leadingZeros = 0;
    for (int i = 0; i < decPart.length(); ++i)
    {
        if (decPart.at(i) == '0')
            leadingZeros++;
        else
            break;
    }

    QString significantPart = decPart.mid(leadingZeros);

    // Few leading zeros (3 or less): just truncate from end
    if (leadingZeros <= 3)
    {
        int available = maxLength - 2; // "0." prefix
        if (available <= 0)
            return QStringLiteral("0");
        return QStringLiteral("0.") + decPart.left(available);
    }

    // Many leading zeros (> 3): compact notation "0.0…" + significant digits
    static const QString prefix = QStringLiteral("0.0") + QChar(0x2026); // "0.0…"
    int availForSig = maxLength - prefix.length();
    if (availForSig <= 0)
        return prefix;

    return prefix + significantPart.left(availForSig);
}

void SrvDexChartWorker::recalculateStats()
{
    if (m_rawTrades.isEmpty())
    {
        return;
    }
    
    // Sort trades by timestamp and txHash for deterministic order
    // This ensures consistent results when multiple trades have same timestamp
    QList<SrvDexTradeItem> sortedTrades = m_rawTrades.values();
    std::sort(sortedTrades.begin(), sortedTrades.end(), 
              [](const SrvDexTradeItem &a, const SrvDexTradeItem &b)
              {
                  if (a.ts != b.ts)
                  {
                      return a.ts < b.ts;
                  }
                  // Secondary sort by txHash for determinism
                  return a.txHash < b.txHash;
              });
    
    qint64 now = QDateTime::currentSecsSinceEpoch();
    qint64 time24hAgo = now - 86400;
    
    double latestTradePrice = 0.0;
    double high24h = 0.0;
    double low24h = std::numeric_limits<double>::max();
    QString high24hStr;
    QString low24hStr;
    double volumeBase24h = 0.0;
    double volumeQuote24h = 0.0;
    double openPrice24h = 0.0;
    bool foundOpen24h = false;
    
    // Iterate sorted trades - last one is the latest
    const SrvDexTradeItem *latestTrade = nullptr;
    for (const SrvDexTradeItem &trade : sortedTrades)
    {
        // Last trade in sorted list will be the latest (current price)
        latestTradePrice = trade.price;
        latestTrade = &trade;
        
        // Calculate 24h stats
        if (trade.ts >= time24hAgo)
        {
            // First trade in 24h window is the open price
            if (!foundOpen24h)
            {
                foundOpen24h = true;
                openPrice24h = trade.price;
            }
            
            // High/Low — track original price strings for tooltips
            if (trade.price > high24h)
            {
                high24h = trade.price;
                high24hStr = trade.priceStr;
            }
            if (trade.price < low24h)
            {
                low24h = trade.price;
                low24hStr = trade.priceStr;
            }
            
            // Volume
            volumeBase24h += trade.base;
            volumeQuote24h += trade.quote;
        }
    }
    
    // Update stats properties
    if (latestTradePrice > 0 && latestTrade)
    {
        // Determine price direction based on comparison with previous price
        if (m_previousPrice > 0)
        {
            m_isPriceUp = latestTradePrice >= m_previousPrice;
        }
        m_previousPrice = latestTradePrice;
        
        // Rate via Dap::Coin from original JSON string — full precision, no float artifacts
        m_currentPrice = QString::fromStdString(Dap::Coin(latestTrade->priceStr.toStdString()).toCoinsString());
    }
    
    if (high24h > 0)
    {
        m_high24h = formatCompact6(high24h);
        m_high24hFull = QString::fromStdString(Dap::Coin(high24hStr.toStdString()).toCoinsString());
    }
    
    if (low24h < std::numeric_limits<double>::max())
    {
        m_low24h = formatCompact6(low24h);
        m_low24hFull = QString::fromStdString(Dap::Coin(low24hStr.toStdString()).toCoinsString());
    }
    
    m_volumeBase = formatVolume(volumeBase24h);
    m_volumeQuote = formatVolume(volumeQuote24h);
    // Full precision volumes — strip trailing zeros from double
    m_volumeBaseFull = formatFullPrecision(volumeBase24h);
    m_volumeQuoteFull = formatFullPrecision(volumeQuote24h);
    
    // Calculate price change percentage with sign and % symbol
    if (openPrice24h > 0 && latestTradePrice > 0)
    {
        double change = ((latestTradePrice - openPrice24h) / openPrice24h) * 100.0;
        QString sign = change >= 0 ? "+" : "";
        m_priceChange = QString("%1%2%").arg(sign, QString::number(change, 'f', 2));
    }
    else
    {
        m_priceChange = "0.00%";
    }
    
    emit statsUpdated();
}

void SrvDexChartWorker::buildCandlesFromTrades()
{
    if (m_rawTrades.isEmpty())
    {
        return;
    }
    
    // Sort trades by timestamp and txHash for deterministic order
    QList<SrvDexTradeItem> sortedTrades = m_rawTrades.values();
    std::sort(sortedTrades.begin(), sortedTrades.end(), 
              [](const SrvDexTradeItem &a, const SrvDexTradeItem &b)
              {
                  if (a.ts != b.ts)
                  {
                      return a.ts < b.ts;
                  }
                  // Secondary sort by txHash for determinism when timestamps equal
                  return a.txHash < b.txHash;
              });
    
    // Group trades by candle interval
    QMap<qint64, SrvDexCandleItem> candleMap;
    
    for (const auto &trade : sortedTrades)
    {
        qint64 candleTime = timestampToCandleTime(trade.ts);
        
        if (!candleMap.contains(candleTime))
        {
            // New candle - first trade sets OHLC
            SrvDexCandleItem candle;
            candle.time = candleTime;
            candle.open = trade.price;
            candle.high = trade.price;
            candle.low = trade.price;
            candle.close = trade.price;
            candle.volume = trade.base;
            candle.firstTradeTs = trade.ts;
            candle.lastTradeTs = trade.ts;
            candle.firstTxHash = trade.txHash;
            candle.lastTxHash = trade.txHash;
            candleMap[candleTime] = candle;
        }
        else
        {
            // Update existing candle (trades are sorted, so last = close)
            auto &candle = candleMap[candleTime];
            candle.high = qMax(candle.high, trade.price);
            candle.low = qMin(candle.low, trade.price);
            candle.close = trade.price;  // Last trade in sorted order = close
            candle.volume += trade.base;
            candle.lastTradeTs = trade.ts;
            candle.lastTxHash = trade.txHash;
        }
    }
    
    // Convert to list and link candles (open = previous close for continuity)
    QList<SrvDexCandleItem> candles = candleMap.values();
    for (int i = 0; i < candles.size(); ++i)
    {
        if (i > 0)
        {
            // Link open to previous candle's close (standard chart behavior)
            candles[i].open = candles[i - 1].close;
        }
        // isGreen based on linked open vs close
        candles[i].isGreen = candles[i].close >= candles[i].open;
    }
    
    if (!candles.isEmpty())
    {
        m_currentCandleEndTime = getNextCandleTime(candles.last().time);
    }
    
    // Smart update via DapGenericModel::updateModel (smooth, no reset)
    m_candlesModel->updateModel(candles);
}

void SrvDexChartWorker::buildPricesFromTrades()
{
    if (m_rawTrades.isEmpty())
    {
        return;
    }
    
    // Sort trades by timestamp
    QList<SrvDexTradeItem> sortedTrades = m_rawTrades.values();
    std::sort(sortedTrades.begin(), sortedTrades.end(), 
              [](const SrvDexTradeItem &a, const SrvDexTradeItem &b)
              {
                  return a.ts < b.ts;
              });
    
    // Build price points from each trade
    QList<SrvDexPriceItem> prices;
    prices.reserve(sortedTrades.size());
    
    for (const auto &trade : sortedTrades)
    {
        SrvDexPriceItem price;
        price.time = trade.ts;
        price.price = trade.price;
        price.priceText = QString::number(trade.price, 'f', 6);
        prices.append(price);
    }
    
    m_pricesModel->updateModel(prices);
}

void SrvDexChartWorker::calculatePriceRange()
{
    if (m_candlesModel->size() == 0)
    {
        m_priceMin = 0.0;
        m_priceMax = 0.0;
        return;
    }

    const auto &items = m_candlesModel->getItems();
    Dap::Coin one("1.0");
    
    // Helper to convert double to clean string for Dap::Coin
    auto toCoinStr = [](double val) -> QString {
        QString str = QString::number(val, 'f', 18);
        if (str.contains('.')) {
            while (str.endsWith('0')) str.chop(1);
            if (str.endsWith('.')) str.append('0');
        }
        return str;
    };
    
    // Initialize with first valid candle
    double low = items.first().low;
    double high = items.first().high;
    
    if (m_isInverted && low > 0 && high > 0)
    {
        // When inverted: 1/high becomes low, 1/low becomes high (using Dap::Coin)
        Dap::Coin coinHigh(toCoinStr(high).toStdString());
        Dap::Coin coinLow(toCoinStr(low).toStdString());
        m_priceMin = std::stod((one / coinHigh).toCoinsString());
        m_priceMax = std::stod((one / coinLow).toCoinsString());
    }
    else
    {
        m_priceMin = low;
        m_priceMax = high;
    }

    for (const auto &candle : items)
    {
        double candleLow = candle.low;
        double candleHigh = candle.high;
        
        if (m_isInverted && candleLow > 0 && candleHigh > 0)
        {
            // When inverted: 1/high becomes low, 1/low becomes high (using Dap::Coin)
            Dap::Coin coinHigh(toCoinStr(candle.high).toStdString());
            Dap::Coin coinLow(toCoinStr(candle.low).toStdString());
            candleLow = std::stod((one / coinHigh).toCoinsString());
            candleHigh = std::stod((one / coinLow).toCoinsString());
        }
        
        if (candleLow < m_priceMin && candleLow > 0)
        {
            m_priceMin = candleLow;
        }
        if (candleHigh > m_priceMax)
        {
            m_priceMax = candleHigh;
        }
    }

    // Add 5% padding for chart display
    double range = m_priceMax - m_priceMin;
    if (range > 0)
    {
        m_priceMin -= range * 0.05;
        m_priceMax += range * 0.05;
    }

    if (m_priceMin < 0)
    {
        m_priceMin = 0;
    }
}

int SrvDexChartWorker::timeframeToBucket(const QString &timeframe) const
{
    if (timeframe == "1m")       return 60;
    else if (timeframe == "5m")  return 300;
    else if (timeframe == "15m") return 900;
    else if (timeframe == "30m") return 1800;
    else if (timeframe == "1H")  return 3600;
    else if (timeframe == "4H")  return 14400;
    else if (timeframe == "1D")  return 86400;
    else if (timeframe == "1W")  return 604800;
    else if (timeframe == "1M")  return 2592000;
    else if (timeframe == "1Y")  return 31536000;
    
    return 86400;  // Default to 1D (matches QML default)
}

void SrvDexChartWorker::checkNewCandleInterval()
{
    if (m_candlesModel->size() == 0 || m_currentBucket <= 0)
    {
        return;
    }

    qint64 currentTime = QDateTime::currentSecsSinceEpoch();

    // Check if we've moved to a new candle interval
    if (currentTime >= m_currentCandleEndTime)
    {
        // New interval started - add live candle for new interval
        ensureLiveCandle();
        calculatePriceRange();
        emit historyUpdated();
    }
    
    // Reschedule timer to fire exactly at next interval boundary
    scheduleNextIntervalTimer();
}

void SrvDexChartWorker::updateLiveCandle()
{
    if (m_candlesModel->size() == 0 || m_rawTrades.isEmpty())
    {
        return;
    }
    
    int lastIndex = m_candlesModel->size() - 1;
    qint64 lastCandleTime = m_candlesModel->at(lastIndex).time;
    
    // Find trades in last candle's interval
    double open = 0, high = 0, low = std::numeric_limits<double>::max(), close = 0, volume = 0;
    qint64 firstTradeTime = std::numeric_limits<qint64>::max();
    qint64 lastTradeTimestamp = 0;
    bool hasTradesInInterval = false;
    
    for (auto it = m_rawTrades.constBegin(); it != m_rawTrades.constEnd(); ++it)
    {
        const SrvDexTradeItem &trade = it.value();
        qint64 tradeCandle = timestampToCandleTime(trade.ts);
        
        if (tradeCandle == lastCandleTime)
        {
            hasTradesInInterval = true;
            
            if (trade.ts < firstTradeTime)
            {
                firstTradeTime = trade.ts;
                open = trade.price;
            }
            if (trade.ts > lastTradeTimestamp)
            {
                lastTradeTimestamp = trade.ts;
                close = trade.price;
            }
            
            if (trade.price > high) high = trade.price;
            if (trade.price < low) low = trade.price;
            volume += trade.base;
        }
    }
    
    // Update last candle if has trades
    if (hasTradesInInterval)
    {
        // Get open from previous candle's close (for continuity)
        double linkedOpen = open;
        if (lastIndex > 0)
        {
            linkedOpen = m_candlesModel->at(lastIndex - 1).close;
        }
        
        const double finalOpen = linkedOpen;
        const double finalHigh = qMax(high, linkedOpen);
        const double finalLow = qMin(low, linkedOpen);
        const double finalClose = close;
        const double finalVolume = volume;
        
        m_candlesModel->modifyItem(lastIndex, [=](SrvDexCandleItem &candle)
        {
            candle.open = finalOpen;
            candle.high = finalHigh;
            candle.low = finalLow;
            candle.close = finalClose;
            candle.volume = finalVolume;
            candle.isGreen = finalClose >= finalOpen;
        });
        
        m_currentPrice = QString::number(close, 'f', 8);
        emit statsUpdated();
        emit historyUpdated();
    }
}

void SrvDexChartWorker::updateCandlesIncremental(const QList<SrvDexTradeItem> &newTrades)
{
    if (newTrades.isEmpty())
    {
        return;
    }
    
    // Sort new trades for deterministic processing order
    QList<SrvDexTradeItem> sortedNewTrades = newTrades;
    std::sort(sortedNewTrades.begin(), sortedNewTrades.end(), 
              [](const SrvDexTradeItem &a, const SrvDexTradeItem &b)
              {
                  if (a.ts != b.ts)
                  {
                      return a.ts < b.ts;
                  }
                  return a.txHash < b.txHash;
              });
    
    // Build index map for fast candle lookup - O(candles)
    QHash<qint64, int> candleIndexMap;
    for (int i = 0; i < m_candlesModel->size(); ++i)
    {
        candleIndexMap[m_candlesModel->at(i).time] = i;
    }
    
    // Group sorted trades by interval - O(newTrades)
    QMap<qint64, QList<SrvDexTradeItem>> tradesByInterval;  // QMap keeps keys sorted
    for (const SrvDexTradeItem &trade : sortedNewTrades)
    {
        qint64 candleTime = timestampToCandleTime(trade.ts);
        tradesByInterval[candleTime].append(trade);
    }
    
    // Process each affected interval in order - O(newTrades) total
    for (auto it = tradesByInterval.constBegin(); it != tradesByInterval.constEnd(); ++it)
    {
        qint64 candleTime = it.key();
        const QList<SrvDexTradeItem> &trades = it.value();  // Already sorted within interval
        
        if (candleIndexMap.contains(candleTime))
        {
            // Update existing candle - process trades in sorted order
            int index = candleIndexMap[candleTime];
            
            for (const SrvDexTradeItem &trade : trades)
            {
                const double price = trade.price;
                const double base = trade.base;
                const qint64 ts = trade.ts;
                const QString txHash = trade.txHash;
                
                m_candlesModel->modifyItem(index, [=](SrvDexCandleItem &candle)
                {
                    // Update high/low
                    if (price > candle.high) candle.high = price;
                    if (price < candle.low) candle.low = price;
                    
                    // Update firstTradeTs if this is earlier trade
                    // For same timestamp, use txHash for determinism
                    if (candle.firstTradeTs == 0 || ts < candle.firstTradeTs ||
                        (ts == candle.firstTradeTs && txHash < candle.firstTxHash))
                    {
                        candle.firstTradeTs = ts;
                        candle.firstTxHash = txHash;
                        // Keep linked open from previous candle, don't change
                    }
                    
                    // Update close if this is later trade
                    // For same timestamp, use txHash for determinism  
                    if (ts > candle.lastTradeTs ||
                        (ts == candle.lastTradeTs && txHash > candle.lastTxHash))
                    {
                        candle.lastTradeTs = ts;
                        candle.lastTxHash = txHash;
                        candle.close = price;
                    }
                    
                    // Accumulate volume
                    candle.volume += base;
                    
                    // Update color based on open vs close
                    candle.isGreen = candle.close >= candle.open;
                });
            }
        }
        else
        {
            // Create new candle from sorted trades - last one determines close
            double high = 0, low = std::numeric_limits<double>::max();
            double open = 0, close = 0, volume = 0;
            qint64 firstTs = std::numeric_limits<qint64>::max();
            qint64 lastTs = 0;
            QString firstTxHash, lastTxHash;
            
            for (const SrvDexTradeItem &trade : trades)
            {
                // First trade in sorted list is the earliest
                if (firstTs == std::numeric_limits<qint64>::max())
                {
                    firstTs = trade.ts;
                    firstTxHash = trade.txHash;
                    open = trade.price;
                }
                // Last trade in iteration will be the latest (list is sorted)
                lastTs = trade.ts;
                lastTxHash = trade.txHash;
                close = trade.price;
                
                if (trade.price > high) high = trade.price;
                if (trade.price < low) low = trade.price;
                volume += trade.base;
            }
            
            // Find insert position and get linked open
            int insertPos = m_candlesModel->size();
            double linkedOpen = open;
            
            for (int i = m_candlesModel->size() - 1; i >= 0; --i)
            {
                if (m_candlesModel->at(i).time < candleTime)
                {
                    insertPos = i + 1;
                    linkedOpen = m_candlesModel->at(i).close;
                    break;
                }
                insertPos = i;
            }
            
            // Create and insert new candle
            SrvDexCandleItem newCandle;
            newCandle.time = candleTime;
            newCandle.open = linkedOpen;
            newCandle.high = qMax(high, linkedOpen);
            newCandle.low = qMin(low, linkedOpen);
            newCandle.close = close;
            newCandle.volume = volume;
            newCandle.isGreen = close >= linkedOpen;
            newCandle.firstTradeTs = firstTs;
            newCandle.lastTradeTs = lastTs;
            newCandle.firstTxHash = firstTxHash;
            newCandle.lastTxHash = lastTxHash;
            
            m_candlesModel->insert(insertPos, newCandle);
            
            // Update index map
            candleIndexMap[candleTime] = insertPos;
            for (auto &idx : candleIndexMap)
            {
                if (idx >= insertPos && candleIndexMap.key(idx) != candleTime)
                {
                    ++idx;
                }
            }
        }
    }
    
    // Update all empty candles after the last modified candle
    // Empty candles should inherit price and color from their predecessor
    for (int i = 1; i < m_candlesModel->size(); ++i)
    {
        const SrvDexCandleItem &candle = m_candlesModel->at(i);
        // Check if this is an empty candle (no trades)
        if (candle.firstTradeTs == 0)
        {
            const SrvDexCandleItem &prevCandle = m_candlesModel->at(i - 1);
            double prevClose = prevCandle.close;
            bool prevIsGreen = prevCandle.isGreen;
            
            // Only update if values changed
            if (candle.close != prevClose || candle.isGreen != prevIsGreen)
            {
                m_candlesModel->modifyItem(i, [prevClose, prevIsGreen](SrvDexCandleItem &emptyCandle)
                {
                    emptyCandle.open = prevClose;
                    emptyCandle.high = prevClose;
                    emptyCandle.low = prevClose;
                    emptyCandle.close = prevClose;
                    emptyCandle.isGreen = prevIsGreen;
                });
            }
        }
    }
    
    // Note: buildPricesFromTrades() is called in updateTrades() separately
}

void SrvDexChartWorker::ensureLiveCandle()
{
    if (m_candlesModel->size() == 0)
    {
        return;
    }

    qint64 currentTime = QDateTime::currentSecsSinceEpoch();
    qint64 currentCandleTime = timestampToCandleTime(currentTime);
    qint64 nextCandleTime = getNextCandleTime(currentCandleTime);
    int lastIdx = m_candlesModel->size() - 1;
    const SrvDexCandleItem &lastCandle = m_candlesModel->at(lastIdx);
    qint64 lastCandleTime = lastCandle.time;

    // If current interval has no candle, create one
    if (currentCandleTime > lastCandleTime)
    {
        // Check if there are trades for current interval
        QList<SrvDexTradeItem> intervalTrades;
        for (auto it = m_rawTrades.constBegin(); it != m_rawTrades.constEnd(); ++it)
        {
            const SrvDexTradeItem &trade = it.value();
            if (trade.ts >= currentCandleTime && trade.ts < nextCandleTime)
            {
                intervalTrades.append(trade);
            }
        }
        
        SrvDexCandleItem liveCandle;
        liveCandle.time = currentCandleTime;
        
        if (!intervalTrades.isEmpty())
        {
            // Sort trades by timestamp and txHash for deterministic order
            std::sort(intervalTrades.begin(), intervalTrades.end(), 
                [](const SrvDexTradeItem &a, const SrvDexTradeItem &b)
                {
                    if (a.ts != b.ts) return a.ts < b.ts;
                    return a.txHash < b.txHash;
                });
            
            // Build candle from actual trades
            const SrvDexTradeItem &firstTrade = intervalTrades.first();
            const SrvDexTradeItem &lastTrade = intervalTrades.last();
            
            liveCandle.open = firstTrade.price;
            liveCandle.close = lastTrade.price;
            liveCandle.high = firstTrade.price;
            liveCandle.low = firstTrade.price;
            liveCandle.volume = 0.0;
            liveCandle.firstTradeTs = firstTrade.ts;
            liveCandle.lastTradeTs = lastTrade.ts;
            liveCandle.firstTxHash = firstTrade.txHash;
            liveCandle.lastTxHash = lastTrade.txHash;
            
            for (const SrvDexTradeItem &trade : intervalTrades)
            {
                if (trade.price > liveCandle.high) liveCandle.high = trade.price;
                if (trade.price < liveCandle.low) liveCandle.low = trade.price;
                liveCandle.volume += trade.base;
            }
            
            liveCandle.isGreen = liveCandle.close >= liveCandle.open;
        }
        else
        {
            // No trades - create empty placeholder based on previous candle
            double lastPrice = lastCandle.close;
            
            liveCandle.open = lastPrice;
            liveCandle.high = lastPrice;
            liveCandle.low = lastPrice;
            liveCandle.close = lastPrice;
            liveCandle.volume = 0.0;
            // Empty candle inherits color from previous candle (shows trend direction)
            liveCandle.isGreen = lastCandle.isGreen;
            liveCandle.firstTradeTs = 0;
            liveCandle.lastTradeTs = 0;
        }
        
        m_candlesModel->add(liveCandle);
        
        // Calculate end time based on calendar for month/year
        m_currentCandleEndTime = nextCandleTime;
    }
}

void SrvDexChartWorker::scheduleNextIntervalTimer()
{
    if (m_currentBucket <= 0)
    {
        return;
    }
    
    qint64 currentTime = QDateTime::currentSecsSinceEpoch();
    qint64 currentCandleStart = timestampToCandleTime(currentTime);
    qint64 msUntilNext;
    
    constexpr qint64 daySeconds = 86400;
    constexpr qint64 monthSeconds = 2592000;
    constexpr qint64 yearSeconds = 31536000;
    
    if (m_currentBucket >= yearSeconds)
    {
        // For yearly: next Jan 1
        QDateTime dt = QDateTime::fromSecsSinceEpoch(currentTime, Qt::UTC);
        QDateTime nextYear(QDate(dt.date().year() + 1, 1, 1), QTime(0, 0), Qt::UTC);
        msUntilNext = (nextYear.toSecsSinceEpoch() - currentTime) * 1000;
    }
    else if (m_currentBucket >= monthSeconds)
    {
        // For monthly: next 1st of month
        QDateTime dt = QDateTime::fromSecsSinceEpoch(currentTime, Qt::UTC);
        QDate nextMonth = dt.date().addMonths(1);
        QDateTime nextMonthStart(QDate(nextMonth.year(), nextMonth.month(), 1), QTime(0, 0), Qt::UTC);
        msUntilNext = (nextMonthStart.toSecsSinceEpoch() - currentTime) * 1000;
    }
    else if (m_currentBucket >= daySeconds)
    {
        // For daily+: sync with start of next day (00:00:00 UTC)
        qint64 currentDayStart = (currentTime / daySeconds) * daySeconds;
        qint64 nextDayStart = currentDayStart + daySeconds;
        msUntilNext = (nextDayStart - currentTime) * 1000;
    }
    else
    {
        // For intraday timeframes: sync with next interval boundary
        qint64 nextIntervalStart = currentCandleStart + m_currentBucket;
        msUntilNext = (nextIntervalStart - currentTime) * 1000;
    }
    
    // Add small buffer (100ms) to ensure we're past the boundary
    msUntilNext += 100;
    
    // Clamp: 1 sec min, 24 hours max
    constexpr qint64 maxInterval = daySeconds * 1000;  // 24 hours in ms
    constexpr qint64 minInterval = 1000;               // 1 second in ms
    
    int timerInterval = static_cast<int>(qMin(qMax(minInterval, msUntilNext), maxInterval));
    
    m_liveCandleTimer->stop();
    m_liveCandleTimer->start(timerInterval);
}

qint64 SrvDexChartWorker::timestampToCandleTime(qint64 ts) const
{
    constexpr qint64 daySeconds = 86400;
    constexpr qint64 monthSeconds = 2592000;
    constexpr qint64 yearSeconds = 31536000;
    
    if (m_currentBucket >= yearSeconds)
    {
        // Yearly: align to Jan 1 of the year
        QDateTime dt = QDateTime::fromSecsSinceEpoch(ts, Qt::UTC);
        QDateTime yearStart(QDate(dt.date().year(), 1, 1), QTime(0, 0), Qt::UTC);
        return yearStart.toSecsSinceEpoch();
    }
    else if (m_currentBucket >= monthSeconds)
    {
        // Monthly: align to 1st of the month
        QDateTime dt = QDateTime::fromSecsSinceEpoch(ts, Qt::UTC);
        QDateTime monthStart(QDate(dt.date().year(), dt.date().month(), 1), QTime(0, 0), Qt::UTC);
        return monthStart.toSecsSinceEpoch();
    }
    else if (m_currentBucket >= daySeconds * 7)
    {
        // Weekly: align to Monday 00:00 UTC
        QDateTime dt = QDateTime::fromSecsSinceEpoch(ts, Qt::UTC);
        int dayOfWeek = dt.date().dayOfWeek();  // 1=Mon, 7=Sun
        QDate monday = dt.date().addDays(-(dayOfWeek - 1));
        QDateTime weekStart(monday, QTime(0, 0), Qt::UTC);
        return weekStart.toSecsSinceEpoch();
    }
    else if (m_currentBucket >= daySeconds)
    {
        // Daily: align to day start (00:00:00 UTC)
        QDateTime dt = QDateTime::fromSecsSinceEpoch(ts, Qt::UTC);
        QDateTime dayStart(dt.date(), QTime(0, 0), Qt::UTC);
        return dayStart.toSecsSinceEpoch();
    }
    else
    {
        // Standard bucket division for smaller than day
        return (ts / m_currentBucket) * m_currentBucket;
    }
}

qint64 SrvDexChartWorker::getNextCandleTime(qint64 currentCandleTime) const
{
    constexpr qint64 daySeconds = 86400;
    constexpr qint64 monthSeconds = 2592000;
    constexpr qint64 yearSeconds = 31536000;
    
    if (m_currentBucket >= yearSeconds)
    {
        // Next Jan 1
        QDateTime dt = QDateTime::fromSecsSinceEpoch(currentCandleTime, Qt::UTC);
        QDateTime nextYear(QDate(dt.date().year() + 1, 1, 1), QTime(0, 0), Qt::UTC);
        return nextYear.toSecsSinceEpoch();
    }
    else if (m_currentBucket >= monthSeconds)
    {
        // Next 1st of month
        QDateTime dt = QDateTime::fromSecsSinceEpoch(currentCandleTime, Qt::UTC);
        QDate nextMonth = dt.date().addMonths(1);
        QDateTime nextMonthStart(QDate(nextMonth.year(), nextMonth.month(), 1), QTime(0, 0), Qt::UTC);
        return nextMonthStart.toSecsSinceEpoch();
    }
    else if (m_currentBucket >= daySeconds * 7)
    {
        // Next Monday
        return currentCandleTime + daySeconds * 7;
    }
    else
    {
        // Standard bucket addition
        return currentCandleTime + m_currentBucket;
    }
}

QVariantMap SrvDexChartWorker::getCandleAt(int index) const
{
    if (index >= 0 && index < m_candlesModel->size())
    {
        return m_candlesModel->getObject(index);
    }
    return QVariantMap();
}

QVariantMap SrvDexChartWorker::getPriceAt(int index) const
{
    if (index >= 0 && index < m_pricesModel->size())
    {
        return m_pricesModel->getObject(index);
    }
    return QVariantMap();
}

QVariantMap SrvDexChartWorker::getVisibleRange(int startIndex, int count) const
{
    QVariantMap result;
    QVariantList candles;

    double minPrice = std::numeric_limits<double>::max();
    double maxPrice = std::numeric_limits<double>::lowest();
    double maxVolume = 0;

    int endIndex = qMin(startIndex + count, m_candlesModel->size());
    startIndex = qMax(0, startIndex);
    
    candles.reserve(endIndex - startIndex);
    
    for (int i = startIndex; i < endIndex; ++i)
    {
        const SrvDexCandleItem &c = m_candlesModel->at(i);
        
        // Get OHLC values (inverted if needed)
        double open = c.open;
        double high = c.high;
        double low = c.low;
        double close = c.close;
        bool isGreen = c.isGreen;
        
        if (m_isInverted && open > 0 && high > 0 && low > 0 && close > 0)
        {
            // Invert prices using Dap::Coin for precision
            // Note: when inverted, high becomes 1/low and low becomes 1/high
            Dap::Coin one("1.0");
            
            // Use decimal format without trailing zeros for Dap::Coin parsing
            auto toCoinStr = [](double val) -> QString {
                // Format with enough precision, then remove trailing zeros
                QString str = QString::number(val, 'f', 18);
                // Remove trailing zeros after decimal point
                if (str.contains('.')) {
                    while (str.endsWith('0')) str.chop(1);
                    if (str.endsWith('.')) str.append('0');
                }
                return str;
            };
            
            Dap::Coin coinOpen(toCoinStr(open).toStdString());
            Dap::Coin coinHigh(toCoinStr(high).toStdString());
            Dap::Coin coinLow(toCoinStr(low).toStdString());
            Dap::Coin coinClose(toCoinStr(close).toStdString());
            
            // Invert: new_high = 1/low, new_low = 1/high
            open = std::stod((one / coinOpen).toCoinsString());
            high = std::stod((one / coinLow).toCoinsString());
            low = std::stod((one / coinHigh).toCoinsString());
            close = std::stod((one / coinClose).toCoinsString());
            // Color is based on inverted values
            isGreen = close >= open;
        }
        
        // Track min/max while iterating
        if (low < minPrice && low > 0) minPrice = low;
        if (high > maxPrice) maxPrice = high;
        if (c.volume > maxVolume) maxVolume = c.volume;
        
        // Build candle object
        QVariantMap candle;
        candle["time"] = c.time;
        candle["open"] = open;
        candle["high"] = high;
        candle["low"] = low;
        candle["close"] = close;
        candle["volume"] = c.volume;
        candle["isGreen"] = isGreen;
        candles.append(candle);
    }
    
    // Add 5% padding to price range
    double padding = (maxPrice - minPrice) * 0.05;

    // Flat line (all candles same price): ensure meaningful range
    // Y-axis has 7 grid divisions — each must be >= 1 datoshi (1e-18)
    // So minimum range = 7 datoshi, minimum padding = 7 datoshi
    if (padding < 7e-18)
    {
        padding = qMax(maxPrice * 0.5, 7e-18);
    }

    double finalMin = qMax(0.0, minPrice - padding);
    double finalMax = maxPrice + padding;
    double finalVol = maxVolume > 0 ? maxVolume : 1.0;

    result["candles"] = candles;
    result["priceMin"] = finalMin;
    result["priceMax"] = finalMax;
    result["volumeMax"] = finalVol;
    result["startIndex"] = startIndex;
    result["count"] = candles.size();
    
    return result;
}

qint64 SrvDexChartWorker::oldestTimestamp() const
{
    const auto &items = m_candlesModel->getItems();
    if (items.isEmpty())
    {
        return 0;
    }
    return items.first().time;
}

qint64 SrvDexChartWorker::newestTimestamp() const
{
    const auto &items = m_candlesModel->getItems();
    if (items.isEmpty())
    {
        return 0;
    }
    return items.last().time;
}

qint64 SrvDexChartWorker::newestTradeTimestamp() const
{
    qint64 maxTs = 0;
    for (const auto &trade : m_rawTrades)
    {
        if (trade.ts > maxTs)
        {
            maxTs = trade.ts;
        }
    }
    return maxTs;
}

bool SrvDexChartWorker::canLoadMoreHistory() const
{
    // Can load more if we have data and oldest timestamp is not at the beginning
    return !m_rawTrades.isEmpty() && oldestTimestamp() > 0;
}

void SrvDexChartWorker::clear()
{
    m_liveCandleTimer->stop();
    
    m_rawTrades.clear();
    m_candlesModel->clear();
    m_pricesModel->clear();
    
    m_currentCandleEndTime = 0;
    m_priceMin = 0.0;
    m_priceMax = 0.0;
    
    // Clear stats data
    m_currentPrice.clear();
    m_priceChange.clear();
    m_high24h.clear();
    m_low24h.clear();
    m_volumeBase.clear();
    m_volumeQuote.clear();
    m_previousPrice = 0.0;
    m_isPriceUp = true;

    emit historyUpdated();
    emit statsUpdated();
}

void SrvDexChartWorker::setCurrentPair(const QString &baseToken, 
                                        const QString &quoteToken, 
                                        const QString &network)
{
    if (m_currentBaseToken != baseToken || 
        m_currentQuoteToken != quoteToken || 
        m_currentNetwork != network)
    {
        m_currentBaseToken = baseToken;
        m_currentQuoteToken = quoteToken;
        m_currentNetwork = network;
        clear();
    }
}

void SrvDexChartWorker::setChartType(const QString &type)
{
    if (m_chartType != type)
    {
        m_chartType = type;
        emit chartTypeChanged();
    }
}

void SrvDexChartWorker::setTimeframe(const QString &timeframe)
{
    int newBucket = timeframeToBucket(timeframe);
    
    // Always update bucket to ensure consistency
    bool bucketChanged = (m_currentBucket != newBucket);
    m_currentBucket = newBucket;
    
    if (m_timeframe != timeframe || bucketChanged)
    {
        m_timeframe = timeframe;
        
        // Rebuild candles from existing trades with new bucket (instant!)
        buildCandlesFromTrades();
        // Create empty candle for CURRENT interval if no trades exist
        ensureLiveCandle();
        buildPricesFromTrades();
        calculatePriceRange();
        
        // Set up the next candle end time for timer to know when to create live candle
        qint64 currentTime = QDateTime::currentSecsSinceEpoch();
        qint64 currentCandleStart = timestampToCandleTime(currentTime);
        m_currentCandleEndTime = getNextCandleTime(currentCandleStart);
        
        // Schedule timer for next interval (this will create live candle when interval changes)
        scheduleNextIntervalTimer();
        
        emit timeframeChanged();
        emit historyUpdated();
    }
}

void SrvDexChartWorker::toggleInverted()
{
    m_isInverted = !m_isInverted;
    
    // Recalculate price range with inverted values
    calculatePriceRange();
    
    emit invertedChanged();
    emit historyUpdated();
}


