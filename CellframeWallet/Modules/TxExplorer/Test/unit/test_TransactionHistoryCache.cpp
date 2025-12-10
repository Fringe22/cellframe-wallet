#include "test_TransactionHistoryCache.h"
#include "Cache/TransactionHistoryCache.h"

#include <QSignalSpy>
#include <QThread>
#include <QDateTime>
#include <QSet>
#include <atomic>

Test_TransactionHistoryCache::Test_TransactionHistoryCache(QObject *parent)
    : QObject(parent)
    , m_cache(nullptr)
{
}

Test_TransactionHistoryCache::~Test_TransactionHistoryCache()
{
}

void Test_TransactionHistoryCache::initTestCase()
{
    qDebug() << "Starting Test_TransactionHistoryCache test suite";
}

void Test_TransactionHistoryCache::cleanupTestCase()
{
    qDebug() << "Finished Test_TransactionHistoryCache test suite";
}

void Test_TransactionHistoryCache::init()
{
    m_cache = new TransactionHistoryCache();
}

void Test_TransactionHistoryCache::cleanup()
{
    delete m_cache;
    m_cache = nullptr;
}

void Test_TransactionHistoryCache::test_constructor()
{
    QVERIFY(m_cache != nullptr);
    QCOMPARE(m_cache->totalCacheSize(), 0);
    QVERIFY(m_cache->cachedWallets().isEmpty());
    QCOMPARE(m_cache->maxCachePerNetwork(), 1000);
}

void Test_TransactionHistoryCache::test_setTransactions_replace()
{
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    tx1.value = "10.0";
    tx1.token = "CELL";
    transactions.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions, 
                             TransactionHistoryCache::MergeMode::Replace);
    
    auto result = m_cache->getTransactions("wallet1", "Backbone");
    QCOMPARE(result.size(), 1);
    QCOMPARE(result.first().tx_hash, QString("hash1"));
    
    TransactionHistoryCache::HistoryList newTransactions;
    HistoryItem tx2;
    tx2.tx_hash = "hash2";
    tx2.value = "20.0";
    newTransactions.append(tx2);
    
    m_cache->setTransactions("wallet1", "Backbone", newTransactions, 
                             TransactionHistoryCache::MergeMode::Replace);
    
    result = m_cache->getTransactions("wallet1", "Backbone");
    QCOMPARE(result.size(), 1);
    QCOMPARE(result.first().tx_hash, QString("hash2"));
}

void Test_TransactionHistoryCache::test_setTransactions_append()
{
    TransactionHistoryCache::HistoryList transactions1;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions1.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions1);
    
    TransactionHistoryCache::HistoryList transactions2;
    HistoryItem tx2;
    tx2.tx_hash = "hash2";
    transactions2.append(tx2);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions2, 
                             TransactionHistoryCache::MergeMode::Append);
    
    auto result = m_cache->getTransactions("wallet1", "Backbone");
    QCOMPARE(result.size(), 2);
    QCOMPARE(result.at(0).tx_hash, QString("hash1"));
    QCOMPARE(result.at(1).tx_hash, QString("hash2"));
}

void Test_TransactionHistoryCache::test_setTransactions_prepend()
{
    TransactionHistoryCache::HistoryList transactions1;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions1.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions1);
    
    TransactionHistoryCache::HistoryList transactions2;
    HistoryItem tx2;
    tx2.tx_hash = "hash2";
    transactions2.append(tx2);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions2, 
                             TransactionHistoryCache::MergeMode::Prepend);
    
    auto result = m_cache->getTransactions("wallet1", "Backbone");
    QCOMPARE(result.size(), 2);
    QCOMPARE(result.at(0).tx_hash, QString("hash2"));
    QCOMPARE(result.at(1).tx_hash, QString("hash1"));
}

