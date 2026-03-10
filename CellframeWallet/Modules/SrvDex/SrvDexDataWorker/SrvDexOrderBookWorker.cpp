#include "SrvDexOrderBookWorker.h"
#include <QDebug>
#include <algorithm>

SrvDexOrderBookWorker::SrvDexOrderBookWorker(QQmlContext *context, QObject *parent)
    : QObject(parent)
    , m_context(context)
    , m_asksModel(new SrvDexOrderBookModel(this))
    , m_bidsModel(new SrvDexOrderBookModel(this))
    , m_buyRatio(0.5)
    , m_sellRatio(0.5)
    , m_currentPrecisionIndex(3)
{
    if (m_context)
    {
        m_context->setContextProperty("srvDexAsksModel", m_asksModel);
        m_context->setContextProperty("srvDexBidsModel", m_bidsModel);
    }
}

SrvDexOrderBookWorker::~SrvDexOrderBookWorker()
{
}

void SrvDexOrderBookWorker::updateFromJson(const QByteArray &json)
{
    QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isNull())
    {
        qWarning() << "[SrvDexOrderBookWorker] Invalid JSON";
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

    if (resultObj.isEmpty())
    {
        qWarning() << "[SrvDexOrderBookWorker] Empty orderbook data";
        return;
    }

    // Parse metadata
    m_bestAsk = resultObj.value("best_ask").toString();
    m_bestBid = resultObj.value("best_bid").toString();
    m_spread = resultObj.value("spread").toString();
    QString newMidPrice = resultObj.value("mid").toString();

    // Parse asks into raw storage
    m_rawAsks.clear();
    QJsonArray asksArray = resultObj.value("asks").toArray();
    parseOrders(asksArray, "ask", m_rawAsks);

    // Parse bids into raw storage
    m_rawBids.clear();
    QJsonArray bidsArray = resultObj.value("bids").toArray();
    parseOrders(bidsArray, "bid", m_rawBids);

    m_midPrice = newMidPrice;

    // Always recalculate precision steps based on actual order prices
    calculatePrecisionSteps();

    // Group orders by current precision and update models
    groupOrdersByPrecision();
}

void SrvDexOrderBookWorker::parseOrders(const QJsonArray &orders, 
                                         const QString &side, 
                                         QList<SrvDexOrderBookItem> &items)
{
    for (const QJsonValue &orderValue : orders)
    {
        QJsonObject orderObj = orderValue.toObject();

        SrvDexOrderBookItem item;
        item.price = orderObj.value("price").toString();
        item.volumeBase = orderObj.value("volume_base").toString();
        item.volumeQuote = orderObj.value("volume_quote").toString();
        item.amount = item.volumeBase;
        item.total = item.volumeQuote;
        item.ordersCount = orderObj.value("orders").toInt(1);
        item.side = side;
        item.depth = 0.0;

        items.append(item);
    }
}

void SrvDexOrderBookWorker::calculateDepth(QList<SrvDexOrderBookItem> &items)
{
    if (items.isEmpty())
    {
        return;
    }

    // Find max total for depth calculation
    double maxTotal = 0.0;
    for (const SrvDexOrderBookItem &item : items)
    {
        double total = item.total.toDouble();
        if (total > maxTotal)
        {
            maxTotal = total;
        }
    }

    // Calculate depth as percentage of max
    if (maxTotal > 0.0)
    {
        for (SrvDexOrderBookItem &item : items)
        {
            double total = item.total.toDouble();
            item.depth = total / maxTotal;
        }
    }
}

void SrvDexOrderBookWorker::calculateRatios()
{
    double asksTotal = 0.0;
    double bidsTotal = 0.0;

    for (int i = 0; i < m_asksModel->size(); ++i)
    {
        asksTotal += m_asksModel->at(i).total.toDouble();
    }

    for (int i = 0; i < m_bidsModel->size(); ++i)
    {
        bidsTotal += m_bidsModel->at(i).total.toDouble();
    }

    double total = asksTotal + bidsTotal;
    if (total > 0.0)
    {
        m_sellRatio = asksTotal / total;
        m_buyRatio = bidsTotal / total;
    }
    else
    {
        m_sellRatio = 0.5;
        m_buyRatio = 0.5;
    }
}

