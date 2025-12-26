#include <QtTest/QtTest>
#include <QSignalSpy>
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonDocument>

#include "mocks/MockHistoryCacheManager.h"

/**
 * @brief Unit tests for DapHistoryCacheManager
 * 
 * Tests cover:
 * - Initialization and configuration
 * - Wallet address management
 * - Pagination parameters
 * - Cache operations (clear, delete)
 * - Data retrieval methods
 * - History item parsing
 * - State determination methods
 * - Signal emissions
 */
class DapHistoryCacheManagerUnit : public QObject
{
    Q_OBJECT

private:
    MockHistoryCacheManager* m_cacheManager = nullptr;

    HistoryItem createTestHistoryItem(const QString& txHash,
                                       qint64 dateSecs = 1700000000,
                                       const QString& status = "confirmed")
    {
        HistoryItem item;
        item.tx_hash = txHash;
        item.date_to_secs = dateSecs;
        item.status = status;
        item.network = "Backbone";
        item.wallet_name = "TestWallet";
        item.value = "100.5";
        item.token = "CELL";
        item.direction = "out";
        item.address = "Rj7J7MiX2bWy8sNyY55eTestAddress";
        return item;
    }

    QList<HistoryItem> createTestHistoryList(int count, qint64 startDate = 1700000000)
    {
        QList<HistoryItem> list;
        for(int i = 0; i < count; i++)
        {
            list.append(createTestHistoryItem(
                QString("tx_%1").arg(i, 4, 10, QChar('0')),
                startDate - i * 3600,
                "confirmed"
            ));
        }
        return list;
    }

private slots:
    void init()
    {
        m_cacheManager = new MockHistoryCacheManager();
    }

    void cleanup()
    {
        delete m_cacheManager;
        m_cacheManager = nullptr;
    }

    // ==================== Initialization Tests ====================

    void test_constructor_initialState()
    {
        QVERIFY(!m_cacheManager->wasRequestUpdateCalled());
        QVERIFY(!m_cacheManager->wasRequestMoreHistoryCalled());
        QVERIFY(!m_cacheManager->wasClearCacheCalled());
        QCOMPARE(m_cacheManager->callCount(), 0);
    }

    void test_reset_clearsAllState()
    {
        // Perform some operations
        m_cacheManager->requestUpdate();
        m_cacheManager->requestMoreHistory();
        m_cacheManager->clearCache();

        QCOMPARE(m_cacheManager->callCount(), 3);

        // Reset
        m_cacheManager->reset();

        QVERIFY(!m_cacheManager->wasRequestUpdateCalled());
        QVERIFY(!m_cacheManager->wasRequestMoreHistoryCalled());
        QVERIFY(!m_cacheManager->wasClearCacheCalled());
        QCOMPARE(m_cacheManager->callCount(), 0);
    }

    // ==================== Wallet Address Management Tests ====================

    void test_setWalletAddresses_emptyAddresses()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> emptyAddresses;
        m_cacheManager->setWalletAddresses("TestWallet", emptyAddresses);

