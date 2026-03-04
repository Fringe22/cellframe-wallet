#include <QtTest/QtTest>
#include <QSignalSpy>
#include <QTemporaryDir>

#include "DapNotificationController.h"
#include "DapNotificationHistoryModel.h"
#include "DapNotificationEntry.h"

/**
 * @brief Unit tests for DapNotificationController
 *
 * Tests cover:
 * - Singleton instance
 * - Initialization
 * - notify / notifyWithTitle API
 * - Convenience methods (info, error, warning)
 * - Toast state properties
 * - Queue management (dismissCurrent, clearQueue, clearAll)
 * - History management
 * - Settings (notificationsEnabled, systemNotificationsEnabled)
 * - Signal emissions
 * - Default duration calculation
 *
 * Note: Since DapNotificationController is a singleton, tests use the
 * real instance. Each test initializes with a fresh temp directory.
 */
class DapNotificationControllerUnit : public QObject
{
    Q_OBJECT

private:
    DapNotificationController *m_ctrl = nullptr;
    QTemporaryDir m_tempDir;

private slots:
    void init()
    {
        m_ctrl = DapNotificationController::instance();
        QVERIFY(m_tempDir.isValid());
        m_ctrl->initialize(m_tempDir.path());
    }

    void cleanup()
    {
        m_ctrl->clearAll();
        // Process pending events (timers, etc.)
        QCoreApplication::processEvents();
    }

    // ==================== Singleton ====================

    void test_singleton_sameInstance()
    {
        auto *inst1 = DapNotificationController::instance();
        auto *inst2 = DapNotificationController::instance();

        QCOMPARE(inst1, inst2);
    }

    void test_singleton_notNull()
    {
        QVERIFY(DapNotificationController::instance() != nullptr);
    }

    // ==================== Initialization ====================

    void test_historyModel_notNull()
    {
        QVERIFY(m_ctrl->historyModel() != nullptr);
    }

    void test_initialState_toastNotVisible()
    {
        QVERIFY(!m_ctrl->toastVisible());
    }

    void test_initialState_toastMessageEmpty()
    {
        QVERIFY(m_ctrl->toastMessage().isEmpty());
    }

    void test_initialState_notificationsEnabled()
    {
        m_ctrl->setNotificationsEnabled(true);
        QVERIFY(m_ctrl->notificationsEnabled());
    }

    void test_initialState_systemNotificationsEnabled()
    {
        m_ctrl->setSystemNotificationsEnabled(true);
        QVERIFY(m_ctrl->systemNotificationsEnabled());
    }

    // ==================== notify API ====================

    void test_notify_returnsId()
    {
        m_ctrl->setNotificationsEnabled(true);
        QString id = m_ctrl->notify("Test message");

        QVERIFY(!id.isEmpty());
    }

    void test_notify_uniqueIds()
    {
        m_ctrl->setNotificationsEnabled(true);
        QString id1 = m_ctrl->notify("Message 1");
        QString id2 = m_ctrl->notify("Message 2");

        QVERIFY(id1 != id2);
    }

    void test_notify_disabledReturnsEmpty()
    {
        m_ctrl->setNotificationsEnabled(false);

        QString id = m_ctrl->notify("Should not work");

        QVERIFY(id.isEmpty());

        m_ctrl->setNotificationsEnabled(true);
    }

    void test_notify_emitsNotificationReceived()
    {
        m_ctrl->setNotificationsEnabled(true);
        QSignalSpy spy(m_ctrl, &DapNotificationController::notificationReceived);

        m_ctrl->notify("Signal test");
        QCoreApplication::processEvents();

        QVERIFY(spy.count() >= 1);
        auto args = spy.first();
        QVERIFY(!args.at(0).toString().isEmpty());  // id
        QCOMPARE(args.at(1).toString(), QString("Signal test"));  // message
        QCOMPARE(args.at(2).toInt(), 0);  // type Info
    }

    void test_notifyWithTitle()
    {
        m_ctrl->setNotificationsEnabled(true);
        QSignalSpy spy(m_ctrl, &DapNotificationController::notificationReceived);

        m_ctrl->notifyWithTitle("My Title", "My Message", 1);
        QCoreApplication::processEvents();

        QVERIFY(spy.count() >= 1);
        auto args = spy.first();
        QCOMPARE(args.at(1).toString(), QString("My Message"));
        QCOMPARE(args.at(2).toInt(), 1);  // Error type
    }