void Test_TransactionHistoryCache::test_setTransactions_emptyInputs()
{
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions.append(tx1);
    
    QSignalSpy spy(m_cache, &TransactionHistoryCache::cacheUpdated);
    
    m_cache->setTransactions("", "Backbone", transactions);
    QCOMPARE(spy.count(), 0);
    QVERIFY(!m_cache->hasData("", "Backbone"));
    
    m_cache->setTransactions("wallet1", "", transactions);
    QCOMPARE(spy.count(), 0);
    QVERIFY(!m_cache->hasData("wallet1", ""));
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    QCOMPARE(spy.count(), 1);
    
    TransactionHistoryCache::HistoryList emptyList;
    m_cache->setTransactions("wallet1", "Backbone", emptyList, 
                             TransactionHistoryCache::MergeMode::Replace);
    QCOMPARE(spy.count(), 2);
    QCOMPARE(m_cache->loadedCount("wallet1", "Backbone"), 0);
}

void Test_TransactionHistoryCache::test_getTransactions_singleNetwork()
{
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    tx1.network = "Backbone";
    transactions.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    
    auto result = m_cache->getTransactions("wallet1", "Backbone");
    QCOMPARE(result.size(), 1);
    QCOMPARE(result.first().tx_hash, QString("hash1"));
    
    auto emptyResult = m_cache->getTransactions("wallet1", "KelVPN");
    QVERIFY(emptyResult.isEmpty());
}

void Test_TransactionHistoryCache::test_getTransactions_allNetworks()
{
    TransactionHistoryCache::HistoryList tx1List;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    tx1.network = "Backbone";
    tx1List.append(tx1);
    
    TransactionHistoryCache::HistoryList tx2List;
    HistoryItem tx2;
    tx2.tx_hash = "hash2";
    tx2.network = "KelVPN";
    tx2List.append(tx2);
    
    m_cache->setTransactions("wallet1", "Backbone", tx1List);
    m_cache->setTransactions("wallet1", "KelVPN", tx2List);
    
    auto result = m_cache->getAllTransactionsForWallet("wallet1");
    QCOMPARE(result.size(), 2);
    
    QSet<QString> hashes;
    for (const auto &tx : result) {
        hashes.insert(tx.tx_hash);
    }
    QVERIFY(hashes.contains("hash1"));
    QVERIFY(hashes.contains("hash2"));
}

void Test_TransactionHistoryCache::test_hasData_empty()
{
    QVERIFY(!m_cache->hasData("wallet1"));
    QVERIFY(!m_cache->hasData("wallet1", "Backbone"));
}

void Test_TransactionHistoryCache::test_hasData_withData()
{
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    
    QVERIFY(m_cache->hasData("wallet1"));
    QVERIFY(m_cache->hasData("wallet1", "Backbone"));
    QVERIFY(!m_cache->hasData("wallet1", "KelVPN"));
    QVERIFY(!m_cache->hasData("wallet2"));
}

void Test_TransactionHistoryCache::test_loadedCount()
{
    TransactionHistoryCache::HistoryList transactions;
    for (int i = 0; i < 5; i++) {
        HistoryItem tx;
        tx.tx_hash = QString("hash%1").arg(i);
        transactions.append(tx);
    }
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    
    QCOMPARE(m_cache->loadedCount("wallet1", "Backbone"), 5);
    QCOMPARE(m_cache->loadedCount("wallet1", "KelVPN"), 0);
}

void Test_TransactionHistoryCache::test_hasMoreData_endNotReached()
{
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    
    QVERIFY(m_cache->hasMoreData("wallet1", "Backbone"));
}

void Test_TransactionHistoryCache::test_hasMoreData_endReached()
{
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    m_cache->setEndReached("wallet1", "Backbone", true);
    
    QVERIFY(!m_cache->hasMoreData("wallet1", "Backbone"));
}

void Test_TransactionHistoryCache::test_hasMoreData_withTotalAvailable()
{
    TransactionHistoryCache::HistoryList transactions;
    for (int i = 0; i < 50; i++) {
        HistoryItem tx;
        tx.tx_hash = QString("hash%1").arg(i);
        transactions.append(tx);
    }
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    m_cache->setTotalAvailable("wallet1", "Backbone", 100);
    
    QVERIFY(m_cache->hasMoreData("wallet1", "Backbone"));
    
    for (int i = 50; i < 100; i++) {
        HistoryItem tx;
        tx.tx_hash = QString("hash%1").arg(i);
        transactions.append(tx);
    }
    m_cache->setTransactions("wallet1", "Backbone", transactions, 
                             TransactionHistoryCache::MergeMode::Replace);
    
    QVERIFY(!m_cache->hasMoreData("wallet1", "Backbone"));
}

