# Architecture Overview

## System Components

The Cellframe Wallet is built on a layered architecture with clear separation of concerns:

```
┌─────────────────────────────────────────────────────────────────────────┐
│                          Presentation Layer                              │
│   QML/UI Components   │   Web3 HTTP Server   │   WalletConnect          │
└───────────────────────┴──────────────────────┴──────────────────────────┘
                                    │
┌───────────────────────────────────┴─────────────────────────────────────┐
│                           Session Layer                                  │
│   UISession   │   SystemSession   │   Web3ExecutionSession              │
│                       SessionRegistry                                    │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
┌───────────────────────────────────┴─────────────────────────────────────┐
│                          Dispatch Layer                                  │
│   AppCommandDispatcher   │   Web3Dispatcher   │   CommandRegistry        │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
┌───────────────────────────────────┴─────────────────────────────────────┐
│                          Processing Layer                                │
│   OperationRouter   │   Processors   │   DapOperationUIManager          │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
┌───────────────────────────────────┴─────────────────────────────────────┐
│                          Queue Layer                                     │
│   DapTransactionQueueController   │   DapQueueTransactionChooser        │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
┌───────────────────────────────────┴─────────────────────────────────────┐
│                          Execution Layer                                 │
│   DapTaskRunner   │   DapWorkerFactory   │   DapAbstractCommand          │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
┌───────────────────────────────────┴─────────────────────────────────────┐
│                          Data Layer                                      │
│   DapDataManager   │   WalletManager   │   FeeManager   │   Network      │
└─────────────────────────────────────────────────────────────────────────┘
```

## Key Design Principles

### 1. Single Entry Point

All command execution flows through `AppCommandDispatcher`. This ensures:
- Consistent permission checking
- Unified quota enforcement
- Standardized approval flow
- Centralized logging and metrics

### 2. Session-Based Access Control

Every command is executed within a session context:
- **UISession**: Direct user interaction (wallet UI)
- **SystemSession**: Internal operations (timers, background tasks)
- **Web3ExecutionSession**: External dApp requests

Sessions provide:
- Identity (sessionId, source)
- Permissions (allowed networks, wallets, categories)
- Quotas (rate limits, amount limits, auto-approve rules)

### 3. Separation of Bootstrap and Effective Parameters

Commands distinguish between:
- **bootstrapParams**: Original immutable parameters from the source
- **effectiveParams**: Bootstrap + enrichment (fee, address defaults)

This ensures:
- Audit trail of what user/dApp requested
- Clear data flow
- Clean response schemas (internal data not leaked)

### 4. OperationContext as Single Source of Truth

`OperationContext` contains everything needed for command execution and restoration:
- Command identity (commandName)
- Parameters (bootstrap, effective)
- Queue management (queueHash, timestamps)
- Routing (nodeUrl, nodeMode)
- Service flags (needsSign, walletPath)

### 5. Transaction Queue for UTxO Conflict Prevention

Write operations (transactions) go through a per-wallet queue:
- Prevents UTxO spending conflicts
- Enables operation persistence and recovery
- Tracks transaction status in mempool

## Namespace Organization

```cpp
namespace CommandExecution {
    // Core session and command infrastructure
    class IExecutionSession;
    class ISessionQuota;
    class ICommandDescriptor;
    class AppCommandDispatcher;
    class SessionRegistry;
    class SessionPersistence;
    class CommandRegistry;
    class QuotaFactory;
    
    // Session types
    class UISession;
    class SystemSession;
    class ExecutionSessionBase;
    
    // Quota types
    class ReadOnlyAutoApproveQuota;
    class TrustedMethodsQuota;
    class AmountLimitQuota;
    class TransactionLimitQuota;
    class CategoryRestrictionQuota;
}

namespace Web3 {
    // Web3 method system
    class Web3Method;
    class Web3MethodRegistry;
    class Web3Dispatcher;
    
    // Protocol interfaces
    class IWeb3Protocol;
    class IWeb3Session;
    
    // Protocol implementations
    class HttpProtocol;
    class HttpSession;
    class WcProtocol;
    class WcSession;
    
    // Session adapter
    class Web3ExecutionSession;
}
```

## Component Relationships

### AppCommandDispatcher

Central coordinator that:
1. Receives command requests (from UI, Web3, internal)
2. Looks up command metadata in CommandRegistry
3. Checks session permissions
4. Verifies quotas
5. Determines approval requirement
6. Routes to appropriate handler (read/write)

### OperationRouter

Handles operation-specific processing:
1. Creates appropriate processor (DapTransactionProcessor or DapReadOperationProcessor)
2. Performs enrichment (fee, wallet address, node info)
3. Routes to approval UI or direct execution based on session/quota

### DapTaskRunner

Final execution layer:
1. Creates command instance via DapWorkerFactory
2. Sets session and OperationContext on command
3. Validates required context fields
4. Executes in QtConcurrent thread pool
5. Routes result to callback

### Transaction Queue

Per-wallet transaction queue:
1. Receives operation from DapQueueTransactionChooser
2. Checks if wallet is ready (no pending tx with hash)
3. Either executes immediately or queues for later
4. Monitors mempool for transaction completion
5. Persists queue state to disk

## Data Flow Summary

```
Request → Session → Dispatcher → Router → Processor → Enrichment → Approval → Queue → TaskRunner → Command → Node → Response
```

Each step adds/validates context:
- **Session**: Adds sessionId, source, permissions
- **Dispatcher**: Validates permissions, checks quotas
- **Router**: Creates processor, enriches params
- **Processor**: Formats for UI, handles confirmation
- **Queue**: Adds queueHash, manages UTxO conflicts
- **TaskRunner**: Validates context, executes command

## Error Handling

Errors propagate back through the chain via callbacks:

```cpp
// Error callbacks at each layer
std::function<void(int code, const QString& message)> onError;

// Common error codes
-32600  // Permission denied
-32603  // Internal error
-32000  // Quota exceeded
```

Commands return errors in JSON format:
```json
{
  "error": "Error message",
  "errorCode": -32600,
  "result": {
    "success": false,
    "message": "Error message"
  }
}
```

## Threading Model

- **Main thread**: UI, signal/slot connections
- **QtConcurrent thread pool**: Command execution
- **Timer threads**: Queue monitoring, session cleanup

Thread safety achieved via:
- QMutex for shared data
- Qt signal/slot for cross-thread communication
- QPointer for safe callback receivers
