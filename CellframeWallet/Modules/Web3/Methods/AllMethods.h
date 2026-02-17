/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * Include this file to register all Web3 methods
 */

#ifndef ALL_METHODS_H
#define ALL_METHODS_H

// Base class and registry
#include "../Core/Web3Method.h"

// ==================== Categories ====================

// Wallet - get wallets, balances, outputs
#include "wallet/WalletMethods.h"

// Network - networks, fee, state
#include "network/NetworkMethods.h"

// Node - node status, IP, list, add
#include "node/NodeMethods.h"

// Transaction - send, history, conditional tx
#include "transaction/TransactionMethods.h"

// WalletShared - multisig/shared funds
#include "walletshared/WalletSharedMethods.h"

// Staking - stake, unstake, delegate
#include "staking/StakingMethods.h"

// Certificate - list, create certificates
#include "certificate/CertificateMethods.h"

// Orders - VPN orders
#include "orders/OrdersMethods.h"

// Mempool - mempool transactions
#include "mempool/MempoolMethods.h"

// Queue - transaction queue
#include "queue/QueueMethods.h"

// DEX - decentralized exchange
#include "dex/DexMethods.h"

// Voting - polls and votes
#include "voting/VotingMethods.h"

// VPN - VPN server list
#include "vpn/VpnMethods.h"

// Info - ping, methods, versions
#include "info/InfoMethods.h"

// Session - connect, disconnect
#include "session/SessionMethods.h"

#endif // ALL_METHODS_H
