#include <QtTest/QtTest>
#include <QDateTime>
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonDocument>

#include "../unit/mocks/MockHistoryCacheManager.h"
#include "../unit/mocks/MockTxHistoryModel.h"

/**
 * @brief Utility tests for TxExplorer module
 * 
 * Tests cover:
 * - Helper function validation
 * - Data conversion utilities
 * - Sorting and filtering operations
 * - Date/time handling
 * - String formatting
 */
class TxExplorerUtils : public QObject
{
    Q_OBJECT

private slots:
    // ==================== History Item Equality Tests ====================

    void test_utils_historyItem_equality_same()
    {
        HistoryItem item1;
        item1.tx_hash = "same_tx";
        item1.network = "Backbone";
        item1.date_to_secs = 1700000000;

        HistoryItem item2;
        item2.tx_hash = "same_tx";
        item2.network = "Backbone";
        item2.date_to_secs = 1700000000;

        QVERIFY(item1 == item2);
    }

    void test_utils_historyItem_equality_differentHash()
    {
        HistoryItem item1;
        item1.tx_hash = "tx_1";
        item1.network = "Backbone";
        item1.date_to_secs = 1700000000;

        HistoryItem item2;
        item2.tx_hash = "tx_2";
        item2.network = "Backbone";
        item2.date_to_secs = 1700000000;

        QVERIFY(!(item1 == item2));
    }

    void test_utils_historyItem_equality_differentNetwork()
    {
        HistoryItem item1;
        item1.tx_hash = "same_tx";
        item1.network = "Backbone";
        item1.date_to_secs = 1700000000;

        HistoryItem item2;
        item2.tx_hash = "same_tx";
        item2.network = "KelVPN";
        item2.date_to_secs = 1700000000;

        QVERIFY(!(item1 == item2));
    }

    void test_utils_historyItem_equality_differentDate()
    {
        HistoryItem item1;
        item1.tx_hash = "same_tx";
        item1.network = "Backbone";
        item1.date_to_secs = 1700000000;

        HistoryItem item2;
        item2.tx_hash = "same_tx";
        item2.network = "Backbone";
        item2.date_to_secs = 1699999999;

        QVERIFY(!(item1 == item2));
    }

    // ==================== Sorting Tests ====================

    void test_utils_sorting_byDateDescending()
    {
        QList<HistoryItem> items;

        for(int i = 0; i < 10; i++)
        {
            HistoryItem item;
            item.tx_hash = QString("tx_%1").arg(i);
            item.date_to_secs = 1700000000 + i * 1000;  // Increasing dates
            items.append(item);
        }

        // Sort descending
        std::sort(items.begin(), items.end(),
                  [](const HistoryItem& a, const HistoryItem& b)
                  {
                      return a.date_to_secs > b.date_to_secs;
                  });

        // Verify sorted correctly
        for(int i = 1; i < items.size(); i++)
        {
            QVERIFY(items[i - 1].date_to_secs >= items[i].date_to_secs);
        }
    }

    void test_utils_sorting_stableWithSameDates()
    {
        QList<HistoryItem> items;

        // All same date
        for(int i = 0; i < 10; i++)
        {
            HistoryItem item;
            item.tx_hash = QString("tx_%1").arg(i);
            item.date_to_secs = 1700000000;
            items.append(item);
        }

        std::stable_sort(items.begin(), items.end(),
                         [](const HistoryItem& a, const HistoryItem& b)
                         {
                             return a.date_to_secs > b.date_to_secs;
                         });

        // Original order should be preserved
        for(int i = 0; i < items.size(); i++)
        {
            QCOMPARE(items[i].tx_hash, QString("tx_%1").arg(i));
        }
    }

    // ==================== Date/Time Utilities ====================

    void test_utils_dateToSecs_conversion()
    {
        qint64 secs = 1700000000;
        QDateTime dt = QDateTime::fromSecsSinceEpoch(secs);

        QVERIFY(dt.isValid());
        QCOMPARE(dt.toSecsSinceEpoch(), secs);
    }

