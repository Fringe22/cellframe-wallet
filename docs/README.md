# Cellframe Wallet Architecture Documentation

## Overview

This documentation describes the architecture of the Cellframe Wallet, focusing on command execution flow, session management, transaction processing, and Web3 integration.

## Quick Start

1. **New to the codebase?** Start with [01-Architecture-Overview.md](01-Architecture-Overview.md)
2. **Understanding command flow?** See [02-Command-Execution-Flow.md](02-Command-Execution-Flow.md)
3. **Working with Web3?** Jump to [40-Web3-Overview.md](40-Web3-Overview.md)

## Document Structure

### Core Architecture (01-03)

| Document | Description |
|----------|-------------|
| [01-Architecture-Overview.md](01-Architecture-Overview.md) | High-level architecture and component relationships |
| [02-Command-Execution-Flow.md](02-Command-Execution-Flow.md) | Complete command execution pipeline |
| [03-DapAbstractCommand.md](03-DapAbstractCommand.md) | Base command class and OperationContext |

### Sessions (10-12)

| Document | Description |
|----------|-------------|
| [10-Sessions-Overview.md](10-Sessions-Overview.md) | Session types and lifecycle |
| [11-Session-Quotas.md](11-Session-Quotas.md) | Quota system for access control |
| [12-Session-Persistence.md](12-Session-Persistence.md) | Session storage and recovery |

### Operations (20-22)

| Document | Description |
|----------|-------------|
| [20-Operation-Router.md](20-Operation-Router.md) | Central operation routing |
| [21-Read-Operations.md](21-Read-Operations.md) | Read operation processing |
| [22-Write-Operations.md](22-Write-Operations.md) | Write operation and transaction processing |

### Transaction Queue (30)

| Document | Description |
|----------|-------------|
| [30-Transaction-Queue.md](30-Transaction-Queue.md) | Queue management and UTxO conflict prevention |

### Web3 Module (40-42)

| Document | Description |
|----------|-------------|
| [40-Web3-Overview.md](40-Web3-Overview.md) | Web3 architecture and dispatcher |
| [41-Web3-Methods.md](41-Web3-Methods.md) | Method definition and registration |
| [42-Web3-Protocols.md](42-Web3-Protocols.md) | HTTP and WalletConnect protocols |

### Reference (90-91)

| Document | Description |
|----------|-------------|
| [90-Persistence-Files.md](90-Persistence-Files.md) | Data storage formats and files |
| [91-Glossary.md](91-Glossary.md) | Terms and definitions |

## Key Concepts

### Command Flow

```
Request → Dispatcher → Permissions → Quotas → Approval → Execution → Response
```

### Session Types

- **UISession** - Direct user interaction, fully trusted
- **SystemSession** - Internal operations, no approval needed
- **Web3ExecutionSession** - dApp connections, quota-controlled

### Operation Types

- **Read** - Data retrieval, usually no approval
- **Write** - Blockchain modification, approval required, uses queue

### Persistence

- `DapSessions.bin` - Web3 sessions with quotas
- `DapTrQueue.bin` - Transaction queue
- `DapTrQueueRemoved.bin` - Operation history (7-day retention)

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                         USER INTERFACE (QML)                        │
└────────────────────────────────┬────────────────────────────────────┘
                                 │
┌────────────────────────────────▼────────────────────────────────────┐
│                       AppCommandDispatcher                          │
│    ┌───────────────────────────────────────────────────────────┐   │
│    │  CommandRegistry  │  Permissions  │  Quotas  │  Approval  │   │
│    └───────────────────────────────────────────────────────────┘   │
└───────────────┬─────────────────────────────────┬───────────────────┘
                │                                 │
        ┌───────▼───────┐                 ┌───────▼───────┐
        │ Read Handler  │                 │ Write Handler │
        │               │                 │               │
        │ DapTaskRunner │                 │OperationRouter│
        └───────┬───────┘                 └───────┬───────┘
                │                                 │
                │                         ┌───────▼───────┐
                │                         │   Enrichment  │
                │                         │   + Approval  │
                │                         └───────┬───────┘
                │                                 │
                │                         ┌───────▼───────┐
                │                         │ Transaction   │
                │                         │    Queue      │
                │                         └───────┬───────┘
                │                                 │
        ┌───────▼─────────────────────────────────▼───────┐
        │                  DapTaskRunner                   │
        │           (Thread Pool Execution)               │
        └─────────────────────────┬───────────────────────┘
                                  │
        ┌─────────────────────────▼───────────────────────┐
        │              DapAbstractCommand                  │
        │              (Actual Execution)                 │
        └─────────────────────────────────────────────────┘
```

## Web3 Integration

```
┌─────────────┐     ┌─────────────┐
│   Browser   │     │   Mobile    │
│    dApp     │     │    dApp     │
└──────┬──────┘     └──────┬──────┘
       │                   │
       │ HTTP              │ WalletConnect
       │ (localhost:8045)  │ (Relay)
       │                   │
┌──────▼───────────────────▼──────┐
│         Web3Dispatcher          │
│    ┌───────────────────────┐   │
│    │    Web3MethodRegistry │   │
│    └───────────────────────┘   │
└─────────────────┬───────────────┘
                  │
          ┌───────▼───────┐
          │     App       │
          │  Dispatcher   │
          └───────────────┘
```

## Source Code Locations

| Component | Path |
|-----------|------|
| Commands | `cellframe-ui-sdk/wallet/handlers/` |
| Sessions | `cellframe-ui-sdk/wallet/handlers/Core/` |
| Dispatcher | `cellframe-ui-sdk/wallet/handlers/Dispatcher/` |
| Operations | `cellframe-ui-sdk/wallet/TransactionModule/` |
| Queue | `cellframe-ui-sdk/wallet/TransactionQueue/` |
| Web3 | `CellframeWallet/Modules/Web3/` |

## Contributing

When modifying the command execution system:

1. Register commands via `REGISTER_DAP_COMMAND` macro
2. Add command descriptors to `CommandRegistry`
3. For Web3 methods, also register in `Web3MethodRegistry`
4. Update relevant documentation

## Version

This documentation reflects the architecture as of December 2024.
