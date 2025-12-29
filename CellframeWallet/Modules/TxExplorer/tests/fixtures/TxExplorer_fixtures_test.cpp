#include <QtTest/QtTest>
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonDocument>

#include "../unit/mocks/MockHistoryCacheManager.h"
#include "../unit/mocks/MockTxHistoryModel.h"
#include "../unit/mocks/MockModulesController.h"

/**
 * @brief Fixture tests for TxExplorer module
 * 
 * Tests cover:
 * - Test data generation helpers
 * - JSON fixture validation
 * - Mock object behavior verification
 * - Reusable test scenarios
 */
class TxExplorerFixtures : public QObject
{
    Q_OBJECT

private:
    MockHistoryCacheManager* m_cacheManager = nullptr;
    MockTxHistoryModel* m_historyModel = nullptr;
    MockWalletManager* m_walletManager = nullptr;

private slots:
    void init()
    {
        m_cacheManager = new MockHistoryCacheManager();
        m_historyModel = new MockTxHistoryModel();
        m_walletManager = new MockWalletManager();
    }

    void cleanup()
    {
        delete m_cacheManager;
        delete m_historyModel;
        delete m_walletManager;
        m_cacheManager = nullptr;
        m_historyModel = nullptr;
        m_walletManager = nullptr;
    }

    // ==================== Test Item Creation Fixtures ====================

    void test_fixture_createTestItem_defaultValues()
    {
        auto item = MockTxHistoryModel::createTestItem("test_tx", 1700000000);

        QCOMPARE(item.tx_hash, QString("test_tx"));
        QCOMPARE(item.date_to_secs, 1700000000LL);
        QCOMPARE(item.status, QString("confirmed"));
        QCOMPARE(item.value, QString("100.0"));
        QCOMPARE(item.network, QString("Backbone"));
        QCOMPARE(item.token, QString("CELL"));
        QCOMPARE(item.direction, QString("out"));
    }

    void test_fixture_createTestItem_customValues()
    {
        auto item = MockTxHistoryModel::createTestItem(
            "custom_tx", 1699000000, "pending", "500.5", "KelVPN");

        QCOMPARE(item.tx_hash, QString("custom_tx"));
        QCOMPARE(item.date_to_secs, 1699000000LL);
        QCOMPARE(item.status, QString("pending"));
        QCOMPARE(item.value, QString("500.5"));
        QCOMPARE(item.network, QString("KelVPN"));
    }

    void test_fixture_createTestItems_count()
    {
        auto items = MockTxHistoryModel::createTestItems(50);

        QCOMPARE(items.size(), 50);
    }

    void test_fixture_createTestItems_uniqueHashes()
    {
        auto items = MockTxHistoryModel::createTestItems(100);

        QSet<QString> hashes;
        for(const auto& item : items)
        {
            hashes.insert(item.tx_hash);
        }

        QCOMPARE(hashes.size(), 100);  // All unique
    }

    void test_fixture_createTestItems_sortedByDate()
    {
        auto items = MockTxHistoryModel::createTestItems(100);

        for(int i = 1; i < items.size(); i++)
        {
            QVERIFY(items[i - 1].date_to_secs >= items[i].date_to_secs);
        }
    }

    void test_fixture_createTestItems_dateSpacing()
    {
        qint64 startDate = 1700000000;
        auto items = MockTxHistoryModel::createTestItems(10, startDate);

        // Default spacing is 1 hour (3600 seconds)
        for(int i = 0; i < items.size(); i++)
        {
            QCOMPARE(items[i].date_to_secs, startDate - i * 3600);
        }
    }

    // ==================== Wallet Fixtures ====================

    void test_fixture_createTestWallet_basicInfo()
    {
        auto wallet = MockWalletManager::createTestWallet("TestWallet", {"Backbone"});

        QCOMPARE(wallet.name, QString("TestWallet"));
        QCOMPARE(wallet.status, QString("active"));
        QCOMPARE(wallet.walletInfo.size(), 1);
    }

    void test_fixture_createTestWallet_multipleNetworks()
    {
        auto wallet = MockWalletManager::createTestWallet(
            "MultiWallet", {"Backbone", "KelVPN", "riemann"});

        QCOMPARE(wallet.walletInfo.size(), 3);
        QVERIFY(wallet.walletInfo.contains("Backbone"));
        QVERIFY(wallet.walletInfo.contains("KelVPN"));
        QVERIFY(wallet.walletInfo.contains("riemann"));
    }

