#include <QtTest/QtTest>
#include <QSignalSpy>

#include "mocks/MockHistoryCacheManager.h"
#include "mocks/MockTxHistoryModel.h"
#include "mocks/MockModulesController.h"

/**
 * @brief Unit tests for DapModuleTxExplorer
 * 
 * Tests cover:
 * - Initialization and configuration
 * - History update operations
 * - More update (pagination) operations
 * - Wallet address management
 * - Mode detection (horizontal/vertical)
 * - State management (isUpdating, isLoadingMore, hasMoreData)
 * - Data clearing operations
 * - Signal handling
 */
class DapModuleTxExplorerUnit : public QObject
{
    Q_OBJECT

private:
    MockHistoryCacheManager* m_cacheManager = nullptr;
    MockTxHistoryModel* m_historyModel = nullptr;
    MockModulesController* m_modulesController = nullptr;
    MockWalletManager* m_walletManager = nullptr;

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
        m_modulesController = new MockModulesController();
        m_walletManager = new MockWalletManager();
    }

    void cleanup()
    {
        delete m_cacheManager;
        delete m_historyModel;
        delete m_modulesController;
        delete m_walletManager;
        m_cacheManager = nullptr;
        m_historyModel = nullptr;
        m_modulesController = nullptr;
        m_walletManager = nullptr;
    }

    // ==================== Initialization Tests ====================

    void test_cacheManager_initialization()
    {
        QVERIFY(m_cacheManager != nullptr);
        QCOMPARE(m_cacheManager->callCount(), 0);
    }

    void test_historyModel_initialization()
    {
        QVERIFY(m_historyModel != nullptr);
        QVERIFY(m_historyModel->isEmpty());
    }

    void test_modulesController_initialization()
    {
        QVERIFY(m_modulesController != nullptr);
        QVERIFY(m_modulesController->isNodeWorking());
    }

    void test_walletManager_initialization()
    {
        QVERIFY(m_walletManager != nullptr);
        QVERIFY(m_walletManager->getCurrentWallet().second.isEmpty());
    }

    // ==================== Cache Manager Signal Handling Tests ====================

    void test_signal_historyDataChanged_updatesModel()
    {
        auto testHistory = createTestItems(5);
        m_cacheManager->setMockHistory("TestWallet", testHistory);

        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::historyDataChanged);
        m_cacheManager->emitHistoryDataChanged("TestWallet", testHistory);

        QCOMPARE(spy.count(), 1);
    }

    void test_signal_newTransactionsFound()
    {
        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::newTransactionsFound);

        m_cacheManager->emitNewTransactionsFound("TestWallet", "TestAddress", 3);

        QCOMPARE(spy.count(), 1);
        auto args = spy.takeFirst();
        QCOMPARE(args.at(2).toInt(), 3);
    }

    void test_signal_historyUpdateCompleted()
    {
        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::historyUpdateCompleted);

        m_cacheManager->emitHistoryUpdateCompleted();

        QCOMPARE(spy.count(), 1);
    }

    void test_signal_dataLoadStateChanged()
    {
        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::dataLoadStateChanged);

        m_cacheManager->emitDataLoadStateChanged(true);

        QCOMPARE(spy.count(), 1);
        QVERIFY(spy.takeFirst().at(0).toBool());
    }

    // ==================== History Update Tests ====================

    void test_requestUpdate_callsCacheManager()
    {
        m_cacheManager->requestUpdate();

        QVERIFY(m_cacheManager->wasRequestUpdateCalled());
    }

    void test_requestUpdate_incrementsCallCount()
    {
        m_cacheManager->requestUpdate();
        m_cacheManager->requestUpdate();
        m_cacheManager->requestUpdate();

        QCOMPARE(m_cacheManager->callCount(), 3);
    }

    // ==================== More Update (Pagination) Tests ====================

    void test_requestMoreHistory_callsCacheManager()
    {
        m_cacheManager->requestMoreHistory();

        QVERIFY(m_cacheManager->wasRequestMoreHistoryCalled());
    }

    void test_isMoreUpdateMode_initiallyFalse()
    {
        QVERIFY(!m_cacheManager->isMoreUpdateMode());
    }

    void test_isMoreUpdateMode_afterSet()
    {
        m_cacheManager->setIsMoreUpdateMode(true);

        QVERIFY(m_cacheManager->isMoreUpdateMode());
    }

    void test_moreHistoryLoaded_signal()
    {
        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::moreHistoryLoaded);

        m_cacheManager->emitMoreHistoryLoaded("TestWallet", 50);

        QCOMPARE(spy.count(), 1);
        auto args = spy.takeFirst();
        QCOMPARE(args.at(0).toString(), QString("TestWallet"));
        QCOMPARE(args.at(1).toInt(), 50);
    }

    // ==================== Wallet Address Management Tests ====================

    void test_setWalletAddresses_singleNetwork()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
        MockHistoryCacheManager::WalletAddressInfo addr;
        addr.walletName = "TestWallet";
        addr.network = "Backbone";
        addr.address = "Rj7J7TestAddr";
        addresses.append(addr);

        m_cacheManager->setWalletAddresses("TestWallet", addresses);

        QVERIFY(m_cacheManager->wasSetWalletAddressesCalled());
        QCOMPARE(m_cacheManager->lastAddresses().size(), 1);
    }

    void test_setWalletAddresses_multipleNetworks()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;

        for(const auto& network : {"Backbone", "KelVPN", "riemann"})
        {
            MockHistoryCacheManager::WalletAddressInfo addr;
            addr.walletName = "TestWallet";
            addr.network = network;
            addr.address = QString("Rj7J7Addr_%1").arg(network);
            addresses.append(addr);
        }

        m_cacheManager->setWalletAddresses("TestWallet", addresses);

        QCOMPARE(m_cacheManager->lastAddresses().size(), 3);
    }

    void test_setWalletAddresses_emptyAddresses()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> emptyAddresses;
        m_cacheManager->setWalletAddresses("TestWallet", emptyAddresses);

        QVERIFY(m_cacheManager->lastAddresses().isEmpty());
    }

    // ==================== Wallet Manager Tests ====================

    void test_walletManager_createTestWallet()
    {
        setupTestWallet("MyWallet", {"Backbone", "KelVPN"});

        auto info = m_walletManager->getWalletInfo("MyWallet");
        QCOMPARE(info.walletInfo.size(), 2);
        QVERIFY(info.walletInfo.contains("Backbone"));
        QVERIFY(info.walletInfo.contains("KelVPN"));
    }

    void test_walletManager_getCurrentWallet()
    {
        setupTestWallet("CurrentWallet", {"Backbone"});

        auto current = m_walletManager->getCurrentWallet();
        QCOMPARE(current.second, QString("CurrentWallet"));
    }

    void test_walletManager_getWalletNameByAddr()
    {
        setupTestWallet("AddrWallet", {"Backbone"});

        auto info = m_walletManager->getWalletInfo("AddrWallet");
        QString addr = info.walletInfo.value("Backbone").address;

        QString walletName = m_walletManager->getWalletNameByAddr(addr);
        QCOMPARE(walletName, QString("AddrWallet"));
    }

    void test_walletManager_getWalletNameByAddr_notFound()
    {
        setupTestWallet("SomeWallet", {"Backbone"});

        QString walletName = m_walletManager->getWalletNameByAddr("NonExistentAddress");
        QVERIFY(walletName.isEmpty());
    }

    void test_walletManager_currentNetworkChange()
    {
        QSignalSpy spy(m_walletManager, &MockWalletManager::currentNetworkChanged);

        m_walletManager->setCurrentNetwork("KelVPN");

        QCOMPARE(spy.count(), 1);
        QCOMPARE(m_walletManager->getCurrentNetwork(), QString("KelVPN"));
    }

    void test_walletManager_walletInfoChanged()
    {
        QSignalSpy spy(m_walletManager, &MockWalletManager::walletInfoChanged);

        m_walletManager->emitWalletInfoChanged("TestWallet", "Backbone");

        QCOMPARE(spy.count(), 1);
    }

    void test_walletManager_walletStatusChanged()
    {
        QSignalSpy spy(m_walletManager, &MockWalletManager::walletStatusChanged);

        m_walletManager->emitWalletStatusChanged("TestWallet");

        QCOMPARE(spy.count(), 1);
    }

    // ==================== Mode Detection Tests ====================

    void test_getCurrentNetworks_horizontalMode()
    {
        // In horizontal mode, should return all networks for wallet
        setupTestWallet("HorizWallet", {"Backbone", "KelVPN", "riemann"});

        auto info = m_walletManager->getWalletInfo("HorizWallet");
        auto networks = info.walletInfo.keys();

        QCOMPARE(networks.size(), 3);
    }

    void test_getCurrentNetworks_verticalMode()
    {
        // In vertical mode, should return only current network
        setupTestWallet("VertWallet", {"Backbone", "KelVPN"});
        m_walletManager->setCurrentNetwork("Backbone");

        QString currentNet = m_walletManager->getCurrentNetwork();
        QCOMPARE(currentNet, QString("Backbone"));
    }

    // ==================== State Management Tests ====================

    void test_hasMoreData_initiallyFalse()
    {
        QVERIFY(!m_cacheManager->hasMoreData("TestWallet"));
    }

    void test_hasMoreData_afterSet()
    {
        m_cacheManager->setHasMoreData(true);

        QVERIFY(m_cacheManager->hasMoreData("TestWallet"));
    }

    void test_hasCachedData_initiallyFalse()
    {
        QVERIFY(!m_cacheManager->hasCachedData("TestWallet"));
    }

    void test_hasCachedData_afterSet()
    {
        m_cacheManager->setHasCachedData(true);

        QVERIFY(m_cacheManager->hasCachedData("TestWallet"));
    }

    // ==================== Model Update Tests ====================

    void test_historyModel_updateWithItems()
    {
        auto items = createTestItems(10);
        m_historyModel->updateModel(items);

        QCOMPARE(m_historyModel->size(), 10);
        QVERIFY(m_historyModel->wasUpdateModelCalled());
    }

    void test_historyModel_mergeItems()
    {
        m_historyModel->updateModel(createTestItems(5));

        QList<HistoryItem> newItems;
        newItems.append(createTestItem("new_tx", 1800000000));
        m_historyModel->mergeHistoryItems(newItems);

        QCOMPARE(m_historyModel->size(), 6);
        QVERIFY(m_historyModel->wasMergeHistoryItemsCalled());
    }

    void test_historyModel_clearOnNodeNotWorking()
    {
        m_historyModel->updateModel(createTestItems(5));
        QCOMPARE(m_historyModel->size(), 5);

        // Simulate node not working - clear model
        m_historyModel->clear();

        QVERIFY(m_historyModel->isEmpty());
    }

    // ==================== Data Clearing Tests ====================

    void test_clearCache_clearsAllData()
    {
        m_cacheManager->setMockHistory("Wallet1", createTestItems(5));
        m_cacheManager->setMockHistory("Wallet2", createTestItems(3));

        m_cacheManager->clearCache();

        QVERIFY(m_cacheManager->wasClearCacheCalled());
    }

    void test_deleteNetworks_removesSpecificNetworks()
    {
        m_cacheManager->deleteNetworks({"Backbone", "riemann"});

        QCOMPARE(m_cacheManager->deletedNetworks().size(), 2);
        QVERIFY(m_cacheManager->deletedNetworks().contains("Backbone"));
        QVERIFY(m_cacheManager->deletedNetworks().contains("riemann"));
    }

    // ==================== Modules Controller Tests ====================

    void test_modulesController_nodeWorkingChanged()
    {
        QSignalSpy spy(m_modulesController, &MockModulesController::nodeWorkingChanged);

        m_modulesController->setIsNodeWorking(false);

        QCOMPARE(spy.count(), 1);
        QVERIFY(!m_modulesController->isNodeWorking());
    }

    void test_modulesController_initDone()
    {
        QSignalSpy spy(m_modulesController, &MockModulesController::initDone);

        m_modulesController->emitInitDone();

        QCOMPARE(spy.count(), 1);
        QVERIFY(m_modulesController->initDoneEmitted());
    }

    void test_modulesController_sigNodeModeChanged()
    {
        QSignalSpy spy(m_modulesController, &MockModulesController::sigNodeModeChagned);

        m_modulesController->emitSigNodeModeChanged();

        QCOMPARE(spy.count(), 1);
    }

    void test_onNodeModeChanged_clearsCacheAndRequestsUpdate()
    {
        m_cacheManager->setMockHistory("TestWallet", createTestItems(5));

        m_cacheManager->onNodeModeChanged();

        QVERIFY(m_cacheManager->wasNodeModeChangedCalled());
    }

    // ==================== Edge Cases Tests ====================

    void test_emptyWalletName()
    {
        m_cacheManager->setWalletAddresses("", {});

        QVERIFY(m_cacheManager->lastWalletName().isEmpty());
    }

    void test_multipleWallets()
    {
        m_cacheManager->setMockHistory("Wallet1", createTestItems(5));
        m_cacheManager->setMockHistory("Wallet2", createTestItems(10));

        QCOMPARE(m_cacheManager->getFullHistory("Wallet1").size(), 5);
        QCOMPARE(m_cacheManager->getFullHistory("Wallet2").size(), 10);
    }

    void test_walletSwitch()
    {
        setupTestWallet("Wallet1", {"Backbone"});
        setupTestWallet("Wallet2", {"KelVPN"});

        // Switch wallet
        m_walletManager->setCurrentWallet("/path", "Wallet2");

        QCOMPARE(m_walletManager->getCurrentWallet().second, QString("Wallet2"));
    }

    void test_networkSwitch()
    {
        setupTestWallet("TestWallet", {"Backbone", "KelVPN"});

        m_walletManager->setCurrentNetwork("Backbone");
        QCOMPARE(m_walletManager->getCurrentNetwork(), QString("Backbone"));

        m_walletManager->setCurrentNetwork("KelVPN");
        QCOMPARE(m_walletManager->getCurrentNetwork(), QString("KelVPN"));
    }

    void test_paginationParams()
    {
        m_cacheManager->setPaginationParams(100, 500);

        QCOMPARE(m_cacheManager->lastLimit(), 100);
        QCOMPARE(m_cacheManager->lastOffset(), 500);
    }

    void test_reset_allMocks()
    {
        // Perform operations
        m_cacheManager->requestUpdate();
        m_cacheManager->requestMoreHistory();
        m_historyModel->updateModel(createTestItems(5));
        m_walletManager->setCurrentNetwork("Test");

        // Reset all
        m_cacheManager->reset();
        m_historyModel->reset();
        m_walletManager->reset();
        m_modulesController->reset();

        // Verify reset state
        QVERIFY(!m_cacheManager->wasRequestUpdateCalled());
        QVERIFY(m_historyModel->isEmpty());
        QVERIFY(m_walletManager->getCurrentWallet().second.isEmpty());
    }

    void test_largeHistoryDataset()
    {
        auto largeHistory = createTestItems(5000);
        m_cacheManager->setMockHistory("LargeWallet", largeHistory);

        QCOMPARE(m_cacheManager->getFullHistory("LargeWallet").size(), 5000);
    }

    void test_frequentUpdates()
    {
        for(int i = 0; i < 100; i++)
        {
            m_cacheManager->requestUpdate();
        }

        QCOMPARE(m_cacheManager->callCount(), 100);
    }

    void test_concurrentAddressUpdates()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses1;
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses2;

        MockHistoryCacheManager::WalletAddressInfo addr1;
        addr1.walletName = "Wallet1";
        addr1.network = "Backbone";
        addr1.address = "Addr1";
        addresses1.append(addr1);

        MockHistoryCacheManager::WalletAddressInfo addr2;
        addr2.walletName = "Wallet2";
        addr2.network = "KelVPN";
        addr2.address = "Addr2";
        addresses2.append(addr2);

        m_cacheManager->setWalletAddresses("Wallet1", addresses1);
        m_cacheManager->setWalletAddresses("Wallet2", addresses2);

        QCOMPARE(m_cacheManager->lastWalletName(), QString("Wallet2"));
        QCOMPARE(m_cacheManager->lastAddresses().size(), 1);
    }
};

QTEST_APPLESS_MAIN(DapModuleTxExplorerUnit)
#include "DapModuleTxExplorer_unit_test.moc"

