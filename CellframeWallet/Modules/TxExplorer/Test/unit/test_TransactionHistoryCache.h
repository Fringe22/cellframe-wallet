#pragma once

#include <QObject>
#include <QtTest/QtTest>

/**
 * @brief Unit tests for TransactionHistoryCache
 * @details Tests transaction history caching functionality
 * @category unit
 */
class Test_TransactionHistoryCache : public QObject
{
    Q_OBJECT

public:
    explicit Test_TransactionHistoryCache(QObject *parent = nullptr);
    ~Test_TransactionHistoryCache() override;

private slots:
    void initTestCase();
    void cleanupTestCase();
    void init();
    void cleanup();

    // Basic CRUD operations
    void test_constructor();
    void test_setTransactions_replace();
    void test_setTransactions_append();
    void test_setTransactions_prepend();
    void test_setTransactions_emptyInputs();
    void test_getTransactions_singleNetwork();
    void test_getTransactions_allNetworks();
    void test_hasData_empty();
    void test_hasData_withData();

    // Pagination and metadata
    void test_loadedCount();
    void test_getNextPaginationOffset();
    void test_cachedTransactionCount();
    void test_updatePaginationOffset();
    void test_updatePaginationOffset_multipleBatches();
    void test_updatePaginationOffset_nonExistentNetwork();
    void test_hasMoreData_withDuplicates();
    void test_hasMoreData_endNotReached();
    void test_hasMoreData_endReached();
    void test_hasMoreData_withTotalAvailable();
    void test_setEndReached();
    void test_setTotalAvailable();
    void test_getMetadata();

    // Clearing
    void test_clearNetwork();
    void test_clearWallet();
    void test_clearAll();
    void test_removeNetworks();

    // Utilities
    void test_cachedWallets();
    void test_cachedNetworks();
    void test_totalCacheSize();
    void test_trimCache();
    void test_setMaxCachePerNetwork();

    // Deduplication
    void test_append_noDuplicates();
    void test_prepend_noDuplicates();
    void test_prepend_multipleItems_order();

    // Data hash
    void test_setRawDataHash();
    void test_isDataChanged();

    // Metadata behavior
    void test_replace_resetsMetadata();

    // Signals
    void test_signal_cacheUpdated();
    void test_signal_cacheCleared();

    // Thread safety
    void test_threadSafety_basicAccess();
    void test_threadSafety_concurrentWrite();
    void test_threadSafety_sameNetworkWrite();
    
    // Timestamp parsing (date_to_secs field)
    void test_timestamp_parsing();

private:
    class TransactionHistoryCache *m_cache = nullptr;
    
    void createTestTransactions(int count, const QString &prefix = "tx");
};
