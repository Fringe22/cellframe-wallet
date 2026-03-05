#ifndef SRVDEXORDERITEM_H
#define SRVDEXORDERITEM_H

#include "generic/DapGenericItem.h"
#include <QString>
#include <QMetaType>
#include <tuple>

/**
 * @brief SrvDex order item structure for use with DapGenericModel
 */
struct SrvDexOrderItem : public DapGenericItem
{
    QString hash;
    QString tailHash;
    QString side;
    QString price;
    QString valueSell;
    QString amount;
    QString amountTotal;
    QString filled;
    QString date;
    QString fullDate;
    qint64 timestamp = 0;
    QString seller;
    QString network;
    QString pair;
    QString baseToken;
    QString quoteToken;
    QString minFillPolicy;  // any, aon, min_percent, min_from_origin
    QString minFillValue;   // absolute min fill amount in sell token (from node)
    int minFillPct = 0;     // min fill percentage (0-100, from node)
    double filledPct = 0.0; // Filled percentage (0-100)
    
    // Pending order status: none, creating, removing, migrating
    QString pendingStatus;  // Status for orders in transaction queue
    QString queueHash;      // Queue hash for tracking pending transactions
    bool isPending = false; // True if order is in pending state
    bool isFromMempool = false; // True if discovered from mempool (another device), incomplete data

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("hash", &SrvDexOrderItem::hash),
            std::make_pair("tailHash", &SrvDexOrderItem::tailHash),
            std::make_pair("side", &SrvDexOrderItem::side),
            std::make_pair("price", &SrvDexOrderItem::price),
            std::make_pair("valueSell", &SrvDexOrderItem::valueSell),
            std::make_pair("amount", &SrvDexOrderItem::amount),
            std::make_pair("amountTotal", &SrvDexOrderItem::amountTotal),
            std::make_pair("filled", &SrvDexOrderItem::filled),
            std::make_pair("date", &SrvDexOrderItem::date),
            std::make_pair("fullDate", &SrvDexOrderItem::fullDate),
            std::make_pair("timestamp", &SrvDexOrderItem::timestamp),
            std::make_pair("seller", &SrvDexOrderItem::seller),
            std::make_pair("network", &SrvDexOrderItem::network),
            std::make_pair("pair", &SrvDexOrderItem::pair),
            std::make_pair("baseToken", &SrvDexOrderItem::baseToken),
            std::make_pair("quoteToken", &SrvDexOrderItem::quoteToken),
            std::make_pair("minFillPolicy", &SrvDexOrderItem::minFillPolicy),
            std::make_pair("minFillValue", &SrvDexOrderItem::minFillValue),
            std::make_pair("minFillPct", &SrvDexOrderItem::minFillPct),
            std::make_pair("filledPct", &SrvDexOrderItem::filledPct),
            std::make_pair("pendingStatus", &SrvDexOrderItem::pendingStatus),
            std::make_pair("queueHash", &SrvDexOrderItem::queueHash),
            std::make_pair("isPending", &SrvDexOrderItem::isPending),
            std::make_pair("isFromMempool", &SrvDexOrderItem::isFromMempool)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const override
    {
        return ::getFieldValue(*this, fieldName);
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value) override
    {
        return ::setFieldValue(*const_cast<SrvDexOrderItem*>(this), fieldName, value);
    }

    size_t getFieldCount() const override
    {
        return std::tuple_size_v<decltype(fields())>;
    }

    bool operator==(const SrvDexOrderItem& other) const
    {
        return hash == other.hash && network == other.network;
    }

    bool operator==(const DapGenericItem& other) const override
    {
        const auto* o = dynamic_cast<const SrvDexOrderItem*>(&other);
        return o && *this == *o;
    }

    size_t hashCode() const override
    {
        return qHash(this->hash) ^ qHash(network);
    }
};

Q_DECLARE_METATYPE(SrvDexOrderItem)

/**
 * @brief SrvDex orderbook item structure for use with DapGenericModel
 */
struct SrvDexOrderBookItem : public DapGenericItem
{
    QString price;
    QString volumeBase;
    QString volumeQuote;
    QString amount;
    QString total;
    double depth = 0.0;
    QString side;
    qint64 ordersCount = 0;

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("price", &SrvDexOrderBookItem::price),
            std::make_pair("volumeBase", &SrvDexOrderBookItem::volumeBase),
            std::make_pair("volumeQuote", &SrvDexOrderBookItem::volumeQuote),
            std::make_pair("amount", &SrvDexOrderBookItem::amount),
            std::make_pair("total", &SrvDexOrderBookItem::total),
            std::make_pair("depth", &SrvDexOrderBookItem::depth),
            std::make_pair("side", &SrvDexOrderBookItem::side),
            std::make_pair("ordersCount", &SrvDexOrderBookItem::ordersCount)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const override
    {
        return ::getFieldValue(*this, fieldName);
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value) override
    {
        return ::setFieldValue(*const_cast<SrvDexOrderBookItem*>(this), fieldName, value);
    }

    size_t getFieldCount() const override
    {
        return std::tuple_size_v<decltype(fields())>;
    }

    bool operator==(const SrvDexOrderBookItem& other) const
    {
        return price == other.price && side == other.side;
    }

    bool operator==(const DapGenericItem& other) const override
    {
        const auto* o = dynamic_cast<const SrvDexOrderBookItem*>(&other);
        return o && *this == *o;
    }

    size_t hashCode() const override
    {
        return qHash(price) ^ qHash(side);
    }
};

Q_DECLARE_METATYPE(SrvDexOrderBookItem)

#endif // SRVDEXORDERITEM_H











