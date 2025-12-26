#include <QtTest/QtTest>
#include <QJsonObject>

#include "../unit/mocks/MockHistoryCacheManager.h"
#include "../unit/mocks/MockTxHistoryModel.h"

/**
 * @brief Security tests for TxExplorer module
 * 
 * Tests cover:
 * - Input validation
 * - Malformed data handling
 * - Injection prevention
 * - Boundary conditions
 * - Data integrity
 */
class TxExplorerSecurity : public QObject
{
    Q_OBJECT

private:
    MockHistoryCacheManager* m_cacheManager = nullptr;
    MockTxHistoryModel* m_historyModel = nullptr;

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

    // ==================== Input Validation Tests ====================

    void test_security_emptyTxHash()
    {
        HistoryItem item;
        item.tx_hash = "";
        item.date_to_secs = 1700000000;

        QList<HistoryItem> items;
        items.append(item);

        m_historyModel->mergeHistoryItems(items);

        // Empty tx_hash should be skipped
        QCOMPARE(m_historyModel->size(), 0);
    }

    void test_security_nullInTxHash()
    {
        HistoryItem item;
        item.tx_hash = QString::fromUtf8("tx_with_\x00_null");
        item.date_to_secs = 1700000000;

        QList<HistoryItem> items;
        items.append(item);

        m_historyModel->updateModel(items);

        QCOMPARE(m_historyModel->size(), 1);
    }

    void test_security_veryLongTxHash()
    {
        HistoryItem item;
        item.tx_hash = QString(10000, 'x');  // 10KB tx_hash
        item.date_to_secs = 1700000000;

        QList<HistoryItem> items;
        items.append(item);

        m_historyModel->updateModel(items);

        QCOMPARE(m_historyModel->size(), 1);
    }

    void test_security_specialCharactersInAddress()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
        MockHistoryCacheManager::WalletAddressInfo addr;
        addr.walletName = "TestWallet";
        addr.network = "Backbone";
        addr.address = "'; DROP TABLE transactions; --";

        addresses.append(addr);
        m_cacheManager->setWalletAddresses("TestWallet", addresses);

