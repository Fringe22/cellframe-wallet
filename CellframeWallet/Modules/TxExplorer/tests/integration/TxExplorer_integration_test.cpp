#include <QtTest/QtTest>
#include <QSignalSpy>

#include "../unit/mocks/MockHistoryCacheManager.h"
#include "../unit/mocks/MockTxHistoryModel.h"
#include "../unit/mocks/MockModulesController.h"

/**
 * @brief Integration tests for TxExplorer module
 * 
 * Tests cover:
 * - Interaction between CacheManager and HistoryModel
 * - Wallet changes propagation
 * - Network changes handling
 * - Full update cycle simulation
 * - Pagination workflow
 * - Error handling across components
 */
class TxExplorerIntegration : public QObject
{
    Q_OBJECT

private:
    MockHistoryCacheManager* m_cacheManager = nullptr;
    MockTxHistoryModel* m_historyModel = nullptr;
    MockWalletManager* m_walletManager = nullptr;
    MockModulesController* m_modulesController = nullptr;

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

    void setupTestWallet(const QString& walletName, const QStringList& networks)
    {
        auto walletInfo = MockWalletManager::createTestWallet(walletName, networks);
        m_walletManager->addWallet(walletName, walletInfo);
        m_walletManager->setCurrentWallet("/path/to/wallet", walletName);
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

    // ==================== CacheManager -> Model Integration ====================

    void test_historyDataChanged_updatesModel()
    {
        auto testHistory = createTestItems(10);
        m_cacheManager->setMockHistory("TestWallet", testHistory);

        // Simulate CacheManager emitting historyDataChanged
        QSignalSpy cacheSpy(m_cacheManager, &MockHistoryCacheManager::historyDataChanged);

        // Connect CacheManager signal to Model update
        connect(m_cacheManager, &MockHistoryCacheManager::historyDataChanged,
                [this](const QString& walletName, const QList<HistoryItem>& history)
                {
                    Q_UNUSED(walletName)
                    m_historyModel->updateModel(history);
                });

        m_cacheManager->emitHistoryDataChanged("TestWallet", testHistory);

        QCOMPARE(cacheSpy.count(), 1);
        QCOMPARE(m_historyModel->size(), 10);
    }

    void test_newTransactionsFound_mergesIntoModel()
    {
        // Initial model state
        m_historyModel->updateModel(createTestItems(5));
        QCOMPARE(m_historyModel->size(), 5);

        // Simulate new transactions from CacheManager
        QList<HistoryItem> newItems;
        newItems.append(createTestItem("new_tx_1", 1800000000));
        newItems.append(createTestItem("new_tx_2", 1800001000));

        connect(m_cacheManager, &MockHistoryCacheManager::historyDataChanged,
                [this](const QString&, const QList<HistoryItem>& history)
                {
                    m_historyModel->mergeHistoryItems(history);
                });

        // Full history including new items
        auto fullHistory = createTestItems(5);
        fullHistory.append(newItems);

        m_cacheManager->emitHistoryDataChanged("TestWallet", newItems);

        QCOMPARE(m_historyModel->size(), 7);
    }

    void test_moreHistoryLoaded_appendsToModel()
    {
        // Initial load
        m_historyModel->updateModel(createTestItems(20, 1700000000));
        QCOMPARE(m_historyModel->size(), 20);

        // Simulate loading more (older) transactions
        auto moreItems = createTestItems(50, 1699000000);

        connect(m_cacheManager, &MockHistoryCacheManager::historyDataChanged,
                [this](const QString&, const QList<HistoryItem>& history)
                {
                    m_historyModel->mergeHistoryItems(history);
                });

        m_cacheManager->emitHistoryDataChanged("TestWallet", moreItems);

        QCOMPARE(m_historyModel->size(), 70);
    }

    // ==================== Wallet Change Integration ====================

    void test_walletChange_clearsModelAndRequestsUpdate()
    {
        setupTestWallet("Wallet1", {"Backbone"});
        m_historyModel->updateModel(createTestItems(10));
        QCOMPARE(m_historyModel->size(), 10);

        // Simulate wallet change
        connect(m_walletManager, &MockWalletManager::currentWalletChanged,
                [this]()
                {
                    m_historyModel->clear();
                    m_cacheManager->requestUpdate();
                });

        setupTestWallet("Wallet2", {"KelVPN"});

        // Wallet1 data should be cleared
        QVERIFY(m_historyModel->isEmpty());
        QVERIFY(m_cacheManager->wasRequestUpdateCalled());
    }

    void test_walletChange_updatesAddresses()
    {
        setupTestWallet("MultiNetWallet", {"Backbone", "KelVPN", "riemann"});

        // Simulate updating addresses based on wallet info
        auto walletInfo = m_walletManager->getWalletInfo("MultiNetWallet");
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;

        for(auto it = walletInfo.walletInfo.constBegin();
            it != walletInfo.walletInfo.constEnd(); ++it)
        {
            MockHistoryCacheManager::WalletAddressInfo addr;
            addr.walletName = "MultiNetWallet";
            addr.network = it.key();
            addr.address = it.value().address;
            addresses.append(addr);
        }

        m_cacheManager->setWalletAddresses("MultiNetWallet", addresses);

        QCOMPARE(m_cacheManager->lastAddresses().size(), 3);
    }

    // ==================== Network Change Integration ====================

    void test_networkChange_verticalMode_updatesAddresses()
    {
        setupTestWallet("VertWallet", {"Backbone", "KelVPN"});
        m_walletManager->setCurrentNetwork("Backbone");

        // Simulate vertical mode network change
        QSignalSpy spy(m_walletManager, &MockWalletManager::currentNetworkChanged);

        connect(m_walletManager, &MockWalletManager::currentNetworkChanged,
                [this]()
                {
                    // In vertical mode, update addresses for new network only
                    QString currentNet = m_walletManager->getCurrentNetwork();
                    auto walletInfo = m_walletManager->getCurrentWalletInfo();

                    QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
                    if(walletInfo.walletInfo.contains(currentNet))
                    {
                        MockHistoryCacheManager::WalletAddressInfo addr;
                        addr.walletName = walletInfo.name;
                        addr.network = currentNet;
                        addr.address = walletInfo.walletInfo.value(currentNet).address;
                        addresses.append(addr);
                    }

                    m_cacheManager->setWalletAddresses(walletInfo.name, addresses);
                    m_cacheManager->requestUpdate();
                });

        m_walletManager->setCurrentNetwork("KelVPN");

        QCOMPARE(spy.count(), 1);
        QVERIFY(m_cacheManager->wasSetWalletAddressesCalled());
        QVERIFY(m_cacheManager->wasRequestUpdateCalled());
    }

    // ==================== Full Update Cycle Integration ====================

    void test_fullUpdateCycle()
    {
        // 1. Setup wallet
        setupTestWallet("CycleWallet", {"Backbone", "KelVPN"});

        // 2. Set addresses
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
        for(const auto& net : {"Backbone", "KelVPN"})
        {
            MockHistoryCacheManager::WalletAddressInfo addr;
            addr.walletName = "CycleWallet";
            addr.network = net;
            addr.address = QString("Addr_%1").arg(net);
            addresses.append(addr);
        }
        m_cacheManager->setWalletAddresses("CycleWallet", addresses);

        // 3. Request update
        m_cacheManager->requestUpdate();

        // 4. Simulate receiving history data
        auto history = createTestItems(15);
        m_cacheManager->setMockHistory("CycleWallet", history);

        connect(m_cacheManager, &MockHistoryCacheManager::historyDataChanged,
                [this](const QString&, const QList<HistoryItem>& h)
                {
                    m_historyModel->updateModel(h);
                });

        m_cacheManager->emitHistoryDataChanged("CycleWallet", history);

        // 5. Verify model updated
        QCOMPARE(m_historyModel->size(), 15);
        QVERIFY(m_cacheManager->wasSetWalletAddressesCalled());
        QVERIFY(m_cacheManager->wasRequestUpdateCalled());
    }

    // ==================== Pagination Workflow Integration ====================

    void test_paginationWorkflow()
    {
        setupTestWallet("PageWallet", {"Backbone"});

        // Initial load (15 items)
        auto initialItems = createTestItems(15, 1700000000);
        m_historyModel->updateModel(initialItems);
        m_cacheManager->setHasMoreData(true);

        QCOMPARE(m_historyModel->size(), 15);
        QVERIFY(m_cacheManager->hasMoreData("PageWallet"));

        // Request more
        m_cacheManager->setIsMoreUpdateMode(true);
        m_cacheManager->requestMoreHistory();

        // Simulate receiving more data
        auto moreItems = createTestItems(50, 1699000000);

        connect(m_cacheManager, &MockHistoryCacheManager::historyDataChanged,
                [this](const QString&, const QList<HistoryItem>& h)
                {
                    m_historyModel->mergeHistoryItems(h);
                });

        m_cacheManager->emitHistoryDataChanged("PageWallet", moreItems);

        QCOMPARE(m_historyModel->size(), 65);
        QVERIFY(m_cacheManager->wasRequestMoreHistoryCalled());
    }

    void test_paginationComplete_noMoreData()
    {
        setupTestWallet("CompleteWallet", {"Backbone"});

        m_historyModel->updateModel(createTestItems(30));
        m_cacheManager->setHasMoreData(true);

        // Request more
        m_cacheManager->requestMoreHistory();

        // Simulate receiving less than limit (pagination complete)
        auto lastItems = createTestItems(10, 1600000000);
        m_cacheManager->setHasMoreData(false);  // No more data

        connect(m_cacheManager, &MockHistoryCacheManager::historyDataChanged,
                [this](const QString&, const QList<HistoryItem>& h)
                {
                    m_historyModel->mergeHistoryItems(h);
                });

        m_cacheManager->emitHistoryDataChanged("CompleteWallet", lastItems);

        QVERIFY(!m_cacheManager->hasMoreData("CompleteWallet"));
    }

    // ==================== Error Handling Integration ====================

    void test_nodeNotWorking_clearsData()
    {
        setupTestWallet("NodeWallet", {"Backbone"});
        m_historyModel->updateModel(createTestItems(10));
        QCOMPARE(m_historyModel->size(), 10);

        connect(m_modulesController, &MockModulesController::nodeWorkingChanged,
                [this]()
                {
                    if(!m_modulesController->isNodeWorking())
                    {
                        m_historyModel->clear();
                        m_cacheManager->clearCache();
                    }
                });

        m_modulesController->setIsNodeWorking(false);

        QVERIFY(m_historyModel->isEmpty());
        QVERIFY(m_cacheManager->wasClearCacheCalled());
    }

    void test_nodeModeChanged_clearsCacheAndReloads()
    {
        m_historyModel->updateModel(createTestItems(10));

        connect(m_modulesController, &MockModulesController::sigNodeModeChagned,
                [this]()
                {
                    m_cacheManager->onNodeModeChanged();
                    m_historyModel->clear();
                });

        m_modulesController->emitSigNodeModeChanged();

        QVERIFY(m_cacheManager->wasNodeModeChangedCalled());
        QVERIFY(m_historyModel->isEmpty());
    }

    // ==================== Complex Scenarios ====================

    void test_rapidWalletSwitching()
    {
        for(int i = 0; i < 10; i++)
        {
            QString walletName = QString("Wallet_%1").arg(i);
            setupTestWallet(walletName, {"Backbone"});

            m_historyModel->clear();
            auto history = createTestItems(5);
            m_historyModel->updateModel(history);
        }

        QCOMPARE(m_historyModel->size(), 5);
    }

    void test_concurrentUpdates()
    {
        setupTestWallet("ConcurrentWallet", {"Backbone"});

        // Simulate multiple updates coming in
        for(int i = 0; i < 5; i++)
        {
            auto history = createTestItems(10, 1700000000 + i * 100000);
            m_cacheManager->setMockHistory("ConcurrentWallet", history);
        }

        // Only last update should be in cache
        QCOMPARE(m_cacheManager->getFullHistory("ConcurrentWallet").size(), 10);
    }

    void test_statusUpdatesDuringPagination()
    {
        m_historyModel->updateModel(createTestItems(20));

        // Simulate status update for existing transaction during pagination
        auto updateItem = m_historyModel->at(5);
        updateItem.status = "failed";

        QList<HistoryItem> updateItems;
        updateItems.append(updateItem);

        m_historyModel->mergeHistoryItems(updateItems);

        QCOMPARE(m_historyModel->size(), 20);  // Size unchanged
        QCOMPARE(m_historyModel->lastUpdatedCount(), 1);
    }

    void test_networkDeletion_clearsRelatedCache()
    {
        // Simulate deleting networks
        m_cacheManager->deleteNetworks({"OldNetwork", "DeprecatedNetwork"});

        QCOMPARE(m_cacheManager->deletedNetworks().size(), 2);
    }

    void test_walletInfoChanged_triggersUpdate()
    {
        setupTestWallet("InfoWallet", {"Backbone"});

        bool updateTriggered = false;
        connect(m_walletManager, &MockWalletManager::walletInfoChanged,
                [&updateTriggered, this](const QString& wallet, const QString&)
                {
                    if(m_walletManager->getCurrentWallet().second == wallet)
                    {
                        m_cacheManager->requestUpdate();
                        updateTriggered = true;
                    }
                });

        m_walletManager->emitWalletInfoChanged("InfoWallet", "Backbone");

        QVERIFY(updateTriggered);
        QVERIFY(m_cacheManager->wasRequestUpdateCalled());
    }

    // ==================== Performance Integration ====================

    void test_largeHistoryMerge()
    {
        m_historyModel->updateModel(createTestItems(1000, 1700000000));

        auto newItems = createTestItems(500, 1800000000);
        m_historyModel->mergeHistoryItems(newItems);

        QCOMPARE(m_historyModel->size(), 1500);
    }

    void test_frequentSmallUpdates()
    {
        m_historyModel->updateModel(createTestItems(100));

        for(int i = 0; i < 50; i++)
        {
            QList<HistoryItem> newItem;
            newItem.append(createTestItem(QString("freq_%1").arg(i), 1800000000 + i));
            m_historyModel->mergeHistoryItems(newItem);
        }

        QCOMPARE(m_historyModel->size(), 150);
    }
};

QTEST_APPLESS_MAIN(TxExplorerIntegration)
#include "TxExplorer_integration_test.moc"

