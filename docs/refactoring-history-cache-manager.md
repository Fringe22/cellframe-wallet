# Refactoring: DapHistoryCacheManager Extraction

## Overview

This refactoring extracts the transaction history caching logic from `DapModuleTxExplorer` into a new dedicated class `DapHistoryCacheManager`.

## Changes Summary

### New Files

1. **DapHistoryCacheManager.h** - Header file for the cache manager class
2. **DapHistoryCacheManager.cpp** - Implementation file

### Modified Files

1. **DapModuleTxExplorer.h** - Simplified, removed cache-related members
2. **DapModuleTxExplorer.cpp** - Refactored to use cache manager

## Architecture

```
┌─────────────────────────────────────┐
│      DapModuleTxExplorer           │
│  - Owns history model              │
│  - Owns proxy model                │
│  - Handles QML integration         │
│  - Updates model from cache data   │
└───────────────┬─────────────────────┘
                │ uses
                ▼
┌─────────────────────────────────────┐
│     DapHistoryCacheManager         │
│  - Manages timers                  │
│  - Caches history per wallet/net   │
│  - Fetches data from network       │
│  - Emits signals on data change    │
└─────────────────────────────────────┘
```

## DapHistoryCacheManager Interface

### Dependency Injection (Callbacks)

```cpp
void setWalletInfoGetter(WalletInfoGetter getter);
void setCurrentWalletGetter(CurrentWalletGetter getter);
void setCurrentNetworkGetter(CurrentNetworkGetter getter);
```

### Control Methods

```cpp
void setCurrentWallet(const QString& walletName);
void onNodeModeChanged();
void requestUpdate();
void clearCache();
void clearCacheForWallet(const QString& walletName);
void deleteNetworks(const QStringList& networks);
```

### Data Access

```cpp
HistoryList getFullHistory(const QString& walletName) const;
bool hasCachedData(const QString& walletName) const;
bool hasCachedDataForNetwork(const QString& walletName, const QString& network) const;
```

### Signals

```cpp
void historyDataChanged(const QString& walletName, const HistoryList& history);
void cacheCleared();
void dataLoadStateChanged(bool isLoaded);
void historyUpdateCompleted();
```

## What Was Moved

From `DapModuleTxExplorer` to `DapHistoryCacheManager`:

| Member | Type | Description |
|--------|------|-------------|
| `m_timerHistoryUpdate` | QTimer* | Update timer (60s interval) |
| `m_alarmHistoryRequest` | QTimer* | Alarm timer (30s timeout) |
| `m_listsWallets` | QMap<QString, HistorySaves> | Cache storage |
| `m_lastWalletName` | QString | Current wallet tracking |
| `m_lastNetworkName` | QStringList | Processed networks |
| `isSendRequest` | bool | Request in progress flag |
| `updateHistory()` | method | Request initiation |
| `setHistoryModel()` | method | Response processing |
| `getItemFromValue()` | method | JSON parsing |
| `getFullList()` | method | Full history retrieval |
| `getNewLastNetwork()` | method | Network iteration |

## What Remains in DapModuleTxExplorer

| Member | Type | Description |
|--------|------|-------------|
| `m_cacheManager` | DapHistoryCacheManager* | Cache manager instance |
| `m_historyProxyModel` | DapHistoryProxyModel* | Proxy model for filtering |
| `m_historyModel` | DapGenericModel<HistoryItem>* | Data model for QML |
| `updateModel()` | method | Model update from cache |
| `updateHistoryByQueue()` | method | Queue transaction handling |
| `updateModelBySaves()` | method | Model refresh from cache |

## Integration Example

```cpp
// In DapModuleTxExplorer constructor
m_cacheManager = new DapHistoryCacheManager(this);

// Set up callbacks
m_cacheManager->setWalletInfoGetter([this](const QString& name) {
    return getWalletManager()->getWalletsInfo().value(name);
});

// Connect signals
connect(m_cacheManager, &DapHistoryCacheManager::historyDataChanged,
        this, &DapModuleTxExplorer::onHistoryDataChanged);

// Trigger update
m_cacheManager->setCurrentWallet(walletName);
m_cacheManager->requestUpdate();
```

## Benefits

1. **Separation of Concerns**: Cache logic is isolated from UI/model logic
2. **Testability**: Cache manager can be tested independently
3. **Reusability**: Cache manager can be used by other modules if needed
4. **Maintainability**: Smaller, focused classes are easier to understand
5. **Minimal Interface**: Only essential methods exposed, using callbacks for dependencies


