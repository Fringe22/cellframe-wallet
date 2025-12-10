/**
 * @file test_DapModuleTxExplorer_CodeVerification.cpp
 * @brief Static code verification for bugfix #20408
 * @details Verifies that code uses correct getNodeModeString() function
 *          instead of incorrect ternary operator logic
 * 
 * NOTE: This test performs static source code verification through pattern matching.
 * For complete verification, static analysis tools should be used.
 */

#include <QObject>
#include <QtTest/QtTest>
#include <QFile>
#include <QTextStream>
#include <QRegularExpression>

/**
 * @brief Static verification of updateHistory code
 * @details Verifies that DapModuleTxExplorer.cpp uses
 *          getNodeModeString() instead of old incorrect logic
 */
class Test_DapModuleTxExplorer_CodeVerification : public QObject
{
    Q_OBJECT

private slots:
    void test_code_uses_getNodeModeString();
    void test_code_does_not_use_old_ternary_logic();
};

void Test_DapModuleTxExplorer_CodeVerification::test_code_uses_getNodeModeString()
{
    // Arrange
    QFile file("CellframeWallet/Modules/TxExplorer/DapModuleTxExplorer.cpp");
    
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QSKIP("Cannot open DapModuleTxExplorer.cpp for verification");
    }
    
    QTextStream in(&file);
    QString content = in.readAll();
    file.close();
    
    // Act - check for correct code
    bool hasGetNodeModeString = content.contains("getNodeModeString()");
    
    // Assert
    QVERIFY2(hasGetNodeModeString, 
             "Code must use getNodeModeString() instead of old ternary logic");
}

void Test_DapModuleTxExplorer_CodeVerification::test_code_does_not_use_old_ternary_logic()
{
    // Arrange
    QFile file("CellframeWallet/Modules/TxExplorer/DapModuleTxExplorer.cpp");
    
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QSKIP("Cannot open DapModuleTxExplorer.cpp for verification");
    }
    
    QTextStream in(&file);
    QString content = in.readAll();
    file.close();
    
    // Act - check for absence of old incorrect logic
    // Pattern: getNodeMode() == LOCAL ? LOCAL_MODE : REMOTE_MODE
    QRegularExpression oldPattern(
        R"(getNodeMode\(\)\s*==\s*DapNodeMode::NodeMode::LOCAL\s*\?\s*Dap::NodeMode::LOCAL_MODE\s*:\s*Dap::NodeMode::REMOTE_MODE)"
    );
    
    QRegularExpressionMatch match = oldPattern.match(content);
    bool hasOldLogic = match.hasMatch();
    
    // Assert - old logic must NOT be present
    QVERIFY2(!hasOldLogic, 
             "Code must NOT use old ternary logic that treats LIGHT as REMOTE");
}

QTEST_MAIN(Test_DapModuleTxExplorer_CodeVerification)
#include "test_DapModuleTxExplorer_CodeVerification.moc"
