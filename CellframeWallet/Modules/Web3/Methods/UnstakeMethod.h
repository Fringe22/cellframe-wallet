/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef UNSTAKE_METHOD_H
#define UNSTAKE_METHOD_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

/**
 * @brief Withdraw staked tokens
 * 
 * Request: {
 *   "network": "Backbone",
 *   "wallet": "MyWallet",
 *   "hash": "stake_tx_hash"
 * }
 */
class UnstakeMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_unstake"; }
    QString description() const override { return "Withdraw staked tokens"; }
    QString category() const override { return "staking"; }
    
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    
    QString commandClass() const override { return "DapTxStakeTake"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx"})
                .internalKey(Dap::KeysParam::HASH)
                .description("Stake transaction hash"),
        };
    }
};

REGISTER_WEB3_METHOD(UnstakeMethod)

} // namespace Web3

#endif // UNSTAKE_METHOD_H

