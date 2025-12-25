/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Mempool category Web3 methods
 */

#ifndef MEMPOOL_CATEGORY_METHODS_H
#define MEMPOOL_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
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

} // namespace Web3

#endif // MEMPOOL_CATEGORY_METHODS_H


