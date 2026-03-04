#include <QtTest/QtTest>
#include <QJsonObject>
#include <QJsonDocument>

#include "DapNotificationEntry.h"

/**
 * @brief Unit tests for DapNotificationEntry
 *
 * Tests cover:
 * - Default construction
 * - JSON serialization (toJson)
 * - JSON deserialization (fromJson)
 * - Round-trip consistency
 * - Metadata handling
 * - Edge cases (empty fields, missing fields, wrong types)
 */
class DapNotificationEntryUnit : public QObject
{
    Q_OBJECT

private:
    DapNotificationEntry createTestEntry(
        const QString &id = "test-id-123",
        const QString &title = "Test Title",
        const QString &message = "Test Message",
        int type = 0,
        qint64 timestamp = 1700000000000LL,
        int displayDurationMs = 3000)
    {
        DapNotificationEntry e;
        e.id = id;
        e.title = title;
        e.message = message;
        e.type = type;
        e.timestamp = timestamp;
        e.displayDurationMs = displayDurationMs;
        return e;
    }

private slots:

    // ==================== Default Construction ====================

    void test_defaultConstruction()
    {
        DapNotificationEntry e;

        QVERIFY(e.id.isEmpty());
        QVERIFY(e.title.isEmpty());
        QVERIFY(e.message.isEmpty());
        QCOMPARE(e.type, 0);
        QCOMPARE(e.timestamp, 0LL);
        QCOMPARE(e.displayDurationMs, 0);
        QVERIFY(e.metadata.isEmpty());
    }

    // ==================== toJson Tests ====================

    void test_toJson_allFields()
    {
        DapNotificationEntry e = createTestEntry();

        QJsonObject json = e.toJson();

        QCOMPARE(json["id"].toString(), QString("test-id-123"));
        QCOMPARE(json["title"].toString(), QString("Test Title"));
        QCOMPARE(json["message"].toString(), QString("Test Message"));
        QCOMPARE(json["type"].toInt(), 0);
        QCOMPARE(static_cast<qint64>(json["timestamp"].toDouble()), 1700000000000LL);
    }

    void test_toJson_emptyFields()
    {
        DapNotificationEntry e;

        QJsonObject json = e.toJson();

        QCOMPARE(json["id"].toString(), QString());
        QCOMPARE(json["title"].toString(), QString());
        QCOMPARE(json["message"].toString(), QString());
        QCOMPARE(json["type"].toInt(), 0);
        QVERIFY(!json.contains("metadata"));
    }

    void test_toJson_withMetadata()
    {
        DapNotificationEntry e = createTestEntry();
        e.metadata["txHash"] = "0xabc123";
        e.metadata["network"] = "Backbone";

        QJsonObject json = e.toJson();

        QVERIFY(json.contains("metadata"));
        QJsonObject meta = json["metadata"].toObject();
        QCOMPARE(meta["txHash"].toString(), QString("0xabc123"));
        QCOMPARE(meta["network"].toString(), QString("Backbone"));
    }

    void test_toJson_withoutMetadata()
    {
        DapNotificationEntry e = createTestEntry();

        QJsonObject json = e.toJson();

        QVERIFY(!json.contains("metadata"));
    }

    void test_toJson_allTypes()
    {
        for (int type = 0; type <= 2; ++type)
        {
            DapNotificationEntry e = createTestEntry();
            e.type = type;

            QJsonObject json = e.toJson();

            QCOMPARE(json["type"].toInt(), type);
        }
    }

    // ==================== fromJson Tests ====================

    void test_fromJson_allFields()
    {
        QJsonObject json;
        json["id"] = "parsed-id";
        json["title"] = "Parsed Title";
        json["message"] = "Parsed Message";
        json["type"] = 1;
        json["timestamp"] = 1700000000000.0;

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        QCOMPARE(e.id, QString("parsed-id"));
        QCOMPARE(e.title, QString("Parsed Title"));
        QCOMPARE(e.message, QString("Parsed Message"));
        QCOMPARE(e.type, 1);
        QCOMPARE(e.timestamp, 1700000000000LL);
    }

    void test_fromJson_emptyJson()
    {
        QJsonObject json;

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        QVERIFY(e.id.isEmpty());
        QVERIFY(e.title.isEmpty());
        QVERIFY(e.message.isEmpty());
        QCOMPARE(e.type, 0);
        QCOMPARE(e.timestamp, 0LL);
    }

    void test_fromJson_partialFields()
    {
        QJsonObject json;
        json["id"] = "partial-id";
        json["message"] = "Only message";

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        QCOMPARE(e.id, QString("partial-id"));
        QVERIFY(e.title.isEmpty());
        QCOMPARE(e.message, QString("Only message"));
        QCOMPARE(e.type, 0);
    }

