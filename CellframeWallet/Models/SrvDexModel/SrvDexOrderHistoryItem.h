#ifndef SRVDEXORDERHISTORYITEM_H
#define SRVDEXORDERHISTORYITEM_H

#include "generic/DapGenericItem.h"
#include "SrvDexTradeHistoryItem.h"

#include <QString>
#include <QList>
#include <QMetaType>
#include <tuple>

/**
 * @brief Aggregated order history item - groups events by order_root
 *
 * Used to display unique orders in the main list, with ability to expand
 * and see all related events (creation, fills, cancellation).
 *
 * Status logic:
 * - "active"    : order has no cancel event and remaining > 0
 * - "completed" : order fully filled (remaining = 0, no cancel)
 * - "partial"   : order has partial fills but cancelled before completion
 * - "cancelled" : order cancelled with no fills
 */
struct SrvDexOrderHistoryItem : public DapGenericItem
{
    QString orderRoot;      // Unique order identifier (root hash)
    QString lastTxHash;     // Last transaction hash (tail)
    QString pair;
    QString network;
    QString baseToken;
    QString quoteToken;
    QString side;           // "ask" (sell) | "bid" (buy)
    QString price;          // Initial order price
    QString totalAmount;    // Initial locked amount (locked_initial / spent+remained)
    QString lockedCurrent;  // Current remaining locked amount (remained from CLI / value_sell)
    QString filledAmount;   // Sum of executed fills
    QString remainingAmount;// totalAmount - filledAmount
    QString unlockedAmount; // Amount returned on cancellation (in locked token)
    int filledPercent = 0;  // (filledAmount / totalAmount) * 100
    QString status;         // "open" | "fully filled" | "partially filled" | "cancelled"
    qint64 createdTs = 0;   // Timestamp of order creation
    QString createdDate;    // Formatted creation date
    qint64 lastEventTs = 0; // Timestamp of last event
    QString lastEventDate;  // Formatted last event date (relative)
    QString fullDate;       // Full date string "dd.MM.yyyy HH:mm:ss" for tooltip
    QString lastEvent;      // Last event type: "new order" | "market trade" | "cancellation"
    QString seller;         // Order creator address
    int eventsCount = 0;    // Number of related events (for details popup)

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("orderRoot", &SrvDexOrderHistoryItem::orderRoot),
            std::make_pair("lastTxHash", &SrvDexOrderHistoryItem::lastTxHash),
            std::make_pair("pair", &SrvDexOrderHistoryItem::pair),
            std::make_pair("network", &SrvDexOrderHistoryItem::network),
            std::make_pair("baseToken", &SrvDexOrderHistoryItem::baseToken),
            std::make_pair("quoteToken", &SrvDexOrderHistoryItem::quoteToken),
            std::make_pair("side", &SrvDexOrderHistoryItem::side),
            std::make_pair("price", &SrvDexOrderHistoryItem::price),
            std::make_pair("totalAmount", &SrvDexOrderHistoryItem::totalAmount),
            std::make_pair("lockedCurrent", &SrvDexOrderHistoryItem::lockedCurrent),
            std::make_pair("filledAmount", &SrvDexOrderHistoryItem::filledAmount),
            std::make_pair("remainingAmount", &SrvDexOrderHistoryItem::remainingAmount),
            std::make_pair("unlockedAmount", &SrvDexOrderHistoryItem::unlockedAmount),
            std::make_pair("filledPercent", &SrvDexOrderHistoryItem::filledPercent),
            std::make_pair("status", &SrvDexOrderHistoryItem::status),
            std::make_pair("createdTs", &SrvDexOrderHistoryItem::createdTs),
            std::make_pair("createdDate", &SrvDexOrderHistoryItem::createdDate),
            std::make_pair("lastEventTs", &SrvDexOrderHistoryItem::lastEventTs),
            std::make_pair("lastEventDate", &SrvDexOrderHistoryItem::lastEventDate),
            std::make_pair("fullDate", &SrvDexOrderHistoryItem::fullDate),
            std::make_pair("lastEvent", &SrvDexOrderHistoryItem::lastEvent),
            std::make_pair("seller", &SrvDexOrderHistoryItem::seller),
            std::make_pair("eventsCount", &SrvDexOrderHistoryItem::eventsCount)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const override
    {
        return ::getFieldValue(*this, fieldName);
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value) override
    {
        return ::setFieldValue(*const_cast<SrvDexOrderHistoryItem*>(this), fieldName, value);
    }

    size_t getFieldCount() const override
    {
        return std::tuple_size_v<decltype(fields())>;
    }

    bool operator==(const SrvDexOrderHistoryItem& other) const
    {
        return orderRoot == other.orderRoot;
    }

    bool operator==(const DapGenericItem& other) const override
    {
        const auto* o = dynamic_cast<const SrvDexOrderHistoryItem*>(&other);
        return o && *this == *o;
    }

    size_t hashCode() const override
    {
        return qHash(orderRoot);
    }
};

Q_DECLARE_METATYPE(SrvDexOrderHistoryItem)

#endif // SRVDEXORDERHISTORYITEM_H


