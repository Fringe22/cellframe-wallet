#include <QtTest/QtTest>
#include <QElapsedTimer>

#include "../unit/mocks/MockHistoryCacheManager.h"
#include "../unit/mocks/MockTxHistoryModel.h"

/**
 * @brief Performance tests for TxExplorer module
 * 
 * Tests cover:
 * - Model update performance with large datasets
 * - Merge operation performance
 * - Cache lookup performance
 * - Memory efficiency
 * - Benchmark baselines
 */
class TxExplorerPerformance : public QObject
{
    Q_OBJECT

private:
    MockHistoryCacheManager* m_cacheManager = nullptr;
    MockTxHistoryModel* m_historyModel = nullptr;

    QList<HistoryItem> createTestItems(int count, qint64 startDate = 1700000000)
    {
        return MockTxHistoryModel::createTestItems(count, startDate);
    }

private slots:
    void init()
    {
        m_cacheManager = new MockHistoryCacheManager();
        m_historyModel = new MockTxHistoryModel();
    }

    void cleanup()
    {
        delete m_cacheManager;
        delete m_historyModel;
        m_cacheManager = nullptr;
        m_historyModel = nullptr;
    }

    // ==================== Model Update Performance ====================

    void test_perf_updateModel_100items()
    {
        QElapsedTimer timer;
        timer.start();

        auto items = createTestItems(100);
        m_historyModel->updateModel(items);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_historyModel->size(), 100);
        QVERIFY2(elapsed < 100, qPrintable(QString("Update 100 items took %1ms, expected <100ms").arg(elapsed)));
    }

    void test_perf_updateModel_1000items()
    {
        QElapsedTimer timer;
        timer.start();

        auto items = createTestItems(1000);
        m_historyModel->updateModel(items);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_historyModel->size(), 1000);
        QVERIFY2(elapsed < 200, qPrintable(QString("Update 1000 items took %1ms, expected <200ms").arg(elapsed)));
    }

    void test_perf_updateModel_10000items()
    {
        QElapsedTimer timer;
        timer.start();

        auto items = createTestItems(10000);
        m_historyModel->updateModel(items);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_historyModel->size(), 10000);
        QVERIFY2(elapsed < 1000, qPrintable(QString("Update 10000 items took %1ms, expected <1000ms").arg(elapsed)));
    }

    // ==================== Merge Performance ====================

    void test_perf_merge_singleItem()
    {
        m_historyModel->updateModel(createTestItems(1000));

        QElapsedTimer timer;
        timer.start();

        QList<HistoryItem> newItem;
        newItem.append(MockTxHistoryModel::createTestItem("new_single", 1800000000));
        m_historyModel->mergeHistoryItems(newItem);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_historyModel->size(), 1001);
        QVERIFY2(elapsed < 50, qPrintable(QString("Merge single item took %1ms, expected <50ms").arg(elapsed)));
    }

    void test_perf_merge_100items_into_1000()
    {
        m_historyModel->updateModel(createTestItems(1000));

        QElapsedTimer timer;
        timer.start();

        auto newItems = createTestItems(100, 1800000000);
        m_historyModel->mergeHistoryItems(newItems);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_historyModel->size(), 1100);
        QVERIFY2(elapsed < 200, qPrintable(QString("Merge 100 into 1000 took %1ms, expected <200ms").arg(elapsed)));
    }

    void test_perf_merge_statusUpdate_inLargeModel()
    {
        m_historyModel->updateModel(createTestItems(5000));

        // Update item in the middle
        auto updateItem = m_historyModel->at(2500);
        updateItem.status = "failed";

        QElapsedTimer timer;
        timer.start();

        QList<HistoryItem> updates;
        updates.append(updateItem);
        m_historyModel->mergeHistoryItems(updates);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_historyModel->lastUpdatedCount(), 1);
        QVERIFY2(elapsed < 100, qPrintable(QString("Status update in 5000 took %1ms, expected <100ms").arg(elapsed)));
    }

    void test_perf_frequentSmallMerges()
    {
        m_historyModel->updateModel(createTestItems(500));

        QElapsedTimer timer;
        timer.start();

        // 100 small merges
        for(int i = 0; i < 100; i++)
        {
            QList<HistoryItem> item;
            item.append(MockTxHistoryModel::createTestItem(
                QString("freq_%1").arg(i), 1800000000 + i));
            m_historyModel->mergeHistoryItems(item);
        }

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_historyModel->size(), 600);
        QVERIFY2(elapsed < 500, qPrintable(QString("100 small merges took %1ms, expected <500ms").arg(elapsed)));
    }

    // ==================== Cache Performance ====================

    void test_perf_cacheLookup_singleWallet()
    {
        m_cacheManager->setMockHistory("TestWallet", createTestItems(1000));

        QElapsedTimer timer;
        timer.start();

        for(int i = 0; i < 1000; i++)
        {
            auto history = m_cacheManager->getFullHistory("TestWallet");
            Q_UNUSED(history)
        }

        qint64 elapsed = timer.elapsed();

        QVERIFY2(elapsed < 500, qPrintable(QString("1000 cache lookups took %1ms, expected <500ms").arg(elapsed)));
    }

    void test_perf_setWalletAddresses_many()
    {
        QElapsedTimer timer;
        timer.start();

        for(int i = 0; i < 100; i++)
        {
            QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
            for(int j = 0; j < 10; j++)
            {
                MockHistoryCacheManager::WalletAddressInfo addr;
                addr.walletName = QString("Wallet_%1").arg(i);
                addr.network = QString("Network_%1").arg(j);
                addr.address = QString("Addr_%1_%2").arg(i).arg(j);
                addresses.append(addr);
            }
            m_cacheManager->setWalletAddresses(QString("Wallet_%1").arg(i), addresses);
        }

        qint64 elapsed = timer.elapsed();

        QVERIFY2(elapsed < 200, qPrintable(QString("100 address sets took %1ms, expected <200ms").arg(elapsed)));
    }

    // ==================== Worst Case Scenarios ====================

    void test_perf_worstCase_allDuplicates()
    {
        auto items = createTestItems(1000);
        m_historyModel->updateModel(items);

        QElapsedTimer timer;
        timer.start();

        // Try to merge same items (all duplicates)
        m_historyModel->mergeHistoryItems(items);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_historyModel->size(), 1000);  // No change
        QVERIFY2(elapsed < 200, qPrintable(QString("Merge 1000 duplicates took %1ms, expected <200ms").arg(elapsed)));
    }

    void test_perf_worstCase_insertAtBeginning()
    {
        m_historyModel->updateModel(createTestItems(5000));

        QElapsedTimer timer;
        timer.start();

        // Insert 100 items at the beginning (worst case for sorted insert)
        auto newItems = createTestItems(100, 1900000000);  // Newest dates
        m_historyModel->mergeHistoryItems(newItems);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_historyModel->size(), 5100);
        QVERIFY2(elapsed < 500, qPrintable(QString("Insert 100 at beginning of 5000 took %1ms, expected <500ms").arg(elapsed)));
    }

    // ==================== Benchmark Tests ====================

    void test_benchmark_modelClear()
    {
        m_historyModel->updateModel(createTestItems(10000));

        QElapsedTimer timer;
        timer.start();

        m_historyModel->clear();

        qint64 elapsed = timer.elapsed();

        QVERIFY(m_historyModel->isEmpty());
        QVERIFY2(elapsed < 50, qPrintable(QString("Clear 10000 items took %1ms, expected <50ms").arg(elapsed)));
    }

    void test_benchmark_requestUpdate()
    {
        QElapsedTimer timer;
        timer.start();

        for(int i = 0; i < 10000; i++)
        {
            m_cacheManager->requestUpdate();
        }

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_cacheManager->callCount(), 10000);
        QVERIFY2(elapsed < 100, qPrintable(QString("10000 requestUpdate calls took %1ms, expected <100ms").arg(elapsed)));
    }

    void test_benchmark_itemAccess()
    {
        m_historyModel->updateModel(createTestItems(10000));

        QElapsedTimer timer;
        timer.start();

        for(int i = 0; i < 10000; i++)
        {
            auto item = m_historyModel->value(i);
            Q_UNUSED(item.tx_hash)
        }

        qint64 elapsed = timer.elapsed();

        QVERIFY2(elapsed < 100, qPrintable(QString("10000 item accesses took %1ms, expected <100ms").arg(elapsed)));
    }

    // ==================== Memory Efficiency ====================

    void test_perf_memoryEfficiency_largeDataset()
    {
        // Create large dataset
        auto items = createTestItems(50000);

        QElapsedTimer timer;
        timer.start();

        m_historyModel->updateModel(items);

        qint64 elapsed = timer.elapsed();

        QCOMPARE(m_historyModel->size(), 50000);
        QVERIFY2(elapsed < 2000, qPrintable(QString("Load 50000 items took %1ms, expected <2000ms").arg(elapsed)));
    }

    void test_perf_repeatedUpdateCycle()
    {
        QElapsedTimer timer;
        timer.start();

        // Simulate 50 update cycles
        for(int cycle = 0; cycle < 50; cycle++)
        {
            m_historyModel->clear();
            m_historyModel->updateModel(createTestItems(100));

            // Small merges
            for(int i = 0; i < 10; i++)
            {
                QList<HistoryItem> newItem;
                newItem.append(MockTxHistoryModel::createTestItem(
                    QString("cycle_%1_item_%2").arg(cycle).arg(i),
                    1800000000 + cycle * 1000 + i
                ));
                m_historyModel->mergeHistoryItems(newItem);
            }
        }

        qint64 elapsed = timer.elapsed();

        QVERIFY2(elapsed < 2000, qPrintable(QString("50 update cycles took %1ms, expected <2000ms").arg(elapsed)));
    }
};

QTEST_APPLESS_MAIN(TxExplorerPerformance)
#include "TxExplorer_performance_test.moc"