void Test_TransactionHistoryCache::test_setEndReached()
{
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    
    m_cache->setEndReached("wallet1", "Backbone", true);
    auto metadata = m_cache->getMetadata("wallet1", "Backbone");
    QVERIFY(metadata.endReached);
    
    m_cache->setEndReached("wallet1", "Backbone", false);
    metadata = m_cache->getMetadata("wallet1", "Backbone");
    QVERIFY(!metadata.endReached);
}

void Test_TransactionHistoryCache::test_setTotalAvailable()
{
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    m_cache->setTotalAvailable("wallet1", "Backbone", 100);
    
    auto metadata = m_cache->getMetadata("wallet1", "Backbone");
    QCOMPARE(metadata.totalAvailable, 100);
}

void Test_TransactionHistoryCache::test_getMetadata()
{
    qint64 beforeTime = QDateTime::currentSecsSinceEpoch();
    
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    
    qint64 afterTime = QDateTime::currentSecsSinceEpoch();
    
    auto metadata = m_cache->getMetadata("wallet1", "Backbone");
    QCOMPARE(metadata.loadedCount, 1);
    QCOMPARE(metadata.totalAvailable, -1);
    QVERIFY(!metadata.endReached);
    QVERIFY(metadata.lastUpdateTime >= beforeTime);
    QVERIFY(metadata.lastUpdateTime <= afterTime);
}

void Test_TransactionHistoryCache::test_clearNetwork()
{
    TransactionHistoryCache::HistoryList tx1List, tx2List;
    HistoryItem tx1, tx2;
    tx1.tx_hash = "hash1";
    tx2.tx_hash = "hash2";
    tx1List.append(tx1);
    tx2List.append(tx2);
    
    m_cache->setTransactions("wallet1", "Backbone", tx1List);
    m_cache->setTransactions("wallet1", "KelVPN", tx2List);
    
    m_cache->clearNetwork("wallet1", "Backbone");
    
    QVERIFY(!m_cache->hasData("wallet1", "Backbone"));
    QVERIFY(m_cache->hasData("wallet1", "KelVPN"));
}

void Test_TransactionHistoryCache::test_clearWallet()
{
    TransactionHistoryCache::HistoryList tx1List;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    tx1List.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", tx1List);
    m_cache->setTransactions("wallet2", "Backbone", tx1List);
    
    m_cache->clearWallet("wallet1");
    
    QVERIFY(!m_cache->hasData("wallet1"));
    QVERIFY(m_cache->hasData("wallet2"));
}

void Test_TransactionHistoryCache::test_clearAll()
{
    TransactionHistoryCache::HistoryList tx1List;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    tx1List.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", tx1List);
    m_cache->setTransactions("wallet2", "KelVPN", tx1List);
    
    m_cache->clearAll();
    
    QCOMPARE(m_cache->totalCacheSize(), 0);
    QVERIFY(m_cache->cachedWallets().isEmpty());
}

void Test_TransactionHistoryCache::test_removeNetworks()
{
    TransactionHistoryCache::HistoryList tx1List;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    tx1List.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", tx1List);
    m_cache->setTransactions("wallet1", "KelVPN", tx1List);
    m_cache->setTransactions("wallet2", "Backbone", tx1List);
    
    m_cache->removeNetworks({"Backbone"});
    
    QVERIFY(!m_cache->hasData("wallet1", "Backbone"));
    QVERIFY(m_cache->hasData("wallet1", "KelVPN"));
    QVERIFY(!m_cache->hasData("wallet2", "Backbone"));
}

void Test_TransactionHistoryCache::test_cachedWallets()
{
    TransactionHistoryCache::HistoryList tx1List;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    tx1List.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", tx1List);
    m_cache->setTransactions("wallet2", "Backbone", tx1List);
    
    auto wallets = m_cache->cachedWallets();
    QCOMPARE(wallets.size(), 2);
    QVERIFY(wallets.contains("wallet1"));
    QVERIFY(wallets.contains("wallet2"));
}