    void test_fixture_createTestWallet_addressFormat()
    {
        auto wallet = MockWalletManager::createTestWallet("AddrWallet", {"Backbone"});

        QString addr = wallet.walletInfo.value("Backbone").address;
        QVERIFY(addr.startsWith("Rj7J7MiX_"));
        QVERIFY(addr.contains("AddrWallet"));
        QVERIFY(addr.contains("Backbone"));
    }

    void test_fixture_createTestWallet_customStatus()
    {
        auto wallet = MockWalletManager::createTestWallet(
            "InactiveWallet", {"Backbone"}, "inactive");

        QCOMPARE(wallet.status, QString("inactive"));
    }

    // ==================== JSON Fixtures ====================

    void test_fixture_parseHistoryItem_validJson()
    {
        QJsonObject json;
        json["tx_hash"] = "json_tx";
        json["network"] = "Backbone";
        json["value"] = "100.0";
        json["status"] = "confirmed";
        json["date_to_secs"] = "1700000000";

        auto item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.tx_hash, QString("json_tx"));
        QCOMPARE(item.network, QString("Backbone"));
    }

    void test_fixture_parseHistoryItem_allFields()
    {
        QJsonObject json;
        json["tx_hash"] = "full_tx";
        json["tx_status"] = "success";
        json["network"] = "KelVPN";
        json["wallet_name"] = "FullWallet";
        json["date"] = "2024-01-01";
        json["date_to_secs"] = "1704067200";
        json["address"] = "Rj7J7TestAddr";
        json["status"] = "confirmed";
        json["token"] = "KEL";
        json["direction"] = "in";
        json["value"] = "1000.0";
        json["m_value"] = "1000000000";
        json["m_token"] = "KEL";
        json["m_direction"] = "in";
        json["fee"] = "0.001";
        json["fee_token"] = "KEL";
        json["fee_net"] = "0.0005";
        json["x_value"] = "2.5";
        json["x_token"] = "USDT";
        json["x_direction"] = "out";
        json["atom"] = "atom123";

        auto item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.tx_hash, QString("full_tx"));
        QCOMPARE(item.tx_status, QString("success"));
        QCOMPARE(item.network, QString("KelVPN"));
        QCOMPARE(item.m_value, QString("1000000000"));
        QCOMPARE(item.x_token, QString("USDT"));
    }

    // ==================== Mock Behavior Verification ====================

    void test_fixture_mockCacheManager_reset()
    {
        m_cacheManager->requestUpdate();
        m_cacheManager->requestMoreHistory();
        m_cacheManager->clearCache();

        QVERIFY(m_cacheManager->wasRequestUpdateCalled());
        QVERIFY(m_cacheManager->wasRequestMoreHistoryCalled());
        QVERIFY(m_cacheManager->wasClearCacheCalled());

        m_cacheManager->reset();

        QVERIFY(!m_cacheManager->wasRequestUpdateCalled());
        QVERIFY(!m_cacheManager->wasRequestMoreHistoryCalled());
        QVERIFY(!m_cacheManager->wasClearCacheCalled());
    }

    void test_fixture_mockHistoryModel_reset()
    {
        m_historyModel->updateModel(MockTxHistoryModel::createTestItems(10));
        // Use different startDate to ensure unique tx_hashes
        m_historyModel->mergeHistoryItems(MockTxHistoryModel::createTestItems(5, 1800000000));

        QVERIFY(m_historyModel->wasUpdateModelCalled());
        QVERIFY(m_historyModel->wasMergeHistoryItemsCalled());
        // 10 initial + 5 new with unique hashes = 15
        QCOMPARE(m_historyModel->size(), 15);

        m_historyModel->reset();

        QVERIFY(!m_historyModel->wasUpdateModelCalled());
        QVERIFY(!m_historyModel->wasMergeHistoryItemsCalled());
        QVERIFY(m_historyModel->isEmpty());
    }

    void test_fixture_mockWalletManager_reset()
    {
        auto wallet = MockWalletManager::createTestWallet("Test", {"Backbone"});
        m_walletManager->addWallet("Test", wallet);
        m_walletManager->setCurrentWallet("/path", "Test");

        QVERIFY(!m_walletManager->getCurrentWallet().second.isEmpty());

        m_walletManager->reset();

        QVERIFY(m_walletManager->getCurrentWallet().second.isEmpty());
    }

    // ==================== Reusable Test Scenarios ====================

    void test_fixture_scenario_initialLoad()
    {
        // Standard initial load scenario
        auto wallet = MockWalletManager::createTestWallet("InitWallet", {"Backbone"});
        m_walletManager->addWallet("InitWallet", wallet);
        m_walletManager->setCurrentWallet("/path", "InitWallet");

        auto history = MockTxHistoryModel::createTestItems(15);
        m_cacheManager->setMockHistory("InitWallet", history);
        m_historyModel->updateModel(history);
        m_cacheManager->setHasMoreData(true);

        QCOMPARE(m_historyModel->size(), 15);
        QVERIFY(m_cacheManager->hasMoreData("InitWallet"));
    }

    void test_fixture_scenario_pagination()
    {
        // Standard pagination scenario - use specific startDate to ensure unique hashes
        m_historyModel->updateModel(MockTxHistoryModel::createTestItems(20, 1700000000));
        m_cacheManager->setHasMoreData(true);

        // First page
        QCOMPARE(m_historyModel->size(), 20);

        // Load more - use different startDate for unique tx_hashes
        auto moreItems = MockTxHistoryModel::createTestItems(50, 1699000000);
        m_historyModel->mergeHistoryItems(moreItems);

        // 20 initial + 50 new with unique hashes = 70
        QCOMPARE(m_historyModel->size(), 70);
    }

    void test_fixture_scenario_walletSwitch()
    {
        // Wallet switch scenario
        auto wallet1 = MockWalletManager::createTestWallet("Wallet1", {"Backbone"});
        auto wallet2 = MockWalletManager::createTestWallet("Wallet2", {"KelVPN"});

        m_walletManager->addWallet("Wallet1", wallet1);
        m_walletManager->addWallet("Wallet2", wallet2);

        // Start with Wallet1
        m_walletManager->setCurrentWallet("/path", "Wallet1");
        m_historyModel->updateModel(MockTxHistoryModel::createTestItems(10));

        // Switch to Wallet2
        m_walletManager->setCurrentWallet("/path", "Wallet2");
        m_historyModel->clear();
        m_historyModel->updateModel(MockTxHistoryModel::createTestItems(25));

        QCOMPARE(m_walletManager->getCurrentWallet().second, QString("Wallet2"));
        QCOMPARE(m_historyModel->size(), 25);
    }

    void test_fixture_scenario_newTransaction()
    {
        // New transaction arrival scenario
        m_historyModel->updateModel(MockTxHistoryModel::createTestItems(20));

        QList<HistoryItem> newTx;
        newTx.append(MockTxHistoryModel::createTestItem("new_incoming", 1800000000));
        m_historyModel->mergeHistoryItems(newTx);

        QCOMPARE(m_historyModel->size(), 21);
        QCOMPARE(m_historyModel->at(0).tx_hash, QString("new_incoming"));
    }

    void test_fixture_scenario_statusUpdate()
    {
        // Transaction status update scenario
        m_historyModel->updateModel(MockTxHistoryModel::createTestItems(10));

        auto updateItem = m_historyModel->at(5);
        updateItem.status = "confirmed";
        updateItem.tx_status = "success";

        QList<HistoryItem> updates;
        updates.append(updateItem);
        m_historyModel->mergeHistoryItems(updates);

        QCOMPARE(m_historyModel->size(), 10);
        QCOMPARE(m_historyModel->lastUpdatedCount(), 1);
    }

    // ==================== Bulk Test Data ====================

    void test_fixture_bulkData_small()
    {
        auto items = MockTxHistoryModel::createTestItems(10);
        QCOMPARE(items.size(), 10);
    }

    void test_fixture_bulkData_medium()
    {
        auto items = MockTxHistoryModel::createTestItems(1000);
        QCOMPARE(items.size(), 1000);
    }

    void test_fixture_bulkData_large()
    {
        auto items = MockTxHistoryModel::createTestItems(10000);
        QCOMPARE(items.size(), 10000);
    }
};

QTEST_APPLESS_MAIN(TxExplorerFixtures)
#include "TxExplorer_fixtures_test.moc"

