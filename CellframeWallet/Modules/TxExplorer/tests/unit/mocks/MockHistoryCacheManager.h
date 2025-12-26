#pragma once

#include <QObject>
#include <QString>
#include <QList>
#include <QHash>
#include <QJsonObject>
#include <functional>

#include "models/transactionHistory/HistoryItemStruct.h"

/**
 * @brief Mock class for DapHistoryCacheManager testing
 * 
 * Provides isolated testing without actual network requests.
 * Allows setting mock data and verifying method calls.
 */
class MockHistoryCacheManager : public QObject
{
    Q_OBJECT

public:
    using HistoryList = QList<HistoryItem>;

    struct WalletAddressInfo
    {
        QString walletName;
        QString network;
        QString address;
    };

    explicit MockHistoryCacheManager(QObject* parent = nullptr)
        : QObject(parent)
    {
        reset();
    }

    // ==================== Test Data Setters ====================

    void setMockHistory(const QString& walletName, const HistoryList& history)
    {
        m_mockHistoryByWallet[walletName] = history;
    }

    void setMockHistoryForAddress(const QString& address, const HistoryList& history)
    {
        m_mockHistoryByAddress[address] = history;
    }

    void setHasMoreData(bool hasMore)
    {
        m_hasMoreData = hasMore;
    }

    void setHasCachedData(bool hasCached)
    {
        m_hasCachedData = hasCached;
    }

    void setIsMoreUpdateMode(bool isMoreUpdate)
    {
        m_isMoreUpdateMode = isMoreUpdate;
    }

    // ==================== Simulated Methods ====================

    void setWalletAddresses(const QString& walletName, const QList<WalletAddressInfo>& addresses)
    {
        m_lastWalletName = walletName;
        m_lastAddresses = addresses;
        m_setWalletAddressesCalled = true;
        m_callCount++;
    }

    void requestUpdate()
    {
        m_requestUpdateCalled = true;
        m_callCount++;
    }

    void requestMoreHistory()
    {
        m_requestMoreHistoryCalled = true;
        m_callCount++;
    }

    void clearCache()
    {
        m_clearCacheCalled = true;
        m_callCount++;
    }

    void clearCacheForAddress(const QString& address)
    {
        m_clearedAddresses.append(address);
        m_callCount++;
    }

    void deleteNetworks(const QStringList& networks)
    {
        m_deletedNetworks = networks;
        m_callCount++;
    }

    void onNodeModeChanged()
    {
        m_nodeModeChangedCalled = true;
        m_callCount++;
    }

    void setPaginationParams(int limit, int offset)
    {
        m_lastLimit = limit;
        m_lastOffset = offset;
        m_callCount++;
    }

    // ==================== Data Access Methods ====================

    HistoryList getFullHistory(const QString& walletName) const
    {
        return m_mockHistoryByWallet.value(walletName);
    }

    HistoryList getHistoryForAddress(const QString& address) const
    {
        return m_mockHistoryByAddress.value(address);
    }

    bool hasCachedData(const QString& walletName) const
    {
        Q_UNUSED(walletName)
        return m_hasCachedData;
    }

    bool hasCachedDataForAddress(const QString& address) const
    {
        return m_mockHistoryByAddress.contains(address);
    }

    bool hasMoreData(const QString& walletName) const
    {
        Q_UNUSED(walletName)
        return m_hasMoreData;
    }

    bool isMoreUpdateMode() const
    {
        return m_isMoreUpdateMode;
    }

    // ==================== Verification Methods ====================

    bool wasRequestUpdateCalled() const { return m_requestUpdateCalled; }
    bool wasRequestMoreHistoryCalled() const { return m_requestMoreHistoryCalled; }
    bool wasClearCacheCalled() const { return m_clearCacheCalled; }
    bool wasSetWalletAddressesCalled() const { return m_setWalletAddressesCalled; }
    bool wasNodeModeChangedCalled() const { return m_nodeModeChangedCalled; }

    int callCount() const { return m_callCount; }

