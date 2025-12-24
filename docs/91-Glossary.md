# Glossary

## Core Concepts

### OperationContext
A struct containing all data needed to execute and restore a command. Single source of truth for queued operations. Includes command identity, parameters (bootstrap and effective), queue management data, session tracking, service flags, and routing context.

### Session
An execution context with identity, permissions, and quotas. Every command executes within a session. Types: UISession, SystemSession, Web3ExecutionSession.

### Quota
A rule controlling session capabilities. Can deny operations or enable auto-approval. Examples: rate limits, amount limits, trusted methods.

### Command
A discrete operation that can be executed (read or write). Base class: DapAbstractCommand. Registered in CommandRegistry.

### Dispatcher
Central routing component (AppCommandDispatcher) that directs commands based on type, permissions, and quotas.

### Processor
Handles operation-specific logic before execution. DapTransactionProcessor for writes, DapReadOperationProcessor for reads with approval.

## Parameters

### bootstrapParams
Original, immutable parameters from user/dApp request. Never modified after creation.

### effectiveParams
Bootstrap parameters plus enrichment (defaults for fee, address, etc.). Used for execution and UI display.

### enrichment
Process of adding default values and computed data to parameters. Includes wallet address, fee, node URL, etc.

## Sessions

### UISession
Session for direct user interaction via wallet UI. Singleton. Fully trusted. Auto-approves reads. Requires confirmation for writes.

### SystemSession
Session for internal wallet operations (timers, background tasks). Singleton. Never needs approval.

### Web3ExecutionSession
Adapter that wraps IWeb3Session as IExecutionSession. Used for external dApp connections. Supports persistence.

### SessionSource
Enum identifying request origin: UI, Web3Http, Web3WC, Internal, Script.

### SessionState
Enum for session lifecycle: Active, Suspended, Terminated.

### SessionRegistry
Central singleton managing all sessions. Provides lookup, registration, and persistence.

### SessionPersistence
Handles saving/loading sessions to/from disk. File: DapSessions.bin.

## Quotas

### QuotaCheckResult
Result of quota evaluation. Contains: allowed (bool), skipApproval (bool), message (string).

### ReadOnlyAutoApproveQuota
Quota that auto-approves all read operations.

### TrustedMethodsQuota
Quota that auto-approves specific method names.

### AmountLimitQuota
Quota that auto-approves transactions under a threshold amount.

### TransactionLimitQuota
Quota that limits total transactions per time period.

### CategoryRestrictionQuota
Quota that denies commands from specified categories.

## Commands

### CommandType
Enum: Read (data retrieval) or Write (blockchain modification).

### ApprovalRequirement
Enum: None (no approval), Optional (quota can override), Required (always needs approval).

### ICommandDescriptor
Interface describing command metadata: name, type, category, approval requirement, etc.

### CommandRegistry
Central registry for command descriptors. Provides lookup by name/alias.

### DapWorkerFactory
Factory that creates DapAbstractCommand instances by class name.

## Operations

### Read Operation
Command that retrieves data without modifying blockchain state. Usually doesn't need approval.

### Write Operation
Command that modifies blockchain state (transaction). Usually needs approval and uses queue.

### OperationRouter
Routes operations through enrichment, approval, and execution. Single place for all operation processing.

### DapTransactionProcessor
Base class for transaction-specific processors. Handles enrichment, formatting, and execution flow.

### DapOperationUIManager
Singleton managing user approval popup. Shows operation info, receives user decision.

## Transaction Queue

### DapTransactionQueueController
Manages per-wallet transaction queues. Prevents UTxO conflicts. Handles persistence and monitoring.

### DapQueueTransactionChooser
Entry point for queueing transactions. Decides whether to execute immediately or queue.

### queueHash
Unique identifier (UUID) for a queued operation.

### RemovalReason
Enum for why operation was removed: NoHash, InvalidHash, CreationFailed, ManualRequest, InsufficientFunds, LedgerCleanup, Timeout, MempoolLeft, SessionClosed.

### Mempool
Node's pool of pending transactions. Queue monitors for transaction status.

### UTxO
Unspent Transaction Output. Blockchain model where outputs are spent entirely in new transactions.

## Web3

### Web3Method
Base class for Web3 API methods. Defines external name, parameters, internal command.

### Web3Dispatcher
Routes Web3 requests to methods and AppCommandDispatcher.

### IWeb3Protocol
Interface for Web3 communication protocols (HTTP, WalletConnect).

### IWeb3Session
Interface for Web3 session state and metadata.

### HttpProtocol
HTTP server (default port 8045) for local dApp communication.

### WcProtocol
WalletConnect 2.0 protocol for remote dApp communication via relay.

### Connection Proposal
Pending dApp connection request awaiting user approval.

### Pairing
WalletConnect process of establishing connection via QR code or URI.

## Execution

### DapTaskRunner
Final execution layer. Creates command, sets context, runs in thread pool.

### OperationContextBuilder
Builder pattern for creating OperationContext with required fields.

### Callback
Function called with execution result. Type: `std::function<void(const QVariant&)>`.

## Data Layer

### DapDataManager
Central data access point. Provides WalletManager, FeeManager, NetworkManager.

### WalletManager
Manages wallet information: names, addresses, paths, balance.

### FeeManager
Manages network fee information: validator fee, network fee.

### NetworkManager
Manages blockchain network information: available networks, status.

## Files

### DapTrQueue.bin
Persisted transaction queue. JSON format.

### DapTrQueueRemoved.bin
Removed operation history. JSON format. 7-day retention.

### DapSessions.bin
Persisted Web3 sessions with quotas. JSON format.

## Abbreviations

| Abbreviation | Meaning |
|--------------|---------|
| ctx | Context |
| op | Operation |
| tx | Transaction |
| UI | User Interface |
| WC | WalletConnect |
| HTTP | Hypertext Transfer Protocol |
| JSON | JavaScript Object Notation |
| QML | Qt Modeling Language |
| UTC | Coordinated Universal Time |
| UUID | Universally Unique Identifier |
| dApp | Decentralized Application |
| UTxO | Unspent Transaction Output |
| API | Application Programming Interface |
| RPC | Remote Procedure Call |

## Code Conventions

### Namespaces
- `CommandExecution::` - Core execution infrastructure
- `Web3::` - Web3 module components

### Prefixes
- `Dap` - Legacy prefix for wallet classes
- `I` - Interface classes
- `m_` - Member variables
- `s_` - Static variables

### Suffixes
- `Manager` - Service classes (WalletManager)
- `Controller` - State management classes
- `Processor` - Operation processing classes
- `Factory` - Object creation classes
- `Registry` - Lookup/storage classes

