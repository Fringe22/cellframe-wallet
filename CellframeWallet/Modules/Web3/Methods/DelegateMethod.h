/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef DELEGATE_METHOD_H
#define DELEGATE_METHOD_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

/**
 * @brief Delegate stake to a validator node
 * 
 * Request: {
 *   "network": "Backbone",
 *   "wallet": "MyWallet",
 *   "cert": "my_cert",
 *   "amount": "10000",
 *   "nodeAddress": "node_addr"
 * }
 */
class DelegateMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_delegate"; }
    QString description() const override { return "Delegate stake to validator node"; }
    QString category() const override { return "staking"; }
    
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    
    QString commandClass() const override { return "DapTxStakeDelegate"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Required("cert", ParamType::String)
                .aliases({"certName"})
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Certificate name"),
            Param::Required("amount", ParamType::String)
                .aliases({"value"})
                .internalKey(Dap::KeysParam::VALUE)
                .description("Amount of m-tokens"),
            Param::Optional("nodeAddress", ParamType::String)
                .aliases({"nodeAddr"})
                .internalKey(Dap::KeysParam::NODE_ADDR)
                .description("Node address"),
        };
    }
};

REGISTER_WEB3_METHOD(DelegateMethod)

} // namespace Web3

#endif // DELEGATE_METHOD_H

