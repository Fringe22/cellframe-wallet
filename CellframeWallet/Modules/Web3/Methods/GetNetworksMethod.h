/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_NETWORKS_METHOD_H
#define GET_NETWORKS_METHOD_H

#include "Web3Method.h"

namespace Web3 {

/**
 * @brief Get list of available networks
 * 
 * Request: {}
 * Response: ["Backbone", "KelVPN", ...]
 */
class GetNetworksMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getNetworks"; }
    QStringList methodAliases() const override { return {"GetNetworks"}; }
    QString description() const override { return "Get list of available networks"; }
    QString category() const override { return "network"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListNetworkManager"; }
    
    // No parameters - empty ParamList uses auto-generated empty schema
};

REGISTER_WEB3_METHOD(GetNetworksMethod)

} // namespace Web3

#endif // GET_NETWORKS_METHOD_H