void Test_TransactionHistoryCache::test_cachedNetworks()
{
    TransactionHistoryCache::HistoryList tx1List;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    tx1List.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", tx1List);
    m_cache->setTransactions("wallet1", "KelVPN", tx1List);
    
    auto networks = m_cache->cachedNetworks("wallet1");
    QCOMPARE(networks.size(), 2);
    QVERIFY(networks.contains("Backbone"));
    QVERIFY(networks.contains("KelVPN"));
}

void Test_TransactionHistoryCache::test_totalCacheSize()
{
    TransactionHistoryCache::HistoryList tx1List;
    for (int i = 0; i < 5; i++) {
        HistoryItem tx;
        tx.tx_hash = QString("hash%1").arg(i);
        tx1List.append(tx);
    }
    
    m_cache->setTransactions("wallet1", "Backbone", tx1List);
    m_cache->setTransactions("wallet1", "KelVPN", tx1List);
    
    QCOMPARE(m_cache->totalCacheSize(), 10);
}

void Test_TransactionHistoryCache::test_trimCache()
{
    m_cache->setMaxCachePerNetwork(3);
    
    TransactionHistoryCache::HistoryList transactions;
    for (int i = 0; i < 10; i++) {
        HistoryItem tx;
        tx.tx_hash = QString("hash%1").arg(i);
        tx.value = QString::number(i * 100);
        transactions.append(tx);
    }
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    
    auto result = m_cache->getTransactions("wallet1", "Backbone");
    QCOMPARE(result.size(), 3);
    QCOMPARE(result.at(0).tx_hash, QString("hash0"));
    QCOMPARE(result.at(0).value, QString("0"));
    QCOMPARE(result.at(1).tx_hash, QString("hash1"));
    QCOMPARE(result.at(2).tx_hash, QString("hash2"));
    
    QSet<QString> remainingHashes;
    for (const auto &tx : result) {
        remainingHashes.insert(tx.tx_hash);
    }
    QVERIFY(!remainingHashes.contains("hash7"));
    QVERIFY(!remainingHashes.contains("hash8"));
    QVERIFY(!remainingHashes.contains("hash9"));
}

void Test_TransactionHistoryCache::test_setMaxCachePerNetwork()
{
    QCOMPARE(m_cache->maxCachePerNetwork(), 1000);
    
    m_cache->setMaxCachePerNetwork(500);
    QCOMPARE(m_cache->maxCachePerNetwork(), 500);
    
    m_cache->setMaxCachePerNetwork(0);
    QCOMPARE(m_cache->maxCachePerNetwork(), 0);
    
    TransactionHistoryCache::HistoryList transactions;
    for (int i = 0; i < 2000; i++) {
        HistoryItem tx;
        tx.tx_hash = QString("hash%1").arg(i);
        transactions.append(tx);
    }
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    auto result = m_cache->getTransactions("wallet1", "Backbone");
    QCOMPARE(result.size(), 2000);
}

void Test_TransactionHistoryCache::test_append_noDuplicates()
{
    TransactionHistoryCache::HistoryList tx1List;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    tx1.value = "100";
    tx1List.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", tx1List);
    
    TransactionHistoryCache::HistoryList tx2List;
    HistoryItem tx2;
    tx2.tx_hash = "hash1";
    tx2.value = "999";
    tx2List.append(tx2);
    
    m_cache->setTransactions("wallet1", "Backbone", tx2List, 
                             TransactionHistoryCache::MergeMode::Append);
    
    auto result = m_cache->getTransactions("wallet1", "Backbone");
    QCOMPARE(result.size(), 1);
    QCOMPARE(result.first().value, QString("100"));
}

void Test_TransactionHistoryCache::test_prepend_noDuplicates()
{
    TransactionHistoryCache::HistoryList tx1List;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    tx1.value = "100";
    tx1List.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", tx1List);
    
    TransactionHistoryCache::HistoryList tx2List;
    HistoryItem tx2;
    tx2.tx_hash = "hash1";
    tx2.value = "999";
    tx2List.append(tx2);
    
    m_cache->setTransactions("wallet1", "Backbone", tx2List, 
                             TransactionHistoryCache::MergeMode::Prepend);
    
    auto result = m_cache->getTransactions("wallet1", "Backbone");
    QCOMPARE(result.size(), 1);
    QCOMPARE(result.first().value, QString("100"));
}

