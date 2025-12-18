/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * VPN-related Web3 methods
 */

#ifndef VPN_METHODS_H
#define VPN_METHODS_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetVpnServerList ====================
/**
 * @brief Get list of available VPN servers
 * 
 * Returns list of VPN servers with their IP addresses, ports, 
 * node addresses and pricing information.
 */
class GetVpnServerListMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getVpnServerList"; }
    QStringList methodAliases() const override { return {"GetVpnServerList"}; }
    QString description() const override { return "Get list of available VPN servers"; }
    QString category() const override { return "vpn"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetVpnServerListCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetVpnServerListMethod)

} // namespace Web3

#endif // VPN_METHODS_H

