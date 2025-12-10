#ifndef TXHISTORYCONFIG_H
#define TXHISTORYCONFIG_H

#include <QObject>

/**
 * @brief Transaction history loading parameters configuration
 * @details All parameters are configurable for optimizing node requests
 */
class TxHistoryConfig : public QObject
{
    Q_OBJECT

    // QML properties for UI configuration
    Q_PROPERTY(int mainScreenLimit READ mainScreenLimit WRITE setMainScreenLimit NOTIFY configChanged)
    Q_PROPERTY(int mainScreenVerticalLimit READ mainScreenVerticalLimit WRITE setMainScreenVerticalLimit NOTIFY configChanged)
    Q_PROPERTY(int txExplorerInitialLimit READ txExplorerInitialLimit WRITE setTxExplorerInitialLimit NOTIFY configChanged)
    Q_PROPERTY(int txExplorerBatchSize READ txExplorerBatchSize WRITE setTxExplorerBatchSize NOTIFY configChanged)
    Q_PROPERTY(int refreshLimit READ refreshLimit WRITE setRefreshLimit NOTIFY configChanged)
    Q_PROPERTY(int refreshMinLimit READ refreshMinLimit WRITE setRefreshMinLimit NOTIFY configChanged)

public:
    /**
     * @brief Structure with default configuration values
     */
    struct Defaults
    {
        static constexpr int MAIN_SCREEN_LIMIT = 15;           ///< Main screen: transactions per network
        static constexpr int MAIN_SCREEN_VERTICAL_LIMIT = 1;   ///< Vertical mode: transactions per network
        static constexpr int TX_EXPLORER_INITIAL_LIMIT = 200;  ///< TxExplorer: initial load
        static constexpr int TX_EXPLORER_BATCH_SIZE = 100;     ///< TxExplorer: batch size
        static constexpr int REFRESH_LIMIT = 15;               ///< Refresh: max transactions
        static constexpr int REFRESH_MIN_LIMIT = 5;            ///< Refresh: min transactions
    };

    explicit TxHistoryConfig(QObject *parent = nullptr);
    ~TxHistoryConfig() override = default;

    // Getters
    int mainScreenLimit() const { return m_mainScreenLimit; }
    int mainScreenVerticalLimit() const { return m_mainScreenVerticalLimit; }
    int txExplorerInitialLimit() const { return m_txExplorerInitialLimit; }
    int txExplorerBatchSize() const { return m_txExplorerBatchSize; }
    int refreshLimit() const { return m_refreshLimit; }
    int refreshMinLimit() const { return m_refreshMinLimit; }

    // Setters
    void setMainScreenLimit(int limit);
    void setMainScreenVerticalLimit(int limit);
    void setTxExplorerInitialLimit(int limit);
    void setTxExplorerBatchSize(int size);
    void setRefreshLimit(int limit);
    void setRefreshMinLimit(int limit);

    /**
     * @brief Reset all parameters to default values
     */
    Q_INVOKABLE void resetToDefaults();

    /**
     * @brief Get limit based on context
     * @param isVerticalMode - display mode (vertical/horizontal)
     * @param isTxExplorer - context (main screen / TxExplorer)
     * @return Number of transactions to load
     */
    int getLimitForContext(bool isVerticalMode, bool isTxExplorer) const;

signals:
    void configChanged();

private:
    int m_mainScreenLimit = Defaults::MAIN_SCREEN_LIMIT;
    int m_mainScreenVerticalLimit = Defaults::MAIN_SCREEN_VERTICAL_LIMIT;
    int m_txExplorerInitialLimit = Defaults::TX_EXPLORER_INITIAL_LIMIT;
    int m_txExplorerBatchSize = Defaults::TX_EXPLORER_BATCH_SIZE;
    int m_refreshLimit = Defaults::REFRESH_LIMIT;
    int m_refreshMinLimit = Defaults::REFRESH_MIN_LIMIT;
};

#endif // TXHISTORYCONFIG_H
