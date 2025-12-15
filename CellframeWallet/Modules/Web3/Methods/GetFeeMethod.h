/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_FEE_METHOD_H
#define GET_FEE_METHOD_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

/**
 * @brief Get network fee information
 * 
 * Request: { "network": "Backbone" }
 * Response: { "fee": "0.05", "token": "CELL" }
 */
class GetFeeMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getFee"; }
    QStringList methodAliases() const override { return {"GetFee"}; }
    QString description() const override { return "Get network transaction fee"; }
    QString category() const override { return "network"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetFeeCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};

REGISTER_WEB3_METHOD(GetFeeMethod)

} // namespace Web3

#endif // GET_FEE_METHOD_H

