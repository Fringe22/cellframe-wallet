#pragma once

#include <QObject>
#include <QtTest/QtTest>

/**
 * @brief Regression tests for DapModuleTxExplorer Light mode bugfix #20408
 * @details Tests the fix for LIGHT mode handling in transaction history requests
 * @category regression
 * @bug #20408
 */
class Test_DapModuleTxExplorer_LightMode : public QObject
{
    Q_OBJECT

public:
    explicit Test_DapModuleTxExplorer_LightMode(QObject *parent = nullptr);
    ~Test_DapModuleTxExplorer_LightMode();

private slots:
    // Lifecycle hooks
    void initTestCase();      // Called once before all tests
    void cleanupTestCase();   // Called once after all tests
    void init();              // Called before each test
    void cleanup();           // Called after each test

    // Regression test cases
    void test_nodeMode_LIGHT_returns_superLight();
    void test_nodeMode_LOCAL_returns_local();
    void test_nodeMode_REMOTE_returns_remote();
    void test_updateHistory_uses_getNodeModeString();
    void test_all_modes_handled_correctly();
    void test_LIGHT_mode_not_equals_REMOTE_mode();  // Critical test for bugfix #20408
    void test_nodeMode_values_match_constants();     // Consistency check

private:
    // Test fixtures
    void* m_testContext; // Placeholder for test context
};
