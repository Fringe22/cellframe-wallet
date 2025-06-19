#ifndef HISTORYITEMSTRUCT_H
#define HISTORYITEMSTRUCT_H

#include <QString>
#include <QMetaType>
#include <tuple>

// History item structure with field metadata
struct HistoryItem
{
    QString tx_status;
    QString tx_hash;
    QString atom;
    QString network;
    QString wallet_name;
    QString date;
    qint64  date_to_secs = 0;
    QString time;
    QString address;
    QString status;
    QString token;
    QString direction;
    QString value;
    QString m_value;
    QString m_token;
    QString m_direction;
    QString fee;
    QString fee_token;
    QString fee_net;
    QString fee_validator;
    QString queue_hash;
    QString x_value;
    QString x_token;
    QString x_direction;
    QString wallet_addr;

    // Default constructor
    HistoryItem() = default;
    
    // Constructor from original DapHistoryModel::Item
    HistoryItem(const QString& txStatus, const QString& txHash, const QString& network, 
                const QString& value, const QString& token = QString())
        : tx_status(txStatus)
        , tx_hash(txHash)
        , network(network)
        , value(value)
        , token(token)
    {
    }

    // Equality operator for indexOf functionality
    bool operator==(const HistoryItem& other) const
    {
        return tx_hash == other.tx_hash && 
               network == other.network &&
               date_to_secs == other.date_to_secs;
    }

    // Field metadata for template metaprogramming
    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("tx_status", &HistoryItem::tx_status),
            std::make_pair("tx_hash", &HistoryItem::tx_hash),
            std::make_pair("atom", &HistoryItem::atom),
            std::make_pair("network", &HistoryItem::network),
            std::make_pair("wallet_name", &HistoryItem::wallet_name),
            std::make_pair("date", &HistoryItem::date),
            std::make_pair("date_to_secs", &HistoryItem::date_to_secs),
            std::make_pair("time", &HistoryItem::time),
            std::make_pair("address", &HistoryItem::address),
            std::make_pair("status", &HistoryItem::status),
            std::make_pair("token", &HistoryItem::token),
            std::make_pair("direction", &HistoryItem::direction),
            std::make_pair("value", &HistoryItem::value),
            std::make_pair("m_value", &HistoryItem::m_value),
            std::make_pair("m_token", &HistoryItem::m_token),
            std::make_pair("m_direction", &HistoryItem::m_direction),
            std::make_pair("fee", &HistoryItem::fee),
            std::make_pair("fee_token", &HistoryItem::fee_token),
            std::make_pair("fee_net", &HistoryItem::fee_net),
            std::make_pair("fee_validator", &HistoryItem::fee_validator),
            std::make_pair("queue_hash", &HistoryItem::queue_hash),
            std::make_pair("x_value", &HistoryItem::x_value),
            std::make_pair("x_token", &HistoryItem::x_token),
            std::make_pair("x_direction", &HistoryItem::x_direction),
            std::make_pair("wallet_addr", &HistoryItem::wallet_addr)
        );
    }

    // Helper template function to get field value by name
    template<typename T>
    static QVariant getFieldValue(const T& item, const QString& fieldName)
    {
        constexpr auto fieldTuple = T::fields();
        return getFieldValueImpl(item, fieldName, fieldTuple, 
                                std::make_index_sequence<std::tuple_size_v<decltype(fieldTuple)>>{});
    }

    // Helper template function to set field value by name
    template<typename T>
    static bool setFieldValue(T& item, const QString& fieldName, const QVariant& value)
    {
        constexpr auto fieldTuple = T::fields();
        return setFieldValueImpl(item, fieldName, value, fieldTuple,
                                std::make_index_sequence<std::tuple_size_v<decltype(fieldTuple)>>{});
    }

private:
    // Implementation helpers for field access
    template<typename T, size_t... I>
    static QVariant getFieldValueImpl(const T& item, const QString& fieldName, 
                                     const auto& fieldTuple, std::index_sequence<I...>)
    {
        QVariant result;
        ((std::get<I>(fieldTuple).first == fieldName ? 
          (result = QVariant::fromValue(item.*(std::get<I>(fieldTuple).second)), true) : false) || ...);
        return result;
    }

    template<typename T, size_t... I>
    static bool setFieldValueImpl(T& item, const QString& fieldName, const QVariant& value,
                                 const auto& fieldTuple, std::index_sequence<I...>)
    {
        bool found = false;
        ((std::get<I>(fieldTuple).first == fieldName ? 
          (setValue(item.*(std::get<I>(fieldTuple).second), value), found = true) : false) || ...);
        return found;
    }

    // Type-safe value setting
    static void setValue(QString& field, const QVariant& value)
    {
        field = value.toString();
    }

    static void setValue(qint64& field, const QVariant& value)
    {
        field = value.toLongLong();
    }

    static void setValue(bool& field, const QVariant& value)
    {
        field = value.toBool();
    }
};

// Register the type with Qt's meta-object system
Q_DECLARE_METATYPE(HistoryItem)

#endif // HISTORYITEMSTRUCT_H 