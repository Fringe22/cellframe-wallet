#include "SrvDexOrdersWorker.h"
#include <QDebug>
#include <QDateTime>
#include <algorithm>

SrvDexOrdersWorker::SrvDexOrdersWorker(QQmlContext *context, QObject *parent)
    : QObject(parent)
    , m_context(context)
    , m_allOrdersModel(new SrvDexOrderModel(this))
    , m_myOrdersModel(new SrvDexOrderModel(this))
    , m_historyModel(new SrvDexOrderModel(this))
    , m_asksCount(0)
    , m_bidsCount(0)
    , m_sideFilter("both")
{
    if (m_context)
    {
        m_context->setContextProperty("srvDexAllOrdersModel", m_allOrdersModel);
        m_context->setContextProperty("srvDexMyOrdersModel", m_myOrdersModel);
        m_context->setContextProperty("srvDexHistoryModel", m_historyModel);
    }
}

SrvDexOrdersWorker::~SrvDexOrdersWorker()
{
}

void SrvDexOrdersWorker::parseOrders(const QByteArray &json, QList<SrvDexOrderItem> &items)
{
    items.clear();
    
    QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isNull())
    {
        qWarning() << "[SrvDexOrdersWorker] Invalid JSON";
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

    // Parse orders array
    QJsonArray ordersArray = resultObj.value("orders").toArray();

    for (const QJsonValue &orderValue : ordersArray)
    {
        QJsonObject orderObj = orderValue.toObject();

        SrvDexOrderItem item;
        item.hash = orderObj.value("root").toString();
        item.tailHash = orderObj.value("tail").toString();
        item.side = orderObj.value("side").toString();
        item.price = orderObj.value("price").toString();
        item.valueSell = orderObj.value("value_sell").toString();
        item.seller = orderObj.value("seller").toString();
        
        // Set amount fields
        item.amountTotal = item.valueSell;
        item.amount = item.valueSell;
        item.filled = "0.00";
        
        // Parse "created" string like "Wed, 24 Dec 2025 13:38:57 +0700"
        QString createdStr = orderObj.value("created").toString();
        if (!createdStr.isEmpty())
        {
            QDateTime dt = QDateTime::fromString(createdStr, "ddd, dd MMM yyyy HH:mm:ss t");
            if (dt.isValid())
            {
                item.timestamp = dt.toSecsSinceEpoch();
                item.fullDate = dt.toString("dd.MM.yyyy HH:mm:ss");
            }
        }
        item.date = formatDate(item.timestamp);
        
        // Set pair and network
        item.pair = QString("%1/%2").arg(m_currentBaseToken, m_currentQuoteToken);
        item.network = m_currentNetwork;
        
        // Set base/quote tokens
        item.baseToken = m_currentBaseToken;
        item.quoteToken = m_currentQuoteToken;

        // Parse min fill policy and value
        item.minFillPolicy = orderObj.value("fill_policy").toString();
        item.minFillValue = orderObj.value("min_fill").toString();

        items.append(item);
    }
    
    // Sort by timestamp descending (newest first)
    std::sort(items.begin(), items.end(), [](const SrvDexOrderItem &a, const SrvDexOrderItem &b) {
        return a.timestamp > b.timestamp;
    });
}

void SrvDexOrdersWorker::updateAllOrders(const QByteArray &json)
{
    parseOrders(json, m_allOrdersRaw);
    
    // Count asks and bids
    m_asksCount = 0;
    m_bidsCount = 0;
    for (const SrvDexOrderItem &item : m_allOrdersRaw)
    {
        if (item.side == "ASK")
        {
            m_asksCount++;
        }
        else if (item.side == "BID")
        {
            m_bidsCount++;
        }
    }

    qDebug() << "[SrvDexOrdersWorker] All orders:" << m_allOrdersRaw.size()
             << "asks:" << m_asksCount << "bids:" << m_bidsCount;

    applyFiltersToModel(m_allOrdersRaw, m_allOrdersModel);
    emit allOrdersUpdated();
}

