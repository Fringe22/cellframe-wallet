#include <QtTest/QtTest>
#include <QElapsedTimer>
#include <QTemporaryDir>

#include "DapNotificationController.h"
#include "DapNotificationHistoryModel.h"
#include "DapNotificationEntry.h"

/**
 * @brief Performance tests for Notifications module
 *
 * Tests cover:
 * - Notification creation throughput
 * - History model operations with large datasets
 * - Entry serialization performance
 * - Queue processing speed
 * - Memory efficiency
 */
class NotificationsPerformance : public QObject
{
    Q_OBJECT

private:
    DapNotificationHistoryModel *m_model = nullptr;
    DapNotificationController *m_ctrl = nullptr;
    QTemporaryDir m_tempDir;

    DapNotificationEntry createEntry(int index)
    {
        DapNotificationEntry e;
        e.id = QString("perf-id-%1").arg(index, 6, 10, QChar('0'));
        e.title = QString("Perf Title %1").arg(index);
        e.message = QString("Performance test message number %1").arg(index);
        e.type = index % 3;
        e.timestamp = 1700000000000LL + index * 1000;
        e.displayDurationMs = 3000;
        return e;
    }

    QVector<DapNotificationEntry> createEntries(int count)
    {
        QVector<DapNotificationEntry> entries;
        entries.reserve(count);
        for (int i = 0; i < count; ++i)
            entries.append(createEntry(i));
        return entries;
    }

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

    // ==================== Entry Serialization ====================

    void test_perf_toJson_100entries()
    {
        auto entries = createEntries(100);

        QElapsedTimer timer;
        timer.start();

        for (const auto &e : entries)
            e.toJson();

        qint64 elapsed = timer.elapsed();

        QVERIFY2(elapsed < 50, qPrintable(
            QString("toJson 100 entries took %1ms, expected <50ms").arg(elapsed)));
    }

    void test_perf_toJson_10000entries()
    {
        auto entries = createEntries(10000);

        QElapsedTimer timer;
        timer.start();

        for (const auto &e : entries)
            e.toJson();

        qint64 elapsed = timer.elapsed();

        QVERIFY2(elapsed < 500, qPrintable(
            QString("toJson 10000 entries took %1ms, expected <500ms").arg(elapsed)));
    }

    void test_perf_fromJson_10000entries()
    {
        auto entries = createEntries(10000);
        QVector<QJsonObject> jsonObjects;
        jsonObjects.reserve(10000);
        for (const auto &e : entries)
            jsonObjects.append(e.toJson());

        QElapsedTimer timer;
        timer.start();

        for (const auto &json : jsonObjects)
            DapNotificationEntry::fromJson(json);

        qint64 elapsed = timer.elapsed();

        QVERIFY2(elapsed < 500, qPrintable(
            QString("fromJson 10000 entries took %1ms, expected <500ms").arg(elapsed)));
    }

    void test_perf_roundTrip_1000entries()
    {
        auto entries = createEntries(1000);

        QElapsedTimer timer;
        timer.start();

        for (const auto &e : entries)
        {
            QJsonObject json = e.toJson();
            DapNotificationEntry::fromJson(json);
        }

        qint64 elapsed = timer.elapsed();

        QVERIFY2(elapsed < 200, qPrintable(
            QString("Round-trip 1000 entries took %1ms, expected <200ms").arg(elapsed)));
    }

    // ==================== HistoryModel Operations ====================

