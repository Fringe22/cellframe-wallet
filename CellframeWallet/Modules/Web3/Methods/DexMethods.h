/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * DEX-related Web3 methods
 */

#ifndef DEX_METHODS_H
#define DEX_METHODS_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetDexOrderList ====================
class GetDexOrderListMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getDexOrderList"; }
    QStringList methodAliases() const override { return {"GetDexOrderList"}; }
    QString description() const override { return "Get DEX order list"; }
    QString category() const override { return "dex"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetXchangeOrdersList"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetDexOrderListMethod)

// ==================== GetDexPairs ====================
class GetDexPairsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getDexPairs"; }
    QStringList methodAliases() const override { return {"GetDexPairs"}; }
    QString description() const override { return "Get DEX token pairs"; }
    QString category() const override { return "dex"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetXchangeTokenPair"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetDexPairsMethod)

// ==================== GetDexPairRate ====================
class GetDexPairRateMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getDexPairRate"; }
    QStringList methodAliases() const override { return {"GetDexPairRate"}; }
    QString description() const override { return "Get DEX pair exchange rate"; }
    QString category() const override { return "dex"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetXchangeTokenPriceAverage"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("tokenFrom", ParamType::String)
                .internalKey(Dap::KeysParam::TOKEN_FROM)
                .description("Sell token"),
            Param::Required("tokenTo", ParamType::String)
                .internalKey(Dap::KeysParam::TOKEN_TO)
                .description("Buy token"),
        };
    }
};
REGISTER_WEB3_METHOD(GetDexPairRateMethod)

// ==================== DexOrderPurchase (requires approval) ====================
class DexOrderPurchaseMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_dexOrderPurchase"; }
    QStringList methodAliases() const override { return {"DexOrderPurchase"}; }
    QString description() const override { return "Purchase DEX order"; }
    QString category() const override { return "dex"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    QString commandClass() const override { return "DapTxDexPurchase"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx"})
                .internalKey(Dap::KeysParam::HASH)
                .description("Order hash to execute"),
            Param::Optional("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::VALUE)
                .description("Amount of tokens to exchange"),
        };
    }
};
REGISTER_WEB3_METHOD(DexOrderPurchaseMethod)

} // namespace Web3

#endif

