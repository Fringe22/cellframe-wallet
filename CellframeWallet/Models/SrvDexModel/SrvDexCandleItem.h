#ifndef SRVDEXCANDLEITEM_H
#define SRVDEXCANDLEITEM_H

#include "generic/DapGenericItem.h"
#include <QString>
#include <QMetaType>
#include <tuple>

/**
 * @brief SrvDex candle item structure for candlestick charts
 */
struct SrvDexCandleItem : public DapGenericItem
{
    qint64 time = 0;
    double open = 0.0;
    double close = 0.0;
    double high = 0.0;
    double low = 0.0;
    double volume = 0.0;
    bool isGreen = true;
    qint64 firstTradeTs = 0;   // For determining open price
    qint64 lastTradeTs = 0;    // For determining close price
    QString firstTxHash;       // For determinism when timestamps equal
    QString lastTxHash;        // For determinism when timestamps equal

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("time", &SrvDexCandleItem::time),
            std::make_pair("open", &SrvDexCandleItem::open),
            std::make_pair("close", &SrvDexCandleItem::close),
            std::make_pair("high", &SrvDexCandleItem::high),
            std::make_pair("low", &SrvDexCandleItem::low),
            std::make_pair("volume", &SrvDexCandleItem::volume),
            std::make_pair("isGreen", &SrvDexCandleItem::isGreen),
            std::make_pair("firstTradeTs", &SrvDexCandleItem::firstTradeTs),
            std::make_pair("lastTradeTs", &SrvDexCandleItem::lastTradeTs),
            std::make_pair("firstTxHash", &SrvDexCandleItem::firstTxHash),
            std::make_pair("lastTxHash", &SrvDexCandleItem::lastTxHash)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const override
    {
        return ::getFieldValue(*this, fieldName);
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value) override
    {
        return ::setFieldValue(*const_cast<SrvDexCandleItem*>(this), fieldName, value);
    }

    size_t getFieldCount() const override
    {
        return std::tuple_size_v<decltype(fields())>;
    }

    bool operator==(const SrvDexCandleItem& other) const
    {
        return time == other.time;
    }

    bool operator==(const DapGenericItem& other) const override
    {
        const auto* o = dynamic_cast<const SrvDexCandleItem*>(&other);
        return o && *this == *o;
    }

    size_t hashCode() const override
    {
        return qHash(time);
    }
};

Q_DECLARE_METATYPE(SrvDexCandleItem)

/**
 * @brief SrvDex price point for line charts
 */
struct SrvDexPriceItem : public DapGenericItem
{
    qint64 time = 0;
    double price = 0.0;
    QString priceText;

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("time", &SrvDexPriceItem::time),
            std::make_pair("price", &SrvDexPriceItem::price),
            std::make_pair("priceText", &SrvDexPriceItem::priceText)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const override
    {
        return ::getFieldValue(*this, fieldName);
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value) override
    {
        return ::setFieldValue(*const_cast<SrvDexPriceItem*>(this), fieldName, value);
    }

    size_t getFieldCount() const override
    {
        return std::tuple_size_v<decltype(fields())>;
    }

    bool operator==(const SrvDexPriceItem& other) const
    {
        return time == other.time;
    }

    bool operator==(const DapGenericItem& other) const override
    {
        const auto* o = dynamic_cast<const SrvDexPriceItem*>(&other);
        return o && *this == *o;
    }

    size_t hashCode() const override
    {
        return qHash(time);
    }
};

Q_DECLARE_METATYPE(SrvDexPriceItem)

#endif // SRVDEXCANDLEITEM_H











