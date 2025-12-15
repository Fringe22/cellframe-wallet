/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef TX_SHARED_SIGN_METHOD_H
#define TX_SHARED_SIGN_METHOD_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

/**
 * @brief Sign shared fund withdrawal transaction
 * 
 * Note: This method has custom validation - either wallet OR certName must be provided.
 */
class TxSharedSignMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_txSharedSign"; }
    QStringList methodAliases() const override { return {"TxSharedSign"}; }
    QString description() const override { return "Sign shared fund withdrawal transaction"; }
    QString category() const override { return "shared"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    QString commandClass() const override { return "DapTxSharedSign"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx", "tx_in_hash"})
                .internalKey(Dap::KeysParam::HASH)
                .description("Shared fund hash"),
            Param::Optional("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name (either wallet or certName required)"),
            Param::Optional("certName", ParamType::String)
                .aliases({"cert"})
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Certificate name (either wallet or certName required)"),
        };
    }
    
    // Custom validation: either wallet OR certName must be provided
    QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const override {
        QVariantMap result = Web3Method::preprocessRequest(params, error);
        if (!error.isEmpty()) return result;
        
        // Additional validation: either wallet OR cert must be provided
        bool hasWallet = result.contains(Dap::KeysParam::WALLET_NAME) && 
                         !result[Dap::KeysParam::WALLET_NAME].toString().isEmpty();
        bool hasCert = result.contains(Dap::KeysParam::CERT_NAME) && 
                       !result[Dap::KeysParam::CERT_NAME].toString().isEmpty();
        
        if (!hasWallet && !hasCert) {
            error = "Either wallet or certName must be provided";
        }
        
        return result;
    }
};

REGISTER_WEB3_METHOD(TxSharedSignMethod)

} // namespace Web3

#endif

