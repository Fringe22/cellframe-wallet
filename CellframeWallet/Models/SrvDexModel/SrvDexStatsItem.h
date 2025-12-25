#ifndef SRVDEXSTATSITEM_H
#define SRVDEXSTATSITEM_H

#include "generic/DapGenericItem.h"
#include <QString>
#include <QMetaType>
#include <tuple>

/**
 * @brief SrvDex market statistics item structure
 */
struct SrvDexStatsItem : public DapGenericItem
{
    QString currentPrice;
    QString priceChange;
    QString vwap;
    QString spot;
    QString volumeBase;
    QString volumeQuote;
    qint64 tradesCount = 0;
    QString spread;
    QString bestAsk;
    QString bestBid;
    QString midPrice;
    QString tvl;
    QString tvlToken;
    qint64 asksCount = 0;
    qint64 bidsCount = 0;
    qint64 totalOrders = 0;

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("currentPrice", &SrvDexStatsItem::currentPrice),
            std::make_pair("priceChange", &SrvDexStatsItem::priceChange),
            std::make_pair("vwap", &SrvDexStatsItem::vwap),
            std::make_pair("spot", &SrvDexStatsItem::spot),
            std::make_pair("volumeBase", &SrvDexStatsItem::volumeBase),
            std::make_pair("volumeQuote", &SrvDexStatsItem::volumeQuote),
            std::make_pair("tradesCount", &SrvDexStatsItem::tradesCount),
            std::make_pair("spread", &SrvDexStatsItem::spread),
            std::make_pair("bestAsk", &SrvDexStatsItem::bestAsk),
            std::make_pair("bestBid", &SrvDexStatsItem::bestBid),
            std::make_pair("midPrice", &SrvDexStatsItem::midPrice),
            std::make_pair("tvl", &SrvDexStatsItem::tvl),
            std::make_pair("tvlToken", &SrvDexStatsItem::tvlToken),
            std::make_pair("asksCount", &SrvDexStatsItem::asksCount),
            std::make_pair("bidsCount", &SrvDexStatsItem::bidsCount),
            std::make_pair("totalOrders", &SrvDexStatsItem::totalOrders)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const override
    {
        return ::getFieldValue(*this, fieldName);
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value) override
    {
        return ::setFieldValue(*const_cast<SrvDexStatsItem*>(this), fieldName, value);
    }

    size_t getFieldCount() const override
    {
        return std::tuple_size_v<decltype(fields())>;
    }

    bool operator==(const SrvDexStatsItem& other) const
    {
        return currentPrice == other.currentPrice;
    }

    bool operator==(const DapGenericItem& other) const override
    {
        const auto* o = dynamic_cast<const SrvDexStatsItem*>(&other);
        return o && *this == *o;
    }

    size_t hashCode() const override
    {
        return qHash(currentPrice);
    }
};

Q_DECLARE_METATYPE(SrvDexStatsItem)

/**
 * @brief SrvDex slippage calculation result structure
 */
struct SrvDexSlippageResult : public DapGenericItem
{
    QString effectivePrice;
    QString bestPrice;
    QString slippage;
    QString slippagePct;
    QString priceImpact;
    QString receive;
    QString spend;
    qint64 levelsUsed = 0;
    bool totallyFilled = false;
    bool hasLiquidity = false;
    QString side;
    QString pair;

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("effectivePrice", &SrvDexSlippageResult::effectivePrice),
            std::make_pair("bestPrice", &SrvDexSlippageResult::bestPrice),
            std::make_pair("slippage", &SrvDexSlippageResult::slippage),
            std::make_pair("slippagePct", &SrvDexSlippageResult::slippagePct),
            std::make_pair("priceImpact", &SrvDexSlippageResult::priceImpact),
            std::make_pair("receive", &SrvDexSlippageResult::receive),
            std::make_pair("spend", &SrvDexSlippageResult::spend),
            std::make_pair("levelsUsed", &SrvDexSlippageResult::levelsUsed),
            std::make_pair("totallyFilled", &SrvDexSlippageResult::totallyFilled),
            std::make_pair("hasLiquidity", &SrvDexSlippageResult::hasLiquidity),
            std::make_pair("side", &SrvDexSlippageResult::side),
            std::make_pair("pair", &SrvDexSlippageResult::pair)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const override
    {
        return ::getFieldValue(*this, fieldName);
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value) override
    {
        return ::setFieldValue(*const_cast<SrvDexSlippageResult*>(this), fieldName, value);
    }

    size_t getFieldCount() const override
    {
        return std::tuple_size_v<decltype(fields())>;
    }

    bool operator==(const SrvDexSlippageResult& other) const
    {
        return effectivePrice == other.effectivePrice && spend == other.spend;
    }

    bool operator==(const DapGenericItem& other) const override
    {
        const auto* o = dynamic_cast<const SrvDexSlippageResult*>(&other);
        return o && *this == *o;
    }

    size_t hashCode() const override
    {
        return qHash(effectivePrice) ^ qHash(spend);
    }
};

Q_DECLARE_METATYPE(SrvDexSlippageResult)

#endif // SRVDEXSTATSITEM_H











