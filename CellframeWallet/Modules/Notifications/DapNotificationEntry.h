#ifndef DAPNOTIFICATIONENTRY_H
#define DAPNOTIFICATIONENTRY_H

#include <QString>
#include <QJsonObject>
#include <QUuid>
#include <QDateTime>
#include <QVariantMap>

/**
 * @brief Notification data structure
 *
 * Holds all data for a single notification entry:
 * id, title, message, type, timestamp, display duration, metadata.
 */
struct DapNotificationEntry
{
    QString id;
    QString title;
    QString message;
    int type = 0;               // 0=Info, 1=Error, 2=Warning
    qint64 timestamp = 0;
    int displayDurationMs = 0;  // 0 means "use default"
    QVariantMap metadata;

    QJsonObject toJson() const
    {
        QJsonObject obj;
        obj["id"]        = id;
        obj["title"]     = title;
        obj["message"]   = message;
        obj["type"]      = type;
        obj["timestamp"] = timestamp;
        if (!metadata.isEmpty())
            obj["metadata"] = QJsonObject::fromVariantMap(metadata);
        return obj;
    }

    static DapNotificationEntry fromJson(const QJsonObject &obj)
    {
        DapNotificationEntry e;
        e.id        = obj.value("id").toString();
        e.title     = obj.value("title").toString();
        e.message   = obj.value("message").toString();
        e.type      = obj.value("type").toInt(0);
        e.timestamp = static_cast<qint64>(obj.value("timestamp").toDouble(0));
        if (obj.contains("metadata"))
            e.metadata = obj.value("metadata").toObject().toVariantMap();
        return e;
    }
};

#endif // DAPNOTIFICATIONENTRY_H
