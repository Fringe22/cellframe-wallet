/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Network category Web3 methods
 */

#ifndef NETWORK_CATEGORY_METHODS_H
#define NETWORK_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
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
/**
 * @brief Get node network state
 * 
 * Takes the first network from command result array and transforms 
 * to Web3 snake_case format.
 * 
 * Command returns: { "result": [{ "name": "...", "networkState": "...", ... }] }
 * Web3 returns: { "active_links_count": "...", "links_count": "...", ... }
 */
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
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
    
    /**
     * @brief Transform command result to Web3 format
     * 
     * Converts camelCase array to snake_case single object
     */
    QJsonValue postprocessResponse(const QVariant& result) const override {
        // Parse command result
        QJsonValue baseResult = Web3Method::postprocessResponse(result);
        
        // Extract first network from array
        QJsonArray networks;
        if (baseResult.isArray()) {
            networks = baseResult.toArray();
        } else if (baseResult.isObject()) {
            // Handle case where result is wrapped
            QJsonObject obj = baseResult.toObject();
            if (obj.contains("result") && obj["result"].isArray()) {
                networks = obj["result"].toArray();
            }
        }
        
        if (networks.isEmpty()) {
            return QJsonObject{{"error", "No network data"}};
        }
        
        QJsonObject sourceData = networks[0].toObject();
        
        // Transform to Web3 snake_case format
        QJsonObject web3Data;
        web3Data.insert("active_links_count", sourceData["activeLinksCount"]);
        web3Data.insert("links_count", sourceData["linksCount"]);
        web3Data.insert("node_address", sourceData["nodeAddress"]);
        web3Data.insert("state", sourceData["networkState"]);
        web3Data.insert("target_state", sourceData["targetState"]);
        // Use raw syncPercent (without UI modifier)
        web3Data.insert("sync_percent", sourceData["syncPercentRaw"]);
        
        return web3Data;
    }
};
REGISTER_WEB3_METHOD(GetNodeNetStateMethod)

} // namespace Web3

#endif // NETWORK_CATEGORY_METHODS_H


