/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Mempool-related Web3 methods
 */

#ifndef MEMPOOL_METHODS_H
#define MEMPOOL_METHODS_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetMempoolList ====================
class GetMempoolListMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getMempoolList"; }
    QStringList methodAliases() const override { return {"GetMempoolList"}; }
    QString description() const override { return "Get mempool transaction list"; }
    QString category() const override { return "mempool"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapMempoolListCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Optional("address", ParamType::String)
                .aliases({"addr"})
                .internalKey(Dap::KeysParam::ADDR)
                .description("Wallet address to filter"),
            Param::Optional("chain", ParamType::String)
                .internalKey(Dap::KeysParam::CHAIN)
                .description("Chain name (main, zerochain)"),
        };
    }
};
REGISTER_WEB3_METHOD(GetMempoolListMethod)

// ==================== GetMempoolTxHash ====================
class GetMempoolTxHashMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getMempoolTxHash"; }
    QStringList methodAliases() const override { return {"GetMempoolTxHash"}; }
    QString description() const override { return "Check transaction hash in mempool"; }
    QString category() const override { return "mempool"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "MempoolCheckCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx"})
                .internalKey(Dap::KeysParam::TX_HASH)
                .description("Datum hash"),
        };
    }
};
REGISTER_WEB3_METHOD(GetMempoolTxHashMethod)

// ==================== GetLedgerTxHash ====================
class GetLedgerTxHashMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getLedgerTxHash"; }
    QStringList methodAliases() const override { return {"GetLedgerTxHash"}; }
    QString description() const override { return "Get transaction from ledger by hash"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapLedgerTxHashCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx"})
                .internalKey(Dap::KeysParam::TX_HASH)
                .description("Transaction hash"),
        };
    }
};
REGISTER_WEB3_METHOD(GetLedgerTxHashMethod)

// ==================== GetQueueHash ====================
class GetQueueHashMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getQueueHash"; }
    QStringList methodAliases() const override { return {"GetQueueHash"}; }
    QString description() const override { return "Get queue transaction info"; }
    QString category() const override { return "queue"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapTransactionsInfoQueueCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("walletAddr", ParamType::String)
                .aliases({"wallet"})
                .internalKey(Dap::KeysParam::WALLET_ADDRESS)
                .description("Wallet address"),
            Param::Optional("idQueue", ParamType::String)
                .internalKey(Dap::KeysParam::ID_QUEUE)
                .description("Queue transaction ID"),
        };
    }
};
REGISTER_WEB3_METHOD(GetQueueHashMethod)

// ==================== RemoveItemQueue (requires approval) ====================
class RemoveItemQueueMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_removeItemQueue"; }
    QStringList methodAliases() const override { return {"RemoveItemQueue"}; }
    QString description() const override { return "Remove item from transaction queue"; }
    QString category() const override { return "queue"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    QString commandClass() const override { return "DapRemoveTransactionsQueueCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("walletAddr", ParamType::String)
                .aliases({"wallet"})
                .internalKey(Dap::KeysParam::WALLET_ADDRESS)
                .description("Wallet address"),
            Param::Required("type", ParamType::String)
                .internalKey(Dap::KeysParam::TYPE)
                .description("Removal type (single, all)"),
            Param::Optional("idQueue", ParamType::String)
                .internalKey(Dap::KeysParam::ID_QUEUE)
                .description("Queue transaction ID (required for type=single)"),
            Param::Optional("addParam", ParamType::String)
                .internalKey(Dap::KeysParam::ADD_PARAM)
                .description("Additional param (hard = allow removing 0th transaction)"),
        };
    }
};
REGISTER_WEB3_METHOD(RemoveItemQueueMethod)

} // namespace Web3

#endif