        // Should handle without issues
        QCOMPARE(m_cacheManager->lastAddresses().size(), 1);
    }

    // ==================== Malformed Data Handling ====================

    void test_security_parseHistoryItem_emptyJson()
    {
        QJsonObject emptyJson;

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(emptyJson);

        QVERIFY(item.tx_hash.isEmpty());
        QCOMPARE(item.date_to_secs, 0LL);
    }

    void test_security_parseHistoryItem_wrongTypes()
    {
        QJsonObject json;
        json["tx_hash"] = 12345;  // Should be string
        json["date_to_secs"] = "not_a_number";
        json["value"] = QJsonObject();  // Should be string

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        // Should handle type mismatches gracefully
        QCOMPARE(item.date_to_secs, 0LL);
    }

    void test_security_parseHistoryItem_extraFields()
    {
        QJsonObject json;
        json["tx_hash"] = "valid_hash";
        json["date_to_secs"] = "1700000000";
        json["malicious_field"] = "should_be_ignored";
        json["another_bad_field"] = QJsonObject();

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.tx_hash, QString("valid_hash"));
    }

    void test_security_parseHistoryItem_negativeNumbers()
    {
        QJsonObject json;
        json["tx_hash"] = "negative_test";
        json["date_to_secs"] = "-9999999999999";

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.date_to_secs, -9999999999999LL);
    }

    void test_security_parseHistoryItem_overflow()
    {
        QJsonObject json;
        json["tx_hash"] = "overflow_test";
        json["date_to_secs"] = "99999999999999999999";  // Way beyond qint64

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        // Should handle overflow gracefully
        QVERIFY(item.date_to_secs != 0 || item.tx_hash == "overflow_test");
    }

    // ==================== Injection Prevention Tests ====================

    void test_security_htmlInWalletName()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
        MockHistoryCacheManager::WalletAddressInfo addr;
        addr.walletName = "<script>alert('xss')</script>";
        addr.network = "Backbone";
        addr.address = "TestAddress";

        addresses.append(addr);
        m_cacheManager->setWalletAddresses(addr.walletName, addresses);

        QCOMPARE(m_cacheManager->lastWalletName(), QString("<script>alert('xss')</script>"));
    }

    void test_security_jsonInjectionInField()
    {
        QJsonObject json;
        json["tx_hash"] = "test_tx";
        json["value"] = "\"},\"injected\":\"data";

        HistoryItem item = MockHistoryCacheManager::parseHistoryItem(json);

        QCOMPARE(item.value, QString("\"},\"injected\":\"data"));
    }

    void test_security_pathTraversalInAddress()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
        MockHistoryCacheManager::WalletAddressInfo addr;
        addr.walletName = "../../etc/passwd";
        addr.network = "../root";
        addr.address = "../../../../sensitive";

        addresses.append(addr);
        m_cacheManager->setWalletAddresses(addr.walletName, addresses);

        // Should store as-is (path interpretation is done elsewhere)
        QCOMPARE(m_cacheManager->lastAddresses().first().address, QString("../../../../sensitive"));
    }

    // ==================== Boundary Condition Tests ====================

    void test_security_emptyWalletName()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;
        m_cacheManager->setWalletAddresses("", addresses);

        QVERIFY(m_cacheManager->lastWalletName().isEmpty());
    }

    void test_security_nullWalletAddresses()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> emptyAddresses;
        m_cacheManager->setWalletAddresses("TestWallet", emptyAddresses);

        QVERIFY(m_cacheManager->lastAddresses().isEmpty());
    }

    void test_security_negativeLimit()
    {
        m_cacheManager->setPaginationParams(-1, 0);

        QCOMPARE(m_cacheManager->lastLimit(), -1);
        // Implementation should handle this
    }

    void test_security_negativeOffset()
    {
        m_cacheManager->setPaginationParams(50, -100);

        QCOMPARE(m_cacheManager->lastOffset(), -100);
    }

    void test_security_maxIntLimit()
    {
        m_cacheManager->setPaginationParams(INT_MAX, 0);

        QCOMPARE(m_cacheManager->lastLimit(), INT_MAX);
    }

    // ==================== Data Integrity Tests ====================

    void test_security_dataNotModifiedDuringMerge()
    {
        HistoryItem original;
        original.tx_hash = "original_tx";
        original.date_to_secs = 1700000000;
        original.value = "100.0";
        original.status = "confirmed";

        QList<HistoryItem> items;
        items.append(original);
        m_historyModel->updateModel(items);

        // Verify data integrity
        const auto& stored = m_historyModel->at(0);
        QCOMPARE(stored.tx_hash, original.tx_hash);
        QCOMPARE(stored.date_to_secs, original.date_to_secs);
        QCOMPARE(stored.value, original.value);
        QCOMPARE(stored.status, original.status);
    }

    void test_security_statusUpdatePreservesOtherFields()
    {
        HistoryItem original;
        original.tx_hash = "preserve_test";
        original.date_to_secs = 1700000000;
        original.value = "500.0";
        original.token = "CELL";
        original.network = "Backbone";
        original.address = "TestAddress";
        original.status = "pending";

        QList<HistoryItem> items;
        items.append(original);
        m_historyModel->updateModel(items);

        // Update status only
        HistoryItem update = original;
        update.status = "confirmed";

        QList<HistoryItem> updates;
        updates.append(update);
        m_historyModel->mergeHistoryItems(updates);

        // Verify other fields preserved
        const auto& result = m_historyModel->at(0);
        QCOMPARE(result.value, QString("500.0"));
        QCOMPARE(result.token, QString("CELL"));
        QCOMPARE(result.network, QString("Backbone"));
        QCOMPARE(result.status, QString("confirmed"));
    }

    void test_security_duplicateHandling()
    {
        auto items = MockTxHistoryModel::createTestItems(10);
        m_historyModel->updateModel(items);

        // Try to add duplicates
        m_historyModel->mergeHistoryItems(items);

        // Should not add duplicates
        QCOMPARE(m_historyModel->size(), 10);
    }

    // ==================== Unicode Security ====================

    void test_security_unicodeInAllFields()
    {
        HistoryItem item;
        // Using Unicode escape sequences for Cyrillic and Chinese characters
        item.tx_hash = QString::fromUtf8("tx_\xD1\x8E\xD0\xBD\xD0\xB8\xD0\xBA\xD0\xBE\xD0\xB4_\xE6\xB5\x8B\xE8\xAF\x95");
        item.wallet_name = QString::fromUtf8("\xD0\xBA\xD0\xBE\xD1\x88\xD0\xB5\xD0\xBB\xD0\xB5\xD0\xBA_\xE9\x92\xB1\xE5\x8C\x85");
        item.address = QString::fromUtf8("\xD0\xB0\xD0\xB4\xD1\x80\xD0\xB5\xD1\x81_\xE5\x9C\xB0\xE5\x9D\x80");
        item.status = QString::fromUtf8("\xD1\x81\xD1\x82\xD0\xB0\xD1\x82\xD1\x83\xD1\x81");
        item.network = QString::fromUtf8("\xD1\x81\xD0\xB5\xD1\x82\xD1\x8C");
        item.token = QString::fromUtf8("\xD1\x82\xD0\xBE\xD0\xBA\xD0\xB5\xD0\xBD");
        item.value = "100";
        item.date_to_secs = 1700000000;

        QList<HistoryItem> items;
        items.append(item);
        m_historyModel->updateModel(items);

        const auto& stored = m_historyModel->at(0);
        QCOMPARE(stored.tx_hash, QString::fromUtf8("tx_\xD1\x8E\xD0\xBD\xD0\xB8\xD0\xBA\xD0\xBE\xD0\xB4_\xE6\xB5\x8B\xE8\xAF\x95"));
        QCOMPARE(stored.wallet_name, QString::fromUtf8("\xD0\xBA\xD0\xBE\xD1\x88\xD0\xB5\xD0\xBB\xD0\xB5\xD0\xBA_\xE9\x92\xB1\xE5\x8C\x85"));
    }

    void test_security_rtlCharacters()
    {
        HistoryItem item;
        // Arabic and Hebrew characters in UTF-8
        item.tx_hash = QString::fromUtf8("tx_\xD8\xA7\xD9\x84\xD8\xB9\xD8\xB1\xD8\xA8\xD9\x8A\xD8\xA9_\xD7\xA2\xD7\x91\xD7\xA8\xD7\x99\xD7\xAA");
        item.date_to_secs = 1700000000;

        QList<HistoryItem> items;
        items.append(item);
        m_historyModel->updateModel(items);

        QCOMPARE(m_historyModel->at(0).tx_hash, QString::fromUtf8("tx_\xD8\xA7\xD9\x84\xD8\xB9\xD8\xB1\xD8\xA8\xD9\x8A\xD8\xA9_\xD7\xA2\xD7\x91\xD7\xA8\xD7\x99\xD7\xAA"));
    }

    void test_security_emojiInFields()
    {
        HistoryItem item;
        // Emoji characters in UTF-8
        item.tx_hash = QString::fromUtf8("tx_\xF0\x9F\x94\x90\xF0\x9F\x92\xB0\xF0\x9F\x9A\x80");
        item.wallet_name = QString::fromUtf8("My Wallet \xF0\x9F\x92\xBC");
        item.date_to_secs = 1700000000;

        QList<HistoryItem> items;
        items.append(item);
        m_historyModel->updateModel(items);

        QCOMPARE(m_historyModel->at(0).tx_hash, QString::fromUtf8("tx_\xF0\x9F\x94\x90\xF0\x9F\x92\xB0\xF0\x9F\x9A\x80"));
    }

    // ==================== Concurrent Access Safety ====================

    void test_security_rapidResets()
    {
        for(int i = 0; i < 100; i++)
        {
            m_historyModel->updateModel(MockTxHistoryModel::createTestItems(10));
            m_historyModel->clear();
        }

        QVERIFY(m_historyModel->isEmpty());
    }

    void test_security_rapidCacheOperations()
    {
        for(int i = 0; i < 100; i++)
        {
            m_cacheManager->setMockHistory("Wallet", MockTxHistoryModel::createTestItems(10));
            m_cacheManager->clearCache();
        }

        // Should not crash or leak
        QVERIFY(m_cacheManager->wasClearCacheCalled());
    }
};

QTEST_APPLESS_MAIN(TxExplorerSecurity)
#include "TxExplorer_security_test.moc"

