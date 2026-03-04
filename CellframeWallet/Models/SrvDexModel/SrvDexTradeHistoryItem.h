#ifndef SRVDEXTRADEHISTORYITEM_H
#define SRVDEXTRADEHISTORYITEM_H

#include "generic/DapGenericItem.h"

#include <QString>
#include <QMetaType>
#include <tuple>

/**
 * @brief SrvDex trade history item structure for use with DapGenericModel (QML)
 *
 * Important:
 * - Do NOT confuse with SrvDexTradeItem (double fields) used by SrvDexChartWorker.
 * - Equality is based on txHash to support smooth DapGenericModel::updateModel().
 */
struct SrvDexTradeHistoryItem : public DapGenericItem
{
    qint64 ts = 0;
    QString tsStr;
    QString price;
    QString base;
    QString quote;
    QString txHash;
    QString prevTail;
    QString orderRoot;  // Root hash for grouping events by order
    QString side;       // "ask" | "bid"
    QString seller;
    QString buyer;
    QString type;       // Operation type: "order", "market", "targeted", "update", "cancel"
    int filledPct = 0;  // Cumulative fill percentage from API (0-100)
    QString pair;
    QString network;
    QString baseToken;
    QString quoteToken;
    QString role;       // "buyer" | "seller"
    QString date;
    QString fullDate;
    QString status;     // Computed: "open" | "closed" based on type

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("ts", &SrvDexTradeHistoryItem::ts),
            std::make_pair("tsStr", &SrvDexTradeHistoryItem::tsStr),
            std::make_pair("price", &SrvDexTradeHistoryItem::price),
            std::make_pair("base", &SrvDexTradeHistoryItem::base),
            std::make_pair("quote", &SrvDexTradeHistoryItem::quote),
            std::make_pair("txHash", &SrvDexTradeHistoryItem::txHash),
            std::make_pair("prevTail", &SrvDexTradeHistoryItem::prevTail),
            std::make_pair("orderRoot", &SrvDexTradeHistoryItem::orderRoot),
            std::make_pair("side", &SrvDexTradeHistoryItem::side),
            std::make_pair("seller", &SrvDexTradeHistoryItem::seller),
            std::make_pair("buyer", &SrvDexTradeHistoryItem::buyer),
            std::make_pair("type", &SrvDexTradeHistoryItem::type),
            std::make_pair("filledPct", &SrvDexTradeHistoryItem::filledPct),
            std::make_pair("pair", &SrvDexTradeHistoryItem::pair),
            std::make_pair("network", &SrvDexTradeHistoryItem::network),
            std::make_pair("baseToken", &SrvDexTradeHistoryItem::baseToken),
            std::make_pair("quoteToken", &SrvDexTradeHistoryItem::quoteToken),
            std::make_pair("role", &SrvDexTradeHistoryItem::role),
            std::make_pair("date", &SrvDexTradeHistoryItem::date),
            std::make_pair("fullDate", &SrvDexTradeHistoryItem::fullDate),
            std::make_pair("status", &SrvDexTradeHistoryItem::status)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const override
    {
        return ::getFieldValue(*this, fieldName);
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value) override
    {
        return ::setFieldValue(*const_cast<SrvDexTradeHistoryItem*>(this), fieldName, value);
    }

    size_t getFieldCount() const override
    {
        return std::tuple_size_v<decltype(fields())>;
    }

    bool operator==(const SrvDexTradeHistoryItem& other) const
    {
        // txHash + prevTail uniquely identify each trade event
        // (multiple events can share the same txHash within one transaction)
        return txHash == other.txHash && prevTail == other.prevTail;
    }

    bool operator==(const DapGenericItem& other) const override
    {
        const auto* o = dynamic_cast<const SrvDexTradeHistoryItem*>(&other);
        return o && *this == *o;
    }

    size_t hashCode() const override
    {
        return qHash(txHash) ^ qHash(prevTail);
    }
};

Q_DECLARE_METATYPE(SrvDexTradeHistoryItem)

#endif // SRVDEXTRADEHISTORYITEM_H



