/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_WALLET_DATA_METHOD_H
#define GET_WALLET_DATA_METHOD_H

#include "Web3Method.h"

namespace Web3 {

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

} // namespace Web3

#endif // GET_WALLET_DATA_METHOD_H

