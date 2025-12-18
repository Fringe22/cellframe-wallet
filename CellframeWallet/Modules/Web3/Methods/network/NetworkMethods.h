/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Network category Web3 methods
 */

#ifndef NETWORK_CATEGORY_METHODS_H
#define NETWORK_CATEGORY_METHODS_H

#include "../Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetNetworks ====================
class GetNetworksMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getNetworks"; }
    QStringList methodAliases() const override { return {"GetNetworks"}; }
    QString description() const override { return "Get list of available networks"; }
    QString category() const override { return "network"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListNetworkManager"; }
};
REGISTER_WEB3_METHOD(GetNetworksMethod)

// ==================== GetFee ====================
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

// ==================== GetNetId ====================
class GetNetIdMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getNetId"; }
    QStringList methodAliases() const override { return {"GetNetId"}; }
    QString description() const override { return "Get network ID"; }
    QString category() const override { return "network"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapNetIdCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetNetIdMethod)

// ==================== GetNodeNetState ====================
class GetNodeNetStateMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getNodeNetState"; }
    QStringList methodAliases() const override { return {"GetNodeNetState"}; }
    QString description() const override { return "Get node network state"; }
    QString category() const override { return "network"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetNetworksStateCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Optional("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetNodeNetStateMethod)

} // namespace Web3

#endif // NETWORK_CATEGORY_METHODS_H


