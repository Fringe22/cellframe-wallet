#pragma once

#include <QObject>
#include <QtTest/QtTest>

/**
 * @brief Unit tests for TransactionRequestQueue
 * @details Tests request queue functionality
 * @category unit
 */
class Test_TransactionRequestQueue : public QObject
{
    Q_OBJECT

public:
    explicit Test_TransactionRequestQueue(QObject *parent = nullptr);
    ~Test_TransactionRequestQueue() override;

private slots:
    void initTestCase();
    void cleanupTestCase();
    void init();
    void cleanup();

    // Basic operations
    void test_constructor();
    void test_enqueue_validRequest();
    void test_enqueue_invalidRequest();
    void test_pendingCount();
    void test_clear();

    // Batch operations
    void test_enqueueBatch();
    void test_enqueueBatch_emptyNetworks();

    // Queue management
    void test_clearForWallet();
    void test_hasRequestsForWallet();

    // Priorities
    void test_priority_highFirst();
    void test_priority_sameTimestamp();

    // State
    void test_isRunning_initial();
    void test_start_stop();
    void test_currentRequest();

    // RequestParams
    void test_requestParams_isValid_valid();
    void test_requestParams_isValid_emptyWallet();
    void test_requestParams_isValid_emptyNetwork();

    // Signals
    void test_signal_queueChanged();
    void test_signal_runningChanged();

private:
    class TransactionRequestQueue *m_queue = nullptr;
};