QVariantMap SrvDexOrderBookWorker::getAsk(int index) const
{
    if (index >= 0 && index < m_asksModel->size())
    {
        return m_asksModel->getObject(index);
    }
    return QVariantMap();
}

QVariantMap SrvDexOrderBookWorker::getBid(int index) const
{
    if (index >= 0 && index < m_bidsModel->size())
    {
        return m_bidsModel->getObject(index);
    }
    return QVariantMap();
}

void SrvDexOrderBookWorker::setCurrentPrecision(const QString &precision)
{
    if (precision.isEmpty() || precision == m_currentPrecision)
    {
        return;
    }
    
    m_currentPrecision = precision;
    m_currentPrecisionIndex = m_precisionSteps.indexOf(precision);
    
    emit currentPrecisionChanged();
    
    // Re-group orders with new precision
    groupOrdersByPrecision();
}


void SrvDexOrderBookWorker::clear()
{
    m_asksModel->clear();
    m_bidsModel->clear();
    m_rawAsks.clear();
    m_rawBids.clear();
    m_bestAsk.clear();
    m_bestBid.clear();
    m_spread.clear();
    m_midPrice.clear();
    m_precisionSteps.clear();
    m_currentPrecision.clear();
    m_currentPrecisionIndex = 3;
    m_buyRatio = 0.5;
    m_sellRatio = 0.5;
    
    // Reset optimization cache
    m_lastGroupedPrecision.clear();
    m_lastAsksCount = 0;
    m_lastBidsCount = 0;
    m_lastFirstAskPrice.clear();
    m_lastFirstBidPrice.clear();

    emit precisionStepsChanged();
    emit currentPrecisionChanged();
    emit orderBookUpdated();
}