        QVERIFY(m_cacheManager->wasSetWalletAddressesCalled());
        QCOMPARE(m_cacheManager->lastWalletName(), QString("TestWallet"));
        QVERIFY(m_cacheManager->lastAddresses().isEmpty());
    }

    void test_setWalletAddresses_singleAddress()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
        MockHistoryCacheManager::WalletAddressInfo addr;
        addr.walletName = "TestWallet";
        addr.network = "Backbone";
        addr.address = "Rj7J7MiXTestAddress1";
        addresses.append(addr);

        m_cacheManager->setWalletAddresses("TestWallet", addresses);

        QVERIFY(m_cacheManager->wasSetWalletAddressesCalled());
        QCOMPARE(m_cacheManager->lastAddresses().size(), 1);
        QCOMPARE(m_cacheManager->lastAddresses().first().address, QString("Rj7J7MiXTestAddress1"));
    }

    void test_setWalletAddresses_multipleAddresses()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;

        MockHistoryCacheManager::WalletAddressInfo addr1;
        addr1.walletName = "TestWallet";
        addr1.network = "Backbone";
        addr1.address = "Rj7J7MiXTestAddress1";
        addresses.append(addr1);

        MockHistoryCacheManager::WalletAddressInfo addr2;
        addr2.walletName = "TestWallet";
        addr2.network = "KelVPN";
        addr2.address = "Rj7J7MiXTestAddress2";
        addresses.append(addr2);

        MockHistoryCacheManager::WalletAddressInfo addr3;
        addr3.walletName = "TestWallet";
        addr3.network = "riemann";
        addr3.address = "Rj7J7MiXTestAddress3";
        addresses.append(addr3);

        m_cacheManager->setWalletAddresses("TestWallet", addresses);

        QCOMPARE(m_cacheManager->lastAddresses().size(), 3);
    }

    // ==================== Pagination Tests ====================

    void test_setPaginationParams_defaultValues()
    {
        m_cacheManager->setPaginationParams(15, 0);

        QCOMPARE(m_cacheManager->lastLimit(), 15);
        QCOMPARE(m_cacheManager->lastOffset(), 0);
    }

    void test_setPaginationParams_customValues()
    {
        m_cacheManager->setPaginationParams(50, 100);

        QCOMPARE(m_cacheManager->lastLimit(), 50);
        QCOMPARE(m_cacheManager->lastOffset(), 100);
    }

    void test_setPaginationParams_zeroLimit()
    {
        m_cacheManager->setPaginationParams(0, 0);

        QCOMPARE(m_cacheManager->lastLimit(), 0);
    }

    void test_setPaginationParams_largeOffset()
    {
        m_cacheManager->setPaginationParams(50, 10000);

        QCOMPARE(m_cacheManager->lastOffset(), 10000);
    }

    // ==================== Cache Operations Tests ====================

    void test_clearCache_callsMethod()
    {
        m_cacheManager->clearCache();

        QVERIFY(m_cacheManager->wasClearCacheCalled());
        QCOMPARE(m_cacheManager->callCount(), 1);
    }

    void test_clearCacheForAddress_singleAddress()
    {
        m_cacheManager->clearCacheForAddress("Rj7J7MiXTestAddress1");

        QCOMPARE(m_cacheManager->clearedAddresses().size(), 1);
        QCOMPARE(m_cacheManager->clearedAddresses().first(), QString("Rj7J7MiXTestAddress1"));
    }

    void test_clearCacheForAddress_multipleAddresses()
    {
        m_cacheManager->clearCacheForAddress("Rj7J7MiXTestAddress1");
        m_cacheManager->clearCacheForAddress("Rj7J7MiXTestAddress2");
        m_cacheManager->clearCacheForAddress("Rj7J7MiXTestAddress3");

        QCOMPARE(m_cacheManager->clearedAddresses().size(), 3);
    }

    void test_deleteNetworks_emptyList()
    {
        m_cacheManager->deleteNetworks(QStringList());

        QVERIFY(m_cacheManager->deletedNetworks().isEmpty());
    }

    void test_deleteNetworks_singleNetwork()
    {
        m_cacheManager->deleteNetworks({"Backbone"});

        QCOMPARE(m_cacheManager->deletedNetworks().size(), 1);
        QCOMPARE(m_cacheManager->deletedNetworks().first(), QString("Backbone"));
    }

    void test_deleteNetworks_multipleNetworks()
    {
        m_cacheManager->deleteNetworks({"Backbone", "KelVPN", "riemann"});

        QCOMPARE(m_cacheManager->deletedNetworks().size(), 3);
    }

    // ==================== Data Retrieval Tests ====================

    void test_getFullHistory_emptyCache()
    {
        auto history = m_cacheManager->getFullHistory("TestWallet");

        QVERIFY(history.isEmpty());
    }

    void test_getFullHistory_withMockData()
    {
        auto testHistory = createTestHistoryList(5);
        m_cacheManager->setMockHistory("TestWallet", testHistory);

        auto history = m_cacheManager->getFullHistory("TestWallet");

        QCOMPARE(history.size(), 5);
        QCOMPARE(history.first().tx_hash, QString("tx_0000"));
    }

    void test_getHistoryForAddress_emptyCache()
    {
        auto history = m_cacheManager->getHistoryForAddress("Rj7J7MiXTestAddress");

        QVERIFY(history.isEmpty());
    }

    void test_getHistoryForAddress_withMockData()
    {
        auto testHistory = createTestHistoryList(3);
        m_cacheManager->setMockHistoryForAddress("Rj7J7MiXTestAddress", testHistory);

        auto history = m_cacheManager->getHistoryForAddress("Rj7J7MiXTestAddress");

        QCOMPARE(history.size(), 3);
    }

    void test_hasCachedData_noCachedData()
    {
        m_cacheManager->setHasCachedData(false);

        QVERIFY(!m_cacheManager->hasCachedData("TestWallet"));
    }

    void test_hasCachedData_withCachedData()
    {
        m_cacheManager->setHasCachedData(true);

        QVERIFY(m_cacheManager->hasCachedData("TestWallet"));
    }

    void test_hasCachedDataForAddress_noData()
    {
        QVERIFY(!m_cacheManager->hasCachedDataForAddress("NonExistentAddress"));
    }

    void test_hasCachedDataForAddress_withData()
    {
        auto testHistory = createTestHistoryList(1);
        m_cacheManager->setMockHistoryForAddress("Rj7J7MiXTestAddress", testHistory);

        QVERIFY(m_cacheManager->hasCachedDataForAddress("Rj7J7MiXTestAddress"));
    }

    // ==================== State Determination Tests ====================

    void test_hasMoreData_noMoreData()
    {
        m_cacheManager->setHasMoreData(false);

        QVERIFY(!m_cacheManager->hasMoreData("TestWallet"));
    }

    void test_hasMoreData_hasMoreData()
    {
        m_cacheManager->setHasMoreData(true);

        QVERIFY(m_cacheManager->hasMoreData("TestWallet"));
    }

    void test_isMoreUpdateMode_false()
    {
        m_cacheManager->setIsMoreUpdateMode(false);

        QVERIFY(!m_cacheManager->isMoreUpdateMode());
    }

    void test_isMoreUpdateMode_true()
    {
        m_cacheManager->setIsMoreUpdateMode(true);

        QVERIFY(m_cacheManager->isMoreUpdateMode());
    }

    // ==================== Request Methods Tests ====================

    void test_requestUpdate_callsMethod()
    {
        m_cacheManager->requestUpdate();

        QVERIFY(m_cacheManager->wasRequestUpdateCalled());
        QCOMPARE(m_cacheManager->callCount(), 1);
    }

    void test_requestMoreHistory_callsMethod()
    {
        m_cacheManager->requestMoreHistory();

        QVERIFY(m_cacheManager->wasRequestMoreHistoryCalled());
        QCOMPARE(m_cacheManager->callCount(), 1);
    }

    void test_onNodeModeChanged_callsMethod()
    {
        m_cacheManager->onNodeModeChanged();

        QVERIFY(m_cacheManager->wasNodeModeChangedCalled());
        QCOMPARE(m_cacheManager->callCount(), 1);
    }

    // ==================== History Item Parsing Tests ====================

    void test_parseHistoryItem_validJson()
    {
        QJsonObject json;
        json["tx_hash"] = "0x123abc";
        json["network"] = "Backbone";
        json["value"] = "100.5";
        json["status"] = "confirmed";
        json["date_to_secs"] = "1703520000";
        json["token"] = "CELL";
        json["direction"] = "out";
        json["address"] = "Rj7J7MiXTestAddress";
        json["wallet_name"] = "TestWallet";

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.tx_hash, QString("0x123abc"));
        QCOMPARE(item.network, QString("Backbone"));
        QCOMPARE(item.value, QString("100.5"));
        QCOMPARE(item.status, QString("confirmed"));
        QCOMPARE(item.date_to_secs, 1703520000LL);
        QCOMPARE(item.token, QString("CELL"));
        QCOMPARE(item.direction, QString("out"));
    }

    void test_parseHistoryItem_emptyJson()
    {
        QJsonObject json;

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        QVERIFY(item.tx_hash.isEmpty());
        QVERIFY(item.network.isEmpty());
        QCOMPARE(item.date_to_secs, 0LL);
    }

    void test_parseHistoryItem_partialJson()
    {
        QJsonObject json;
        json["tx_hash"] = "0xpartial";
        json["network"] = "KelVPN";

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.tx_hash, QString("0xpartial"));
        QCOMPARE(item.network, QString("KelVPN"));
        QVERIFY(item.value.isEmpty());
    }

    void test_parseHistoryItem_allFields()
    {
        QJsonObject json;
        json["tx_hash"] = "0xfull";
        json["tx_status"] = "pending";
        json["network"] = "Backbone";
        json["wallet_name"] = "FullWallet";
        json["date"] = "2024-01-01";
        json["date_to_secs"] = "1704067200";
        json["address"] = "Rj7J7FullAddress";
        json["status"] = "processing";
        json["token"] = "KEL";
        json["direction"] = "in";
        json["value"] = "500.0";
        json["m_value"] = "500000000";
        json["m_token"] = "KEL";
        json["m_direction"] = "in";
        json["fee"] = "0.001";
        json["fee_token"] = "CELL";
        json["fee_net"] = "0.0005";
        json["x_value"] = "1.5";
        json["x_token"] = "USDT";
        json["x_direction"] = "out";
        json["atom"] = "atom_123";

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.tx_hash, QString("0xfull"));
        QCOMPARE(item.tx_status, QString("pending"));
        QCOMPARE(item.network, QString("Backbone"));
        QCOMPARE(item.wallet_name, QString("FullWallet"));
        QCOMPARE(item.date, QString("2024-01-01"));
        QCOMPARE(item.date_to_secs, 1704067200LL);
        QCOMPARE(item.address, QString("Rj7J7FullAddress"));
        QCOMPARE(item.status, QString("processing"));
        QCOMPARE(item.token, QString("KEL"));
        QCOMPARE(item.direction, QString("in"));
        QCOMPARE(item.value, QString("500.0"));
        QCOMPARE(item.m_value, QString("500000000"));
        QCOMPARE(item.x_value, QString("1.5"));
        QCOMPARE(item.x_token, QString("USDT"));
        QCOMPARE(item.atom, QString("atom_123"));
    }

    void test_parseHistoryItem_invalidDateToSecs()
    {
        QJsonObject json;
        json["tx_hash"] = "0xinvalid";
        json["date_to_secs"] = "not_a_number";

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.date_to_secs, 0LL);
    }

    void test_parseHistoryItem_negativeDate()
    {
        QJsonObject json;
        json["tx_hash"] = "0xnegative";
        json["date_to_secs"] = "-1000";

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.date_to_secs, -1000LL);
    }

    // ==================== Signal Tests ====================

    void test_signal_historyDataChanged()
    {
        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::historyDataChanged);

        auto testHistory = createTestHistoryList(2);
        m_cacheManager->emitHistoryDataChanged("TestWallet", testHistory);

        QCOMPARE(spy.count(), 1);
        auto args = spy.takeFirst();
        QCOMPARE(args.at(0).toString(), QString("TestWallet"));
    }

    void test_signal_newTransactionsFound()
    {
        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::newTransactionsFound);

        m_cacheManager->emitNewTransactionsFound("TestWallet", "Rj7J7Address", 5);

        QCOMPARE(spy.count(), 1);
        auto args = spy.takeFirst();
        QCOMPARE(args.at(0).toString(), QString("TestWallet"));
        QCOMPARE(args.at(1).toString(), QString("Rj7J7Address"));
        QCOMPARE(args.at(2).toInt(), 5);
    }

    void test_signal_cacheCleared()
    {
        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::cacheCleared);

        m_cacheManager->emitCacheCleared();

        QCOMPARE(spy.count(), 1);
    }

    void test_signal_dataLoadStateChanged()
    {
        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::dataLoadStateChanged);

        m_cacheManager->emitDataLoadStateChanged(true);

        QCOMPARE(spy.count(), 1);
        QCOMPARE(spy.takeFirst().at(0).toBool(), true);
    }

    void test_signal_historyUpdateCompleted()
    {
        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::historyUpdateCompleted);

        m_cacheManager->emitHistoryUpdateCompleted();

        QCOMPARE(spy.count(), 1);
    }

    void test_signal_moreHistoryLoaded()
    {
        QSignalSpy spy(m_cacheManager, &MockHistoryCacheManager::moreHistoryLoaded);

        m_cacheManager->emitMoreHistoryLoaded("TestWallet", 50);

        QCOMPARE(spy.count(), 1);
        auto args = spy.takeFirst();
        QCOMPARE(args.at(0).toString(), QString("TestWallet"));
        QCOMPARE(args.at(1).toInt(), 50);
    }

    // ==================== Edge Cases Tests ====================

    void test_emptyWalletName()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
        m_cacheManager->setWalletAddresses("", addresses);

        QVERIFY(m_cacheManager->lastWalletName().isEmpty());
    }

    void test_specialCharactersInTxHash()
    {
        QJsonObject json;
        json["tx_hash"] = "0x!@#$%^&*()_+-=[]{}|;':\",./<>?";
        json["network"] = "Backbone";

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.tx_hash, QString("0x!@#$%^&*()_+-=[]{}|;':\",./<>?"));
    }

    void test_unicodeInWalletName()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
        MockHistoryCacheManager::WalletAddressInfo addr;
        // Cyrillic characters in UTF-8: "Wallet_Test" in Russian
        QString unicodeWalletName = QString::fromUtf8("\xD0\x9A\xD0\xBE\xD1\x88\xD0\xB5\xD0\xBB\xD0\xB5\xD0\xBA_\xD0\xA2\xD0\xB5\xD1\x81\xD1\x82");
        addr.walletName = unicodeWalletName;
        addr.network = "Backbone";
        addr.address = "Rj7J7Address";
        addresses.append(addr);

        m_cacheManager->setWalletAddresses(unicodeWalletName, addresses);

        QCOMPARE(m_cacheManager->lastWalletName(), unicodeWalletName);
    }

    void test_largeHistoryList()
    {
        auto largeHistory = createTestHistoryList(1000);
        m_cacheManager->setMockHistory("TestWallet", largeHistory);

        auto history = m_cacheManager->getFullHistory("TestWallet");

        QCOMPARE(history.size(), 1000);
    }

    void test_multipleWallets()
    {
        m_cacheManager->setMockHistory("Wallet1", createTestHistoryList(5));
        m_cacheManager->setMockHistory("Wallet2", createTestHistoryList(10));
        m_cacheManager->setMockHistory("Wallet3", createTestHistoryList(3));

        QCOMPARE(m_cacheManager->getFullHistory("Wallet1").size(), 5);
        QCOMPARE(m_cacheManager->getFullHistory("Wallet2").size(), 10);
        QCOMPARE(m_cacheManager->getFullHistory("Wallet3").size(), 3);
    }
};

QTEST_APPLESS_MAIN(DapHistoryCacheManagerUnit)
#include "DapHistoryCacheManager_unit_test.moc"

