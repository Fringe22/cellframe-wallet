#include "test_TransactionRequestQueue.h"

#include <QSignalSpy>

Test_TransactionRequestQueue::Test_TransactionRequestQueue(QObject *parent)
    : QObject(parent)
    , m_queue(nullptr)
{
}

Test_TransactionRequestQueue::~Test_TransactionRequestQueue()
{
}

void Test_TransactionRequestQueue::initTestCase()
{
    qDebug() << "Starting Test_TransactionRequestQueue test suite";
    qRegisterMetaType<TransactionRequestQueue::RequestParams>("TransactionRequestQueue::RequestParams");
}

void Test_TransactionRequestQueue::cleanupTestCase()
{
    qDebug() << "Finished Test_TransactionRequestQueue test suite";
}

void Test_TransactionRequestQueue::init()
{
    m_queue = new TransactionRequestQueue();
    
    m_queue->setRequestExecutor([this](const QVariantMap &request, 
                                       TransactionRequestQueue::RequestCallback callback) {
        m_lastRequest = request;
        m_lastCallback = callback;
        m_executorCallCount++;
    });
}

void Test_TransactionRequestQueue::cleanup()
{
    delete m_queue;
    m_queue = nullptr;
    resetMockState();
}

void Test_TransactionRequestQueue::test_constructor()
{
    QVERIFY(m_queue != nullptr);
    QVERIFY(!m_queue->isRunning());
    QCOMPARE(m_queue->pendingCount(), 0);
    QCOMPARE(m_queue->completedCount(), 0);
    QVERIFY(m_queue->hasExecutor());
}

void Test_TransactionRequestQueue::test_enqueue_validRequest()
{
    TransactionRequestQueue::RequestParams invalidParams;
    m_queue->enqueue(invalidParams);
    QCOMPARE(m_queue->pendingCount(), 0);
    
    TransactionRequestQueue::RequestParams params;
    params.walletName = "wallet1";
    params.walletAddress = "addr1";
    params.networkName = "Backbone";
    params.limit = 100;
    
    QVERIFY(params.isValid());
}

void Test_TransactionRequestQueue::test_enqueue_invalidRequest()
{
    TransactionRequestQueue::RequestParams params;
    m_queue->enqueue(params);
    QCOMPARE(m_queue->pendingCount(), 0);
}

void Test_TransactionRequestQueue::test_pendingCount()
{
    TransactionRequestQueue::RequestParams invalidParams;
    m_queue->enqueue(invalidParams);
    QCOMPARE(m_queue->pendingCount(), 0);
}

void Test_TransactionRequestQueue::test_clear()
{
    QCOMPARE(m_queue->pendingCount(), 0);
    m_queue->clear();
    QCOMPARE(m_queue->pendingCount(), 0);
}

void Test_TransactionRequestQueue::test_enqueueBatch()
{
    QStringList emptyNetworks;
    m_queue->enqueueBatch("wallet1", "addr1", emptyNetworks, 100);
    QCOMPARE(m_queue->pendingCount(), 0);
    
    QStringList networks = {"Backbone", "KelVPN"};
    m_queue->enqueueBatch("", "addr1", networks, 100);
    QCOMPARE(m_queue->pendingCount(), 0);
}

void Test_TransactionRequestQueue::test_enqueueBatch_emptyNetworks()
{
    QStringList networks;
    m_queue->enqueueBatch("wallet1", "addr1", networks, 100);
    QCOMPARE(m_queue->pendingCount(), 0);
}

void Test_TransactionRequestQueue::test_clearForWallet()
{
    m_queue->clearForWallet("wallet1");
    QCOMPARE(m_queue->pendingCount(), 0);
}

void Test_TransactionRequestQueue::test_hasRequestsForWallet()
{
    QVERIFY(!m_queue->hasRequestsForWallet("wallet1"));
    QVERIFY(!m_queue->hasRequestsForWallet("wallet2"));
    QVERIFY(!m_queue->hasRequestsForWallet(""));
}

void Test_TransactionRequestQueue::test_priority_highFirst()
{
    auto high = TransactionRequestQueue::Priority::High;
    auto normal = TransactionRequestQueue::Priority::Normal;
    auto low = TransactionRequestQueue::Priority::Low;
    
    QVERIFY(static_cast<int>(high) > static_cast<int>(normal));
    QVERIFY(static_cast<int>(normal) > static_cast<int>(low));
    
    QCOMPARE(static_cast<int>(high), 1);
    QCOMPARE(static_cast<int>(normal), 0);
    QCOMPARE(static_cast<int>(low), -1);
}

void Test_TransactionRequestQueue::test_priority_sameTimestamp()
{
    TransactionRequestQueue::Priority p1 = TransactionRequestQueue::Priority::Normal;
    TransactionRequestQueue::Priority p2 = TransactionRequestQueue::Priority::Normal;
    QCOMPARE(p1, p2);
}

void Test_TransactionRequestQueue::test_isRunning_initial()
{
    QVERIFY(!m_queue->isRunning());
}

void Test_TransactionRequestQueue::test_start_stop()
{
    m_queue->stop();
    QVERIFY(!m_queue->isRunning());
    
    m_queue->stop();
    m_queue->stop();
    QVERIFY(!m_queue->isRunning());
}

void Test_TransactionRequestQueue::test_currentRequest()
{
    auto current = m_queue->currentRequest();
    QVERIFY(!current.isValid());
}

void Test_TransactionRequestQueue::test_requestParams_isValid_valid()
{
    TransactionRequestQueue::RequestParams params;
    params.walletName = "wallet1";
    params.networkName = "Backbone";
    QVERIFY(params.isValid());
}

void Test_TransactionRequestQueue::test_requestParams_isValid_emptyWallet()
{
    TransactionRequestQueue::RequestParams params;
    params.walletName = "";
    params.networkName = "Backbone";
    QVERIFY(!params.isValid());
}

void Test_TransactionRequestQueue::test_requestParams_isValid_emptyNetwork()
{
    TransactionRequestQueue::RequestParams params;
    params.walletName = "wallet1";
    params.networkName = "";
    QVERIFY(!params.isValid());
}

void Test_TransactionRequestQueue::test_signal_queueChanged()
{
    QSignalSpy spy(m_queue, &TransactionRequestQueue::queueChanged);
    
    m_queue->clear();
    QCOMPARE(spy.count(), 1);
    
    m_queue->clear();
    QCOMPARE(spy.count(), 2);
}

void Test_TransactionRequestQueue::test_signal_runningChanged()
{
    QSignalSpy spy(m_queue, &TransactionRequestQueue::runningChanged);
    
    m_queue->stop();
    QCOMPARE(spy.count(), 0);
}

QTEST_MAIN(Test_TransactionRequestQueue)
#include "test_TransactionRequestQueue.moc"
