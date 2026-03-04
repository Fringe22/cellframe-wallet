#include <QtTest/QtTest>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>

#include "DapNotificationController.h"
#include "DapNotificationHistoryModel.h"
#include "DapNotificationEntry.h"

/**
 * @brief Integration tests for Notifications module
 *
 * Tests cover:
 * - Controller + HistoryModel interaction
 * - Controller + persistence (JSON file) interaction
 * - Notification delivery to multiple targets
 * - Toast queue + history combined workflow
 * - Settings affecting delivery
 * - History persistence round-trip
 */
class NotificationsIntegration : public QObject
{
    Q_OBJECT

private:
    DapNotificationController *m_ctrl = nullptr;
    QTemporaryDir m_tempDir;

    QString notificationsFilePath() const
    {
        return m_tempDir.path() + QDir::separator() + "notifications.json";
    }

private slots:
    void init()
    {
        m_ctrl = DapNotificationController::instance();
        QVERIFY(m_tempDir.isValid());
        m_ctrl->initialize(m_tempDir.path());
        m_ctrl->setNotificationsEnabled(true);
        m_ctrl->setSystemNotificationsEnabled(true);
        m_ctrl->clearAll();
        QCoreApplication::processEvents();
    }

    void cleanup()
    {
        m_ctrl->clearAll();
        QCoreApplication::processEvents();
    }

    // ==================== Controller + HistoryModel ====================

    void test_notifyAddsToHistory()
    {
        // Target: History (0x4)
        m_ctrl->notify("Integration history test", 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);

        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());
        QVERIFY(model != nullptr);
        QCOMPARE(model->count(), 1);

