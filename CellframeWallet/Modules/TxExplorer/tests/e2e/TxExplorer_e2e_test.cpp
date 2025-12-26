#include <QtTest/QtTest>
#include <QSignalSpy>

#include "../unit/mocks/MockHistoryCacheManager.h"
#include "../unit/mocks/MockTxHistoryModel.h"
#include "../unit/mocks/MockModulesController.h"

/**
 * @brief End-to-end tests for TxExplorer module
 * 
 * Tests cover complete user scenarios:
 * - Full application startup with history loading
 * - User navigating between wallets
 * - User scrolling and loading more history
 * - User changing networks in vertical mode
 * - Handling network connectivity issues
 * - Real-world data patterns
 */
class TxExplorerE2E : public QObject
{
    Q_OBJECT

private:
    MockHistoryCacheManager* m_cacheManager = nullptr;
    MockTxHistoryModel* m_historyModel = nullptr;
    MockWalletManager* m_walletManager = nullptr;
    MockModulesController* m_modulesController = nullptr;

    QList<HistoryItem> createTestItems(int count, qint64 startDate = 1700000000)
    {
        return MockTxHistoryModel::createTestItems(count, startDate);
    }

    void setupTestWallet(const QString& walletName, const QStringList& networks)
    {
        auto walletInfo = MockWalletManager::createTestWallet(walletName, networks);
        m_walletManager->addWallet(walletName, walletInfo);
        m_walletManager->setCurrentWallet("/path/to/wallet", walletName);
    }

    void simulateAppStartup()
    {
        // 1. Initialize modules
        m_modulesController->emitInitDone();

        // 2. Setup wallet
        setupTestWallet("MainWallet", {"Backbone", "KelVPN"});

        // 3. Request initial history
        m_cacheManager->requestUpdate();

        // 4. Receive initial history
        auto history = createTestItems(15);
        m_cacheManager->setMockHistory("MainWallet", history);
        m_historyModel->updateModel(history);

        // 5. Mark as having more data
        m_cacheManager->setHasMoreData(true);
    }

private slots:
    void init()
    {
        m_cacheManager = new MockHistoryCacheManager();
        m_historyModel = new MockTxHistoryModel();
        m_walletManager = new MockWalletManager();
        m_modulesController = new MockModulesController();
    }

    void cleanup()
    {
        delete m_cacheManager;
        delete m_historyModel;
        delete m_walletManager;
        delete m_modulesController;
        m_cacheManager = nullptr;
        m_historyModel = nullptr;
        m_walletManager = nullptr;
        m_modulesController = nullptr;
    }

    // ==================== Application Startup Scenarios ====================

    void test_e2e_appStartup_firstLaunch()
    {
        // Simulate first app launch with no cached data
        m_modulesController->emitInitDone();

        setupTestWallet("FirstWallet", {"Backbone"});

        // No cached data
        m_cacheManager->setHasCachedData(false);

        // Request update
        m_cacheManager->requestUpdate();

        // Receive first batch
        auto history = createTestItems(15);
        m_historyModel->updateModel(history);

        QCOMPARE(m_historyModel->size(), 15);
        QVERIFY(m_cacheManager->wasRequestUpdateCalled());
    }

    void test_e2e_appStartup_withCachedData()
    {
        // Simulate app launch with existing cached data
        m_modulesController->emitInitDone();

        setupTestWallet("CachedWallet", {"Backbone"});

        // Has cached data
        m_cacheManager->setHasCachedData(true);
        auto cachedHistory = createTestItems(50);
        m_cacheManager->setMockHistory("CachedWallet", cachedHistory);

        // Load from cache immediately
        m_historyModel->updateModel(cachedHistory);

        // Then request fresh update
        m_cacheManager->requestUpdate();

        QCOMPARE(m_historyModel->size(), 50);
        QVERIFY(m_cacheManager->hasCachedData("CachedWallet"));
    }

    // ==================== User Navigation Scenarios ====================

    void test_e2e_switchBetweenWallets()
    {
        simulateAppStartup();
        QCOMPARE(m_historyModel->size(), 15);

        // User switches to another wallet
        setupTestWallet("SecondWallet", {"KelVPN"});

        // Clear old data
        m_historyModel->clear();

        // Load new wallet data
        auto secondHistory = createTestItems(25, 1699000000);
        m_cacheManager->setMockHistory("SecondWallet", secondHistory);
        m_historyModel->updateModel(secondHistory);

        QCOMPARE(m_historyModel->size(), 25);
    }