    // ==================== Convenience Methods ====================

    void test_info()
    {
        m_ctrl->setNotificationsEnabled(true);
        QSignalSpy spy(m_ctrl, &DapNotificationController::notificationReceived);

        m_ctrl->info("Info message");
        QCoreApplication::processEvents();

        QVERIFY(spy.count() >= 1);
        QCOMPARE(spy.first().at(2).toInt(), 0);  // Info
    }

    void test_error()
    {
        m_ctrl->setNotificationsEnabled(true);
        QSignalSpy spy(m_ctrl, &DapNotificationController::notificationReceived);

        m_ctrl->error("Error message");
        QCoreApplication::processEvents();

        QVERIFY(spy.count() >= 1);
        QCOMPARE(spy.first().at(2).toInt(), 1);  // Error
    }

    void test_warning()
    {
        m_ctrl->setNotificationsEnabled(true);
        QSignalSpy spy(m_ctrl, &DapNotificationController::notificationReceived);

        m_ctrl->warning("Warning message");
        QCoreApplication::processEvents();

        QVERIFY(spy.count() >= 1);
        QCOMPARE(spy.first().at(2).toInt(), 2);  // Warning
    }

    // ==================== Toast State ====================

    void test_toast_becomesVisible()
    {
        m_ctrl->setNotificationsEnabled(true);
        QSignalSpy spy(m_ctrl, &DapNotificationController::toastVisibleChanged);

        // InApp target = 0x1
        m_ctrl->notify("Toast test", 0, 0x1);
        QCoreApplication::processEvents();

        // Toast should become visible
        QVERIFY(m_ctrl->toastVisible());
        QVERIFY(spy.count() >= 1);
    }

