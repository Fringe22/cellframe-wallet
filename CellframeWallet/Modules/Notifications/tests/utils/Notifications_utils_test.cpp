#include <QtTest/QtTest>
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonDocument>

#include "DapNotificationEntry.h"
#include "DapNotificationHistoryModel.h"

/**
 * @brief Utility / helper tests for Notifications module
 *
 * Tests cover:
 * - DapNotificationEntry utility methods
 * - JSON batch operations
 * - Model role enumeration
 * - Type string mapping
 * - Timestamp formatting helpers
 */
class NotificationsUtils : public QObject
{
    Q_OBJECT

private:
    DapNotificationHistoryModel *m_model = nullptr;

private slots:
    void init()
    {
        m_model = new DapNotificationHistoryModel();
    }

    void cleanup()
    {
        delete m_model;
        m_model = nullptr;
    }

    // ==================== Entry JSON Batch Operations ====================

    void test_batchSerialize()
    {
        QVector<DapNotificationEntry> entries;
        for (int i = 0; i < 50; ++i)
        {
            DapNotificationEntry e;
            e.id = QString("batch-%1").arg(i);
            e.message = QString("Batch message %1").arg(i);
            e.type = i % 3;
            e.timestamp = 1700000000000LL + i;
            entries.append(e);
        }

        QJsonArray arr;
        for (const auto &e : entries)
            arr.append(e.toJson());

        QCOMPARE(arr.size(), 50);

        // Verify round-trip
        for (int i = 0; i < arr.size(); ++i)
        {
            DapNotificationEntry restored = DapNotificationEntry::fromJson(arr.at(i).toObject());
            QCOMPARE(restored.id, entries.at(i).id);
            QCOMPARE(restored.message, entries.at(i).message);
        }
    }

    void test_batchDeserialize()
    {
        QJsonArray arr;
        for (int i = 0; i < 30; ++i)
        {
            QJsonObject obj;
            obj["id"] = QString("deser-%1").arg(i);
            obj["title"] = QString("Title %1").arg(i);
            obj["message"] = QString("Message %1").arg(i);
            obj["type"] = i % 3;
            obj["timestamp"] = static_cast<double>(1700000000000LL + i * 1000);
            arr.append(obj);
        }

        QVector<DapNotificationEntry> entries;
        for (const auto &val : arr)
            entries.append(DapNotificationEntry::fromJson(val.toObject()));

        QCOMPARE(entries.size(), 30);
        QCOMPARE(entries.first().id, QString("deser-0"));
        QCOMPARE(entries.last().id, QString("deser-29"));
    }

    // ==================== Model Role Enumeration ====================

    void test_roleNames_complete()
    {
        auto roles = m_model->roleNames();

        QStringList expectedRoles = {"id", "title", "message", "type",
                                     "typeString", "timestamp", "timeString", "dateString"};

        for (const auto &roleName : expectedRoles)
        {
            bool found = false;
            for (auto it = roles.constBegin(); it != roles.constEnd(); ++it)
            {
                if (it.value() == roleName.toUtf8())
                {
                    found = true;
                    break;
                }
            }
            QVERIFY2(found, qPrintable(QString("Missing role: %1").arg(roleName)));
        }
    }

    void test_roleNames_uniqueKeys()
    {
        auto roles = m_model->roleNames();

        QSet<int> keys;
        for (auto it = roles.constBegin(); it != roles.constEnd(); ++it)
        {
            QVERIFY2(!keys.contains(it.key()),
                     qPrintable(QString("Duplicate role key: %1").arg(it.key())));
            keys.insert(it.key());
        }
    }

    void test_roleNames_uniqueValues()
    {
        auto roles = m_model->roleNames();

        QSet<QByteArray> values;
        for (auto it = roles.constBegin(); it != roles.constEnd(); ++it)
        {
            QVERIFY2(!values.contains(it.value()),
                     qPrintable(QString("Duplicate role name: %1").arg(QString(it.value()))));
            values.insert(it.value());
        }
    }

    // ==================== Type String Mapping ====================

    void test_typeString_info()
    {
        DapNotificationEntry e;
        e.id = "type-info";
        e.type = 0;
        e.timestamp = 1700000000000LL;
        m_model->addEntry(e);

        QModelIndex idx = m_model->index(0);
        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Info"));
    }

