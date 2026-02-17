/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Orders category Web3 methods
 */

#ifndef ORDERS_CATEGORY_METHODS_H
#define ORDERS_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetOrdersList ====================
/**
 * @brief Get list of orders
 * 
 * Command returns: { "result": { "NetworkName": [orders] } }
 * Web3 returns: [orders] (array for the requested network)
 */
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
                .internalKey(Dap::KeysParam::TOKEN_NAME)
                .description("Token name"),
            Param::Optional("price_min", ParamType::String)
                .internalKey(Dap::KeysParam::PRICE_MIN)
                .description("Minimum price in datoshi"),
            Param::Optional("price_max", ParamType::String)
                .internalKey(Dap::KeysParam::PRICE_MAX)
                .description("Maximum price in datoshi"),
        };
    }
    
    /**
     * @brief Transform command result to Web3 format
     * 
     * Extracts orders array from the network-keyed object.
     * Command returns { "NetworkName": [orders] }, Web3 needs just [orders].
     */
    QJsonValue postprocessResponse(const QVariant& result) const override {
        // Parse command result
        QJsonValue baseResult = Web3Method::postprocessResponse(result);
        
        // Command returns object like { "Backbone": [orders], "KelvinTestnet": [orders] }
        // We need to extract the array for the first (requested) network
        if (baseResult.isObject()) {
            QJsonObject obj = baseResult.toObject();
            
            // Get the first (and usually only) network's orders array
            for (auto it = obj.begin(); it != obj.end(); ++it) {
                if (it.value().isArray()) {
                    return it.value();
                }
            }
        }
        
        // Fallback to empty array if no orders found
        return QJsonArray{};
    }
};
REGISTER_WEB3_METHOD(GetOrdersListMethod)

// ==================== CreateOrder ====================
class CreateOrderMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_createOrder"; }
    QStringList methodAliases() const override { return {"CreateOrder"}; }
    QString description() const override { return "Create VPN order"; }
    QString category() const override { return "orders"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapCreateVPNOrder"; }
    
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
            Param::Optional("value", ParamType::String)
                .internalKey(Dap::KeysParam::VALUE)
                .description("Order price in datoshi"),
            Param::Optional("unit", ParamType::String)
                .internalKey(Dap::KeysParam::UNIT)
                .description("Unit type (MB, SEC, DAY, KB, B, PCS)"),
            Param::Optional("tokenName", ParamType::String)
                .internalKey(Dap::KeysParam::TOKEN_NAME)
                .description("Token name"),
            Param::Optional("certName", ParamType::String)
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Certificate name"),
            Param::Optional("addr", ParamType::String)
                .internalKey(Dap::KeysParam::ADDR)
                .description("Node address"),
            Param::Optional("hashTx", ParamType::String)
                .internalKey(Dap::KeysParam::HASH)
                .description("Conditional transaction hash"),
            Param::Optional("expires", ParamType::Number)
                .internalKey(Dap::KeysParam::EXPIRES)
                .description("Unix timestamp when order expires"),
            Param::Optional("ext", ParamType::String)
                .internalKey(Dap::KeysParam::EXT)
                .description("Extra parameters"),
            Param::Optional("region", ParamType::String)
                .internalKey(Dap::KeysParam::REGION)
                .description("Region/country"),
            Param::Optional("continent", ParamType::String)
                .internalKey(Dap::KeysParam::CONTINENT)
                .description("Continent name"),
        };
    }
};
REGISTER_WEB3_METHOD(CreateOrderMethod)

} // namespace Web3

#endif // ORDERS_CATEGORY_METHODS_H