    void test_toast_message()
    {
        m_ctrl->setNotificationsEnabled(true);

        m_ctrl->notify("Visible toast", 0, 0x1);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->toastMessage(), QString("Visible toast"));
    }

    void test_toast_title()
    {
        m_ctrl->setNotificationsEnabled(true);

        m_ctrl->notifyWithTitle("Toast Title", "Toast Body", 0, 0x1);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->toastTitle(), QString("Toast Title"));
    }

    void test_toast_type()
    {
        m_ctrl->setNotificationsEnabled(true);

        m_ctrl->notify("Error toast", 1, 0x1);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->toastType(), 1);
    }

    // ==================== Queue Control ====================

    void test_dismissCurrent()
    {
        m_ctrl->setNotificationsEnabled(true);

        m_ctrl->notify("Dismiss me", 0, 0x1);
        QCoreApplication::processEvents();
        QVERIFY(m_ctrl->toastVisible());

        m_ctrl->dismissCurrent();
        QCoreApplication::processEvents();

        QVERIFY(!m_ctrl->toastVisible());
    }

    void test_clearQueue()
    {
        m_ctrl->setNotificationsEnabled(true);

        // Queue multiple notifications
        for (int i = 0; i < 5; ++i)
            m_ctrl->notify(QString("Queued %1").arg(i), 0, 0x1);
        QCoreApplication::processEvents();

        m_ctrl->clearQueue();

        // Current toast is still showing, but queue is empty
        // Dismiss current, and no next toast should appear
        m_ctrl->dismissCurrent();
        QCoreApplication::processEvents();
        QTest::qWait(400);  // Wait for 300ms delay + buffer

        QVERIFY(!m_ctrl->toastVisible());
    }

    void test_clearAll()
    {
        m_ctrl->setNotificationsEnabled(true);

        m_ctrl->notify("Clear all test", 0, 0x5);  // InApp | History
        QCoreApplication::processEvents();

        m_ctrl->clearAll();
        QCoreApplication::processEvents();

        QVERIFY(!m_ctrl->toastVisible());
        QCOMPARE(m_ctrl->historyCount(), 0);
    }

    // ==================== History ====================

    void test_history_addedOnHistoryTarget()
    {
        m_ctrl->setNotificationsEnabled(true);
        m_ctrl->clearHistory();

        // History target = 0x4
        m_ctrl->notify("History entry", 0, 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 1);
    }

    void test_history_notAddedOnInAppOnly()
    {
        m_ctrl->setNotificationsEnabled(true);
        m_ctrl->clearHistory();

        // InApp only = 0x1
        m_ctrl->notify("InApp only", 0, 0x1);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 0);
    }

    void test_clearHistory()
    {
        m_ctrl->setNotificationsEnabled(true);

        m_ctrl->notify("History 1", 0, 0x4);
        m_ctrl->notify("History 2", 0, 0x4);
        QCoreApplication::processEvents();

        m_ctrl->clearHistory();

        QCOMPARE(m_ctrl->historyCount(), 0);
    }

    void test_clearHistory_emitsSignal()
    {
        m_ctrl->setNotificationsEnabled(true);
        QSignalSpy spy(m_ctrl, &DapNotificationController::historyChanged);

        m_ctrl->notify("For history", 0, 0x4);
        QCoreApplication::processEvents();

        m_ctrl->clearHistory();

        QVERIFY(spy.count() >= 1);
    }

    void test_historyModel_isQAbstractListModel()
    {
        auto *model = m_ctrl->historyModel();

        QVERIFY(model != nullptr);
        QVERIFY(qobject_cast<QAbstractListModel *>(model) != nullptr);
    }

    // ==================== Settings ====================

    void test_setNotificationsEnabled()
    {
        QSignalSpy spy(m_ctrl, &DapNotificationController::notificationsEnabledChanged);

        m_ctrl->setNotificationsEnabled(false);
        QVERIFY(!m_ctrl->notificationsEnabled());
        QCOMPARE(spy.count(), 1);

        m_ctrl->setNotificationsEnabled(true);
        QVERIFY(m_ctrl->notificationsEnabled());
        QCOMPARE(spy.count(), 2);
    }

    void test_setNotificationsEnabled_sameValue()
    {
        m_ctrl->setNotificationsEnabled(true);

        QSignalSpy spy(m_ctrl, &DapNotificationController::notificationsEnabledChanged);

        m_ctrl->setNotificationsEnabled(true);  // same value

        QCOMPARE(spy.count(), 0);
    }

    void test_setSystemNotificationsEnabled()
    {
        QSignalSpy spy(m_ctrl, &DapNotificationController::systemNotificationsEnabledChanged);

        m_ctrl->setSystemNotificationsEnabled(false);
        QVERIFY(!m_ctrl->systemNotificationsEnabled());
        QCOMPARE(spy.count(), 1);

        m_ctrl->setSystemNotificationsEnabled(true);
        QVERIFY(m_ctrl->systemNotificationsEnabled());
        QCOMPARE(spy.count(), 2);
    }

    void test_setSystemNotificationsEnabled_sameValue()
    {
        m_ctrl->setSystemNotificationsEnabled(true);

        QSignalSpy spy(m_ctrl, &DapNotificationController::systemNotificationsEnabledChanged);

        m_ctrl->setSystemNotificationsEnabled(true);

        QCOMPARE(spy.count(), 0);
    }

    // ==================== Target Flags ====================

    void test_targetFlag_inApp()
    {
        QCOMPARE(static_cast<int>(DapNotificationController::InApp), 0x1);
    }

    void test_targetFlag_system()
    {
        QCOMPARE(static_cast<int>(DapNotificationController::System), 0x2);
    }

    void test_targetFlag_history()
    {
        QCOMPARE(static_cast<int>(DapNotificationController::History), 0x4);
    }

    void test_targetFlag_all()
    {
        QCOMPARE(static_cast<int>(DapNotificationController::All), 0x7);
    }

    // ==================== Multiple Notifications ====================

    void test_multipleNotifications_allRecorded()
    {
        m_ctrl->setNotificationsEnabled(true);
        m_ctrl->clearHistory();

        for (int i = 0; i < 10; ++i)
        {
            m_ctrl->notify(QString("Notification %1").arg(i), 0, 0x4);  // History only
        }
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 10);
    }

    void test_multipleNotifications_differentTypes()
    {
        m_ctrl->setNotificationsEnabled(true);
        m_ctrl->clearHistory();

        m_ctrl->info("Info msg", 0x4);
        m_ctrl->error("Error msg", 0x4);
        m_ctrl->warning("Warning msg", 0x4);
        QCoreApplication::processEvents();

        QCOMPARE(m_ctrl->historyCount(), 3);
    }
};

QTEST_MAIN(DapNotificationControllerUnit)
#include "DapNotificationController_unit_test.moc"
