/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Wallet-related Web3 methods
 */

#ifndef WALLET_METHODS_H
#define WALLET_METHODS_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetWallets ====================
/**
 * @brief Get list of available wallets
 * 
 * Request: {}
 * Response: ["wallet1", "wallet2", ...]
 */
class GetWalletsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWallets"; }
    QStringList methodAliases() const override { return {"GetWallets"}; }
    QString description() const override { return "Get list of available wallet names"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListWalletManager"; }
    
    // No parameters - empty ParamList uses auto-generated empty schema
};
REGISTER_WEB3_METHOD(GetWalletsMethod)

// ==================== GetWalletData ====================
/**
 * @brief Get detailed wallet information
 * 
 * Request: { "wallet": "MyWallet" }
 * Response: { "name": "...", "networks": [...], "balances": {...} }
 * 
 * Note: DapGetWalletInfoCommand automatically gets wallet path from DataManager
 * for app wallets, so no preprocessing needed here.
 */
class GetWalletDataMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWalletData"; }
    QStringList methodAliases() const override { return {"GetDataWallet"}; }
    QString description() const override { return "Get detailed wallet data including balances"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetWalletInfoCommand"; }
    
    ParamList parameters() const override {
        return {
            // internalKey must be "wallet" to match Dap::KeysParam::WALLET_NAME
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetWalletDataMethod)

// ==================== GetWalletsWithData ====================
/**
 * @brief Get all wallets with their full data in one request
 */
class GetWalletsWithDataMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWalletsWithData"; }
    QString description() const override { return "Get all wallets with balances in one request"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListWalletManager"; }
    
    // No parameters - empty ParamList uses auto-generated empty schema
};
REGISTER_WEB3_METHOD(GetWalletsWithDataMethod)

// ==================== GetWalletOutputs ====================
class GetWalletOutputsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWalletOutputs"; }
    QStringList methodAliases() const override { return {"GetWalletOutputs"}; }
    QString description() const override { return "Get wallet outputs"; }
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
                .internalKey(Dap::KeysParam::TOKEN_TICKER)
                .description("Token name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetWalletOutputsMethod)

} // namespace Web3

#endif // WALLET_METHODS_H

