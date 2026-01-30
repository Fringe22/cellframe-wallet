/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Wallet category Web3 methods
 */

#ifndef WALLET_CATEGORY_METHODS_H
#define WALLET_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetWallets ====================
class GetWalletsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWallets"; }
    QStringList methodAliases() const override { return {"GetWallets"}; }
    QString description() const override { return "Get list of available wallet names"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListWalletManager"; }
};
REGISTER_WEB3_METHOD(GetWalletsMethod)

// ==================== GetWalletData ====================
class GetWalletDataMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWalletData"; }
    QStringList methodAliases() const override { return {"GetDataWallet"}; }
    QString description() const override { return "Get detailed wallet data including balances"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetWalletInfoManager"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .internalKey(Dap::KeysParam::WALLET_NAME)
                .description("Wallet name"),
            Param::Optional("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name (optional, returns all networks if not specified)")
        };
    }
    
    /**
     * @brief Extract "networks" array from combined response for Web3 API
     * Command returns: {"result": {"wallet": {...}, "networks": [...]}}
     * Web3 expects: [...]
     */
    QJsonValue postprocessResponse(const QVariant& result) const override {
        // First unwrap {"result": ...}
        QJsonValue baseResult = Web3Method::postprocessResponse(result);
        
        // Then extract networks array
        if(baseResult.isObject()) {
            QJsonObject obj = baseResult.toObject();
            if(obj.contains("networks")) {
                return obj["networks"];
            }
        }
        return baseResult;
    }
};
REGISTER_WEB3_METHOD(GetWalletDataMethod)

// ==================== GetWalletsWithData ====================
class GetWalletsWithDataMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWalletsWithData"; }
    QStringList methodAliases() const override { return {"GetWallets"}; }
    QString description() const override { return "Get all wallets with balances in one request"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListWalletManager"; }
};
REGISTER_WEB3_METHOD(GetWalletsWithDataMethod)

// ==================== GetWalletOutputs ====================
class GetWalletOutputsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWalletOutputs"; }
    QStringList methodAliases() const override { return {"GetWalletOutputs"}; }
    QString description() const override { return "Get wallet outputs (UTXOs)"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetWalletOutputsCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Optional("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::VALUE)
                .description("Amount to transfer"),
            Param::Optional("token", ParamType::String)
                .aliases({"tokenName"})
                .internalKey(Dap::KeysParam::TOKEN_NAME)
                .description("Token name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetWalletOutputsMethod)

} // namespace Web3

#endif // WALLET_CATEGORY_METHODS_H