    void test_fromJson_withMetadata()
    {
        QJsonObject meta;
        meta["key1"] = "value1";
        meta["key2"] = 42;

        QJsonObject json;
        json["id"] = "meta-id";
        json["message"] = "With metadata";
        json["type"] = 0;
        json["timestamp"] = 0.0;
        json["metadata"] = meta;

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        QCOMPARE(e.metadata.size(), 2);
        QCOMPARE(e.metadata["key1"].toString(), QString("value1"));
        QCOMPARE(e.metadata["key2"].toInt(), 42);
    }

    void test_fromJson_extraFields_ignored()
    {
        QJsonObject json;
        json["id"] = "extra-id";
        json["title"] = "Title";
        json["message"] = "Message";
        json["type"] = 0;
        json["timestamp"] = 0.0;
        json["unknown_field"] = "should be ignored";
        json["another_field"] = 999;

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        QCOMPARE(e.id, QString("extra-id"));
        QCOMPARE(e.title, QString("Title"));
    }

    // ==================== Round-trip Tests ====================

    void test_roundTrip_basic()
    {
        DapNotificationEntry original = createTestEntry("round-trip-id", "RT Title", "RT Message", 2, 1234567890000LL);

        QJsonObject json = original.toJson();
        DapNotificationEntry restored = DapNotificationEntry::fromJson(json);

        QCOMPARE(restored.id, original.id);
        QCOMPARE(restored.title, original.title);
        QCOMPARE(restored.message, original.message);
        QCOMPARE(restored.type, original.type);
        QCOMPARE(restored.timestamp, original.timestamp);
    }

    void test_roundTrip_withMetadata()
    {
        DapNotificationEntry original = createTestEntry();
        original.metadata["txHash"] = "0xdeadbeef";
        original.metadata["amount"] = 42.5;

        QJsonObject json = original.toJson();
        DapNotificationEntry restored = DapNotificationEntry::fromJson(json);

        QCOMPARE(restored.metadata["txHash"].toString(), QString("0xdeadbeef"));
        QCOMPARE(restored.metadata["amount"].toDouble(), 42.5);
    }

    void test_roundTrip_allTypes()
    {
        for (int type = 0; type <= 2; ++type)
        {
            DapNotificationEntry original = createTestEntry();
            original.type = type;

            QJsonObject json = original.toJson();
            DapNotificationEntry restored = DapNotificationEntry::fromJson(json);

            QCOMPARE(restored.type, type);
        }
    }

    // ==================== Edge Cases ====================

    void test_unicodeContent()
    {
        DapNotificationEntry e;
        e.id = "unicode-id";
        e.title = QString::fromUtf8("Уведомление");
        e.message = QString::fromUtf8("Транзакция выполнена 成功");
        e.type = 0;
        e.timestamp = 1700000000000LL;

        QJsonObject json = e.toJson();
        DapNotificationEntry restored = DapNotificationEntry::fromJson(json);

        QCOMPARE(restored.title, e.title);
        QCOMPARE(restored.message, e.message);
    }

    void test_veryLongMessage()
    {
        DapNotificationEntry e;
        e.id = "long-msg-id";
        e.message = QString(10000, QChar('x'));
        e.type = 0;
        e.timestamp = 0;

        QJsonObject json = e.toJson();
        DapNotificationEntry restored = DapNotificationEntry::fromJson(json);

        QCOMPARE(restored.message.length(), 10000);
    }

    void test_specialCharacters()
    {
        DapNotificationEntry e;
        e.id = "special-id";
        e.title = "Title with \"quotes\" and \\backslashes\\";
        e.message = "Message with\nnewlines\tand\ttabs";
        e.type = 0;
        e.timestamp = 0;

        QJsonObject json = e.toJson();
        DapNotificationEntry restored = DapNotificationEntry::fromJson(json);

        QCOMPARE(restored.title, e.title);
        QCOMPARE(restored.message, e.message);
    }

    void test_largeTimestamp()
    {
        DapNotificationEntry e;
        e.id = "ts-id";
        e.timestamp = 9999999999999LL;

        QJsonObject json = e.toJson();
        DapNotificationEntry restored = DapNotificationEntry::fromJson(json);

        QCOMPARE(restored.timestamp, 9999999999999LL);
    }

    void test_negativeType()
    {
        QJsonObject json;
        json["id"] = "neg-type";
        json["type"] = -1;

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        QCOMPARE(e.type, -1);
    }
};

QTEST_APPLESS_MAIN(DapNotificationEntryUnit)
#include "DapNotificationEntry_unit_test.moc"
