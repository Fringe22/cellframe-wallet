#include <QtTest/QtTest>
#include <QTemporaryDir>
#include <QJsonObject>
#include <QJsonDocument>
#include <QFile>

#include "DapNotificationController.h"
#include "DapNotificationHistoryModel.h"
#include "DapNotificationEntry.h"

/**
 * @brief Security tests for Notifications module
 *
 * Tests cover:
 * - Input validation (malformed data, injection attempts)
 * - Boundary conditions (empty strings, huge strings, special chars)
 * - JSON parsing robustness
 * - File system safety
 * - Unicode / RTL / emoji handling
 * - Data integrity under stress
 */
class NotificationsSecurity : public QObject
{
    Q_OBJECT

private:
    DapNotificationHistoryModel *m_model = nullptr;
    DapNotificationController *m_ctrl = nullptr;
    QTemporaryDir m_tempDir;

private slots:
    void init()
    {
        m_model = new DapNotificationHistoryModel();
        m_ctrl = DapNotificationController::instance();
        QVERIFY(m_tempDir.isValid());
        m_ctrl->initialize(m_tempDir.path());
        m_ctrl->setNotificationsEnabled(true);
        m_ctrl->clearAll();
        QCoreApplication::processEvents();
    }

    void cleanup()
    {
        delete m_model;
        m_model = nullptr;
        m_ctrl->clearAll();
        QCoreApplication::processEvents();
    }

    // ==================== Input Validation ====================

