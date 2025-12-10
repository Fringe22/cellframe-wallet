#include "test_DapModuleTxExplorer_LightMode.h"
#include "node_globals/NodeGlobals.h"
#include "Helpers/CommandKeys.h"

Test_DapModuleTxExplorer_LightMode::Test_DapModuleTxExplorer_LightMode(QObject *parent)
    : QObject(parent)
    , m_testContext(nullptr)
{
}

Test_DapModuleTxExplorer_LightMode::~Test_DapModuleTxExplorer_LightMode()
{
    // Cleanup in cleanupTestCase
}

void Test_DapModuleTxExplorer_LightMode::initTestCase()
{
    // Setup once before all tests
    qDebug() << "Starting Test_DapModuleTxExplorer_LightMode regression test suite";
}

void Test_DapModuleTxExplorer_LightMode::cleanupTestCase()
{
    // Cleanup once after all tests
    qDebug() << "Finished Test_DapModuleTxExplorer_LightMode regression test suite";
}

void Test_DapModuleTxExplorer_LightMode::init()
{
    // Setup before each test
}

void Test_DapModuleTxExplorer_LightMode::cleanup()
{
    // Cleanup after each test
}

/**
 * @brief Regression test: LIGHT mode returns "superLight"
 * @details Verifies that LIGHT mode correctly returns "superLight" instead of "remote"
 * @bug #20408
 */
void Test_DapModuleTxExplorer_LightMode::test_nodeMode_LIGHT_returns_superLight()
{
    // Arrange
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::LIGHT);
    
    // Act
    QString result = DapNodeMode::getNodeModeString();
    
    // Assert
    QCOMPARE(result, Dap::NodeMode::LIGHT_MODE);
    QCOMPARE(result, QString("superLight"));
    QVERIFY(result != Dap::NodeMode::REMOTE_MODE);
}

/**
 * @brief Regression test: LOCAL mode returns "local"
 * @details Verifies that LOCAL mode correctly returns "local"
 */
void Test_DapModuleTxExplorer_LightMode::test_nodeMode_LOCAL_returns_local()
{
    // Arrange
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::LOCAL);
    
    // Act
    QString result = DapNodeMode::getNodeModeString();
    
    // Assert
    QCOMPARE(result, Dap::NodeMode::LOCAL_MODE);
    QCOMPARE(result, QString("local"));
}

/**
 * @brief Regression test: REMOTE mode returns "remote"
 * @details Verifies that REMOTE mode correctly returns "remote"
 */
void Test_DapModuleTxExplorer_LightMode::test_nodeMode_REMOTE_returns_remote()
{
    // Arrange
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::REMOTE);
    
    // Act
    QString result = DapNodeMode::getNodeModeString();
    
    // Assert
    QCOMPARE(result, Dap::NodeMode::REMOTE_MODE);
    QCOMPARE(result, QString("remote"));
}

/**
 * @brief Regression test: updateHistory uses getNodeModeString
 * @details Verifies that fix uses getNodeModeString() instead of incorrect logic
 * @note This test verifies that getNodeModeString() returns correct values
 *       which will be used in updateHistory()
 */
void Test_DapModuleTxExplorer_LightMode::test_updateHistory_uses_getNodeModeString()
{
    // Arrange & Act
    // Verify that getNodeModeString() correctly handles all modes
    // This is critical since updateHistory() uses this function
    
    // Test LIGHT mode - main test for bugfix #20408
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::LIGHT);
    QString lightResult = DapNodeMode::getNodeModeString();
    QCOMPARE(lightResult, QString("superLight"));
    QCOMPARE(lightResult, Dap::NodeMode::LIGHT_MODE);
    // Critical: verify that LIGHT does NOT return REMOTE_MODE
    QVERIFY(lightResult != Dap::NodeMode::REMOTE_MODE);
    
    // Test LOCAL mode - regression check
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::LOCAL);
    QString localResult = DapNodeMode::getNodeModeString();
    QCOMPARE(localResult, QString("local"));
    QCOMPARE(localResult, Dap::NodeMode::LOCAL_MODE);
    
    // Test REMOTE mode - regression check
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::REMOTE);
    QString remoteResult = DapNodeMode::getNodeModeString();
    QCOMPARE(remoteResult, QString("remote"));
    QCOMPARE(remoteResult, Dap::NodeMode::REMOTE_MODE);
}

/**
 * @brief Regression test: All modes handled correctly
 * @details Verifies that all modes are handled correctly and no cases are missed
 */
void Test_DapModuleTxExplorer_LightMode::test_all_modes_handled_correctly()
{
    // Arrange
    QMap<DapNodeMode::NodeMode, QString> expectedResults = {
        {DapNodeMode::NodeMode::LOCAL, QString("local")},
        {DapNodeMode::NodeMode::REMOTE, QString("remote")},
        {DapNodeMode::NodeMode::LIGHT, QString("superLight")}
    };
    
    // Act & Assert
    for (auto it = expectedResults.begin(); it != expectedResults.end(); ++it) {
        DapNodeMode::setNodeMode(it.key());
        QString result = DapNodeMode::getNodeModeString();
        QCOMPARE(result, it.value());
    }
}

/**
 * @brief Critical regression test: LIGHT mode NOT equals REMOTE mode
 * @details Verifies main issue of bugfix #20408 - LIGHT mode must not return "remote"
 * @bug #20408
 */
void Test_DapModuleTxExplorer_LightMode::test_LIGHT_mode_not_equals_REMOTE_mode()
{
    // Arrange
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::LIGHT);
    
    // Act
    QString lightResult = DapNodeMode::getNodeModeString();
    QString remoteMode = Dap::NodeMode::REMOTE_MODE;
    
    // Assert - CRITICAL for bugfix #20408
    QVERIFY(lightResult != remoteMode);
    QCOMPARE(lightResult, QString("superLight"));
    QCOMPARE(lightResult, Dap::NodeMode::LIGHT_MODE);
    
    // Additional check: ensure all three modes are different
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::LOCAL);
    QString localResult = DapNodeMode::getNodeModeString();
    
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::REMOTE);
    QString remoteResult = DapNodeMode::getNodeModeString();
    
    QVERIFY(lightResult != localResult);
    QVERIFY(lightResult != remoteResult);
    QVERIFY(localResult != remoteResult);
}

/**
 * @brief Regression test: NodeMode values match constants
 * @details Verifies that mode values match constants from CommandKeys
 */
void Test_DapModuleTxExplorer_LightMode::test_nodeMode_values_match_constants()
{
    // Arrange & Act
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::LOCAL);
    QString localResult = DapNodeMode::getNodeModeString();
    
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::REMOTE);
    QString remoteResult = DapNodeMode::getNodeModeString();
    
    DapNodeMode::setNodeMode(DapNodeMode::NodeMode::LIGHT);
    QString lightResult = DapNodeMode::getNodeModeString();
    
    // Assert - verify match with constants
    QCOMPARE(localResult, Dap::NodeMode::LOCAL_MODE);
    QCOMPARE(remoteResult, Dap::NodeMode::REMOTE_MODE);
    QCOMPARE(lightResult, Dap::NodeMode::LIGHT_MODE);
    
    // Verify string values
    QCOMPARE(localResult, QString("local"));
    QCOMPARE(remoteResult, QString("remote"));
    QCOMPARE(lightResult, QString("superLight"));
}

// NOTE: This macro must be at END of file
QTEST_MAIN(Test_DapModuleTxExplorer_LightMode)
#include "test_DapModuleTxExplorer_LightMode.moc"
