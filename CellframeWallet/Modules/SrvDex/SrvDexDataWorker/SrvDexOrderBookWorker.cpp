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
    , m_precision(0.01)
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
            resultObj = resultValue.toArray().first().toObject();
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
    m_midPrice = resultObj.value("mid").toString();

    // Parse asks
    QList<SrvDexOrderBookItem> askItems;
    QJsonArray asksArray = resultObj.value("asks").toArray();
    parseOrders(asksArray, "ask", askItems);

    // Parse bids
    QList<SrvDexOrderBookItem> bidItems;
    QJsonArray bidsArray = resultObj.value("bids").toArray();
    parseOrders(bidsArray, "bid", bidItems);

    // Calculate depth percentages
    calculateDepth(askItems);
    calculateDepth(bidItems);

    // Update models
    m_asksModel->updateModel(askItems);
    m_bidsModel->updateModel(bidItems);

    // Calculate buy/sell ratios
    calculateRatios();

    qDebug() << "[SrvDexOrderBookWorker] Updated - asks:" << m_asksModel->size()
             << "bids:" << m_bidsModel->size()
             << "spread:" << m_spread;

    emit orderBookUpdated();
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

void SrvDexOrderBookWorker::setPrecision(double precision)
{
    if (precision > 0.0)
    {
        m_precision = precision;
    }
}


void SrvDexOrderBookWorker::clear()
{
    m_asksModel->clear();
    m_bidsModel->clear();
    m_bestAsk.clear();
    m_bestBid.clear();
    m_spread.clear();
    m_midPrice.clear();
    m_buyRatio = 0.5;
    m_sellRatio = 0.5;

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












