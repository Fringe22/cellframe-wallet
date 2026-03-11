#include "SrvDexOrdersWorker.h"
#include "../DapModuleSrvDex.h"  // For PendingOrderInfo
#include "Helpers/DapCoinCalculator.h"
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
    , m_orderHistoryModel(new SrvDexOrderHistoryModel(this))
    , m_tradeHistoryModel(new SrvDexTradeHistoryModel(this))
    , m_migrationOrdersModel(new SrvXchangeOrderModel(this))
    , m_asksCount(0)
    , m_bidsCount(0)
    , m_sideFilter("both")
{
    if (m_context)
    {
        m_context->setContextProperty("srvDexAllOrdersModel", m_allOrdersModel);
        m_context->setContextProperty("srvDexMyOrdersModel", m_myOrdersModel);
        m_context->setContextProperty("srvDexHistoryModel", m_historyModel);
        m_context->setContextProperty("srvDexOrderHistoryModel", m_orderHistoryModel);
        m_context->setContextProperty("srvDexTradeHistoryModel", m_tradeHistoryModel);
        m_context->setContextProperty("srvXchangeMigrationOrdersModel", m_migrationOrdersModel);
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
        item.side = orderObj.value("side").toString().toLower();  // normalize to lowercase
        item.price = orderObj.value("price").toString();
        item.valueSell = orderObj.value("value_sell").toString();
        item.seller = orderObj.value("seller").toString();
        
        // Set amount fields for active orders
        // value_sell = REMAINING locked amount (not initial!)
        // locked_initial = INITIAL locked amount (from node)
        // 
        // BID (buy CELL for tCELL):
        //   - Locked: tCELL (quote) - value_sell is in tCELL
        //   - Receives: CELL (base)
        //
        // ASK (sell CELL for tCELL):
        //   - Locked: CELL (base) - value_sell is in CELL
        //   - Receives: tCELL (quote)
        
        // Filled percentage (0-100) - read FIRST before calculations!
        item.filledPct = orderObj.value("filled_pct").toDouble();
        
        // Initial locked amount directly from node
        item.amountTotal = orderObj.value("locked_initial").toString();
        if (item.amountTotal.isEmpty()) {
            // Fallback: if node doesn't return locked_initial, calculate from value_sell
            item.amountTotal = item.valueSell;
        }
        
        DapCoinCalculator calc;
        QString side = item.side.toLower();
        
        // Calculate spent locked amount
        QString spentLocked = calc.subtract(item.amountTotal, item.valueSell);
        
        // Calculate filled (received) and remaining (to receive)
        if (side == "bid" && !item.price.isEmpty() && item.price != "0") {
            // BID: locked quote, receives base
            // filled (CELL) = spentLocked / price
            item.filled = calc.divide(spentLocked, item.price);
            // remaining (CELL) = value_sell / price
            item.amount = calc.divide(item.valueSell, item.price);
        } else if (!item.price.isEmpty() && item.price != "0") {
            // ASK: locked base, receives quote
            // filled (tCELL) = spentLocked * price
            item.filled = calc.multiply(spentLocked, item.price);
            // remaining (tCELL) = value_sell * price
            item.amount = calc.multiply(item.valueSell, item.price);
        } else {
            item.filled = "0";
        item.amount = item.valueSell;
        }
        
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
        // Node returns: min_fill_pct (0-100), min_fill_from_origin (bool), min_fill_value (absolute amount in sell token)
        int minFillPct = orderObj.value("min_fill_pct").toInt();
        bool fromOrigin = orderObj.value("min_fill_from_origin").toBool();
        QString minFillValue = orderObj.value("min_fill_value").toString();
        
        item.minFillPct = minFillPct;
        
        if (minFillPct == 100)
        {
            item.minFillPolicy = "aon";  // All or Nothing
            item.minFillValue = "";
        }
        else if (minFillPct > 0)
        {
            if (fromOrigin)
            {
                item.minFillPolicy = "min_from_origin";
            }
            else
            {
                item.minFillPolicy = "min_percent";
            }
            item.minFillValue = minFillValue;  // Absolute amount in sell token from node
        }
        else
        {
            item.minFillPolicy = "any";
            item.minFillValue = "";
        }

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

    applyFiltersToModel(m_allOrdersRaw, m_allOrdersModel);
    
    emit allOrdersUpdated();
}

void SrvDexOrdersWorker::updateMyOrders(const QByteArray &json)
{
    parseOrders(json, m_myOrdersRaw);

    qDebug() << "[SrvDexOrdersWorker] My orders:" << m_myOrdersRaw.size()
             << "pending:" << m_pendingOrdersRaw.size();

    applyFiltersToModel(buildMyOrdersCombined(), m_myOrdersModel);
    emit myOrdersUpdated();
}

void SrvDexOrdersWorker::updateHistory(const QByteArray &json)
{
    parseOrders(json, m_historyRaw);

    qDebug() << "[SrvDexOrdersWorker] History:" << m_historyRaw.size();

    applyFiltersToModel(m_historyRaw, m_historyModel);
    emit historyUpdated();
}

void SrvDexOrdersWorker::clearTradeHistory()
{
    m_sellerSummaryRaw.clear();
    m_tradeHistoryRaw.clear();
    m_orderHistoryModel->clear();
    m_tradeHistoryModel->clear();
    emit orderHistoryUpdated();
    emit tradeHistoryUpdated();
}

void SrvDexOrdersWorker::clearMyOrders()
{
    m_myOrdersRaw.clear();
    m_myOrdersModel->clear();
    emit myOrdersUpdated();
}

void SrvDexOrdersWorker::clearWalletData()
{
    // Clear all wallet-specific data (my orders + trade history + migration)
    clearMyOrders();
    clearTradeHistory();
    clearMigrationOrders();
}

void SrvDexOrdersWorker::clearMigrationOrders()
{
    m_migrationOrdersModel->clear();
    emit migrationOrdersUpdated();
}

QList<SrvDexOrderItem> SrvDexOrdersWorker::buildMyOrdersCombined() const
{
    // Build set of confirmed order hashes from fresh node data
    QSet<QString> confirmedHashes;
    for (const auto &order : m_myOrdersRaw)
    {
        confirmedHashes.insert(order.hash);
    }

    // Build map of pending statuses by orderHash (only for active tab)
    // Skip isFromMempool entries that are already confirmed on-chain
    QMap<QString, QString> pendingStatusByHash;
    QMap<QString, QString> pendingQueueHashByHash;
    for (const auto &pending : m_pendingOrdersRaw)
    {
        QString targetTab = pending.network;
        bool showInActive = (targetTab == "active" || targetTab == "both");

        if (!pending.hash.isEmpty() && showInActive)
        {
            // Don't overlay pending status on confirmed orders from mempool-discovered entries
            if (pending.isFromMempool && confirmedHashes.contains(pending.hash))
            {
                continue;
            }
            pendingStatusByHash.insert(pending.hash, pending.pendingStatus);
            pendingQueueHashByHash.insert(pending.hash, pending.queueHash);
        }
    }

    // Copy myOrdersRaw with pending statuses applied
    QList<SrvDexOrderItem> ordersWithPending = m_myOrdersRaw;
    for (auto &order : ordersWithPending)
    {
        if (pendingStatusByHash.contains(order.hash))
        {
            order.pendingStatus = pendingStatusByHash.value(order.hash);
            order.queueHash = pendingQueueHashByHash.value(order.hash);
            order.isPending = true;
        }
    }

    // Add pending orders for creating/migrating (new orders not yet in chain)
    // Skip entries whose hash already appears in confirmed orders (order is on-chain)
    QList<SrvDexOrderItem> combined;
    for (const auto &pending : m_pendingOrdersRaw)
    {
        QString targetTab = pending.network;
        bool showInActive = (targetTab == "active" || targetTab == "both");

        if (showInActive && (pending.pendingStatus.startsWith("creating") ||
                            pending.pendingStatus.startsWith("migrating")))
        {
            // Order already confirmed on-chain — don't add duplicate pending entry
            if (confirmedHashes.contains(pending.hash))
            {
                continue;
            }

            SrvDexOrderItem item = pending;
            if (pending.pendingStatus.startsWith("migrating"))
            {
                item.pendingStatus = QString(pending.pendingStatus).replace("migrating", "creating");
            }
            combined.append(item);
        }
    }
    combined.append(ordersWithPending);

    return combined;
}

void SrvDexOrdersWorker::applyFiltersToModel(const QList<SrvDexOrderItem> &source, SrvDexOrderModel *model)
{
    QList<SrvDexOrderItem> filtered;

    QString filter = m_sideFilter.toLower();
    for (const SrvDexOrderItem &item : source)
    {
        // Filter by side (case-insensitive)
        if (filter != "both")
        {
            QString side = item.side.toLower();
            if (filter == "buy" && side != "bid")
            {
                continue;
            }
            if (filter == "sell" && side != "ask")
            {
                continue;
            }
        }

        filtered.append(item);
    }

    // Use updateModel for incremental updates that preserve scroll position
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
    m_sellerSummaryRaw.clear();
    m_tradeHistoryRaw.clear();
    
    m_allOrdersModel->clear();
    m_myOrdersModel->clear();
    m_historyModel->clear();
    m_orderHistoryModel->clear();
    m_tradeHistoryModel->clear();
    m_migrationOrdersModel->clear();
    
    m_asksCount = 0;
    m_bidsCount = 0;
    
    emit allOrdersUpdated();
    emit myOrdersUpdated();
    emit historyUpdated();
    emit orderHistoryUpdated();
    emit tradeHistoryUpdated();
    emit migrationOrdersUpdated();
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
        applyFiltersToModel(buildMyOrdersCombined(), m_myOrdersModel);
        applyFiltersToModel(m_historyRaw, m_historyModel);
        
        emit sideFilterChanged();
        emit allOrdersUpdated();
        emit myOrdersUpdated();
        emit historyUpdated();
        updateOrderHistoryModel();
        updateTradeHistoryModel();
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

void SrvDexOrdersWorker::parseSummary(const QByteArray &json, QList<SrvDexOrderHistoryItem> &outList)
{
    outList.clear();

    if (json.isEmpty())
    {
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isNull())
    {
        qWarning() << "[SrvDexOrdersWorker] Invalid summary JSON";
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

    // Parse summary array
    QJsonArray summaryArray = resultObj.value("summary").toArray();
    for (const QJsonValue &itemValue : summaryArray)
    {
        QJsonObject obj = itemValue.toObject();

        SrvDexOrderHistoryItem item;
        item.orderRoot = obj.value("order_root").toString();
        item.lastTxHash = obj.value("tail").toString();
        item.status = obj.value("state").toString();
        item.filledPercent = obj.value("filled_pct").toInt();
        item.side = obj.value("side").toString().toLower();  // normalize to lowercase
        item.createdTs = obj.value("ts_created").toVariant().toLongLong();
        item.lastEventTs = obj.value("ts_last").toVariant().toLongLong();
        item.seller = obj.value("seller").toString();
        item.lastEvent = obj.value("last_event").toString();

        // Set pair and tokens from current context
        item.pair = QString("%1/%2").arg(m_currentBaseToken, m_currentQuoteToken);
        item.network = m_currentNetwork;
        item.baseToken = m_currentBaseToken;
        item.quoteToken = m_currentQuoteToken;

        // Format dates
        item.createdDate = formatDate(item.createdTs);
        item.lastEventDate = formatDate(item.lastEventTs);
        if (item.lastEventTs > 0)
        {
            item.fullDate = QDateTime::fromSecsSinceEpoch(item.lastEventTs).toString("dd.MM.yyyy HH:mm:ss");
        }

        // Parse amounts from summary
        // Note: spent/received/remained contain token suffix (e.g. "10.0 CELL")
        // We need to extract just the number
        item.price = obj.value("rate").toString();
        
        QString spentStr = obj.value("spent").toString();
        QString receivedStr = obj.value("received").toString();
        QString remainedStr = obj.value("remained").toString();
        QString unlockedStr = obj.value("unlocked").toString();
        
        // Extract number (first space-separated part)
        QString spentNum = spentStr.split(' ').first();
        QString receivedNum = receivedStr.split(' ').first();
        QString remainedNum = remainedStr.split(' ').first();
        QString unlockedNum = unlockedStr.split(' ').first();
        
        // Amount = what was LOCKED (spent token)
        // Receive/Remaining = what user GETS (received token)
        // BID: locked QUOTE (tCELL), receives BASE (CELL)
        // ASK: locked BASE (CELL), receives QUOTE (tCELL)
        DapCoinCalculator calc;
        QString side = item.side.toLower();
        
        // totalAmount = initial locked amount = spent + remained (in locked token)
        item.totalAmount = calc.add(spentNum, remainedNum);
        
        if (side == "bid" && !item.price.isEmpty() && item.price != "0") {
            // BID: locked quote, receives base
            // filledAmount = received (already in base - what user got)
            item.filledAmount = receivedNum;
            // remainingAmount = remained / price (convert remaining locked to receive token)
            item.remainingAmount = calc.divide(remainedNum, item.price);
        } else if (side == "ask" && !item.price.isEmpty() && item.price != "0") {
            // ASK: locked base, receives quote
            // filledAmount = received (already in quote - what user got)
            item.filledAmount = receivedNum;
            // remainingAmount = remained * price (convert remaining locked to receive token)
            item.remainingAmount = calc.multiply(remainedNum, item.price);
        } else {
            // Fallback
            item.filledAmount = receivedNum;
            item.remainingAmount = remainedNum;
        }
        
        // Store current remaining locked amount (from CLI "remained" field)
        item.lockedCurrent = remainedNum;
        // Store unlocked amount (returned on cancellation, in locked token)
        item.unlockedAmount = unlockedNum;
        item.eventsCount = 0;

        outList.append(item);
    }
}

void SrvDexOrdersWorker::updateSellerSummary(const QByteArray &json)
{
    parseSummary(json, m_sellerSummaryRaw);
    updateOrderHistoryModel();
}

void SrvDexOrdersWorker::updateTradeHistory(const QByteArray &json)
{
    parseTradeEvents(json, m_tradeHistoryRaw);
    
    // Sort by timestamp descending (most recent first)
    std::sort(m_tradeHistoryRaw.begin(), m_tradeHistoryRaw.end(),
              [](const SrvDexTradeHistoryItem &a, const SrvDexTradeHistoryItem &b)
    {
        return a.ts > b.ts;
    });
    
    updateTradeHistoryModel();
}

void SrvDexOrdersWorker::updateTradeHistoryModel()
{
    QString filter = m_sideFilter.toLower();

    if (filter == "both")
    {
        m_tradeHistoryModel->updateModel(m_tradeHistoryRaw);
    }
    else
    {
        QList<SrvDexTradeHistoryItem> filtered;
        filtered.reserve(m_tradeHistoryRaw.size());

        for (const SrvDexTradeHistoryItem &item : m_tradeHistoryRaw)
        {
            QString side = item.side.toLower();
            if (filter == "buy" && side != "bid")
            {
                continue;
            }
            if (filter == "sell" && side != "ask")
            {
                continue;
            }
            filtered.append(item);
        }

        m_tradeHistoryModel->updateModel(filtered);
    }

    emit tradeHistoryUpdated();
}

void SrvDexOrdersWorker::updateOrderHistoryModel()
{
    // Build set of active order hashes from My Orders
    QSet<QString> activeOrderHashes;
    for (int i = 0; i < m_myOrdersModel->size(); ++i)
    {
        activeOrderHashes.insert(m_myOrdersModel->at(i).hash);
    }

    // Filter: exclude orders that are still in My Orders Active
    QList<SrvDexOrderHistoryItem> filtered;
    filtered.reserve(m_sellerSummaryRaw.size());

    QString filter = m_sideFilter.toLower();
    for (const SrvDexOrderHistoryItem &item : m_sellerSummaryRaw)
    {
        // Skip if order is still active (exists in My Orders)
        if (activeOrderHashes.contains(item.orderRoot))
        {
            continue;
        }

        // Apply side filter if set (case-insensitive)
        if (filter != "both")
        {
            QString side = item.side.toLower();
            if (filter == "buy" && side != "bid")
            {
                continue;
            }
            if (filter == "sell" && side != "ask")
            {
                continue;
            }
        }

        filtered.append(item);
    }

    // Sort by lastEventTs descending (most recent first)
    std::sort(filtered.begin(), filtered.end(), [](const SrvDexOrderHistoryItem &a, const SrvDexOrderHistoryItem &b)
    {
        return a.lastEventTs > b.lastEventTs;
    });

    m_orderHistoryModel->updateModel(filtered);
    emit orderHistoryUpdated();
}

void SrvDexOrdersWorker::parseTradeEvents(const QByteArray &json, QList<SrvDexTradeHistoryItem> &outList)
{
    outList.clear();

    if (json.isEmpty())
    {
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isNull())
    {
        qWarning() << "[SrvDexOrdersWorker] Invalid trade events JSON";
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

    // Parse events array
    QJsonArray eventsArray = resultObj.value("events").toArray();
    for (const QJsonValue &itemValue : eventsArray)
    {
        QJsonObject obj = itemValue.toObject();

        SrvDexTradeHistoryItem item;
        item.ts = obj.value("ts").toVariant().toLongLong();
        item.tsStr = obj.value("ts_str").toString();
        item.price = obj.value("price").toVariant().toString();
        item.base = obj.value("base").toVariant().toString();
        item.quote = obj.value("quote").toVariant().toString();
        item.txHash = obj.value("tx_hash").toString();
        item.prevTail = obj.value("prev_tail").toString();
        item.orderRoot = obj.value("order_root").toString();
        // Invert order side for buyer perspective (user is always buyer in -buyer query)
        QString orderSide = obj.value("side").toString().toLower();
        item.side = (orderSide == "ask") ? "bid" : "ask";
        item.seller = obj.value("seller").toString();
        item.buyer = obj.value("buyer").toString();
        item.type = obj.value("type").toString();
        item.filledPct = obj.value("filled_pct").toInt();
        
        // Set current pair info
        item.pair = m_currentBaseToken + "/" + m_currentQuoteToken;
        item.network = m_currentNetwork;
        item.baseToken = m_currentBaseToken;
        item.quoteToken = m_currentQuoteToken;
        item.role = "buyer";  // All events from -buyer query are where user is buyer
        
        // Format date
        item.date = formatDate(item.ts);
        if (item.ts > 0)
        {
            item.fullDate = QDateTime::fromSecsSinceEpoch(item.ts).toString("dd.MM.yyyy HH:mm:ss");
        }
        
        outList.append(item);
    }
}

void SrvDexOrdersWorker::parseMigrationOrders(const QByteArray &json, QList<SrvXchangeOrderItem> &outList)
{
    outList.clear();

    if (json.isEmpty())
    {
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isNull())
    {
        qWarning() << "[SrvDexOrdersWorker] Invalid migration orders JSON";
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

    // Parse ORDERS array - format from DapGetXchangeOrdersList (transformed)
    QJsonArray ordersArray = resultObj.value("ORDERS").toArray();
    for (const QJsonValue &itemValue : ordersArray)
    {
        QJsonObject obj = itemValue.toObject();

        SrvXchangeOrderItem item;
        item.hash = obj.value("order_hash").toString();
        item.status = obj.value("availability").toString();  // New field name: availability (cancel_only, migrate)
        item.proposedAmount = obj.value("proposed_amount").toString();
        item.remainingAmount = obj.value("amount").toString();
        item.filledPct = obj.value("filled").toVariant().toDouble();
        item.tokenBuy = obj.value("buy_token").toString();
        item.tokenSell = obj.value("sell_token").toString();
        item.rate = obj.value("rate").toString();
        item.network = obj.value("network").toString();
        item.ownerAddr = obj.value("owner_addr").toString();

        // Parse created_unix (unix timestamp as string) - may not exist in new format
        QString createdUnixStr = obj.value("created_unix").toString();
        if (!createdUnixStr.isEmpty())
        {
            item.timestamp = createdUnixStr.toLongLong();
        }
        else
        {
            // Use current time if no timestamp available
            item.timestamp = QDateTime::currentSecsSinceEpoch();
        }
        
        // Use created for fullDate or generate from pair
        item.fullDate = obj.value("created").toString();
        if (item.fullDate.isEmpty())
        {
            item.fullDate = obj.value("pair").toString();  // Use pair as identifier in new format
        }
        item.date = formatDate(item.timestamp);
        
        // Set compatible fields for QML delegate
        item.baseToken = item.tokenSell;   // What seller offers
        item.quoteToken = item.tokenBuy;   // What seller wants
        item.amount = item.remainingAmount;
        item.side = "ASK";                 // xchange orders are always sell orders
        item.price = item.rate;

        outList.append(item);
    }
}

void SrvDexOrdersWorker::updateMigrationOrders(const QByteArray &json)
{
    parseMigrationOrders(json, m_migrationOrdersRaw);

    // Sort by timestamp descending (newest first)
    std::sort(m_migrationOrdersRaw.begin(), m_migrationOrdersRaw.end(), 
              [](const SrvXchangeOrderItem &a, const SrvXchangeOrderItem &b)
    {
        return a.timestamp > b.timestamp;
    });

    qDebug() << "[SrvDexOrdersWorker] Migration orders:" << m_migrationOrdersRaw.size()
             << "pending:" << m_pendingOrdersRaw.size();

    // Build map of pending statuses by orderHash for migration orders
    QMap<QString, QString> pendingStatusByHash;
    QMap<QString, QString> pendingQueueHashByHash;
    for (const auto &pending : m_pendingOrdersRaw)
    {
        QString targetTab = pending.network;
        bool showInMigration = (targetTab == "migration" || targetTab == "both");
        
        // Only show pending in migration tab if targetTab allows it
        if (showInMigration && !pending.hash.isEmpty())
        {
            pendingStatusByHash.insert(pending.hash, pending.pendingStatus);
            pendingQueueHashByHash.insert(pending.hash, pending.queueHash);
        }
    }
    
    // Apply pending statuses to migration orders
    for (auto &order : m_migrationOrdersRaw)
    {
        if (pendingStatusByHash.contains(order.hash))
        {
            order.pendingStatus = pendingStatusByHash.value(order.hash);
            order.queueHash = pendingQueueHashByHash.value(order.hash);
            order.isPending = true;
        }
        else
        {
            order.pendingStatus.clear();
            order.queueHash.clear();
            order.isPending = false;
        }
    }

    m_migrationOrdersModel->updateModel(m_migrationOrdersRaw);
    emit migrationOrdersUpdated();
}

void SrvDexOrdersWorker::updatePendingOrders(const QList<PendingOrderInfo> &pendingOrders)
{
    m_pendingOrdersRaw.clear();
    
    for (const auto &pending : pendingOrders)
    {
        // Skip pending orders whose tokens don't match the current pair
        // (order created on pair A/B must not appear when viewing pair C/D)
        if (!pending.tokenSell.isEmpty() && !pending.tokenBuy.isEmpty())
        {
            bool matchesPair =
                (pending.tokenSell == m_currentBaseToken && pending.tokenBuy == m_currentQuoteToken) ||
                (pending.tokenSell == m_currentQuoteToken && pending.tokenBuy == m_currentBaseToken);
            if (!matchesPair)
            {
                continue;
            }
        }
        
        SrvDexOrderItem item;
        // Hash priority: orderHash (remove/migrate) > txHash (mempool) > queueHash (uniqueness fallback)
        if (!pending.orderHash.isEmpty())
        {
            item.hash = pending.orderHash;
        }
        else if (!pending.txHash.isEmpty())
        {
            item.hash = pending.txHash;
        }
        else
        {
            item.hash = pending.queueHash;  // Ensures unique identity in model
        }
        item.queueHash = pending.queueHash;
        item.pendingStatus = pending.status;
        item.isPending = true;
        item.isFromMempool = pending.isFromMempool;
        item.timestamp = pending.timestamp;
        item.date = formatDate(pending.timestamp);
        item.network = pending.targetTab;  // Store targetTab in network field

        // For mempool-discovered orders (another device) we have no detailed data
        if (pending.isFromMempool)
        {
            m_pendingOrdersRaw.append(item);
            continue;
        }
        
        // Derive side from tokenSell/tokenBuy vs current pair if not provided
        // ASK = selling base token, BID = selling quote token (buying base)
        QString side = pending.side;
        if (side.isEmpty() && !pending.tokenSell.isEmpty())
        {
            if (pending.tokenSell == m_currentBaseToken)
            {
                side = "ask";
            }
            else
            {
                side = "bid";
            }
        }
        item.side = side;
        
        // Derive base/quote tokens from order's own tokenSell/tokenBuy
        if (side == "ask")
        {
            // ASK = selling base → tokenSell is base, tokenBuy is quote
            item.baseToken = pending.tokenSell;
            item.quoteToken = pending.tokenBuy;
        }
        else
        {
            // BID = selling quote → tokenSell is quote, tokenBuy is base
            item.baseToken = pending.tokenBuy;
            item.quoteToken = pending.tokenSell;
        }
        
        item.price = pending.rate;
        
        // Determine valueSell and amount based on unit and side
        // unit="buy" means pending.amount is the RECEIVE amount (buy-token units)
        // unit="sell" or empty means pending.amount is the SELL amount (sell-token units)
        if (pending.unit.toLower() == "buy")
        {
            // pending.amount = what user RECEIVES (buy amount)
            item.amount = pending.amount;
            // Calculate sell amount from receive amount and rate
            if (!pending.rate.isEmpty() && pending.rate != "0")
            {
                DapCoinCalculator calc;
                if (side == "bid")
                {
                    // BID: receiving base, selling quote
                    // valueSell = amount * rate
                    item.valueSell = calc.multiply(pending.amount, pending.rate);
                }
                else
                {
                    // ASK: receiving quote, selling base
                    // valueSell = amount / rate
                    item.valueSell = calc.divide(pending.amount, pending.rate);
                }
            }
            else
            {
                item.valueSell = "";
            }
        }
        else
        {
            // Default: pending.amount = what user is SELLING (sell amount)
            item.valueSell = pending.amount;
            // Calculate receive amount if rate is available
            if (!pending.rate.isEmpty() && pending.rate != "0")
            {
                DapCoinCalculator calc;
                if (side == "bid")
                {
                    // BID: selling quote (valueSell in quote), receiving base
                    // receive = valueSell / rate
                    item.amount = calc.divide(item.valueSell, pending.rate);
                }
                else
                {
                    // ASK: selling base (valueSell in base), receiving quote
                    // receive = valueSell * rate
                    item.amount = calc.multiply(item.valueSell, pending.rate);
                }
            }
            else
            {
                // No rate (market order like PurchaseAuto) — receive unknown
                item.amount = "";
            }
        }
        
        // Set pair from base/quote tokens
        if (!item.baseToken.isEmpty() && !item.quoteToken.isEmpty())
        {
            item.pair = item.baseToken + "/" + item.quoteToken;
        }
        m_pendingOrdersRaw.append(item);
    }
    
    qDebug() << "[SrvDexOrdersWorker] updatePendingOrders: pending=" << m_pendingOrdersRaw.size()
             << "myOrdersRaw=" << m_myOrdersRaw.size();
    
    // Rebuild my orders model using shared helper (includes pending + applies side filter)
    applyFiltersToModel(buildMyOrdersCombined(), m_myOrdersModel);
    emit myOrdersUpdated();
    
    qDebug() << "[SrvDexOrdersWorker] Updated model with pending statuses";
    
    // Also update migration orders if we have any
    if (!m_migrationOrdersRaw.isEmpty())
    {
        // Build map for migration tab (only migration/both targets)
        QMap<QString, QString> migrationPendingByHash;
        QMap<QString, QString> migrationQueueHashByHash;
        for (const auto &pending : m_pendingOrdersRaw)
        {
            QString targetTab = pending.network;
            bool showInMigration = (targetTab == "migration" || targetTab == "both");
            
            if (!pending.hash.isEmpty() && showInMigration)
            {
                migrationPendingByHash.insert(pending.hash, pending.pendingStatus);
                migrationQueueHashByHash.insert(pending.hash, pending.queueHash);
            }
        }
        
        // Apply pending statuses to migration orders
        for (auto &order : m_migrationOrdersRaw)
        {
            if (migrationPendingByHash.contains(order.hash))
            {
                order.pendingStatus = migrationPendingByHash.value(order.hash);
                order.queueHash = migrationQueueHashByHash.value(order.hash);
                order.isPending = true;
            }
            else
            {
                order.pendingStatus.clear();
                order.queueHash.clear();
                order.isPending = false;
            }
        }
        
        m_migrationOrdersModel->updateModel(m_migrationOrdersRaw);
        emit migrationOrdersUpdated();
        
        qDebug() << "[SrvDexOrdersWorker] Updated migration orders with pending statuses";
    }
}
