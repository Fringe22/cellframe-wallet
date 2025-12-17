#pragma once

#include <QObject>
#include <QtTest/QtTest>
#include <QVariantMap>
#include <functional>

#include "Queue/TransactionRequestQueue.h"

/**
 * @brief Unit tests for TransactionRequestQueue
 * @details Tests request queue functionality with mock executor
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
    TransactionRequestQueue *m_queue = nullptr;
    
    QVariantMap m_lastRequest;
    TransactionRequestQueue::RequestCallback m_lastCallback;
    int m_executorCallCount = 0;
    
    void resetMockState() {
        m_lastRequest.clear();
        m_lastCallback = nullptr;
        m_executorCallCount = 0;
    }
};