void SrvDexOrderBookWorker::setCurrentPair(const QString &baseToken, 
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

int SrvDexOrderBookWorker::getOrderOfMagnitude(const QString &price)
{
    // "0.00123" -> -3, "123.45" -> 2, "50.79" -> 1, "87805" -> 4
    if (price.isEmpty())
    {
        return 0;
    }
    
    int dotPos = price.indexOf('.');
    if (dotPos == -1)
    {
        dotPos = price.length();
    }
    
    for (int i = 0; i < price.length(); i++)
    {
        QChar c = price.at(i);
        if (c.isDigit() && c != '0')
        {
            if (i < dotPos)
            {
                return dotPos - i - 1;  // Integer part
            }
            else
            {
                return dotPos - i;  // Fractional part (negative)
            }
        }
    }
    return 0;
}

QString SrvDexOrderBookWorker::powerOfTenString(int power)
{
    // power=2 -> "100", power=-2 -> "0.01", power=0 -> "1"
    if (power >= 0)
    {
        return QString("1") + QString(power, '0');
    }
    else
    {
        return QString("0.") + QString(-power - 1, '0') + "1";
    }
}

QString SrvDexOrderBookWorker::fiveTimesPowerOfTenString(int power)
{
    // power=1 -> "50", power=-2 -> "0.05", power=0 -> "5"
    if (power >= 0)
    {
        return QString("5") + QString(power, '0');
    }
    else
    {
        return QString("0.") + QString(-power - 1, '0') + "5";
    }
}

void SrvDexOrderBookWorker::calculatePrecisionSteps()
{
    // Determine order of magnitude from ACTUAL order prices in the list
    // best_ask/best_bid may be in different units/format than list prices
    QString referencePrice;
    
    // First try to get price from actual raw data (what we display)
    if (!m_rawAsks.isEmpty())
    {
        referencePrice = m_rawAsks.first().price;
    }
    else if (!m_rawBids.isEmpty())
    {
        referencePrice = m_rawBids.first().price;
    }
    
    // Fallback to metadata only if no raw data
    if (referencePrice.isEmpty())
    {
        referencePrice = m_bestAsk.isEmpty() ? m_bestBid : m_bestAsk;
    }
    if (referencePrice.isEmpty())
    {
        referencePrice = m_midPrice;
    }
    
    if (referencePrice.isEmpty())
    {
        return;
    }
    
    int order = getOrderOfMagnitude(referencePrice);
    
    // Check if order changed - if not, keep current selection
    int oldCheckIdx = qMin(3, m_precisionSteps.size() - 1);
    int oldOrder = m_precisionSteps.isEmpty() ? INT_MIN : getOrderOfMagnitude(m_precisionSteps.at(oldCheckIdx));
    if (order == oldOrder && !m_precisionSteps.isEmpty())
    {
        // Order didn't change, keep current precision
        return;
    }
    
    QString previousPrecision = m_currentPrecision;
    m_precisionSteps.clear();
    
    // Range: from 10^(order-6) to 10^(order-1) — max ~1% of price
    // 6 powers of 10 + 1 intermediate value 5×10^(order-3) = 7 steps
    // Example for price 87805 (order=4): 0.01, 0.1, 1, 10, 50, 100, 1000
    // Minimum power is -18 (1 datoshi = 0.000000000000000001)
    
    static const int MIN_POWER = -18;
    
    // Generate candidate powers, clamped to datoshi minimum
    QList<int> rawPowers = { order - 6, order - 5, order - 4, order - 3, order - 2, order - 1 };
    int intermediatePower = order - 3; // for 5×10^n
    
    for (int p : rawPowers)
    {
        QString step = powerOfTenString(qMax(p, MIN_POWER));
        if (!m_precisionSteps.contains(step))
        {
            m_precisionSteps.append(step);
        }
    }
    
    // Insert intermediate 5×10^(order-3) in correct position (after 10^(order-3))
    if (intermediatePower >= MIN_POWER)
    {
        QString intermediateStep = fiveTimesPowerOfTenString(intermediatePower);
        // Find position: after powerOfTenString(order-3), before powerOfTenString(order-2)
        QString prevStep = powerOfTenString(qMax(order - 3, MIN_POWER));
        int insertPos = m_precisionSteps.indexOf(prevStep);
        if (insertPos >= 0 && !m_precisionSteps.contains(intermediateStep))
        {
            m_precisionSteps.insert(insertPos + 1, intermediateStep);
        }
    }
    
    if (m_precisionSteps.isEmpty())
    {
        return;
    }
    
    // Try to restore previously selected precision in new steps list
    int newIndex = -1;
    if (!previousPrecision.isEmpty())
    {
        newIndex = m_precisionSteps.indexOf(previousPrecision);
    }
    
    if (newIndex >= 0)
    {
        // Found same precision in new list - keep it
        m_currentPrecisionIndex = newIndex;
        m_currentPrecision = previousPrecision;
    }
    else
    {
        // Default: select middle element
        int defaultIdx = qMin(3, m_precisionSteps.size() - 1);
        m_currentPrecisionIndex = defaultIdx;
        m_currentPrecision = m_precisionSteps.at(defaultIdx);
    }
    
    emit precisionStepsChanged();
    emit currentPrecisionChanged();
}

QString SrvDexOrderBookWorker::roundPrice(const QString &price, const QString &precision)
{
    // floor(price / precision) * precision
    DapCoinCalculator calc;
    
    if (price.isEmpty() || precision.isEmpty())
    {
        return price;
    }
    
    // IMPORTANT: Dap::Coin interprets numbers without decimal point as DATOSHI!
    // "1" = 1 datoshi = 0.000000000000000001 coins
    // We need to add ".0" to ensure numbers are interpreted as COINS
    QString priceCoins = price;
    if (!priceCoins.contains('.'))
    {
        priceCoins += ".0";
    }
    
    QString precisionCoins = precision;
    if (!precisionCoins.contains('.'))
    {
        precisionCoins += ".0";
    }
    
    // Check if price is less than precision - return "0" to group all small values
    if (calc.isLess(priceCoins, precisionCoins))
    {
        return "0";
    }
    
    // Divide price by precision
    QString divided = calc.divide(priceCoins, precisionCoins);
    if (divided.isEmpty())
    {
        return price;
    }
    
    // Get floor (truncate to integer)
    int dotPos = divided.indexOf('.');
    QString floored = (dotPos == -1) ? divided : divided.left(dotPos);
    if (floored.isEmpty() || floored == "-")
    {
        floored = "0";
    }
    
    // Add ".0" to floored number for multiplication
    if (!floored.contains('.'))
    {
        floored += ".0";
    }
    
    // Multiply back by precision
    QString result = calc.multiply(floored, precisionCoins);
    return result.isEmpty() ? price : result;
}

void SrvDexOrderBookWorker::groupOrdersByPrecision()
{
    if (m_currentPrecision.isEmpty())
    {
        return;
    }
    
    // Optimization: check if regrouping is needed
    QString firstAskPrice = m_rawAsks.isEmpty() ? QString() : m_rawAsks.first().price;
    QString firstBidPrice = m_rawBids.isEmpty() ? QString() : m_rawBids.first().price;
    
    bool dataChanged = (m_rawAsks.size() != m_lastAsksCount) ||
                       (m_rawBids.size() != m_lastBidsCount) ||
                       (firstAskPrice != m_lastFirstAskPrice) ||
                       (firstBidPrice != m_lastFirstBidPrice);
    
    bool precisionChanged = (m_currentPrecision != m_lastGroupedPrecision);
    
    if (!dataChanged && !precisionChanged)
    {
        // Nothing changed - skip expensive regrouping
        return;
    }
    
    // Update cache
    m_lastGroupedPrecision = m_currentPrecision;
    m_lastAsksCount = m_rawAsks.size();
    m_lastBidsCount = m_rawBids.size();
    m_lastFirstAskPrice = firstAskPrice;
    m_lastFirstBidPrice = firstBidPrice;
    
    DapCoinCalculator calc;
    
    // Group asks by rounded price
    QMap<QString, SrvDexOrderBookItem> groupedAsks;
    for (const SrvDexOrderBookItem &item : m_rawAsks)
    {
        QString roundedPrice = roundPrice(item.price, m_currentPrecision);
        
        if (groupedAsks.contains(roundedPrice))
        {
            // Sum volumes
            SrvDexOrderBookItem &existing = groupedAsks[roundedPrice];
            existing.amount = calc.add(existing.amount, item.amount);
            existing.volumeBase = existing.amount;
            existing.total = calc.add(existing.total, item.total);
            existing.volumeQuote = existing.total;
            existing.ordersCount += item.ordersCount;
        }
        else
        {
            SrvDexOrderBookItem grouped = item;
            grouped.price = roundedPrice;
            groupedAsks.insert(roundedPrice, grouped);
        }
    }
    
    // Group bids by rounded price
    QMap<QString, SrvDexOrderBookItem> groupedBids;
    for (const SrvDexOrderBookItem &item : m_rawBids)
    {
        QString roundedPrice = roundPrice(item.price, m_currentPrecision);
        
        if (groupedBids.contains(roundedPrice))
        {
            // Sum volumes
            SrvDexOrderBookItem &existing = groupedBids[roundedPrice];
            existing.amount = calc.add(existing.amount, item.amount);
            existing.volumeBase = existing.amount;
            existing.total = calc.add(existing.total, item.total);
            existing.volumeQuote = existing.total;
            existing.ordersCount += item.ordersCount;
        }
        else
        {
            SrvDexOrderBookItem grouped = item;
            grouped.price = roundedPrice;
            groupedBids.insert(roundedPrice, grouped);
        }
    }
    
    // Convert to lists (QMap keeps keys sorted)
    QList<SrvDexOrderBookItem> asksList = groupedAsks.values();
    QList<SrvDexOrderBookItem> bidsList = groupedBids.values();
    
    // Asks should be sorted descending (highest price at top, lowest near spread)
    // Bids should be sorted descending (highest price first near spread)
    std::sort(asksList.begin(), asksList.end(), [](const SrvDexOrderBookItem &a, const SrvDexOrderBookItem &b)
    {
        return a.price.toDouble() > b.price.toDouble();
    });
    std::sort(bidsList.begin(), bidsList.end(), [](const SrvDexOrderBookItem &a, const SrvDexOrderBookItem &b)
    {
        return a.price.toDouble() > b.price.toDouble();
    });
    
    // Recalculate depth for grouped data
    calculateDepth(asksList);
    calculateDepth(bidsList);
    
    // Update models
    m_asksModel->updateModel(asksList);
    m_bidsModel->updateModel(bidsList);
    
    // Recalculate ratios
    calculateRatios();
    
    emit orderBookUpdated();
}
