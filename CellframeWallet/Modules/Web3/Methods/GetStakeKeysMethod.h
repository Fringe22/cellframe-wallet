/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_STAKE_KEYS_METHOD_H
#define GET_STAKE_KEYS_METHOD_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

/**
 * @brief Get list of stake keys for network
 * 
 * Request: { "network": "Backbone" }
 * Response: [{ "hash": "...", "value": "...", ... }, ...]
 */
class GetStakeKeysMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getStakeKeys"; }
    QString description() const override { return "Get list of stake keys"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListKeysCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};

REGISTER_WEB3_METHOD(GetStakeKeysMethod)

} // namespace Web3

#endif // GET_STAKE_KEYS_METHOD_H

