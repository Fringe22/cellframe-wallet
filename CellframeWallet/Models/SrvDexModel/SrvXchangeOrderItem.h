#ifndef SRVXCHANGEORDERITEM_H
#define SRVXCHANGEORDERITEM_H

#include "generic/DapGenericItem.h"
#include <QString>
#include <QMetaType>
#include <tuple>

/**
 * @brief SrvXchange (legacy DEX) order item for migration tab
 * 
 * Used to display old srv_xchange orders that need to be migrated to srv_dex.
 * Data is fetched via: srv_xchange orders -net <net> -addr <wallet_addr>
 */
struct SrvXchangeOrderItem : public DapGenericItem
{
    QString hash;           // order_hash
    QString date;           // formatted ts_created
    QString fullDate;       // full date string from ts_created
    qint64 timestamp = 0;   // ts_created as unix timestamp
    QString status;         // OPENED, CLOSED
    QString proposedAmount; // proposed_coins - initial amount
    QString remainingAmount; // amount_coins - remaining
    double filledPct = 0.0; // filled_percent
    QString tokenBuy;       // token_buy
    QString tokenSell;      // token_sell
    QString rate;           // rate
    QString network;        // net
    QString ownerAddr;      // owner_addr
    
    // Compatible fields for QML delegate (aliases)
    QString baseToken;      // = tokenSell (what seller offers)
    QString quoteToken;     // = tokenBuy (what seller wants)
    QString amount;         // = remainingAmount
    QString side;           // Always "ASK" for xchange orders (seller side)
    QString price;          // = rate
    
    // Pending order status: none, removing, migrating
    QString pendingStatus;  // Status for orders in transaction queue
    QString queueHash;      // Queue hash for tracking pending transactions
    bool isPending = false; // True if order is in pending state

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("hash", &SrvXchangeOrderItem::hash),
            std::make_pair("date", &SrvXchangeOrderItem::date),
            std::make_pair("fullDate", &SrvXchangeOrderItem::fullDate),
            std::make_pair("timestamp", &SrvXchangeOrderItem::timestamp),
            std::make_pair("status", &SrvXchangeOrderItem::status),
            std::make_pair("proposedAmount", &SrvXchangeOrderItem::proposedAmount),
            std::make_pair("remainingAmount", &SrvXchangeOrderItem::remainingAmount),
            std::make_pair("filledPct", &SrvXchangeOrderItem::filledPct),
            std::make_pair("tokenBuy", &SrvXchangeOrderItem::tokenBuy),
            std::make_pair("tokenSell", &SrvXchangeOrderItem::tokenSell),
            std::make_pair("rate", &SrvXchangeOrderItem::rate),
            std::make_pair("network", &SrvXchangeOrderItem::network),
            std::make_pair("ownerAddr", &SrvXchangeOrderItem::ownerAddr),
            std::make_pair("baseToken", &SrvXchangeOrderItem::baseToken),
            std::make_pair("quoteToken", &SrvXchangeOrderItem::quoteToken),
            std::make_pair("amount", &SrvXchangeOrderItem::amount),
            std::make_pair("side", &SrvXchangeOrderItem::side),
            std::make_pair("price", &SrvXchangeOrderItem::price),
            std::make_pair("pendingStatus", &SrvXchangeOrderItem::pendingStatus),
            std::make_pair("queueHash", &SrvXchangeOrderItem::queueHash),
            std::make_pair("isPending", &SrvXchangeOrderItem::isPending)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const override
    {
        return ::getFieldValue(*this, fieldName);
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value) override
    {
        return ::setFieldValue(*const_cast<SrvXchangeOrderItem*>(this), fieldName, value);
    }

    size_t getFieldCount() const override
    {
        return std::tuple_size_v<decltype(fields())>;
    }

    bool operator==(const SrvXchangeOrderItem& other) const
    {
        return hash == other.hash && network == other.network;
    }

    bool operator==(const DapGenericItem& other) const override
    {
        const auto* o = dynamic_cast<const SrvXchangeOrderItem*>(&other);
        return o && *this == *o;
    }

    size_t hashCode() const override
    {
        return qHash(this->hash) ^ qHash(network);
    }
};

Q_DECLARE_METATYPE(SrvXchangeOrderItem)

#endif // SRVXCHANGEORDERITEM_H


