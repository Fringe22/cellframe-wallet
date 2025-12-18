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
#include "Web3Method.h"

// ==================== Wallet Methods ====================
#include "WalletMethods.h"  // GetWallets, GetWalletData, GetWalletsWithData, GetWalletOutputs

// ==================== Network Methods ====================
#include "GetNetworksMethod.h"
#include "GetFeeMethod.h"
#include "NetworkMethods.h"  // GetNetId, GetNodeNetState, GetOrdersList

// ==================== Node Methods ====================
#include "GetNodeStatusMethod.h"
#include "NodeMethods.h"  // GetNodeIP, NodeDump, NodeList, NodeAdd

// ==================== Info Methods ====================
#include "GetMethodsMethod.h"
#include "GetVersionsMethod.h"
#include "PingMethod.h"

// ==================== Session Methods ====================
#include "DisconnectMethod.h"

// ==================== Transaction Methods ====================
#include "TransactionsMethods.h"  // GetTransactions, TxCreateJson, CondTxCreate, CreateCertificate, CreateOrder
#include "SendTransactionMethod.h"
#include "CondTxMethods.h"  // CondTxRefill, CondTxRemove, CondTxInfo, CondTxList

// ==================== Mempool & Queue Methods ====================
#include "MempoolMethods.h"  // GetMempoolList, GetMempoolTxHash, GetLedgerTxHash, GetQueueHash, RemoveItemQueue

// ==================== Staking Methods ====================
#include "GetStakeKeysMethod.h"
#include "GetListKeysMethod.h"  // cellframe_getListKeys
#include "DelegateMethod.h"
#include "StakingMethods.h"  // Stake, Unstake, StakeLockHold, StakeLockTake, SrvStakeDelegate, SrvStakeInvalidate, CreateOrderStaker, CreateOrderValidator

// ==================== Certificate Methods ====================
#include "GetCertificatesMethod.h"

// ==================== DEX Methods ====================
#include "DexMethods.h"  // GetDexOrderList, GetDexPairs, GetDexPairRate, DexOrderPurchase

// ==================== Voting Methods ====================
#include "VotingMethods.h"  // VotingList, VotingDump, VotingCreate, VotingVote

// ==================== Shared Transaction Methods ====================
#include "WalletSharedMethods.h"  // TxSharedHold, TxSharedTake, TxSharedRefill, TxSharedSign

// ==================== VPN Methods ====================
#include "VpnMethods.h"  // GetVpnServerList

#endif // ALL_METHODS_H