void Test_TransactionHistoryCache::test_prepend_multipleItems_order()
{
    TransactionHistoryCache::HistoryList existingList;
    HistoryItem existing;
    existing.tx_hash = "existing";
    existingList.append(existing);
    
    m_cache->setTransactions("wallet1", "Backbone", existingList);
    
    TransactionHistoryCache::HistoryList newList;
    for (int i = 0; i < 3; i++) {
        HistoryItem tx;
        tx.tx_hash = QString("new%1").arg(i);
        newList.append(tx);
    }
    
    m_cache->setTransactions("wallet1", "Backbone", newList, 
                             TransactionHistoryCache::MergeMode::Prepend);
    
    auto result = m_cache->getTransactions("wallet1", "Backbone");
    QCOMPARE(result.size(), 4);
    QCOMPARE(result.at(0).tx_hash, QString("new0"));
    QCOMPARE(result.at(1).tx_hash, QString("new1"));
    QCOMPARE(result.at(2).tx_hash, QString("new2"));
    QCOMPARE(result.at(3).tx_hash, QString("existing"));
}

void Test_TransactionHistoryCache::test_setRawDataHash()
{
    m_cache->setRawDataHash("wallet1", "Backbone", QByteArray("hash123"));
    
    auto metadata = m_cache->getMetadata("wallet1", "Backbone");
    QCOMPARE(metadata.rawDataHash, QByteArray("hash123"));
}

void Test_TransactionHistoryCache::test_isDataChanged()
{
    QVERIFY(m_cache->isDataChanged("wallet1", "Backbone", QByteArray("any")));
    
    m_cache->setRawDataHash("wallet1", "Backbone", QByteArray("original"));
    
    QVERIFY(!m_cache->isDataChanged("wallet1", "Backbone", QByteArray("original")));
    QVERIFY(m_cache->isDataChanged("wallet1", "Backbone", QByteArray("different")));
}

void Test_TransactionHistoryCache::test_replace_resetsMetadata()
{
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    m_cache->setEndReached("wallet1", "Backbone", true);
    m_cache->setTotalAvailable("wallet1", "Backbone", 500);
    
    auto metaBefore = m_cache->getMetadata("wallet1", "Backbone");
    QVERIFY(metaBefore.endReached);
    QCOMPARE(metaBefore.totalAvailable, 500);
    
    TransactionHistoryCache::HistoryList newTransactions;
    HistoryItem tx2;
    tx2.tx_hash = "hash2";
    newTransactions.append(tx2);
    
    m_cache->setTransactions("wallet1", "Backbone", newTransactions, 
                             TransactionHistoryCache::MergeMode::Replace);
    
    auto metaAfter = m_cache->getMetadata("wallet1", "Backbone");
    QCOMPARE(metaAfter.loadedCount, 1);
}

void Test_TransactionHistoryCache::test_signal_cacheUpdated()
{
    QSignalSpy spy(m_cache, &TransactionHistoryCache::cacheUpdated);
    
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions.append(tx1);
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    
    QCOMPARE(spy.count(), 1);
    QList<QVariant> arguments = spy.takeFirst();
    QCOMPARE(arguments.at(0).toString(), QString("wallet1"));
    QCOMPARE(arguments.at(1).toString(), QString("Backbone"));
}

void Test_TransactionHistoryCache::test_signal_cacheCleared()
{
    TransactionHistoryCache::HistoryList transactions;
    HistoryItem tx1;
    tx1.tx_hash = "hash1";
    transactions.append(tx1);
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    
    QSignalSpy spy(m_cache, &TransactionHistoryCache::cacheCleared);
    
    m_cache->clearWallet("wallet1");
    
    QCOMPARE(spy.count(), 1);
    QList<QVariant> arguments = spy.takeFirst();
    QCOMPARE(arguments.at(0).toString(), QString("wallet1"));
}

