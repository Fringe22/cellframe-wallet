#include "TxHistoryConfig.h"

TxHistoryConfig::TxHistoryConfig(QObject *parent)
    : QObject(parent)
{
}

void TxHistoryConfig::setMainScreenLimit(int limit)
{
    if (limit > 0 && m_mainScreenLimit != limit)
    {
        m_mainScreenLimit = limit;
        emit configChanged();
    }
}

void TxHistoryConfig::setMainScreenVerticalLimit(int limit)
{
    if (limit > 0 && m_mainScreenVerticalLimit != limit)
    {
        m_mainScreenVerticalLimit = limit;
        emit configChanged();
    }
}

void TxHistoryConfig::setTxExplorerInitialLimit(int limit)
{
    if (limit > 0 && m_txExplorerInitialLimit != limit)
    {
        m_txExplorerInitialLimit = limit;
        emit configChanged();
    }
}

void TxHistoryConfig::setTxExplorerBatchSize(int size)
{
    if (size > 0 && m_txExplorerBatchSize != size)
    {
        m_txExplorerBatchSize = size;
        emit configChanged();
    }
}

void TxHistoryConfig::setRefreshLimit(int limit)
{
    if (limit > 0 && m_refreshLimit != limit)
    {
        m_refreshLimit = limit;
        emit configChanged();
    }
}

void TxHistoryConfig::setRefreshMinLimit(int limit)
{
    if (limit > 0 && m_refreshMinLimit != limit)
    {
        m_refreshMinLimit = limit;
        emit configChanged();
    }
}

void TxHistoryConfig::resetToDefaults()
{
    m_mainScreenLimit = Defaults::MAIN_SCREEN_LIMIT;
    m_mainScreenVerticalLimit = Defaults::MAIN_SCREEN_VERTICAL_LIMIT;
    m_txExplorerInitialLimit = Defaults::TX_EXPLORER_INITIAL_LIMIT;
    m_txExplorerBatchSize = Defaults::TX_EXPLORER_BATCH_SIZE;
    m_refreshLimit = Defaults::REFRESH_LIMIT;
    m_refreshMinLimit = Defaults::REFRESH_MIN_LIMIT;
    emit configChanged();
}

int TxHistoryConfig::getLimitForContext(bool isVerticalMode, bool isTxExplorer) const
{
    if (isTxExplorer)
    {
        return m_txExplorerInitialLimit;
    }
    
    return isVerticalMode ? m_mainScreenVerticalLimit : m_mainScreenLimit;
}