    void test_e2e_switchBackToOriginalWallet()
    {
        simulateAppStartup();

        // Switch to second wallet
        setupTestWallet("TempWallet", {"riemann"});
        m_historyModel->clear();
        m_historyModel->updateModel(createTestItems(10));

        // Switch back to first wallet (with cached data)
        m_walletManager->setCurrentWallet("/path", "MainWallet");
        auto cachedMain = m_cacheManager->getFullHistory("MainWallet");
        m_historyModel->updateModel(cachedMain);

        QCOMPARE(m_historyModel->size(), 15);
    }

    // ==================== Scrolling and Pagination Scenarios ====================

    void test_e2e_userScrollsToLoadMore()
    {
        simulateAppStartup();
        QCOMPARE(m_historyModel->size(), 15);

        // User scrolls to bottom, triggering load more
        m_cacheManager->setIsMoreUpdateMode(true);
        m_cacheManager->requestMoreHistory();

        // Receive more history
        auto moreHistory = createTestItems(50, 1699000000);
        m_historyModel->mergeHistoryItems(moreHistory);

        QCOMPARE(m_historyModel->size(), 65);
        QVERIFY(m_cacheManager->wasRequestMoreHistoryCalled());
    }

    void test_e2e_userScrollsMultipleTimes()
    {
        simulateAppStartup();

        // First scroll
        m_historyModel->mergeHistoryItems(createTestItems(50, 1699000000));
        QCOMPARE(m_historyModel->size(), 65);

        // Second scroll
        m_historyModel->mergeHistoryItems(createTestItems(50, 1698000000));
        QCOMPARE(m_historyModel->size(), 115);

        // Third scroll - no more data
        m_cacheManager->setHasMoreData(false);
        m_historyModel->mergeHistoryItems(createTestItems(20, 1697000000));
        QCOMPARE(m_historyModel->size(), 135);
    }

    void test_e2e_scrollAfterWalletSwitch()
    {
        simulateAppStartup();

        // Switch wallet
        setupTestWallet("ScrollWallet", {"Backbone"});
        m_historyModel->clear();
        // Use explicit startDate for clarity
        m_historyModel->updateModel(createTestItems(20, 1700000000));

        // Scroll in new wallet - use different startDate for unique tx_hashes
        m_cacheManager->setHasMoreData(true);
        m_historyModel->mergeHistoryItems(createTestItems(30, 1699000000));

        // 20 + 30 = 50 (unique hashes due to different startDates)
        QCOMPARE(m_historyModel->size(), 50);
    }

    // ==================== Network Change Scenarios (Vertical Mode) ====================

    void test_e2e_switchNetworkVerticalMode()
    {
        m_modulesController->emitInitDone();
        setupTestWallet("VertWallet", {"Backbone", "KelVPN", "riemann"});
        m_walletManager->setCurrentNetwork("Backbone");

        // Load Backbone history
        m_historyModel->updateModel(createTestItems(20));
        QCOMPARE(m_historyModel->size(), 20);

        // User switches to KelVPN
        m_walletManager->setCurrentNetwork("KelVPN");
        m_historyModel->clear();
        m_cacheManager->requestUpdate();

        // Receive KelVPN history
        m_historyModel->updateModel(createTestItems(10, 1698000000));

        QCOMPARE(m_historyModel->size(), 10);
        QCOMPARE(m_walletManager->getCurrentNetwork(), QString("KelVPN"));
    }

    // ==================== Network Connectivity Issues ====================

    void test_e2e_nodeGoesOffline()
    {
        simulateAppStartup();
        QCOMPARE(m_historyModel->size(), 15);

        // Node goes offline
        m_modulesController->setIsNodeWorking(false);

        // Data should remain visible (from cache)
        // But user should see offline indicator
        QVERIFY(!m_modulesController->isNodeWorking());
        QCOMPARE(m_historyModel->size(), 15);  // Data preserved
    }

    void test_e2e_nodeComesBackOnline()
    {
        simulateAppStartup();

        // Node goes offline
        m_modulesController->setIsNodeWorking(false);

        // Node comes back
        m_modulesController->setIsNodeWorking(true);
        m_cacheManager->requestUpdate();

        // Receive fresh data with updates
        auto freshHistory = createTestItems(20);
        freshHistory[0].status = "updated";  // Status changed

        m_historyModel->mergeHistoryItems(freshHistory);

        QVERIFY(m_modulesController->isNodeWorking());
        QCOMPARE(m_historyModel->size(), 20);
    }

