#include "test_TxHistoryConfig.h"
#include "Config/TxHistoryConfig.h"

#include <QSignalSpy>

Test_TxHistoryConfig::Test_TxHistoryConfig(QObject *parent)
    : QObject(parent)
    , m_config(nullptr)
{
}

Test_TxHistoryConfig::~Test_TxHistoryConfig()
{
}

void Test_TxHistoryConfig::initTestCase()
{
    qDebug() << "Starting Test_TxHistoryConfig test suite";
}

void Test_TxHistoryConfig::cleanupTestCase()
{
    qDebug() << "Finished Test_TxHistoryConfig test suite";
}

void Test_TxHistoryConfig::init()
{
    m_config = new TxHistoryConfig();
}

void Test_TxHistoryConfig::cleanup()
{
    delete m_config;
    m_config = nullptr;
}

void Test_TxHistoryConfig::test_constructor()
{
    QVERIFY(m_config != nullptr);
}

void Test_TxHistoryConfig::test_defaultValues()
{
    QCOMPARE(m_config->mainScreenLimit(), TxHistoryConfig::Defaults::MAIN_SCREEN_LIMIT);
    QCOMPARE(m_config->mainScreenVerticalLimit(), TxHistoryConfig::Defaults::MAIN_SCREEN_VERTICAL_LIMIT);
    QCOMPARE(m_config->txExplorerInitialLimit(), TxHistoryConfig::Defaults::TX_EXPLORER_INITIAL_LIMIT);
    QCOMPARE(m_config->txExplorerBatchSize(), TxHistoryConfig::Defaults::TX_EXPLORER_BATCH_SIZE);
    QCOMPARE(m_config->refreshLimit(), TxHistoryConfig::Defaults::REFRESH_LIMIT);
    QCOMPARE(m_config->refreshMinLimit(), TxHistoryConfig::Defaults::REFRESH_MIN_LIMIT);
    
    QVERIFY(m_config->mainScreenLimit() > 0 && m_config->mainScreenLimit() < 1000);
    QVERIFY(m_config->txExplorerInitialLimit() > m_config->mainScreenLimit());
    QVERIFY(m_config->refreshMinLimit() <= m_config->refreshLimit());
}

void Test_TxHistoryConfig::test_setMainScreenLimit()
{
    m_config->setMainScreenLimit(25);
    QCOMPARE(m_config->mainScreenLimit(), 25);
}

void Test_TxHistoryConfig::test_setMainScreenVerticalLimit()
{
    m_config->setMainScreenVerticalLimit(5);
    QCOMPARE(m_config->mainScreenVerticalLimit(), 5);
}

void Test_TxHistoryConfig::test_setTxExplorerInitialLimit()
{
    m_config->setTxExplorerInitialLimit(500);
    QCOMPARE(m_config->txExplorerInitialLimit(), 500);
}

void Test_TxHistoryConfig::test_setTxExplorerBatchSize()
{
    m_config->setTxExplorerBatchSize(50);
    QCOMPARE(m_config->txExplorerBatchSize(), 50);
}

void Test_TxHistoryConfig::test_setRefreshLimit()
{
    m_config->setRefreshLimit(30);
    QCOMPARE(m_config->refreshLimit(), 30);
}

void Test_TxHistoryConfig::test_setRefreshMinLimit()
{
    m_config->setRefreshMinLimit(10);
    QCOMPARE(m_config->refreshMinLimit(), 10);
}

void Test_TxHistoryConfig::test_resetToDefaults()
{
    m_config->setMainScreenLimit(999);
    m_config->setMainScreenVerticalLimit(999);
    m_config->setTxExplorerInitialLimit(999);
    m_config->setTxExplorerBatchSize(999);
    m_config->setRefreshLimit(999);
    m_config->setRefreshMinLimit(999);
    
    m_config->resetToDefaults();
    
    QCOMPARE(m_config->mainScreenLimit(), TxHistoryConfig::Defaults::MAIN_SCREEN_LIMIT);
    QCOMPARE(m_config->mainScreenVerticalLimit(), TxHistoryConfig::Defaults::MAIN_SCREEN_VERTICAL_LIMIT);
    QCOMPARE(m_config->txExplorerInitialLimit(), TxHistoryConfig::Defaults::TX_EXPLORER_INITIAL_LIMIT);
    QCOMPARE(m_config->txExplorerBatchSize(), TxHistoryConfig::Defaults::TX_EXPLORER_BATCH_SIZE);
    QCOMPARE(m_config->refreshLimit(), TxHistoryConfig::Defaults::REFRESH_LIMIT);
    QCOMPARE(m_config->refreshMinLimit(), TxHistoryConfig::Defaults::REFRESH_MIN_LIMIT);
}

void Test_TxHistoryConfig::test_getLimitForContext_mainScreenHorizontal()
{
    m_config->setMainScreenLimit(20);
    QCOMPARE(m_config->getLimitForContext(false, false), 20);
}

void Test_TxHistoryConfig::test_getLimitForContext_mainScreenVertical()
{
    m_config->setMainScreenVerticalLimit(3);
    QCOMPARE(m_config->getLimitForContext(true, false), 3);
}

void Test_TxHistoryConfig::test_getLimitForContext_txExplorerHorizontal()
{
    m_config->setTxExplorerInitialLimit(300);
    QCOMPARE(m_config->getLimitForContext(false, true), 300);
}

void Test_TxHistoryConfig::test_getLimitForContext_txExplorerVertical()
{
    m_config->setTxExplorerInitialLimit(300);
    QCOMPARE(m_config->getLimitForContext(true, true), 300);
}

void Test_TxHistoryConfig::test_signal_configChanged()
{
    QSignalSpy spy(m_config, &TxHistoryConfig::configChanged);
    
    m_config->setMainScreenLimit(50);
    QCOMPARE(spy.count(), 1);
    
    m_config->setMainScreenLimit(50);
    QCOMPARE(spy.count(), 1);
    
    m_config->setTxExplorerBatchSize(75);
    QCOMPARE(spy.count(), 2);
    
    m_config->setTxExplorerBatchSize(75);
    QCOMPARE(spy.count(), 2);
    
    m_config->resetToDefaults();
    QCOMPARE(spy.count(), 3);
}

void Test_TxHistoryConfig::test_setLimit_zero()
{
    int originalValue = m_config->mainScreenLimit();
    m_config->setMainScreenLimit(0);
    QCOMPARE(m_config->mainScreenLimit(), originalValue);
}

void Test_TxHistoryConfig::test_setLimit_negative()
{
    int originalValue = m_config->mainScreenLimit();
    QVERIFY(originalValue > 0);
    
    m_config->setMainScreenLimit(-5);
    QCOMPARE(m_config->mainScreenLimit(), originalValue);
    
    int originalVertical = m_config->mainScreenVerticalLimit();
    m_config->setMainScreenVerticalLimit(-10);
    QCOMPARE(m_config->mainScreenVerticalLimit(), originalVertical);
}

QTEST_MAIN(Test_TxHistoryConfig)
#include "test_TxHistoryConfig.moc"
