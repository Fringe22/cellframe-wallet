#include "SrvDexOrdersWorker.h"
#include <QDebug>
#include <QDateTime>
#include <QHash>
#include <QSet>
#include <algorithm>

SrvDexOrdersWorker::SrvDexOrdersWorker(QQmlContext *context, QObject *parent)
    : QObject(parent)
    , m_context(context)
    , m_allOrdersModel(new SrvDexOrderModel(this))
    , m_myOrdersModel(new SrvDexOrderModel(this))
    , m_historyModel(new SrvDexOrderModel(this))
    , m_tradeHistoryModel(new SrvDexTradeHistoryModel(this))
    , m_orderHistoryModel(new SrvDexOrderHistoryModel(this))
    , m_asksCount(0)
    , m_bidsCount(0)
    , m_sideFilter("both")
{
    if (m_context)
    {
        m_context->setContextProperty("srvDexAllOrdersModel", m_allOrdersModel);
        m_context->setContextProperty("srvDexMyOrdersModel", m_myOrdersModel);
        m_context->setContextProperty("srvDexHistoryModel", m_historyModel);
        m_context->setContextProperty("srvDexTradeHistoryModel", m_tradeHistoryModel);
        m_context->setContextProperty("srvDexOrderHistoryModel", m_orderHistoryModel);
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

void SrvDexOrdersWorker::updateSellerTrades(const QByteArray &json)
{
    parseTradeHistory(json, "seller", m_sellerTradesRaw);
    m_sellerResponseReceived = true;
    
    // Only merge when both responses received
    if (m_buyerResponseReceived && m_sellerResponseReceived)
    {
        mergeAndUpdateTradeHistory();
    }
}

void SrvDexOrdersWorker::updateBuyerTrades(const QByteArray &json)
{
    parseTradeHistory(json, "buyer", m_buyerTradesRaw);
    m_buyerResponseReceived = true;
    
    // Only merge when both responses received
    if (m_buyerResponseReceived && m_sellerResponseReceived)
    {
        mergeAndUpdateTradeHistory();
    }
}

void SrvDexOrdersWorker::clearTradeHistory()
{
    m_sellerTradesRaw.clear();
    m_buyerTradesRaw.clear();
    m_mergedTradesRaw.clear();
    m_buyerResponseReceived = false;
    m_sellerResponseReceived = false;
    m_pendingOrderRoots.clear();
    m_loadedOrderRoots.clear();  // Reset on pair/wallet change
    m_tradeHistoryModel->clear();
    m_orderHistoryModel->clear();
    emit tradeHistoryUpdated();
    emit orderHistoryUpdated();
}

void SrvDexOrdersWorker::clearMyOrders()
{
    m_myOrdersRaw.clear();
    m_myOrdersModel->clear();
    emit myOrdersUpdated();
}

void SrvDexOrdersWorker::clearWalletData()
{
    // Clear all wallet-specific data (my orders + trade history)
    clearMyOrders();
    clearTradeHistory();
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
    m_sellerTradesRaw.clear();
    m_buyerTradesRaw.clear();
    m_mergedTradesRaw.clear();
    
    m_allOrdersModel->clear();
    m_myOrdersModel->clear();
    m_historyModel->clear();
    m_tradeHistoryModel->clear();
    m_orderHistoryModel->clear();
    
    m_asksCount = 0;
    m_bidsCount = 0;
    
    emit allOrdersUpdated();
    emit myOrdersUpdated();
    emit historyUpdated();
    emit tradeHistoryUpdated();
    emit orderHistoryUpdated();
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
        mergeAndUpdateTradeHistory();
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

void SrvDexOrdersWorker::parseTradeHistory(const QByteArray &json, const QString &role, QList<SrvDexTradeHistoryItem> &outList)
{
    outList.clear();

    if (json.isEmpty())
    {
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isNull())
    {
        qWarning() << "[SrvDexOrdersWorker] Invalid trade history JSON";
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

    // Support "events" (new API), "trades" and "orders" (legacy API)
    QJsonArray tradesArray = resultObj.value("events").toArray();
    QString foundKey = "events";
    if (tradesArray.isEmpty())
    {
        tradesArray = resultObj.value("trades").toArray();
        foundKey = "trades";
    }
    if (tradesArray.isEmpty())
    {
        tradesArray = resultObj.value("orders").toArray();
        foundKey = "orders";
    }
    for (const QJsonValue &tradeValue : tradesArray)
    {
        QJsonObject tradeObj = tradeValue.toObject();

        SrvDexTradeHistoryItem item;
        item.ts = tradeObj.value("ts").toVariant().toLongLong();
        item.tsStr = tradeObj.value("ts_str").toString();

        auto priceVal = tradeObj.value("price");
        item.price = priceVal.isString() ? priceVal.toString() : QString::number(priceVal.toDouble(), 'f', 8);

        auto baseVal = tradeObj.value("base");
        item.base = baseVal.isString() ? baseVal.toString() : QString::number(baseVal.toDouble(), 'f', 8);

        auto quoteVal = tradeObj.value("quote");
        item.quote = quoteVal.isString() ? quoteVal.toString() : QString::number(quoteVal.toDouble(), 'f', 8);

        item.txHash = tradeObj.value("tx_hash").toString();
        item.prevTail = tradeObj.value("prev_tail").toString();
        item.orderRoot = tradeObj.value("order_root").toString();
        item.side = tradeObj.value("side").toString();
        item.seller = tradeObj.value("seller").toString();
        item.buyer = tradeObj.value("buyer").toString();
        item.type = tradeObj.value("type").toString();
        item.filledPct = tradeObj.value("filled_pct").toInt(0);
        
        // Compute status based on type: cancellation = closed, everything else = open
        item.status = (item.type == "cancellation" || item.type == "cancel") ? "closed" : "open";

        item.pair = QString("%1/%2").arg(m_currentBaseToken, m_currentQuoteToken);
        item.network = m_currentNetwork;
        item.baseToken = m_currentBaseToken;
        item.quoteToken = m_currentQuoteToken;
        item.role = role;

        item.date = formatDate(item.ts);
        if (item.ts > 0)
        {
            QDateTime dt = QDateTime::fromSecsSinceEpoch(item.ts);
            item.fullDate = dt.toString("dd.MM.yyyy HH:mm:ss");
        }

        outList.append(item);
    }
}

void SrvDexOrdersWorker::mergeAndUpdateTradeHistory()
{
    // Dedupe by txHash, seller has priority over buyer
    QHash<QString, SrvDexTradeHistoryItem> byTxHash;
    byTxHash.reserve(m_buyerTradesRaw.size() + m_sellerTradesRaw.size());

    for (const SrvDexTradeHistoryItem &item : m_buyerTradesRaw)
    {
        if (!item.txHash.isEmpty())
        {
            byTxHash.insert(item.txHash, item);
        }
    }
    for (const SrvDexTradeHistoryItem &item : m_sellerTradesRaw)
    {
        if (!item.txHash.isEmpty())
        {
            byTxHash.insert(item.txHash, item);
        }
    }

    m_mergedTradesRaw = byTxHash.values();
    std::sort(m_mergedTradesRaw.begin(), m_mergedTradesRaw.end(), [](const SrvDexTradeHistoryItem &a, const SrvDexTradeHistoryItem &b)
    {
        return a.ts > b.ts;
    });

    QList<SrvDexTradeHistoryItem> filtered;
    filtered.reserve(m_mergedTradesRaw.size());

    for (const SrvDexTradeHistoryItem &item : m_mergedTradesRaw)
    {
        if (m_sideFilter == "buy" && item.role != "buyer")
        {
            continue;
        }
        if (m_sideFilter == "sell" && item.role != "seller")
        {
            continue;
        }
        filtered.append(item);
    }

    m_tradeHistoryModel->updateModel(filtered);
    emit tradeHistoryUpdated();

    // Build aggregated order history
    aggregateOrderHistory();
}

void SrvDexOrdersWorker::aggregateOrderHistory()
{
    // Two-phase approach:
    // Phase 1: Build order list from "order" events (fast, shows UI immediately)
    // Phase 2: Request details per order_root to get filled_pct (async)
    
    // Build set of active order hashes from My Orders model
    QSet<QString> activeOrderHashes;
    const auto &myOrders = m_myOrdersModel->getItems();
    for (const SrvDexOrderItem &myOrder : myOrders)
    {
        if (!myOrder.hash.isEmpty())
        {
            activeOrderHashes.insert(myOrder.hash);
        }
    }

    // Group events by order_root
    QHash<QString, QList<SrvDexTradeHistoryItem>> eventsByOrder;
    for (const SrvDexTradeHistoryItem &event : m_mergedTradesRaw)
    {
        if (!event.orderRoot.isEmpty())
        {
            eventsByOrder[event.orderRoot].append(event);
        }
    }

    QList<SrvDexOrderHistoryItem> aggregated;
    aggregated.reserve(eventsByOrder.size());
    
    // Collect order_roots that need details (not active, need filled_pct)
    m_pendingOrderRoots.clear();

    for (auto it = eventsByOrder.begin(); it != eventsByOrder.end(); ++it)
    {
        QList<SrvDexTradeHistoryItem> &events = it.value();
        if (events.isEmpty()) continue;

        // Sort events by timestamp (oldest first)
        std::sort(events.begin(), events.end(), [](const SrvDexTradeHistoryItem &a, const SrvDexTradeHistoryItem &b)
        {
            return a.ts < b.ts;
        });

        // Find order creation event for initial data
        const SrvDexTradeHistoryItem *orderEvent = nullptr;
        for (const SrvDexTradeHistoryItem &e : events)
        {
            if (e.type == "order")
            {
                orderEvent = &e;
                break;
            }
        }

        // Use first event if no "order" type found
        const SrvDexTradeHistoryItem &first = orderEvent ? *orderEvent : events.first();
        const SrvDexTradeHistoryItem &last = events.last();

        // Check if cancelled
        bool hasCancellation = false;
        for (const SrvDexTradeHistoryItem &e : events)
        {
            if (e.type == "cancellation" || e.type == "cancel")
            {
                hasCancellation = true;
                break;
            }
        }

        SrvDexOrderHistoryItem order;
        order.orderRoot = it.key();
        order.pair = first.pair;
        order.network = first.network;
        order.baseToken = first.baseToken;
        order.quoteToken = first.quoteToken;
        order.side = first.side;
        order.price = first.price;
        order.totalAmount = first.base;
        order.createdTs = first.ts;
        order.createdDate = first.fullDate;
        order.lastTxHash = last.txHash;
        order.lastEventTs = last.ts;
        order.lastEventDate = last.fullDate;
        order.eventsCount = events.size();

        // Use filled_pct from LAST event (may be 0 if only "order" events loaded)
        order.filledPercent = last.filledPct;
        
        // Calculate filled/remaining amounts based on percent
        double totalAmt = first.base.toDouble();
        double filledAmt = totalAmt * last.filledPct / 100.0;
        order.filledAmount = QString::number(filledAmt, 'f', 8);
        order.remainingAmount = QString::number(totalAmt - filledAmt, 'f', 8);

        // Status logic (preliminary - will be updated after details loaded)
        bool isActive = activeOrderHashes.contains(order.orderRoot);
        
        // Skip active orders - they are shown in My Orders tab, not in Order History
        if (isActive)
        {
            continue;
        }
        
        if (last.filledPct >= 100)
        {
            order.status = "completed";
            m_loadedOrderRoots.insert(order.orderRoot);
        }
        else if (hasCancellation)
        {
            order.status = last.filledPct > 0 ? "partial" : "cancelled";
            m_loadedOrderRoots.insert(order.orderRoot);
        }
        else if (m_loadedOrderRoots.contains(order.orderRoot))
        {
            // Already loaded before - keep previous status, don't request again
            // Find existing status in model
            const auto &existingItems = m_orderHistoryModel->getItems();
            for (const auto &existing : existingItems)
            {
                if (existing.orderRoot == order.orderRoot)
                {
                    order.status = existing.status;
                    order.filledPercent = existing.filledPercent;
                    order.filledAmount = existing.filledAmount;
                    order.remainingAmount = existing.remainingAmount;
                    break;
                }
            }
            if (order.status.isEmpty() || order.status == "loading")
            {
                order.status = "completed"; // Fallback
            }
        }
        else
        {
            // Not active, no cancel, filled_pct unknown, not loaded before
            // Need to load details
            order.status = "loading";
            m_pendingOrderRoots.append(order.orderRoot);
        }

        aggregated.append(order);
    }

    // Sort by creation time (newest first)
    std::sort(aggregated.begin(), aggregated.end(), [](const SrvDexOrderHistoryItem &a, const SrvDexOrderHistoryItem &b)
    {
        return a.createdTs > b.createdTs;
    });

    m_orderHistoryModel->updateModel(aggregated);
    emit orderHistoryUpdated();
    
    // Request details for pending orders ONLY on first load (not on timer updates)
    // This is controlled by m_loadedOrderRoots - if we already loaded some orders,
    // we're in "update" mode and shouldn't spam with detail requests
    bool isFirstLoad = m_loadedOrderRoots.isEmpty();
    if (isFirstLoad && !m_pendingOrderRoots.isEmpty())
    {
        emit orderDetailsNeeded(m_pendingOrderRoots);
    }
}

QVariantList SrvDexOrdersWorker::getOrderEvents(const QString &orderRoot) const
{
    QVariantList result;

    for (const SrvDexTradeHistoryItem &item : m_mergedTradesRaw)
    {
        if (item.orderRoot == orderRoot)
        {
            QVariantMap eventMap;
            eventMap["ts"] = item.ts;
            eventMap["tsStr"] = item.tsStr;
            eventMap["fullDate"] = item.fullDate;
            eventMap["type"] = item.type;
            eventMap["price"] = item.price;
            eventMap["base"] = item.base;
            eventMap["quote"] = item.quote;
            eventMap["txHash"] = item.txHash;
            eventMap["side"] = item.side;
            eventMap["seller"] = item.seller;
            eventMap["buyer"] = item.buyer;
            eventMap["filledPct"] = item.filledPct;
            result.append(eventMap);
        }
    }

    // Sort by timestamp (oldest first for timeline)
    std::sort(result.begin(), result.end(), [](const QVariant &a, const QVariant &b)
    {
        return a.toMap()["ts"].toLongLong() < b.toMap()["ts"].toLongLong();
    });

    return result;
}

void SrvDexOrdersWorker::updateOrderFilledPct(const QString &orderRoot, int filledPct)
{
    // Find the order index
    const auto &items = m_orderHistoryModel->getItems();
    int foundIndex = -1;
    
    for (int i = 0; i < items.size(); ++i)
    {
        if (items[i].orderRoot == orderRoot)
        {
            foundIndex = i;
            break;
        }
    }
    
    if (foundIndex < 0)
    {
        return;
    }
    
    // Use modifyItem for safe update with proper signals
    m_orderHistoryModel->modifyItem(foundIndex, [filledPct](SrvDexOrderHistoryItem &order)
    {
        order.filledPercent = filledPct;
        
        // Recalculate filled/remaining amounts
        double totalAmt = order.totalAmount.toDouble();
        double filledAmt = totalAmt * filledPct / 100.0;
        order.filledAmount = QString::number(filledAmt, 'f', 8);
        order.remainingAmount = QString::number(totalAmt - filledAmt, 'f', 8);
        
        // Update status based on filled_pct
        if (filledPct >= 100)
        {
            order.status = "completed";
        }
        else if (filledPct > 0)
        {
            // Partial fill but not active - was cancelled with partial fill
            order.status = "partial";
        }
        else
        {
            // 0% filled and not active - was cancelled
            order.status = "cancelled";
        }
    });
    
    // Mark as loaded and remove from pending
    m_loadedOrderRoots.insert(orderRoot);
    m_pendingOrderRoots.removeAll(orderRoot);
}