void SrvDexOrdersWorker::updateMyOrders(const QByteArray &json)
{
    parseOrders(json, m_myOrdersRaw);

    qDebug() << "[SrvDexOrdersWorker] My orders:" << m_myOrdersRaw.size();

    applyFiltersToModel(m_myOrdersRaw, m_myOrdersModel);
    emit myOrdersUpdated();
}

void SrvDexOrdersWorker::updateHistory(const QByteArray &json)
{
    parseOrders(json, m_historyRaw);

    qDebug() << "[SrvDexOrdersWorker] History:" << m_historyRaw.size();

    applyFiltersToModel(m_historyRaw, m_historyModel);
    emit historyUpdated();
}

void SrvDexOrdersWorker::applyFiltersToModel(const QList<SrvDexOrderItem> &source, SrvDexOrderModel *model)
{
    QList<SrvDexOrderItem> filtered;

    for (const SrvDexOrderItem &item : source)
    {
        // Filter by side
        if (m_sideFilter != "both")
        {
            if (m_sideFilter == "buy" && item.side != "BID")
            {
                continue;
            }
            if (m_sideFilter == "sell" && item.side != "ASK")
            {
                continue;
            }
        }

        filtered.append(item);
    }

    model->updateModel(filtered);
}

QVariantMap SrvDexOrdersWorker::getOrder(const QString &hash) const
{
    // Search in all orders
    for (int i = 0; i < m_allOrdersModel->size(); ++i)
    {
        if (m_allOrdersModel->at(i).hash == hash)
        {
            return m_allOrdersModel->getObject(i);
        }
    }
    
    // Search in my orders
    for (int i = 0; i < m_myOrdersModel->size(); ++i)
    {
        if (m_myOrdersModel->at(i).hash == hash)
        {
            return m_myOrdersModel->getObject(i);
        }
    }
    
    return QVariantMap();
}

void SrvDexOrdersWorker::clear()
{
    m_allOrdersRaw.clear();
    m_myOrdersRaw.clear();
    m_historyRaw.clear();
    
    m_allOrdersModel->clear();
    m_myOrdersModel->clear();
    m_historyModel->clear();
    
    m_asksCount = 0;
    m_bidsCount = 0;
    
    emit allOrdersUpdated();
    emit myOrdersUpdated();
    emit historyUpdated();
}

void SrvDexOrdersWorker::setCurrentPair(const QString &baseToken, 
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

void SrvDexOrdersWorker::setSideFilter(const QString &side)
{
    if (m_sideFilter != side)
    {
        m_sideFilter = side;
        
        // Re-apply filters to all models
        applyFiltersToModel(m_allOrdersRaw, m_allOrdersModel);
        applyFiltersToModel(m_myOrdersRaw, m_myOrdersModel);
        applyFiltersToModel(m_historyRaw, m_historyModel);
        
        emit sideFilterChanged();
        emit allOrdersUpdated();
        emit myOrdersUpdated();
        emit historyUpdated();
    }
}

QString SrvDexOrdersWorker::formatDate(qint64 timestamp) const
{
    if (timestamp <= 0)
    {
        return QString();
    }
    
    qint64 now = QDateTime::currentSecsSinceEpoch();
    qint64 diff = now - timestamp;
    
    if (diff < 60)
    {
        return QString("%1s ago").arg(diff);
    }
    else if (diff < 3600)
    {
        return QString("%1m ago").arg(diff / 60);
    }
    else if (diff < 86400)
    {
        return QString("%1h ago").arg(diff / 3600);
    }
    else if (diff < 604800)
    {
        return QString("%1d ago").arg(diff / 86400);
    }
    else
    {
        QDateTime dt = QDateTime::fromSecsSinceEpoch(timestamp);
        return dt.toString("dd.MM.yy");
    }
}








