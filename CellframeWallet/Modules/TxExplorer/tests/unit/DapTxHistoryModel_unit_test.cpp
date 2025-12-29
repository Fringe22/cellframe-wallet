#include <QtTest/QtTest>
#include <QSignalSpy>

#include "mocks/MockTxHistoryModel.h"

/**
 * @brief Unit tests for DapTxHistoryModel
 * 
 * Tests cover:
 * - Basic model operations (constructor, size, clear)
 * - MergeHistoryItems functionality
 *   - Adding new items at correct sorted position
 *   - Updating existing items on status change
 *   - Preserving scroll position (no full reset)
 *   - Handling duplicate items
 * - Signal emissions
 * - Edge cases
 */
class DapTxHistoryModelUnit : public QObject
{
    Q_OBJECT

private:
    MockTxHistoryModel* m_model = nullptr;

    HistoryItem createTestItem(const QString& txHash,
                               qint64 dateSecs = 1700000000,
                               const QString& status = "confirmed")
    {
        return MockTxHistoryModel::createTestItem(txHash, dateSecs, status);
    }

    QList<HistoryItem> createTestItems(int count, qint64 startDate = 1700000000)
    {
        return MockTxHistoryModel::createTestItems(count, startDate);
    }

private slots:
    void init()
    {
        m_model = new MockTxHistoryModel();
    }

    void cleanup()
    {
        delete m_model;
        m_model = nullptr;
    }

    // ==================== Basic Operations Tests ====================

    void test_constructor_emptyModel()
    {
        QCOMPARE(m_model->size(), 0);
        QVERIFY(m_model->isEmpty());
        QCOMPARE(m_model->rowCount(), 0);
    }

    void test_clear_emptyModel()
    {
        m_model->clear();

        QVERIFY(m_model->wasClearCalled());
        QVERIFY(m_model->isEmpty());
    }

    void test_clear_withItems()
    {
        m_model->updateModel(createTestItems(5));
        QCOMPARE(m_model->size(), 5);

        m_model->clear();

        QVERIFY(m_model->isEmpty());
        QVERIFY(m_model->wasClearCalled());
    }

    void test_updateModel_emptyList()
    {
        QList<HistoryItem> emptyList;
        m_model->updateModel(emptyList);

        QVERIFY(m_model->wasUpdateModelCalled());
        QVERIFY(m_model->isEmpty());
    }

    void test_updateModel_withItems()
    {
        auto items = createTestItems(10);
        m_model->updateModel(items);

        QVERIFY(m_model->wasUpdateModelCalled());
        QCOMPARE(m_model->size(), 10);
    }

    void test_updateModel_replacesExisting()
    {
        m_model->updateModel(createTestItems(5));
        QCOMPARE(m_model->size(), 5);

        m_model->updateModel(createTestItems(3));
        QCOMPARE(m_model->size(), 3);
    }

    void test_at_validIndex()
    {
        auto items = createTestItems(5);
        m_model->updateModel(items);

        const auto& item = m_model->at(0);
        QVERIFY(item.tx_hash.startsWith("tx_hash_"));
    }

    void test_value_validIndex()
    {
        auto items = createTestItems(5);
        m_model->updateModel(items);

        auto item = m_model->value(2);
        QVERIFY(item.tx_hash.startsWith("tx_hash_"));
    }

    void test_value_invalidIndex()
    {
        auto items = createTestItems(5);
        m_model->updateModel(items);

        auto item = m_model->value(100);
        QVERIFY(item.tx_hash.isEmpty());
    }

    // ==================== MergeHistoryItems Tests ====================

    void test_mergeHistoryItems_addNewToEmptyModel()
    {
        QList<HistoryItem> newItems;
        newItems.append(createTestItem("new_tx_1", 1700000000));

        m_model->mergeHistoryItems(newItems);

        QVERIFY(m_model->wasMergeHistoryItemsCalled());
        QCOMPARE(m_model->size(), 1);
        QCOMPARE(m_model->at(0).tx_hash, QString("new_tx_1"));
    }

