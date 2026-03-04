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
 * @brief End-to-end tests for Notifications module
 *
 * Tests cover complete user scenarios:
 * - Full notification lifecycle (create → display → dismiss → persist)
 * - User toggling notification settings
 * - Notification history browsing
 * - Application restart simulation (history reload)
 * - Stress scenarios
 */
class NotificationsE2E : public QObject
{
    Q_OBJECT

private:
    DapNotificationController *m_ctrl = nullptr;
    QTemporaryDir m_tempDir;

    QString notificationsFilePath() const
    {
        return m_tempDir.path() + QDir::separator() + "notifications.json";
    }

    void waitForSave()
    {
        // Debounce save is 2 seconds
        QTest::qWait(2500);
        QCoreApplication::processEvents();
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

    // ==================== Full Lifecycle ====================

    void test_e2e_fullLifecycle_infoNotification()
    {
        QSignalSpy receivedSpy(m_ctrl, &DapNotificationController::notificationReceived);
        QSignalSpy visibleSpy(m_ctrl, &DapNotificationController::toastVisibleChanged);
        QSignalSpy historySpy(m_ctrl, &DapNotificationController::historyChanged);

        // 1. Send notification to all in-app targets
        QString id = m_ctrl->notify("Transaction completed", 0, 0x5, 200);
        QCoreApplication::processEvents();

        // 2. Verify received
        QVERIFY(!id.isEmpty());
        QVERIFY(receivedSpy.count() >= 1);

        // 3. Verify toast visible
        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->toastMessage(), QString("Transaction completed"));
        QCOMPARE(m_ctrl->toastType(), 0);

        // 4. Verify in history
        QCOMPARE(m_ctrl->historyCount(), 1);
        QVERIFY(historySpy.count() >= 1);

        // 5. Wait for auto-dismiss
        QTest::qWait(600);
        QCoreApplication::processEvents();

        // 6. Toast should be hidden
        QVERIFY(!m_ctrl->toastVisible());
    }

    void test_e2e_fullLifecycle_errorNotification()
    {
        QString id = m_ctrl->notifyWithTitle("Error", "Connection failed", 1, 0x5, 200);
        QCoreApplication::processEvents();

        QVERIFY(!id.isEmpty());
        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->toastTitle(), QString("Error"));
        QCOMPARE(m_ctrl->toastMessage(), QString("Connection failed"));
        QCOMPARE(m_ctrl->toastType(), 1);

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    // ==================== User Toggles Settings ====================

    void test_e2e_userDisablesNotifications()
    {
        // User sends notification — works
        m_ctrl->info("Before disable", 0x4);
        QCoreApplication::processEvents();
        QCOMPARE(m_ctrl->historyCount(), 1);

        // User disables notifications
        m_ctrl->setNotificationsEnabled(false);

        // Notification is blocked
        m_ctrl->info("Should be blocked", 0x4);
        QCoreApplication::processEvents();
        QCOMPARE(m_ctrl->historyCount(), 1);  // unchanged

        // User re-enables
        m_ctrl->setNotificationsEnabled(true);

        m_ctrl->info("After re-enable", 0x4);
        QCoreApplication::processEvents();
        QCOMPARE(m_ctrl->historyCount(), 2);
    }

    // ==================== History Browsing ====================

    void test_e2e_browseHistory()
    {
        // Simulate multiple notifications over time
        m_ctrl->info("Info 1", 0x4);
        m_ctrl->error("Error 1", 0x4);
        m_ctrl->warning("Warning 1", 0x4);
        m_ctrl->notifyWithTitle("TX Complete", "100 CELL sent", 0, 0x4);
        m_ctrl->notifyWithTitle("TX Failed", "Insufficient funds", 1, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 5);

        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());

        // Verify we can browse all entries
        for (int i = 0; i < model->rowCount(); ++i)
        {
            QModelIndex idx = model->index(i);
            QVERIFY(!model->data(idx, DapNotificationHistoryModel::IdRole).toString().isEmpty());
            QVERIFY(!model->data(idx, DapNotificationHistoryModel::MessageRole).toString().isEmpty());
            QVERIFY(!model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString().isEmpty());
        }