    void test_perf_model_addEntry_100()
    {
        QElapsedTimer timer;
        timer.start();

        for (int i = 0; i < 100; ++i)
            m_model->addEntry(createEntry(i));

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_model->count(), 100);
        QVERIFY2(elapsed < 100, qPrintable(
            QString("addEntry 100 items took %1ms, expected <100ms").arg(elapsed)));
    }

    void test_perf_model_addEntry_1000()
    {
        QElapsedTimer timer;
        timer.start();

        for (int i = 0; i < 1000; ++i)
            m_model->addEntry(createEntry(i));

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_model->count(), 200);  // Limited by maxEntries
        QVERIFY2(elapsed < 500, qPrintable(
            QString("addEntry 1000 items took %1ms, expected <500ms").arg(elapsed)));
    }

    void test_perf_model_setEntries_10000()
    {
        auto entries = createEntries(10000);

        QElapsedTimer timer;
        timer.start();

        m_model->setEntries(entries);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_model->count(), 200);  // Limited
        QVERIFY2(elapsed < 200, qPrintable(
            QString("setEntries 10000 items took %1ms, expected <200ms").arg(elapsed)));
    }

    void test_perf_model_clear_large()
    {
        m_model->setEntries(createEntries(200));

        QElapsedTimer timer;
        timer.start();

        m_model->clear();

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_model->count(), 0);
        QVERIFY2(elapsed < 10, qPrintable(
            QString("Clear 200 items took %1ms, expected <10ms").arg(elapsed)));
    }

    void test_perf_model_data_access()
    {
        m_model->setEntries(createEntries(200));

        QElapsedTimer timer;
        timer.start();

        for (int i = 0; i < 200; ++i)
        {
            QModelIndex idx = m_model->index(i);
            m_model->data(idx, DapNotificationHistoryModel::IdRole);
            m_model->data(idx, DapNotificationHistoryModel::TitleRole);
            m_model->data(idx, DapNotificationHistoryModel::MessageRole);
            m_model->data(idx, DapNotificationHistoryModel::TypeRole);
            m_model->data(idx, DapNotificationHistoryModel::TypeStringRole);
            m_model->data(idx, DapNotificationHistoryModel::TimestampRole);
            m_model->data(idx, DapNotificationHistoryModel::TimeStringRole);
            m_model->data(idx, DapNotificationHistoryModel::DateStringRole);
        }

        qint64 elapsed = timer.elapsed();

        QVERIFY2(elapsed < 100, qPrintable(
            QString("Data access 200x8 roles took %1ms, expected <100ms").arg(elapsed)));
    }

    // ==================== Controller Throughput ====================

    void test_perf_controller_notify_historyOnly_100()
    {
        QElapsedTimer timer;
        timer.start();

        for (int i = 0; i < 100; ++i)
        {
            m_ctrl->notify(QString("Perf notify %1").arg(i), 0, 0x4);  // History only
        }
        QCoreApplication::processEvents();

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_ctrl->historyCount(), 100);
        QVERIFY2(elapsed < 500, qPrintable(
            QString("100 notify calls took %1ms, expected <500ms").arg(elapsed)));
    }

    void test_perf_controller_notify_inApp_50()
    {
        QElapsedTimer timer;
        timer.start();

        for (int i = 0; i < 50; ++i)
        {
            m_ctrl->notify(QString("InApp perf %1").arg(i), 0, 0x1, 50);
        }
        QCoreApplication::processEvents();

        qint64 elapsed = timer.elapsed();

        QVERIFY(m_ctrl->toastVisible());
        QVERIFY2(elapsed < 200, qPrintable(
            QString("50 InApp notify calls took %1ms, expected <200ms").arg(elapsed)));
    }

    // ==================== Repeated Cycles ====================

    void test_perf_repeatedAddClear()
    {
        QElapsedTimer timer;
        timer.start();

        for (int cycle = 0; cycle < 50; ++cycle)
        {
            for (int i = 0; i < 20; ++i)
                m_model->addEntry(createEntry(cycle * 20 + i));
            m_model->clear();
        }

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_model->count(), 0);
        QVERIFY2(elapsed < 1000, qPrintable(
            QString("50 add/clear cycles took %1ms, expected <1000ms").arg(elapsed)));
    }

    void test_perf_repeatedSetEntries()
    {
        auto entries = createEntries(100);

        QElapsedTimer timer;
        timer.start();

        for (int i = 0; i < 100; ++i)
            m_model->setEntries(entries);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_model->count(), 100);
        QVERIFY2(elapsed < 500, qPrintable(
            QString("100 setEntries calls took %1ms, expected <500ms").arg(elapsed)));
    }

    // ==================== Benchmark: Entry Creation ====================

    void test_benchmark_entryCreation()
    {
        QElapsedTimer timer;
        timer.start();

        for (int i = 0; i < 100000; ++i)
        {
            DapNotificationEntry e;
            e.id = QString::number(i);
            e.message = "Benchmark message";
            e.type = 0;
            e.timestamp = 1700000000000LL;
        }

        qint64 elapsed = timer.elapsed();

        QVERIFY2(elapsed < 500, qPrintable(
            QString("100000 entry creations took %1ms, expected <500ms").arg(elapsed)));
    }
};

QTEST_MAIN(NotificationsPerformance)
#include "Notifications_performance_test.moc"
