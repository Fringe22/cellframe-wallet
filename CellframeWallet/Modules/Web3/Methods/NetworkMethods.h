/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Network-related Web3 methods
 */

#ifndef NETWORK_METHODS_H
#define NETWORK_METHODS_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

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

// ==================== GetOrdersList ====================
class GetOrdersListMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getOrdersList"; }
    QStringList methodAliases() const override { return {"GetOrdersList"}; }
    QString description() const override { return "Get list of orders"; }
    QString category() const override { return "orders"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListOrdersCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Optional("direction", ParamType::String)
                .internalKey(Dap::KeysParam::DIRECTION)
                .description("Order direction (sell, buy)"),
            Param::Optional("srv_uid", ParamType::Number)
                .internalKey(Dap::KeysParam::SRV_UID)
                .description("Service UID (1 for VPN)"),
            Param::Optional("unit", ParamType::Number)
                .internalKey(Dap::KeysParam::UNIT)
                .description("Unit type (decimal)"),
            Param::Optional("tokenName", ParamType::String)
                .internalKey(Dap::KeysParam::TOKEN_TICKER)
                .description("Token name"),
            Param::Optional("price_min", ParamType::String)
                .internalKey(Dap::KeysParam::PRICE_MIN)
                .description("Minimum price in datoshi"),
            Param::Optional("price_max", ParamType::String)
                .internalKey(Dap::KeysParam::PRICE_MAX)
                .description("Maximum price in datoshi"),
        };
    }
};
REGISTER_WEB3_METHOD(GetOrdersListMethod)

} // namespace Web3

#endif