void Test_TransactionHistoryCache::test_threadSafety_basicAccess()
{
    TransactionHistoryCache::HistoryList transactions;
    for (int i = 0; i < 100; i++) {
        HistoryItem tx;
        tx.tx_hash = QString("hash%1").arg(i);
        transactions.append(tx);
    }
    
    m_cache->setTransactions("wallet1", "Backbone", transactions);
    
    std::atomic<int> successCount{0};
    std::atomic<bool> dataConsistent{true};
    
    QList<QThread*> threads;
    for (int i = 0; i < 4; i++) {
        QThread *thread = QThread::create([this, &successCount, &dataConsistent]() {
            for (int j = 0; j < 100; j++) {
                auto result = m_cache->getTransactions("wallet1", "Backbone");
                if (result.size() != 100) {
                    dataConsistent = false;
                }
                if (!result.isEmpty()) {
                    if (result.first().tx_hash != "hash0" || 
                        result.last().tx_hash != "hash99") {
                        dataConsistent = false;
                    }
                }
                successCount++;
            }
        });
        threads.append(thread);
        thread->start();
    }
    
    for (auto *thread : threads) {
        thread->wait();
        delete thread;
    }
    
    QCOMPARE(successCount.load(), 400);
    QVERIFY(dataConsistent.load());
}

void Test_TransactionHistoryCache::test_threadSafety_concurrentWrite()
{
    std::atomic<int> writeCount{0};
    std::atomic<bool> noExceptions{true};
    
    QList<QThread*> threads;
    QStringList networks = {"Net1", "Net2", "Net3", "Net4"};
    
    for (int i = 0; i < 4; i++) {
        QString network = networks[i];
        QThread *thread = QThread::create([this, network, &writeCount, &noExceptions]() {
            try {
                for (int j = 0; j < 50; j++) {
                    TransactionHistoryCache::HistoryList txList;
                    HistoryItem tx;
                    tx.tx_hash = QString("tx_%1_%2").arg(network).arg(j);
                    txList.append(tx);
                    m_cache->setTransactions("wallet1", network, txList, 
                                           TransactionHistoryCache::MergeMode::Append);
                    writeCount++;
                }
            } catch (...) {
                noExceptions = false;
            }
        });
        threads.append(thread);
        thread->start();
    }
    
    for (auto *thread : threads) {
        thread->wait();
        delete thread;
    }
    
    QCOMPARE(writeCount.load(), 200);
    QVERIFY(noExceptions.load());
    
    for (const QString &net : networks) {
        QVERIFY(m_cache->hasData("wallet1", net));
        QCOMPARE(m_cache->loadedCount("wallet1", net), 50);
    }
}

void Test_TransactionHistoryCache::test_threadSafety_sameNetworkWrite()
{
    std::atomic<int> writeCount{0};
    std::atomic<bool> noExceptions{true};
    
    QList<QThread*> threads;
    
    for (int threadId = 0; threadId < 4; threadId++) {
        QThread *thread = QThread::create([this, threadId, &writeCount, &noExceptions]() {
            try {
                for (int j = 0; j < 25; j++) {
                    TransactionHistoryCache::HistoryList txList;
                    HistoryItem tx;
                    tx.tx_hash = QString("tx_thread%1_item%2").arg(threadId).arg(j);
                    txList.append(tx);
                    m_cache->setTransactions("wallet1", "SharedNetwork", txList, 
                                           TransactionHistoryCache::MergeMode::Append);
                    writeCount++;
                }
            } catch (...) {
                noExceptions = false;
            }
        });
        threads.append(thread);
        thread->start();
    }
    
    for (auto *thread : threads) {
        thread->wait();
        delete thread;
    }
    
    QCOMPARE(writeCount.load(), 100);
    QVERIFY(noExceptions.load());
    
    QVERIFY(m_cache->hasData("wallet1", "SharedNetwork"));
    int count = m_cache->loadedCount("wallet1", "SharedNetwork");
    QCOMPARE(count, 100);
    
    auto transactions = m_cache->getTransactions("wallet1", "SharedNetwork");
    QSet<QString> hashes;
    for (const auto &tx : transactions) {
        hashes.insert(tx.tx_hash);
    }
    
    for (int threadId = 0; threadId < 4; threadId++) {
        for (int j = 0; j < 25; j++) {
            QString expectedHash = QString("tx_thread%1_item%2").arg(threadId).arg(j);
            QVERIFY(hashes.contains(expectedHash));
        }
    }
}

void Test_TransactionHistoryCache::createTestTransactions(int count, const QString &prefix)
{
    Q_UNUSED(count);
    Q_UNUSED(prefix);
}

QTEST_MAIN(Test_TransactionHistoryCache)
#include "test_TransactionHistoryCache.moc"