        QModelIndex idx = model->index(0);
        QCOMPARE(model->data(idx, DapNotificationHistoryModel::MessageRole).toString(),
                 QString("Integration history test"));
    }

    void test_notifyWithTitle_appearsInHistory()
    {
        m_ctrl->notifyWithTitle("Int Title", "Int Message", 1, 0x4);
        QCoreApplication::processEvents();

        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());
        QModelIndex idx = model->index(0);

        QCOMPARE(model->data(idx, DapNotificationHistoryModel::TitleRole).toString(), QString("Int Title"));
        QCOMPARE(model->data(idx, DapNotificationHistoryModel::TypeRole).toInt(), 1);
        QCOMPARE(model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Error"));
    }

    void test_multipleNotifications_historyOrder()
    {
        m_ctrl->notify("First", 0, 0x4);
        m_ctrl->notify("Second", 0, 0x4);
        m_ctrl->notify("Third", 0, 0x4);
        QCoreApplication::processEvents();

        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());
        QCOMPARE(model->count(), 3);

        // Newest first (prepend)
        QCOMPARE(model->data(model->index(0), DapNotificationHistoryModel::MessageRole).toString(),
                 QString("Third"));
        QCOMPARE(model->data(model->index(2), DapNotificationHistoryModel::MessageRole).toString(),
                 QString("First"));
    }

    void test_clearHistory_clearsModel()
    {
        m_ctrl->notify("To be cleared", 0, 0x4);
        QCoreApplication::processEvents();
        QCOMPARE(m_ctrl->historyCount(), 1);

        m_ctrl->clearHistory();

        QCOMPARE(m_ctrl->historyCount(), 0);
        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());
        QCOMPARE(model->rowCount(), 0);
    }

    // ==================== Controller + Toast + History ====================

    void test_inAppAndHistory_bothDelivered()
    {
        // InApp | History = 0x5
        m_ctrl->notify("Both targets", 0, 0x5);
        QCoreApplication::processEvents();

        // Toast should be visible
        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->toastMessage(), QString("Both targets"));

        // History should have entry
        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_inAppOnly_noHistory()
    {
        m_ctrl->notify("InApp only", 0, 0x1);
        QCoreApplication::processEvents();

        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->historyCount(), 0);
    }

    void test_historyOnly_noToast()
    {
        m_ctrl->notify("History only", 0, 0x4);
        QCoreApplication::processEvents();

        QVERIFY(!m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    // ==================== Toast Queue Workflow ====================

    void test_toastQueue_sequential()
    {
        m_ctrl->notify("Toast 1", 0, 0x1, 5000);  // Long duration
        m_ctrl->notify("Toast 2", 0, 0x1, 5000);
        m_ctrl->notify("Toast 3", 0, 0x1, 5000);
        QCoreApplication::processEvents();

        // First toast should be visible
        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->toastMessage(), QString("Toast 1"));

        // Dismiss first, wait for gap (300ms) + buffer
        m_ctrl->dismissCurrent();
        QCoreApplication::processEvents();
        QTest::qWait(500);
        QCoreApplication::processEvents();

        // Second toast should now be visible
        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->toastMessage(), QString("Toast 2"));

        // Dismiss second, wait for gap + buffer
        m_ctrl->dismissCurrent();
        QCoreApplication::processEvents();
        QTest::qWait(500);
        QCoreApplication::processEvents();

        // Third toast
        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->toastMessage(), QString("Toast 3"));
    }

    void test_dismissAndShowNext()
    {
        m_ctrl->notify("First", 0, 0x1, 10000);  // Long duration
        m_ctrl->notify("Second", 0, 0x1, 10000);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->toastMessage(), QString("First"));

        m_ctrl->dismissCurrent();
        QCoreApplication::processEvents();
        QTest::qWait(400);  // Wait for 300ms gap
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->toastMessage(), QString("Second"));
    }

    // ==================== Settings Affecting Delivery ====================

    void test_disableNotifications_blocksAll()
    {
        m_ctrl->setNotificationsEnabled(false);

        QString id = m_ctrl->notify("Blocked", 0, 0x5);
        QCoreApplication::processEvents();

        QVERIFY(id.isEmpty());
        QVERIFY(!m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->historyCount(), 0);

        m_ctrl->setNotificationsEnabled(true);
    }

    void test_reenableNotifications_works()
    {
        m_ctrl->setNotificationsEnabled(false);
        m_ctrl->notify("Blocked", 0, 0x4);
        QCoreApplication::processEvents();
        QCOMPARE(m_ctrl->historyCount(), 0);

        m_ctrl->setNotificationsEnabled(true);
        m_ctrl->notify("Allowed", 0, 0x4);
        QCoreApplication::processEvents();
        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    // ==================== Persistence ====================

    void test_persistence_saveTriggered()
    {
        m_ctrl->notify("Persist me", 0, 0x4);
        QCoreApplication::processEvents();

        // Wait for debounce save (2 seconds + buffer)
        QTest::qWait(2500);
        QCoreApplication::processEvents();

        QFile file(notificationsFilePath());
        QVERIFY(file.exists());
    }

    void test_persistence_jsonFormat()
    {
        m_ctrl->notify("JSON test", 0, 0x4);
        QCoreApplication::processEvents();

        QTest::qWait(2500);
        QCoreApplication::processEvents();

        QFile file(notificationsFilePath());
        QVERIFY(file.open(QIODevice::ReadOnly));

        QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
        file.close();

        QVERIFY(doc.isObject());
        QJsonObject root = doc.object();
        QVERIFY(root.contains("version"));
        QVERIFY(root.contains("notifications"));
        QCOMPARE(root["version"].toInt(), 1);

        QJsonArray arr = root["notifications"].toArray();
        QCOMPARE(arr.size(), 1);

        QJsonObject entry = arr.first().toObject();
        QVERIFY(entry.contains("id"));
        QCOMPARE(entry["message"].toString(), QString("JSON test"));
    }

    void test_persistence_multipleEntries()
    {
        for (int i = 0; i < 5; ++i)
        {
            m_ctrl->notify(QString("Entry %1").arg(i), i % 3, 0x4);
        }
        QCoreApplication::processEvents();

        QTest::qWait(2500);
        QCoreApplication::processEvents();

        QFile file(notificationsFilePath());
        QVERIFY(file.open(QIODevice::ReadOnly));

        QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
        file.close();

        QJsonArray arr = doc.object()["notifications"].toArray();
        QCOMPARE(arr.size(), 5);
    }

    // ==================== Signals Integration ====================

    void test_signals_historyChanged()
    {
        QSignalSpy spy(m_ctrl, &DapNotificationController::historyChanged);

        m_ctrl->notify("Signal test", 0, 0x4);
        QCoreApplication::processEvents();

        QVERIFY(spy.count() >= 1);
    }

    void test_signals_notificationReceived_withCorrectData()
    {
        QSignalSpy spy(m_ctrl, &DapNotificationController::notificationReceived);

        m_ctrl->notifyWithTitle("Sig Title", "Sig Message", 2, 0x5);
        QCoreApplication::processEvents();

        QVERIFY(spy.count() >= 1);
        auto args = spy.first();
        QVERIFY(!args.at(0).toString().isEmpty());
        QCOMPARE(args.at(1).toString(), QString("Sig Message"));
        QCOMPARE(args.at(2).toInt(), 2);
    }

    // ==================== Combined Scenarios ====================

    void test_scenario_multipleTargets()
    {
        // All targets: InApp | System | History = 0x7
        m_ctrl->notify("All targets", 0, 0x7);
        QCoreApplication::processEvents();

        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_scenario_rapidNotifications()
    {
        for (int i = 0; i < 20; ++i)
        {
            m_ctrl->notify(QString("Rapid %1").arg(i), i % 3, 0x5);
        }
        QCoreApplication::processEvents();

        // All should be in history
        QCOMPARE(m_ctrl->historyCount(), 20);
        // First toast should be visible
        QVERIFY(m_ctrl->toastVisible());
    }

    void test_scenario_clearAllDuringQueue()
    {
        for (int i = 0; i < 10; ++i)
        {
            m_ctrl->notify(QString("Queue %1").arg(i), 0, 0x5, 10000);
        }
        QCoreApplication::processEvents();

        m_ctrl->clearAll();
        QCoreApplication::processEvents();

        QVERIFY(!m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->historyCount(), 0);
    }
};

QTEST_MAIN(NotificationsIntegration)
#include "Notifications_integration_test.moc"