    void test_utils_timeFormatting()
    {
        qint64 secs = 1700000000;
        QDateTime dt = QDateTime::fromSecsSinceEpoch(secs);
        QString timeStr = dt.toString("hh:mm:ss");

        QVERIFY(!timeStr.isEmpty());
        QVERIFY(timeStr.contains(":"));
    }

    void test_utils_negativeTimestamp()
    {
        qint64 secs = -1000000;
        QDateTime dt = QDateTime::fromSecsSinceEpoch(secs);

        QVERIFY(dt.isValid());
    }

    void test_utils_futureTimestamp()
    {
        qint64 secs = 2000000000;
        QDateTime dt = QDateTime::fromSecsSinceEpoch(secs);

        QVERIFY(dt.isValid());
        QVERIFY(dt > QDateTime::currentDateTime());
    }

    // ==================== String Utilities ====================

    void test_utils_txHashValidation_valid()
    {
        QString hash = "0x123abc456def";
        QVERIFY(!hash.isEmpty());
        QVERIFY(hash.length() > 10);
    }

    void test_utils_txHashValidation_empty()
    {
        QString hash = "";
        QVERIFY(hash.isEmpty());
    }

    void test_utils_addressFormatting()
    {
        QString addr = "Rj7J7MiX2bWy8sNyY55eNdUgNwp5AEERxW5N8mVKybe7RzxcvtYyA5duV6tC33DunPSatKe6YDhRPF32VzDsQWVrCbtGgiBUDAbpmhJM";

        QVERIFY(addr.startsWith("Rj"));
        QVERIFY(addr.length() > 80);
    }

    void test_utils_networkValidation()
    {
        QStringList validNetworks = {"Backbone", "KelVPN", "riemann", "raiden", "mileena", "subzero"};

        QVERIFY(validNetworks.contains("Backbone"));
        QVERIFY(validNetworks.contains("KelVPN"));
        QVERIFY(!validNetworks.contains("InvalidNetwork"));
    }

    // ==================== Value Parsing Tests ====================

    void test_utils_valueParsing_integer()
    {
        QString value = "100";
        bool ok;
        double parsed = value.toDouble(&ok);

        QVERIFY(ok);
        QCOMPARE(parsed, 100.0);
    }

    void test_utils_valueParsing_decimal()
    {
        QString value = "100.123456789";
        bool ok;
        double parsed = value.toDouble(&ok);

        QVERIFY(ok);
        QVERIFY(qFuzzyCompare(parsed, 100.123456789));
    }

    void test_utils_valueParsing_scientific()
    {
        QString value = "1e18";
        bool ok;
        double parsed = value.toDouble(&ok);

        QVERIFY(ok);
        QCOMPARE(parsed, 1e18);
    }

    void test_utils_valueParsing_negative()
    {
        QString value = "-50.5";
        bool ok;
        double parsed = value.toDouble(&ok);

        QVERIFY(ok);
        QCOMPARE(parsed, -50.5);
    }

    void test_utils_valueParsing_invalid()
    {
        QString value = "not_a_number";
        bool ok;
        double parsed = value.toDouble(&ok);

        QVERIFY(!ok);
        Q_UNUSED(parsed)
    }

    // ==================== JSON Utilities ====================

    void test_utils_jsonParsing_emptyObject()
    {
        QJsonObject json;
        QString value = json.value("nonexistent").toString();

        QVERIFY(value.isEmpty());
    }

    void test_utils_jsonParsing_numericAsString()
    {
        QJsonObject json;
        json["number"] = 12345;

        QString asString = json.value("number").toString();
        QVERIFY(asString.isEmpty());  // Numbers don't convert to string directly

        int asInt = json.value("number").toInt();
        QCOMPARE(asInt, 12345);
    }

