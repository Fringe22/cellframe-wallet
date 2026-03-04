#include <QtTest/QtTest>
#include <QSignalSpy>
#include <QAbstractItemModelTester>

#include "DapNotificationHistoryModel.h"
#include "DapNotificationEntry.h"

/**
 * @brief Unit tests for DapNotificationHistoryModel
 *
 * Tests cover:
 * - QAbstractListModel contract (via QAbstractItemModelTester)
 * - addEntry / setEntries / clear
 * - rowCount / data / roleNames
 * - Limit enforcement (maxEntries)
 * - Newest-first ordering
 * - Data roles correctness
 * - Signal emissions
 */
class DapNotificationHistoryModelUnit : public QObject
{
    Q_OBJECT

private:
    DapNotificationHistoryModel *m_model = nullptr;

    DapNotificationEntry createEntry(
        const QString &id,
        const QString &title = "Title",
        const QString &message = "Message",
        int type = 0,
        qint64 timestamp = 1700000000000LL)
    {
        DapNotificationEntry e;
        e.id = id;
        e.title = title;
        e.message = message;
        e.type = type;
        e.timestamp = timestamp;
        return e;
    }

    QVector<DapNotificationEntry> createEntries(int count, qint64 baseTimestamp = 1700000000000LL)
    {
        QVector<DapNotificationEntry> entries;
        entries.reserve(count);
        for (int i = 0; i < count; ++i)
        {
            entries.append(createEntry(
                QString("id_%1").arg(i, 4, 10, QChar('0')),
                QString("Title %1").arg(i),
                QString("Message %1").arg(i),
                i % 3,
                baseTimestamp + i * 1000
            ));
        }
        return entries;
    }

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

    // ==================== Initial State ====================

    void test_initialState()
    {
        QCOMPARE(m_model->rowCount(), 0);
        QCOMPARE(m_model->count(), 0);
        QVERIFY(m_model->entries().isEmpty());
        QCOMPARE(m_model->maxEntries(), 200);
    }

    // ==================== QAbstractListModel Contract ====================

