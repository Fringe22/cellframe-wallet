#ifndef DAPCONSOLEHISTORYITEM_H
#define DAPCONSOLEHISTORYITEM_H

#include <QString>
#include <QVariant>
#include <QMetaType>
#include <tuple>

struct DapConsoleHistoryItem
{
    QString query;
    QString datetime;

    static constexpr auto fields()
    {
        return std::make_tuple(
            std::make_pair("query", &DapConsoleHistoryItem::query),
            std::make_pair("datetime", &DapConsoleHistoryItem::datetime)
        );
    }

    QVariant getFieldValue(const QString& fieldName) const
    {
        if (fieldName == "query") return query;
        if (fieldName == "datetime") return datetime;
        return QVariant();
    }

    bool setFieldValue(const QString& fieldName, const QVariant& value)
    {
        if (fieldName == "query") { query = value.toString(); return true; }
        if (fieldName == "datetime") { datetime = value.toString(); return true; }
        return false;
    }

    bool operator==(const DapConsoleHistoryItem& other) const
    {
        return query == other.query && datetime == other.datetime;
    }
};

Q_DECLARE_METATYPE(DapConsoleHistoryItem)

#endif // DAPCONSOLEHISTORYITEM_H