    void test_mergeHistoryItems_addNewToExistingModel()
    {
        m_model->updateModel(createTestItems(5));
        QCOMPARE(m_model->size(), 5);

        QList<HistoryItem> newItems;
        newItems.append(createTestItem("new_tx_100", 1700100000)); // Newer date

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->size(), 6);
        QCOMPARE(m_model->lastAddedCount(), 1);
    }

    void test_mergeHistoryItems_insertAtCorrectPosition_newest()
    {
        // Create items with dates: 1700000000, 1699996400, 1699992800...
        m_model->updateModel(createTestItems(5, 1700000000));

        // Add item with newest date (should be first)
        QList<HistoryItem> newItems;
        newItems.append(createTestItem("newest_tx", 1700100000));

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->at(0).tx_hash, QString("newest_tx"));
    }

    void test_mergeHistoryItems_insertAtCorrectPosition_oldest()
    {
        m_model->updateModel(createTestItems(5, 1700000000));

        // Add item with oldest date (should be last)
        QList<HistoryItem> newItems;
        newItems.append(createTestItem("oldest_tx", 1600000000));

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->at(m_model->size() - 1).tx_hash, QString("oldest_tx"));
    }

    void test_mergeHistoryItems_insertAtCorrectPosition_middle()
    {
        // Items: date=100, date=80, date=60, date=40, date=20
        QList<HistoryItem> initial;
        initial.append(createTestItem("tx_100", 100));
        initial.append(createTestItem("tx_80", 80));
        initial.append(createTestItem("tx_60", 60));
        initial.append(createTestItem("tx_40", 40));
        initial.append(createTestItem("tx_20", 20));
        m_model->updateModel(initial);

        // Insert at position with date=70 (between tx_80 and tx_60)
        QList<HistoryItem> newItems;
        newItems.append(createTestItem("tx_70", 70));

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->size(), 6);
        QCOMPARE(m_model->at(2).tx_hash, QString("tx_70"));
    }

    void test_mergeHistoryItems_updateExistingOnStatusChange()
    {
        m_model->updateModel(createTestItems(5));
        // Get actual tx_hash from the model
        QString targetHash = m_model->at(2).tx_hash;

        // Same tx_hash but different status
        QList<HistoryItem> newItems;
        auto updatedItem = createTestItem(targetHash, m_model->at(2).date_to_secs);
        updatedItem.status = "processing";  // Changed from "confirmed"
        newItems.append(updatedItem);

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->size(), 5);  // No new items added
        QCOMPARE(m_model->lastUpdatedCount(), 1);
        QCOMPARE(m_model->lastAddedCount(), 0);
    }

    void test_mergeHistoryItems_updateExistingOnTxStatusChange()
    {
        m_model->updateModel(createTestItems(5));

        QList<HistoryItem> newItems;
        auto updatedItem = m_model->at(1);
        updatedItem.tx_status = "failed";  // Changed tx_status
        newItems.append(updatedItem);

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->size(), 5);
        QCOMPARE(m_model->lastUpdatedCount(), 1);
    }

    void test_mergeHistoryItems_noUpdateWhenStatusSame()
    {
        m_model->updateModel(createTestItems(5));

        // Same item, same status - no update needed
        QList<HistoryItem> newItems;
        newItems.append(m_model->at(0));

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->size(), 5);
        QCOMPARE(m_model->lastUpdatedCount(), 0);
        QCOMPARE(m_model->lastAddedCount(), 0);
    }

    void test_mergeHistoryItems_skipEmptyTxHash()
    {
        m_model->updateModel(createTestItems(3));

        QList<HistoryItem> newItems;
        HistoryItem emptyHashItem;
        emptyHashItem.tx_hash = "";  // Empty hash
        emptyHashItem.date_to_secs = 1800000000;
        newItems.append(emptyHashItem);

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->size(), 3);  // No new item added
        QCOMPARE(m_model->lastAddedCount(), 0);
    }

    void test_mergeHistoryItems_multipleNewItems()
    {
        m_model->updateModel(createTestItems(3, 1700000000));

        QList<HistoryItem> newItems;
        newItems.append(createTestItem("new_1", 1700100000));  // Newest
        newItems.append(createTestItem("new_2", 1700050000));  // Middle
        newItems.append(createTestItem("new_3", 1600000000));  // Oldest

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->size(), 6);
        QCOMPARE(m_model->lastAddedCount(), 3);

        // Verify order
        QCOMPARE(m_model->at(0).tx_hash, QString("new_1"));      // 1700100000
        QCOMPARE(m_model->at(1).tx_hash, QString("new_2"));      // 1700050000
        QCOMPARE(m_model->at(5).tx_hash, QString("new_3"));      // 1600000000
    }

    void test_mergeHistoryItems_mixedAddAndUpdate()
    {
        m_model->updateModel(createTestItems(3));

        QList<HistoryItem> newItems;
        // New item
        newItems.append(createTestItem("brand_new", 1800000000));
        // Update existing
        auto updateItem = m_model->at(0);
        updateItem.status = "failed";
        newItems.append(updateItem);

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->size(), 4);
        QCOMPARE(m_model->lastAddedCount(), 1);
        QCOMPARE(m_model->lastUpdatedCount(), 1);
    }

    void test_mergeHistoryItems_preservesScrollPosition()
    {
        // This is the key feature - merge should NOT reset the model
        auto initialItems = createTestItems(10);
        m_model->updateModel(initialItems);

        // Record the third item's tx_hash
        QString thirdItemHash = m_model->at(2).tx_hash;

        // Add new item at the top
        QList<HistoryItem> newItems;
        newItems.append(createTestItem("new_top", 1800000000));

        m_model->mergeHistoryItems(newItems);

        // The previously third item should now be fourth
        QCOMPARE(m_model->at(3).tx_hash, thirdItemHash);
    }

    void test_mergeHistoryItems_duplicateInNewItems()
    {
        m_model->updateModel(createTestItems(3));

        QList<HistoryItem> newItems;
        newItems.append(createTestItem("dup_tx", 1800000000));
        newItems.append(createTestItem("dup_tx", 1800000000));  // Same tx_hash

        m_model->mergeHistoryItems(newItems);

        // Should only add one (first occurrence adds, second is duplicate)
        QCOMPARE(m_model->size(), 4);
    }

    // ==================== Signal Tests ====================

    void test_signal_sigSizeChanged_onUpdateModel()
    {
        QSignalSpy spy(m_model, &MockTxHistoryModel::sigSizeChanged);

        m_model->updateModel(createTestItems(5));

        QCOMPARE(spy.count(), 1);
        QCOMPARE(spy.takeFirst().at(0).toInt(), 5);
    }

    void test_signal_sigSizeChanged_onClear()
    {
        m_model->updateModel(createTestItems(5));

        QSignalSpy spy(m_model, &MockTxHistoryModel::sigSizeChanged);
        m_model->clear();

        QCOMPARE(spy.count(), 1);
        QCOMPARE(spy.takeFirst().at(0).toInt(), 0);
    }

    void test_signal_sigSizeChanged_onMergeWithNewItems()
    {
        m_model->updateModel(createTestItems(3));

        QSignalSpy spy(m_model, &MockTxHistoryModel::sigSizeChanged);

        QList<HistoryItem> newItems;
        newItems.append(createTestItem("new_tx", 1800000000));
        m_model->mergeHistoryItems(newItems);

        QCOMPARE(spy.count(), 1);
        QCOMPARE(spy.takeFirst().at(0).toInt(), 4);
    }

    void test_signal_sigSizeChanged_notEmittedOnNoChange()
    {
        m_model->updateModel(createTestItems(3));

        QSignalSpy spy(m_model, &MockTxHistoryModel::sigSizeChanged);

        // Merge item that already exists with same status
        QList<HistoryItem> newItems;
        newItems.append(m_model->at(0));
        m_model->mergeHistoryItems(newItems);

        QCOMPARE(spy.count(), 0);  // No signal when nothing changed
    }

    void test_signal_dataChanged_onUpdate()
    {
        m_model->updateModel(createTestItems(5));

        QSignalSpy spy(m_model, &MockTxHistoryModel::dataChanged);

        // Update existing item
        QList<HistoryItem> newItems;
        auto updateItem = m_model->at(2);
        updateItem.status = "failed";
        newItems.append(updateItem);

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(spy.count(), 1);
        QCOMPARE(spy.takeFirst().at(0).toInt(), 2);  // Index of updated item
    }

    // ==================== Edge Cases Tests ====================

    void test_veryLargeModel()
    {
        m_model->updateModel(createTestItems(10000));

        QCOMPARE(m_model->size(), 10000);

        // Merge at the beginning
        QList<HistoryItem> newItems;
        newItems.append(createTestItem("new_large", 2000000000));
        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->size(), 10001);
        QCOMPARE(m_model->at(0).tx_hash, QString("new_large"));
    }

    void test_itemsWithSameDate()
    {
        QList<HistoryItem> items;
        items.append(createTestItem("tx_a", 1700000000));
        items.append(createTestItem("tx_b", 1700000000));  // Same date
        items.append(createTestItem("tx_c", 1700000000));  // Same date
        m_model->updateModel(items);

        QList<HistoryItem> newItems;
        newItems.append(createTestItem("tx_d", 1700000000));  // Same date again

        m_model->mergeHistoryItems(newItems);

        QCOMPARE(m_model->size(), 4);
    }

    void test_specialCharactersInTxHash()
    {
        QList<HistoryItem> items;
        items.append(createTestItem("tx_with_special_!@#$%", 1700000000));
        m_model->updateModel(items);

        QList<HistoryItem> updateItems;
        auto item = createTestItem("tx_with_special_!@#$%", 1700000000);
        item.status = "updated";
        updateItems.append(item);

        m_model->mergeHistoryItems(updateItems);

        QCOMPARE(m_model->lastUpdatedCount(), 1);
    }

    void test_unicodeInFields()
    {
        HistoryItem item;
        item.tx_hash = "tx_unicode";
        item.date_to_secs = 1700000000;
        // Cyrillic characters in UTF-8
        item.wallet_name = QString::fromUtf8("\xD0\x9A\xD0\xBE\xD1\x88\xD0\xB5\xD0\xBB\xD0\xB5\xD0\xBA");
        item.status = QString::fromUtf8("\xD0\xBF\xD0\xBE\xD0\xB4\xD1\x82\xD0\xB2\xD0\xB5\xD1\x80\xD0\xB6\xD0\xB4\xD0\xB5\xD0\xBD\xD0\xBE");
        item.network = "Backbone";

        QList<HistoryItem> items;
        items.append(item);
        m_model->updateModel(items);

        QCOMPARE(m_model->at(0).wallet_name, QString::fromUtf8("\xD0\x9A\xD0\xBE\xD1\x88\xD0\xB5\xD0\xBB\xD0\xB5\xD0\xBA"));
    }

    void test_zeroDate()
    {
        QList<HistoryItem> items;
        items.append(createTestItem("tx_zero", 0));
        m_model->updateModel(items);

        QCOMPARE(m_model->at(0).date_to_secs, 0LL);
    }

    void test_negativeDate()
    {
        QList<HistoryItem> items;
        items.append(createTestItem("tx_negative", -1000));
        m_model->updateModel(items);

        QCOMPARE(m_model->at(0).date_to_secs, -1000LL);
    }

    void test_getItems_returnsCopy()
    {
        m_model->updateModel(createTestItems(3));

        const auto& items = m_model->getItems();
        QCOMPARE(items.size(), 3);
    }

    void test_lastUpdateItems()
    {
        auto items = createTestItems(5);
        m_model->updateModel(items);

        QCOMPARE(m_model->lastUpdateItems().size(), 5);
    }

    void test_lastMergeItems()
    {
        m_model->updateModel(createTestItems(3));

        QList<HistoryItem> mergeItems;
        mergeItems.append(createTestItem("merge_1", 1800000000));
        mergeItems.append(createTestItem("merge_2", 1800001000));
        m_model->mergeHistoryItems(mergeItems);

        QCOMPARE(m_model->lastMergeItems().size(), 2);
    }

    void test_reset_clearsAllState()
    {
        m_model->updateModel(createTestItems(5));
        m_model->mergeHistoryItems(createTestItems(2, 1800000000));

        m_model->reset();

        QVERIFY(m_model->isEmpty());
        QVERIFY(!m_model->wasUpdateModelCalled());
        QVERIFY(!m_model->wasMergeHistoryItemsCalled());
        QCOMPARE(m_model->callCount(), 0);
    }
};

QTEST_APPLESS_MAIN(DapTxHistoryModelUnit)
#include "DapTxHistoryModel_unit_test.moc"