    QString lastWalletName() const { return m_lastWalletName; }
    QList<WalletAddressInfo> lastAddresses() const { return m_lastAddresses; }
    QStringList clearedAddresses() const { return m_clearedAddresses; }
    QStringList deletedNetworks() const { return m_deletedNetworks; }
    int lastLimit() const { return m_lastLimit; }
    int lastOffset() const { return m_lastOffset; }

    // ==================== Signal Simulation ====================

    void emitHistoryDataChanged(const QString& walletName, const HistoryList& history)
    {
        emit historyDataChanged(walletName, history);
    }

    void emitNewTransactionsFound(const QString& walletName, const QString& address, int newCount)
    {
        emit newTransactionsFound(walletName, address, newCount);
    }

    void emitCacheCleared()
    {
        emit cacheCleared();
    }

    void emitDataLoadStateChanged(bool isLoaded)
    {
        emit dataLoadStateChanged(isLoaded);
    }

    void emitHistoryUpdateCompleted()
    {
        emit historyUpdateCompleted();
    }

    void emitMoreHistoryLoaded(const QString& walletName, int loadedCount)
    {
        emit moreHistoryLoaded(walletName, loadedCount);
    }

    // ==================== Reset ====================

    void reset()
    {
        m_requestUpdateCalled = false;
        m_requestMoreHistoryCalled = false;
        m_clearCacheCalled = false;
        m_setWalletAddressesCalled = false;
        m_nodeModeChangedCalled = false;
        m_callCount = 0;
        m_hasMoreData = false;
        m_hasCachedData = false;
        m_isMoreUpdateMode = false;
        m_lastWalletName.clear();
        m_lastAddresses.clear();
        m_clearedAddresses.clear();
        m_deletedNetworks.clear();
        m_mockHistoryByWallet.clear();
        m_mockHistoryByAddress.clear();
        m_lastLimit = 0;
        m_lastOffset = 0;
    }

    // ==================== Static Helper for Parsing ====================

    static HistoryItem parseHistoryItem(const QJsonObject& value)
    {
        HistoryItem item;

        item.value = value.value("value").toString();
        item.m_value = value.value("m_value").toString();
        item.m_token = value.value("m_token").toString();
        item.m_direction = value.value("m_direction").toString();
        item.x_value = value.value("x_value").toString();
        item.x_token = value.value("x_token").toString();
        item.x_direction = value.value("x_direction").toString();
        item.direction = value.value("direction").toString();
        item.token = value.value("token").toString();
        item.status = value.value("status").toString();
        item.address = value.value("address").toString();
        item.date_to_secs = value.value("date_to_secs").toString().toLongLong();
        item.date = value.value("date").toString();
        item.wallet_name = value.value("wallet_name").toString();
        item.network = value.value("network").toString();
        item.atom = value.value("atom").toString();
        item.tx_hash = value.value("tx_hash").toString();
        item.tx_status = value.value("tx_status").toString();
        item.fee_token = value.value("fee_token").toString();
        item.fee_net = value.value("fee_net").toString();
        item.fee_validator = value.value("fee").toString();

        return item;
    }

signals:
    void historyDataChanged(const QString& walletName, const HistoryList& history);
    void newTransactionsFound(const QString& walletName, const QString& address, int newCount);
    void cacheCleared();
    void dataLoadStateChanged(bool isLoaded);
    void historyUpdateCompleted();
    void moreHistoryLoaded(const QString& walletName, int loadedCount);

private:
    bool m_requestUpdateCalled = false;
    bool m_requestMoreHistoryCalled = false;
    bool m_clearCacheCalled = false;
    bool m_setWalletAddressesCalled = false;
    bool m_nodeModeChangedCalled = false;
    int m_callCount = 0;

    bool m_hasMoreData = false;
    bool m_hasCachedData = false;
    bool m_isMoreUpdateMode = false;

    QString m_lastWalletName;
    QList<WalletAddressInfo> m_lastAddresses;
    QStringList m_clearedAddresses;
    QStringList m_deletedNetworks;
    int m_lastLimit = 0;
    int m_lastOffset = 0;

    QHash<QString, HistoryList> m_mockHistoryByWallet;
    QHash<QString, HistoryList> m_mockHistoryByAddress;
};