    void test_typeString_error()
    {
        DapNotificationEntry e;
        e.id = "type-error";
        e.type = 1;
        e.timestamp = 1700000000000LL;
        m_model->addEntry(e);

        QModelIndex idx = m_model->index(0);
        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Error"));
    }

    void test_typeString_warning()
    {
        DapNotificationEntry e;
        e.id = "type-warning";
        e.type = 2;
        e.timestamp = 1700000000000LL;
        m_model->addEntry(e);

        QModelIndex idx = m_model->index(0);
        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Warning"));
    }

    void test_typeString_unknown()
    {
        DapNotificationEntry e;
        e.id = "type-unknown";
        e.type = 99;
        e.timestamp = 1700000000000LL;
        m_model->addEntry(e);

        QModelIndex idx = m_model->index(0);
        // Unknown type should default to "Info"
        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Info"));
    }

    // ==================== Timestamp Formatting ====================

    void test_timeString_format()
    {
        DapNotificationEntry e;
        e.id = "time-fmt";
        e.timestamp = 1700000000000LL;  // 2023-11-14 22:13:20 UTC
        m_model->addEntry(e);

        QModelIndex idx = m_model->index(0);
        QString timeStr = m_model->data(idx, DapNotificationHistoryModel::TimeStringRole).toString();

        // Should be HH:mm format
        QVERIFY(timeStr.length() == 5);
        QCOMPARE(timeStr.at(2), QChar(':'));
    }

    void test_dateString_format()
    {
        DapNotificationEntry e;
        e.id = "date-fmt";
        e.timestamp = 1700000000000LL;
        m_model->addEntry(e);

        QModelIndex idx = m_model->index(0);
        QString dateStr = m_model->data(idx, DapNotificationHistoryModel::DateStringRole).toString();

        // dd MMM yyyy — should contain year 2023
        QVERIFY(!dateStr.isEmpty());
        QVERIFY(dateStr.contains("2023"));
    }

    void test_timestampRole_rawValue()
    {
        DapNotificationEntry e;
        e.id = "ts-raw";
        e.timestamp = 1700000000000LL;
        m_model->addEntry(e);

        QModelIndex idx = m_model->index(0);
        qint64 ts = m_model->data(idx, DapNotificationHistoryModel::TimestampRole).toLongLong();

        QCOMPARE(ts, 1700000000000LL);
    }

    // ==================== JSON Document Format ====================

    void test_jsonDocument_format()
    {
        QVector<DapNotificationEntry> entries;
        for (int i = 0; i < 5; ++i)
        {
            DapNotificationEntry e;
            e.id = QString("doc-%1").arg(i);
            e.title = QString("Title %1").arg(i);
            e.message = QString("Message %1").arg(i);
            e.type = i % 3;
            e.timestamp = 1700000000000LL + i;
            entries.append(e);
        }

        QJsonArray arr;
        for (const auto &e : entries)
            arr.append(e.toJson());

        QJsonObject root;
        root["version"] = 1;
        root["notifications"] = arr;

        QJsonDocument doc(root);
        QByteArray json = doc.toJson(QJsonDocument::Compact);

        // Re-parse
        QJsonDocument reparsed = QJsonDocument::fromJson(json);
        QVERIFY(reparsed.isObject());
        QCOMPARE(reparsed.object()["version"].toInt(), 1);
        QCOMPARE(reparsed.object()["notifications"].toArray().size(), 5);
    }

    // ==================== Model Count Consistency ====================

    void test_count_matchesRowCount()
    {
        for (int i = 0; i < 20; ++i)
        {
            DapNotificationEntry e;
            e.id = QString::number(i);
            e.timestamp = 0;
            m_model->addEntry(e);

            QCOMPARE(m_model->count(), m_model->rowCount());
        }
    }

    void test_count_afterClear()
    {
        for (int i = 0; i < 10; ++i)
        {
            DapNotificationEntry e;
            e.id = QString::number(i);
            m_model->addEntry(e);
        }

        m_model->clear();

        QCOMPARE(m_model->count(), 0);
        QCOMPARE(m_model->rowCount(), 0);
    }
};

QTEST_APPLESS_MAIN(NotificationsUtils)
#include "Notifications_utils_test.moc"