    void test_modelTester_empty()
    {
        QAbstractItemModelTester tester(m_model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        Q_UNUSED(tester)

        QCOMPARE(m_model->rowCount(), 0);
    }

    void test_modelTester_withData()
    {
        m_model->setEntries(createEntries(10));

        QAbstractItemModelTester tester(m_model, QAbstractItemModelTester::FailureReportingMode::QtTest);
        Q_UNUSED(tester)

        QCOMPARE(m_model->rowCount(), 10);
    }

    // ==================== addEntry Tests ====================

    void test_addEntry_single()
    {
        m_model->addEntry(createEntry("entry-1"));

        QCOMPARE(m_model->count(), 1);
        QCOMPARE(m_model->entries().first().id, QString("entry-1"));
    }

    void test_addEntry_multiple_newestFirst()
    {
        m_model->addEntry(createEntry("entry-1", "T", "M", 0, 1000));
        m_model->addEntry(createEntry("entry-2", "T", "M", 0, 2000));
        m_model->addEntry(createEntry("entry-3", "T", "M", 0, 3000));

        QCOMPARE(m_model->count(), 3);
        // Newest (last added) should be first (prepend behavior)
        QCOMPARE(m_model->entries().at(0).id, QString("entry-3"));
        QCOMPARE(m_model->entries().at(1).id, QString("entry-2"));
        QCOMPARE(m_model->entries().at(2).id, QString("entry-1"));
    }

    void test_addEntry_emitsRowsInserted()
    {
        QSignalSpy spy(m_model, &QAbstractListModel::rowsInserted);

        m_model->addEntry(createEntry("entry-1"));

        QCOMPARE(spy.count(), 1);
        auto args = spy.takeFirst();
        QCOMPARE(args.at(1).toInt(), 0);  // first row
        QCOMPARE(args.at(2).toInt(), 0);  // last row
    }

    // ==================== setEntries Tests ====================

    void test_setEntries_replacesAll()
    {
        m_model->addEntry(createEntry("old-1"));
        m_model->addEntry(createEntry("old-2"));

        auto newEntries = createEntries(5);
        m_model->setEntries(newEntries);

        QCOMPARE(m_model->count(), 5);
        QCOMPARE(m_model->entries().at(0).id, QString("id_0000"));
    }

    void test_setEntries_emitsModelReset()
    {
        QSignalSpy spy(m_model, &QAbstractListModel::modelReset);

        m_model->setEntries(createEntries(3));

        QCOMPARE(spy.count(), 1);
    }

    void test_setEntries_empty()
    {
        m_model->setEntries(createEntries(10));
        QCOMPARE(m_model->count(), 10);

        m_model->setEntries({});
        QCOMPARE(m_model->count(), 0);
    }

    // ==================== clear Tests ====================

    void test_clear()
    {
        m_model->setEntries(createEntries(10));
        QCOMPARE(m_model->count(), 10);

        m_model->clear();

        QCOMPARE(m_model->count(), 0);
        QVERIFY(m_model->entries().isEmpty());
    }

    void test_clear_emitsModelReset()
    {
        m_model->setEntries(createEntries(5));

        QSignalSpy spy(m_model, &QAbstractListModel::modelReset);

        m_model->clear();

        QCOMPARE(spy.count(), 1);
    }

    void test_clear_alreadyEmpty()
    {
        QSignalSpy spy(m_model, &QAbstractListModel::modelReset);

        m_model->clear();

        QCOMPARE(spy.count(), 1);
        QCOMPARE(m_model->count(), 0);
    }

    // ==================== data / roleNames Tests ====================

    void test_roleNames()
    {
        auto roles = m_model->roleNames();

        QVERIFY(roles.values().contains("id"));
        QVERIFY(roles.values().contains("title"));
        QVERIFY(roles.values().contains("message"));
        QVERIFY(roles.values().contains("type"));
        QVERIFY(roles.values().contains("typeString"));
        QVERIFY(roles.values().contains("timestamp"));
        QVERIFY(roles.values().contains("timeString"));
        QVERIFY(roles.values().contains("dateString"));
    }

    void test_data_allRoles()
    {
        DapNotificationEntry e;
        e.id = "data-test";
        e.title = "Data Title";
        e.message = "Data Message";
        e.type = 1;  // Error
        e.timestamp = 1700000000000LL;

        m_model->addEntry(e);

        QModelIndex idx = m_model->index(0);

        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::IdRole).toString(), QString("data-test"));
        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::TitleRole).toString(), QString("Data Title"));
        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::MessageRole).toString(), QString("Data Message"));
        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::TypeRole).toInt(), 1);
        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Error"));
    }

    void test_data_typeString_info()
    {
        m_model->addEntry(createEntry("info-id", "T", "M", 0));
        QModelIndex idx = m_model->index(0);

        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Info"));
    }

    void test_data_typeString_warning()
    {
        m_model->addEntry(createEntry("warn-id", "T", "M", 2));
        QModelIndex idx = m_model->index(0);

        QCOMPARE(m_model->data(idx, DapNotificationHistoryModel::TypeStringRole).toString(), QString("Warning"));
    }

    void test_data_invalidIndex()
    {
        m_model->addEntry(createEntry("id-1"));

        QModelIndex invalidIdx = m_model->index(5);
        QVERIFY(!m_model->data(invalidIdx, DapNotificationHistoryModel::IdRole).isValid());

        QModelIndex negativeIdx = m_model->index(-1);
        QVERIFY(!m_model->data(negativeIdx, DapNotificationHistoryModel::IdRole).isValid());
    }

    void test_data_invalidRole()
    {
        m_model->addEntry(createEntry("id-1"));

        QModelIndex idx = m_model->index(0);
        QVERIFY(!m_model->data(idx, Qt::UserRole + 999).isValid());
    }

    void test_data_timeStringFormat()
    {
        DapNotificationEntry e;
        e.id = "time-test";
        e.timestamp = 1700000000000LL;  // 2023-11-14 22:13:20 UTC

        m_model->addEntry(e);
        QModelIndex idx = m_model->index(0);

        QString timeStr = m_model->data(idx, DapNotificationHistoryModel::TimeStringRole).toString();
        QVERIFY(!timeStr.isEmpty());
        QVERIFY(timeStr.contains(":"));  // HH:mm format
    }

    void test_data_dateStringFormat()
    {
        DapNotificationEntry e;
        e.id = "date-test";
        e.timestamp = 1700000000000LL;

        m_model->addEntry(e);
        QModelIndex idx = m_model->index(0);

        QString dateStr = m_model->data(idx, DapNotificationHistoryModel::DateStringRole).toString();
        QVERIFY(!dateStr.isEmpty());
        // dd MMM yyyy format — should contain year
        QVERIFY(dateStr.contains("2023"));
    }

    // ==================== Limit Enforcement ====================

    void test_maxEntries_default()
    {
        QCOMPARE(m_model->maxEntries(), 200);
    }

    void test_setMaxEntries()
    {
        m_model->setMaxEntries(50);
        QCOMPARE(m_model->maxEntries(), 50);
    }

    void test_enforceLimit_onAdd()
    {
        m_model->setMaxEntries(5);

        for (int i = 0; i < 10; ++i)
            m_model->addEntry(createEntry(QString("id_%1").arg(i)));

        QCOMPARE(m_model->count(), 5);
    }

    void test_enforceLimit_onSetEntries()
    {
        m_model->setMaxEntries(3);
        m_model->setEntries(createEntries(10));

        QCOMPARE(m_model->count(), 3);
    }

    void test_enforceLimit_removesOldest()
    {
        m_model->setMaxEntries(3);

        m_model->addEntry(createEntry("oldest", "T", "M", 0, 1000));
        m_model->addEntry(createEntry("middle", "T", "M", 0, 2000));
        m_model->addEntry(createEntry("newest", "T", "M", 0, 3000));
        m_model->addEntry(createEntry("newer", "T", "M", 0, 4000));

        QCOMPARE(m_model->count(), 3);
        // newest entries should be kept (prepend order)
        QCOMPARE(m_model->entries().at(0).id, QString("newer"));
        QCOMPARE(m_model->entries().at(1).id, QString("newest"));
        QCOMPARE(m_model->entries().at(2).id, QString("middle"));
    }

    void test_setMaxEntries_triggersEnforcement()
    {
        m_model->setEntries(createEntries(10));
        QCOMPARE(m_model->count(), 10);

        m_model->setMaxEntries(5);

        QCOMPARE(m_model->count(), 5);
    }

    // ==================== entries() accessor ====================

    void test_entries_returnsReference()
    {
        auto entries = createEntries(5);
        m_model->setEntries(entries);

        const auto &ref = m_model->entries();
        QCOMPARE(ref.size(), 5);
        QCOMPARE(ref.at(0).id, entries.at(0).id);
    }

    // ==================== rowCount ====================

    void test_rowCount_withParent()
    {
        m_model->setEntries(createEntries(5));

        // For flat list models, rowCount with valid parent should return 0
        QModelIndex parent = m_model->index(0);
        QCOMPARE(m_model->rowCount(parent), 0);
    }

    void test_rowCount_withoutParent()
    {
        m_model->setEntries(createEntries(5));
        QCOMPARE(m_model->rowCount(), 5);
    }

    // ==================== Edge Cases ====================

    void test_rapidAddAndClear()
    {
        for (int cycle = 0; cycle < 50; ++cycle)
        {
            for (int i = 0; i < 10; ++i)
                m_model->addEntry(createEntry(QString("c%1_e%2").arg(cycle).arg(i)));

            m_model->clear();
        }

        QCOMPARE(m_model->count(), 0);
    }

    void test_setEntries_sameData()
    {
        auto entries = createEntries(5);
        m_model->setEntries(entries);
        m_model->setEntries(entries);

        QCOMPARE(m_model->count(), 5);
    }
};

QTEST_APPLESS_MAIN(DapNotificationHistoryModelUnit)
#include "DapNotificationHistoryModel_unit_test.moc"
