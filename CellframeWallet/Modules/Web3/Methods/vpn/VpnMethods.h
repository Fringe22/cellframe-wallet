/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * VPN category Web3 methods
 */

#ifndef VPN_CATEGORY_METHODS_H
#define VPN_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetVpnServerList ====================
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

#endif // VPN_CATEGORY_METHODS_H