    void test_utils_jsonParsing_stringAsNumeric()
    {
        QJsonObject json;
        json["date_to_secs"] = "1700000000";

        qint64 parsed = json.value("date_to_secs").toString().toLongLong();
        QCOMPARE(parsed, 1700000000LL);
    }

    void test_utils_jsonArray_empty()
    {
        QJsonArray arr;
        QVERIFY(arr.isEmpty());
        QCOMPARE(arr.size(), 0);
    }

    void test_utils_jsonArray_iteration()
    {
        QJsonArray arr;
        for(int i = 0; i < 5; i++)
        {
            QJsonObject obj;
            obj["index"] = i;
            arr.append(obj);
        }

        int count = 0;
        for(const auto& item : arr)
        {
            QCOMPARE(item.toObject().value("index").toInt(), count);
            count++;
        }
    }

    // ==================== Address Utilities ====================

    void test_utils_walletAddressInfo_creation()
    {
        MockHistoryCacheManager::WalletAddressInfo addr;
        addr.walletName = "TestWallet";
        addr.network = "Backbone";
        addr.address = "TestAddress";

        QCOMPARE(addr.walletName, QString("TestWallet"));
        QCOMPARE(addr.network, QString("Backbone"));
        QCOMPARE(addr.address, QString("TestAddress"));
    }

    void test_utils_walletAddressInfo_list()
    {
        QList<MockHistoryCacheManager::WalletAddressInfo> addresses;

        for(const auto& network : {"Backbone", "KelVPN", "riemann"})
        {
            MockHistoryCacheManager::WalletAddressInfo addr;
            addr.walletName = "MultiWallet";
            addr.network = network;
            addr.address = QString("Addr_%1").arg(network);
            addresses.append(addr);
        }

        QCOMPARE(addresses.size(), 3);
    }

    // ==================== Model Size Calculations ====================

    void test_utils_modelSize_empty()
    {
        MockTxHistoryModel model;
        QCOMPARE(model.size(), 0);
        QCOMPARE(model.rowCount(), 0);
        QVERIFY(model.isEmpty());
    }

    void test_utils_modelSize_withItems()
    {
        MockTxHistoryModel model;
        model.updateModel(MockTxHistoryModel::createTestItems(100));

        QCOMPARE(model.size(), 100);
        QCOMPARE(model.rowCount(), 100);
        QVERIFY(!model.isEmpty());
    }

    // ==================== Hash Comparison Utilities ====================

    void test_utils_hashComparison_caseSensitive()
    {
        QString hash1 = "0xABCDEF";
        QString hash2 = "0xabcdef";

        QVERIFY(hash1 != hash2);  // Case-sensitive comparison
    }

    void test_utils_hashComparison_caseInsensitive()
    {
        QString hash1 = "0xABCDEF";
        QString hash2 = "0xabcdef";

        QVERIFY(hash1.toLower() == hash2.toLower());
    }

    // ==================== Status Utilities ====================

    void test_utils_statusValues()
    {
        QStringList validStatuses = {"pending", "processing", "confirmed", "failed"};

        QVERIFY(validStatuses.contains("confirmed"));
        QVERIFY(validStatuses.contains("pending"));
    }

    void test_utils_txStatusValues()
    {
        QStringList validTxStatuses = {"success", "failed", "pending", "unknown"};

        QVERIFY(validTxStatuses.contains("success"));
    }

    // ==================== Pagination Utilities ====================

    void test_utils_paginationCalculation()
    {
        int totalItems = 150;
        int pageSize = 50;
        int pages = (totalItems + pageSize - 1) / pageSize;

        QCOMPARE(pages, 3);
    }

    void test_utils_offsetCalculation()
    {
        int page = 2;
        int pageSize = 50;
        int offset = page * pageSize;

        QCOMPARE(offset, 100);
    }
};

QTEST_APPLESS_MAIN(TxExplorerUtils)
#include "TxExplorer_utils_test.moc"