    void test_e2e_nodeModeChange()
    {
        simulateAppStartup();

        // Node mode changes (e.g., local to remote)
        m_cacheManager->onNodeModeChanged();
        m_historyModel->clear();

        // Request fresh data
        m_cacheManager->requestUpdate();
        m_historyModel->updateModel(createTestItems(10));

        QVERIFY(m_cacheManager->wasNodeModeChangedCalled());
        QCOMPARE(m_historyModel->size(), 10);
    }

    // ==================== Real-World Data Patterns ====================

    void test_e2e_newTransactionArrives()
    {
        simulateAppStartup();
        QCOMPARE(m_historyModel->size(), 15);

        // New transaction arrives
        QList<HistoryItem> newTx;
        auto item = MockTxHistoryModel::createTestItem("new_incoming_tx", 1800000000);
        item.direction = "in";
        item.value = "1000.0";
        newTx.append(item);

        m_historyModel->mergeHistoryItems(newTx);

        QCOMPARE(m_historyModel->size(), 16);
        QCOMPARE(m_historyModel->at(0).tx_hash, QString("new_incoming_tx"));
    }

    void test_e2e_transactionStatusChange()
    {
        simulateAppStartup();

        // Transaction status changes from pending to confirmed
        QString txHash = m_historyModel->at(5).tx_hash;

        QList<HistoryItem> updateItem;
        auto item = m_historyModel->at(5);
        item.status = "confirmed";
        item.tx_status = "success";
        updateItem.append(item);

        m_historyModel->mergeHistoryItems(updateItem);

        QCOMPARE(m_historyModel->size(), 15);  // No new item
        QCOMPARE(m_historyModel->lastUpdatedCount(), 1);
    }

    void test_e2e_multipleNetworksActivity()
    {
        m_modulesController->emitInitDone();
        setupTestWallet("MultiNetWallet", {"Backbone", "KelVPN"});

        // History from multiple networks
        QList<HistoryItem> multiNetHistory;

        for(int i = 0; i < 10; i++)
        {
            auto item = MockTxHistoryModel::createTestItem(
                QString("backbone_tx_%1").arg(i),
                1700000000 - i * 3600
            );
            item.network = "Backbone";
            multiNetHistory.append(item);
        }

        for(int i = 0; i < 8; i++)
        {
            auto item = MockTxHistoryModel::createTestItem(
                QString("kelvpn_tx_%1").arg(i),
                1700000000 - i * 4000
            );
            item.network = "KelVPN";
            multiNetHistory.append(item);
        }

        m_historyModel->updateModel(multiNetHistory);

        QCOMPARE(m_historyModel->size(), 18);
    }

    // ==================== Error Recovery Scenarios ====================

    void test_e2e_recoverFromEmptyResponse()
    {
        simulateAppStartup();

        // Receive empty response (network issue or no data)
        QList<HistoryItem> emptyHistory;
        m_historyModel->mergeHistoryItems(emptyHistory);

        // Should preserve existing data
        QCOMPARE(m_historyModel->size(), 15);
    }

    void test_e2e_handleDuplicateTransactions()
    {
        simulateAppStartup();

        // Receive duplicate transactions (already in model)
        auto existingHistory = createTestItems(15);
        m_historyModel->mergeHistoryItems(existingHistory);

        // Size should remain the same
        QCOMPARE(m_historyModel->size(), 15);
    }

    // ==================== Edge Cases ====================

    void test_e2e_veryLongSession()
    {
        simulateAppStartup();

        // Simulate many updates over long session
        for(int i = 0; i < 100; i++)
        {
            m_cacheManager->requestUpdate();
        }

        QCOMPARE(m_cacheManager->callCount() - 1, 100);  // -1 for initial request
    }

    void test_e2e_rapidWalletSwitching()
    {
        m_modulesController->emitInitDone();

        for(int i = 0; i < 20; i++)
        {
            QString walletName = QString("RapidWallet_%1").arg(i);
            setupTestWallet(walletName, {"Backbone"});
            m_historyModel->clear();
            m_historyModel->updateModel(createTestItems(5));
        }

        // Should handle gracefully
        QCOMPARE(m_historyModel->size(), 5);
    }
};

QTEST_APPLESS_MAIN(TxExplorerE2E)
#include "TxExplorer_e2e_test.moc"

