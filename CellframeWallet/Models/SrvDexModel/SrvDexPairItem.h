#ifndef SRVDEXPAIRITEM_H
#define SRVDEXPAIRITEM_H

#include "generic/DapGenericItem.h"
#include <QString>
#include <QMetaType>
#include <tuple>

/**
 * @brief SrvDex trading pair item structure for use with DapGenericModel
 */
struct SrvDexPairItem : public DapGenericItem
{
    QString baseToken;
    QString quoteToken;
    QString network;
    QString feeAmount;
    QString feeTicker;
    QString feeType;
    QString displayText;
    qint64 netIdBase = 0;
    qint64 netIdQuote = 0;

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("baseToken", &SrvDexPairItem::baseToken),
            std::make_pair("quoteToken", &SrvDexPairItem::quoteToken),
            std::make_pair("network", &SrvDexPairItem::network),
            std::make_pair("feeAmount", &SrvDexPairItem::feeAmount),
            std::make_pair("feeTicker", &SrvDexPairItem::feeTicker),
            std::make_pair("feeType", &SrvDexPairItem::feeType),
            std::make_pair("displayText", &SrvDexPairItem::displayText),
            std::make_pair("netIdBase", &SrvDexPairItem::netIdBase),
            std::make_pair("netIdQuote", &SrvDexPairItem::netIdQuote)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const override
    {
        return ::getFieldValue(*this, fieldName);
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value) override
    {
        return ::setFieldValue(*const_cast<SrvDexPairItem*>(this), fieldName, value);
    }

    size_t getFieldCount() const override
    {
        return std::tuple_size_v<decltype(fields())>;
    }

    bool operator==(const SrvDexPairItem& other) const
    {
        return baseToken == other.baseToken &&
               quoteToken == other.quoteToken &&
               network == other.network;
    }

    bool operator==(const DapGenericItem& other) const override
    {
        const auto* o = dynamic_cast<const SrvDexPairItem*>(&other);
        return o && *this == *o;
    }

    size_t hashCode() const override
    {
        return qHash(baseToken) ^ qHash(quoteToken) ^ qHash(network);
    }
};

Q_DECLARE_METATYPE(SrvDexPairItem)

#endif // SRVDEXPAIRITEM_H