    void test_security_emptyMessage()
    {
        m_ctrl->notify("", 0, 0x4);
        QCoreApplication::processEvents();

        // Empty message should still be accepted (controller doesn't filter)
        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_security_emptyTitle()
    {
        m_ctrl->notifyWithTitle("", "Message only", 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_security_veryLongMessage()
    {
        QString longMsg(50000, QChar('A'));

        m_ctrl->notify(longMsg, 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_security_veryLongTitle()
    {
        QString longTitle(10000, QChar('T'));

        m_ctrl->notifyWithTitle(longTitle, "Message", 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    // ==================== Injection Prevention ====================

    void test_security_htmlInjection()
    {
        m_ctrl->notify("<script>alert('xss')</script>", 0, 0x4);
        QCoreApplication::processEvents();

        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());
        QModelIndex idx = model->index(0);
        QString stored = model->data(idx, DapNotificationHistoryModel::MessageRole).toString();

        // Should store as-is (no HTML interpretation)
        QCOMPARE(stored, QString("<script>alert('xss')</script>"));
    }

    void test_security_sqlInjection()
    {
        m_ctrl->notify("'; DROP TABLE notifications; --", 0, 0x4);
        QCoreApplication::processEvents();

        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());
        QModelIndex idx = model->index(0);
        QString stored = model->data(idx, DapNotificationHistoryModel::MessageRole).toString();

        QCOMPARE(stored, QString("'; DROP TABLE notifications; --"));
    }

    void test_security_jsonInjection()
    {
        m_ctrl->notify("\"},\"injected\":\"data", 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_security_pathTraversal()
    {
        m_ctrl->notifyWithTitle("../../etc/passwd", "../../../root/.ssh/id_rsa", 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    // ==================== JSON Parsing Robustness ====================

    void test_security_fromJson_emptyObject()
    {
        QJsonObject json;
        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        QVERIFY(e.id.isEmpty());
        QCOMPARE(e.type, 0);
        QCOMPARE(e.timestamp, 0LL);
    }

    void test_security_fromJson_wrongTypes()
    {
        QJsonObject json;
        json["id"] = 12345;  // Should be string
        json["type"] = "not_a_number";  // Should be int
        json["timestamp"] = "not_a_timestamp";

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        // Should handle gracefully without crash
        QVERIFY(true);
    }

    void test_security_fromJson_nestedObjects()
    {
        QJsonObject nested;
        nested["deep"] = "value";

        QJsonObject json;
        json["id"] = "nested-test";
        json["message"] = nested;  // Wrong type: object instead of string

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        // Should handle without crash
        QCOMPARE(e.id, QString("nested-test"));
    }

    void test_security_fromJson_nullValues()
    {
        QJsonObject json;
        json["id"] = QJsonValue::Null;
        json["title"] = QJsonValue::Null;
        json["message"] = QJsonValue::Null;

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        QVERIFY(e.id.isEmpty());
        QVERIFY(e.title.isEmpty());
        QVERIFY(e.message.isEmpty());
    }

    void test_security_fromJson_extremeTimestamp()
    {
        QJsonObject json;
        json["id"] = "extreme-ts";
        json["timestamp"] = 99999999999999.0;

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        QVERIFY(e.timestamp != 0);
    }

    void test_security_fromJson_negativeTimestamp()
    {
        QJsonObject json;
        json["id"] = "neg-ts";
        json["timestamp"] = -1000000.0;

        DapNotificationEntry e = DapNotificationEntry::fromJson(json);

        QCOMPARE(e.timestamp, -1000000LL);
    }

    // ==================== Boundary Conditions ====================

    void test_security_invalidType()
    {
        m_ctrl->notify("Invalid type", -1, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_security_largeType()
    {
        m_ctrl->notify("Large type", 9999, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_security_zeroTarget()
    {
        // Target = None (0x0) — should not deliver anywhere
        m_ctrl->notify("No target", 0, 0x0);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 0);
        QVERIFY(!m_ctrl->toastVisible());
    }

    void test_security_negativeDuration()
    {
        m_ctrl->notify("Negative duration", 0, 0x1, -1000);
        QCoreApplication::processEvents();

        // Should use default duration, not crash
        QVERIFY(true);
    }

    void test_security_zeroDuration()
    {
        m_ctrl->notify("Zero duration", 0, 0x1, 0);
        QCoreApplication::processEvents();

        // 0 means use default
        QVERIFY(m_ctrl->toastVisible());
    }

    // ==================== Unicode Security ====================

    void test_security_unicodeCyrillic()
    {
        m_ctrl->notifyWithTitle(
            QString::fromUtf8("Уведомление"),
            QString::fromUtf8("Транзакция выполнена успешно"),
            0, 0x4);
        QCoreApplication::processEvents();

        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());
        QModelIndex idx = model->index(0);

        QCOMPARE(model->data(idx, DapNotificationHistoryModel::TitleRole).toString(),
                 QString::fromUtf8("Уведомление"));
    }

    void test_security_unicodeChinese()
    {
        m_ctrl->notify(QString::fromUtf8("交易成功完成"), 0, 0x4);
        QCoreApplication::processEvents();

        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());
        QModelIndex idx = model->index(0);

        QCOMPARE(model->data(idx, DapNotificationHistoryModel::MessageRole).toString(),
                 QString::fromUtf8("交易成功完成"));
    }

    void test_security_emojiContent()
    {
        m_ctrl->notify(QString::fromUtf8("✅ Transaction complete 🎉💰"), 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_security_rtlContent()
    {
        m_ctrl->notify(QString::fromUtf8("معاملة ناجحة"), 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_security_mixedScripts()
    {
        m_ctrl->notify(
            QString::fromUtf8("TX: 100 CELL → Кошелёк_钱包_محفظة"),
            0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    // ==================== Special Characters ====================

    void test_security_newlinesInMessage()
    {
        m_ctrl->notify("Line1\nLine2\nLine3", 0, 0x4);
        QCoreApplication::processEvents();

        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());
        QModelIndex idx = model->index(0);
        QString msg = model->data(idx, DapNotificationHistoryModel::MessageRole).toString();

        QVERIFY(msg.contains("\n"));
    }

    void test_security_tabsInMessage()
    {
        m_ctrl->notify("Col1\tCol2\tCol3", 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_security_nullCharInMessage()
    {
        QString msgWithNull = QString("before") + QChar('\0') + QString("after");
        m_ctrl->notify(msgWithNull, 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    // ==================== Data Integrity ====================

    void test_security_entryDataPreserved()
    {
        DapNotificationEntry original;
        original.id = "integrity-test";
        original.title = "Original Title";
        original.message = "Original Message";
        original.type = 2;
        original.timestamp = 1700000000000LL;

        QJsonObject json = original.toJson();
        DapNotificationEntry restored = DapNotificationEntry::fromJson(json);

        QCOMPARE(restored.id, original.id);
        QCOMPARE(restored.title, original.title);
        QCOMPARE(restored.message, original.message);
        QCOMPARE(restored.type, original.type);
        QCOMPARE(restored.timestamp, original.timestamp);
    }

    void test_security_metadataPreserved()
    {
        DapNotificationEntry e;
        e.id = "meta-integrity";
        e.metadata["key"] = "value";
        e.metadata["number"] = 42;

        QJsonObject json = e.toJson();
        DapNotificationEntry restored = DapNotificationEntry::fromJson(json);

        QCOMPARE(restored.metadata["key"].toString(), QString("value"));
        QCOMPARE(restored.metadata["number"].toInt(), 42);
    }

    // ==================== Rapid Operations Safety ====================

    void test_security_rapidNotifications()
    {
        for (int i = 0; i < 200; ++i)
        {
            m_ctrl->notify(QString("Rapid %1").arg(i), i % 3, 0x4);
        }
        QCoreApplication::processEvents();

        // Should handle without crash, limited by maxEntries
        QVERIFY(m_ctrl->historyCount() <= 200);
    }

    void test_security_rapidModelOperations()
    {
        for (int i = 0; i < 100; ++i)
        {
            DapNotificationEntry e;
            e.id = QString::number(i);
            e.message = "Rapid";
            m_model->addEntry(e);
            if (i % 10 == 0)
                m_model->clear();
        }

        // Should not crash
        QVERIFY(true);
    }

    void test_security_rapidSettingsToggle()
    {
        for (int i = 0; i < 100; ++i)
        {
            m_ctrl->setNotificationsEnabled(i % 2 == 0);
            m_ctrl->setSystemNotificationsEnabled(i % 3 == 0);
        }

        // Should not crash
        QVERIFY(true);
        m_ctrl->setNotificationsEnabled(true);
        m_ctrl->setSystemNotificationsEnabled(true);
    }
};

QTEST_MAIN(NotificationsSecurity)
#include "Notifications_security_test.moc"
