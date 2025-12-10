#pragma once

#include <QObject>
#include <QtTest/QtTest>

/**
 * @brief Unit tests for TxHistoryConfig
 * @details Tests configuration parameters for transaction history loading
 * @category unit
 */
class Test_TxHistoryConfig : public QObject
{
    Q_OBJECT

public:
    explicit Test_TxHistoryConfig(QObject *parent = nullptr);
    ~Test_TxHistoryConfig() override;

private slots:
    void initTestCase();
    void cleanupTestCase();
    void init();
    void cleanup();

    // Constructor and defaults
    void test_constructor();
    void test_defaultValues();

    // Getters/Setters
    void test_setMainScreenLimit();
    void test_setMainScreenVerticalLimit();
    void test_setTxExplorerInitialLimit();
    void test_setTxExplorerBatchSize();
    void test_setRefreshLimit();
    void test_setRefreshMinLimit();

    // Reset to defaults
    void test_resetToDefaults();

    // getLimitForContext
    void test_getLimitForContext_mainScreenHorizontal();
    void test_getLimitForContext_mainScreenVertical();
    void test_getLimitForContext_txExplorerHorizontal();
    void test_getLimitForContext_txExplorerVertical();

    // Signals
    void test_signal_configChanged();

    // Boundary values
    void test_setLimit_zero();
    void test_setLimit_negative();

private:
    class TxHistoryConfig *m_config = nullptr;
};