        // Newest first
        QCOMPARE(model->data(model->index(0), DapNotificationHistoryModel::MessageRole).toString(),
                 QString("Insufficient funds"));
    }

    void test_e2e_clearAndRebuildHistory()
    {
        m_ctrl->info("Entry 1", 0x4);
        m_ctrl->info("Entry 2", 0x4);
        m_ctrl->info("Entry 3", 0x4);
        QCoreApplication::processEvents();
        QCOMPARE(m_ctrl->historyCount(), 3);

        // User clears history
        m_ctrl->clearHistory();
        QCOMPARE(m_ctrl->historyCount(), 0);

        // New notifications still work
        m_ctrl->info("After clear 1", 0x4);
        m_ctrl->info("After clear 2", 0x4);
        QCoreApplication::processEvents();
        QCOMPARE(m_ctrl->historyCount(), 2);
    }

    // ==================== Persistence Round-trip ====================

    void test_e2e_persistenceRoundTrip()
    {
        // 1. Create notifications
        m_ctrl->notifyWithTitle("TX1", "100 CELL sent", 0, 0x4);
        m_ctrl->notifyWithTitle("TX2", "50 KEL received", 0, 0x4);
        m_ctrl->notifyWithTitle("ERR", "Node offline", 1, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 3);

        // 2. Wait for save
        waitForSave();

        // 3. Verify file exists and is valid JSON
        QFile file(notificationsFilePath());
        QVERIFY(file.exists());
        QVERIFY(file.open(QIODevice::ReadOnly));

        QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
        file.close();

        QVERIFY(doc.isObject());
        QJsonArray arr = doc.object()["notifications"].toArray();
        QCOMPARE(arr.size(), 3);

        // 4. Verify entries contain expected data
        bool foundTX1 = false, foundTX2 = false, foundERR = false;
        for (const auto &val : arr)
        {
            QJsonObject obj = val.toObject();
            if (obj["title"].toString() == "TX1") foundTX1 = true;
            if (obj["title"].toString() == "TX2") foundTX2 = true;
            if (obj["title"].toString() == "ERR") foundERR = true;
        }
        QVERIFY(foundTX1);
        QVERIFY(foundTX2);
        QVERIFY(foundERR);
    }

    // ==================== Toast Queue E2E ====================

    void test_e2e_toastQueueFullCycle()
    {
        // Send 3 toasts with long durations, then manually dismiss each
        m_ctrl->notify("Toast A", 0, 0x1, 10000);
        m_ctrl->notify("Toast B", 1, 0x1, 10000);
        m_ctrl->notify("Toast C", 2, 0x1, 10000);
        QCoreApplication::processEvents();

        // First toast visible
        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->toastMessage(), QString("Toast A"));

        // Dismiss first, wait for gap (300ms) + buffer
        m_ctrl->dismissCurrent();
        QCoreApplication::processEvents();
        QTest::qWait(500);
        QCoreApplication::processEvents();

        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->toastMessage(), QString("Toast B"));

        // Dismiss second
        m_ctrl->dismissCurrent();
        QCoreApplication::processEvents();
        QTest::qWait(500);
        QCoreApplication::processEvents();

        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->toastMessage(), QString("Toast C"));

        // Dismiss third
        m_ctrl->dismissCurrent();
        QCoreApplication::processEvents();

        QVERIFY(!m_ctrl->toastVisible());
    }

    void test_e2e_userDismissesToast()
    {
        m_ctrl->notify("Dismissable", 0, 0x1, 10000);
        QCoreApplication::processEvents();

        QVERIFY(m_ctrl->toastVisible());

        // User clicks to dismiss
        m_ctrl->dismissCurrent();
        QCoreApplication::processEvents();

        QVERIFY(!m_ctrl->toastVisible());
    }

    // ==================== Stress Scenarios ====================

    void test_e2e_manyNotifications()
    {
        for (int i = 0; i < 50; ++i)
        {
            m_ctrl->notify(QString("Stress %1").arg(i), i % 3, 0x4);
        }
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 50);
    }

    void test_e2e_rapidToggleAndNotify()
    {
        for (int i = 0; i < 20; ++i)
        {
            m_ctrl->setNotificationsEnabled(i % 2 == 0);
            m_ctrl->notify(QString("Toggle %1").arg(i), 0, 0x4);
        }
        QCoreApplication::processEvents();

        // Only even iterations should have produced notifications
        QCOMPARE(m_ctrl->historyCount(), 10);

        m_ctrl->setNotificationsEnabled(true);
    }

    void test_e2e_clearAllDuringActivity()
    {
        // Fill queue and history
        for (int i = 0; i < 10; ++i)
        {
            m_ctrl->notify(QString("Active %1").arg(i), 0, 0x5, 10000);
        }
        QCoreApplication::processEvents();

        QVERIFY(m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->historyCount(), 10);

        // User clears everything
        m_ctrl->clearAll();
        QCoreApplication::processEvents();

        QVERIFY(!m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->historyCount(), 0);
    }

    // ==================== Convenience Methods E2E ====================

    void test_e2e_convenienceMethods()
    {
        m_ctrl->info("Info via convenience", 0x4);
        QCoreApplication::processEvents();

        auto *model = qobject_cast<DapNotificationHistoryModel *>(m_ctrl->historyModel());
        QModelIndex idx = model->index(0);
        QCOMPARE(model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Info"));

        m_ctrl->error("Error via convenience", 0x4);
        QCoreApplication::processEvents();
        idx = model->index(0);
        QCOMPARE(model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Error"));

        m_ctrl->warning("Warning via convenience", 0x4);
        QCoreApplication::processEvents();
        idx = model->index(0);
        QCOMPARE(model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Warning"));
    }

    void test_e2e_systemNotify()
    {
        QSignalSpy spy(m_ctrl, &DapNotificationController::notificationReceived);

        m_ctrl->systemNotify("System Title", "System body", 0);
        QCoreApplication::processEvents();

        QVERIFY(spy.count() >= 1);
    }
};

QTEST_MAIN(NotificationsE2E)
#include "Notifications_e2e_test.moc"
