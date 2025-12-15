/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef STAKE_METHOD_H
#define STAKE_METHOD_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

/**
 * @brief Lock tokens for staking
 * 
 * Request: {
 *   "network": "Backbone",
 *   "wallet": "MyWallet",
 *   "token": "CELL",
 *   "amount": "1000",
 *   "duration": "31536000",  // seconds (1 year)
 *   "reinvest": true
 * }
 */
class StakeMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_stake"; }
    QString description() const override { return "Lock tokens for staking"; }
    QString category() const override { return "staking"; }
    
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    
    QString commandClass() const override { return "DapTxStakeLock"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Required("token", ParamType::String)
                .aliases({"tokenName"})
                .internalKey(Dap::KeysParam::TOKEN_TICKER)
                .description("Token name"),
            Param::Required("amount", ParamType::String)
                .aliases({"value"})
                .internalKey(Dap::KeysParam::VALUE)
                .description("Amount to stake (in datoshi)"),
            Param::Optional("duration", ParamType::String)
                .aliases({"timeStaking"})
                .internalKey(Dap::KeysParam::TIME_STAKING)
                .description("Staking duration in YYMMDD format"),
            Param::Optional("reinvest", ParamType::Boolean)
                .internalKey(Dap::KeysParam::REINVEST)
                .description("Reinvest reward percentage"),
        };
    }
};

REGISTER_WEB3_METHOD(StakeMethod)

} // namespace Web3

#endif // STAKE_METHOD_H

