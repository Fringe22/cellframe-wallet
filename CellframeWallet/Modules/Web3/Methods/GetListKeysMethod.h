/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_LIST_KEYS_METHOD_H
#define GET_LIST_KEYS_METHOD_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

/**
 * @brief Get list of delegated keys in network
 */
class GetListKeysMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getListKeys"; }
    QStringList methodAliases() const override { return {"GetListKeys"}; }
    QString description() const override { return "Get list of delegated keys in network"; }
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

REGISTER_WEB3_METHOD(GetListKeysMethod)

} // namespace Web3

#endif

