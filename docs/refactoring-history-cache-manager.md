# Refactoring: DapHistoryCacheManager

## Overview

This refactoring extracts the transaction history caching logic from `DapModuleTxExplorer` into a new dedicated class `DapHistoryCacheManager`.

## Version 2.0: Address-Based Caching with Pagination

### Key Changes

1. **Address-based cache key** - Cache is now keyed by wallet address instead of wallet name (names can collide)
2. **Pagination support** - Added `limit` and `offset` parameters to history requests
3. **New transaction detection** - Uses `tx_hash` to detect and signal new transactions
4. **Simplified cache structure** - Removed nested network containers

## Architecture

```
┌─────────────────────────────────────┐
│      DapModuleTxExplorer           │
│  - Owns history model              │
│  - Owns proxy model                │
│  - Handles QML integration         │
│  - Updates model from cache data   │
│  - Provides wallet addresses       │
└───────────────┬─────────────────────┘
                │ uses
                ▼
┌─────────────────────────────────────┐
│     DapHistoryCacheManager         │
│  - Manages timers                  │
│  - Caches history per address      │
│  - Fetches data with pagination    │
│  - Detects new transactions        │
│  - Emits signals on data change    │
└─────────────────────────────────────┘
```

## Data Structures

### WalletAddressInfo

```cpp
struct WalletAddressInfo
{
    QString walletName;  // Wallet name for display
    QString network;     // Network name
    QString address;     // Wallet address (unique key)
};
```

### AddressCacheData

```cpp
struct AddressCacheData
{
    QString walletName;
    QString network;
    int count = 0;  // Transaction count
    
    // Storage by tx_hash for fast duplicate detection
    QHash<QString, HistoryItem> historyByHash;
    
    HistoryList getSortedHistory() const;
};
```

## DapHistoryCacheManager Interface

### Dependency Injection (Callbacks)

```cpp
void setWalletInfoGetter(WalletInfoGetter getter);
void setCurrentWalletGetter(CurrentWalletGetter getter);
void setCurrentNetworkGetter(CurrentNetworkGetter getter);
```

### Address Management

```cpp
// Set wallet addresses for caching (called on wallet/network change)
void setWalletAddresses(const QString& walletName,
                        const QList<WalletAddressInfo>& addresses);

// Set pagination parameters
void setPaginationParams(int limit, int offset);
```

### Control Methods

```cpp
void onNodeModeChanged();
void requestUpdate();
void clearCache();
void clearCacheForAddress(const QString& address);
void deleteNetworks(const QStringList& networks);
```

### Data Access

```cpp
HistoryList getFullHistory(const QString& walletName) const;
HistoryList getHistoryForAddress(const QString& address) const;
bool hasCachedData(const QString& walletName) const;
bool hasCachedDataForAddress(const QString& address) const;
```

### Signals

```cpp
// Emitted when history data changes for a wallet
void historyDataChanged(const QString& walletName, const HistoryList& history);

// Emitted when new transactions are found
void newTransactionsFound(const QString& walletName, 
                          const QString& address,
                          int newCount);

void cacheCleared();
void dataLoadStateChanged(bool isLoaded);
void historyUpdateCompleted();
```

## Request Flow

```
1. DapModuleTxExplorer::updateHistory()
   │
   ├─► updateWalletAddresses()
   │   └─► Collects addresses from all active networks
   │
   └─► m_cacheManager->setWalletAddresses(walletName, addresses)
       └─► m_cacheManager->requestUpdate()
           │
           ├─► requestNextAddress() [for each address]
           │   │
           │   └─► DapTaskRunner::run("DapGetWalletHistoryCommand", {
           │           network, address, walletName,
           │           limit: 15, offset: 0
           │       })
           │
           └─► processHistoryResponse()
               │
               ├─► Check each tx_hash for duplicates
               ├─► Add new transactions to cache
               └─► emit newTransactionsFound() if new found
```

## Pagination Parameters

Default values:
```cpp
static constexpr int DEFAULT_HISTORY_LIMIT = 15;
static constexpr int DEFAULT_HISTORY_OFFSET = 0;
```

Request command format:
```
tx_history -net <network> -addr <address> -limit 15 -offset 0
```

## New Transaction Detection

When processing a response:
1. Parse each transaction from JSON array
2. Extract `tx_hash` field
3. Check if hash exists in `historyByHash` cache
4. If not found: add to cache, increment new count
5. If new count > 0: emit `newTransactionsFound` signal

## Integration in DapModuleTxExplorer

### Address Update on Wallet Change

```cpp
void DapModuleTxExplorer::updateWalletAddresses()
{
    QString walletName = getCurrentWallet();
    auto walletInfo = getWalletManager()->getWalletInfo(walletName);
    
    QList<DapHistoryCacheManager::WalletAddressInfo> addresses;
    for(auto it = walletInfo.walletInfo.constBegin(); 
        it != walletInfo.walletInfo.constEnd(); ++it)
    {
        if(!it.value().address.isEmpty())
        {
            addresses.append({walletName, it.key(), it.value().address});
        }
    }
    
    m_cacheManager->setWalletAddresses(walletName, addresses);
}
```

### Signal Connections

```cpp
connect(m_cacheManager, &DapHistoryCacheManager::historyDataChanged,
        this, &DapModuleTxExplorer::onHistoryDataChanged);

connect(m_cacheManager, &DapHistoryCacheManager::newTransactionsFound,
        this, &DapModuleTxExplorer::onNewTransactionsFound);
```

## Modified Files

### DapTxHistoryRequest.cpp

Added limit/offset parameters to the command:
```cpp
auto command = QString("tx_history -net %1 -addr %2").arg(network, address);
if(a_params.contains("limit"))
{
    command += QString(" -limit %1").arg(a_params.value("limit").toInt());
}
if(a_params.contains("offset"))
{
    command += QString(" -offset %1").arg(a_params.value("offset").toInt());
}
```

## Benefits

1. **Unique Cache Keys**: Using address instead of wallet name prevents collisions
2. **Efficient Updates**: Only new transactions trigger model updates
3. **Pagination Ready**: Infrastructure for future lazy loading
4. **Fast Duplicate Check**: QHash provides O(1) lookup by tx_hash
5. **Flexible Address List**: Supports both single network and all networks modes


