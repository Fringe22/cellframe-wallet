/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef SEND_TRANSACTION_METHOD_H
#define SEND_TRANSACTION_METHOD_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"
#include "SharedMethods.h"

namespace Web3 {

/**
 * @brief Send a token transfer transaction
 * 
 * Request: {
 *   "network": "Backbone",
 *   "wallet": "MyWallet", 
 *   "to": "address...",
 *   "token": "CELL",
 *   "amount": "10.5",
 *   "fee": "0.05"  // optional
 * }
 * Response: { "hash": "0x..." }
 */
class SendTransactionMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_sendTransaction"; }
    QStringList methodAliases() const override { return {"SendTransaction"}; }
    QString description() const override { return "Send token transfer transaction"; }
    QString category() const override { return "transaction"; }
    
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    
    QString commandClass() const override { return "DapTxCreate"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Required("to", ParamType::String)
                .aliases({"toAddr", "address", "addr"})
                .internalKey(Dap::KeysParam::ADDR_TO)
                .description("Recipient address"),
            Param::Required("token", ParamType::String)
                .aliases({"tokenName"})
                .internalKey(Dap::KeysParam::TOKEN_TICKER)
                .description("Token name"),
            Param::Required("amount", ParamType::String)
                .aliases({"value"})
                .internalKey(Dap::KeysParam::AMOUNT)
                .description("Amount to send (in datoshi)"),
            Param::Optional("fee", ParamType::String)
                .internalKey(Dap::KeysParam::FEE)
                .description("Transaction fee"),
        };
    }
    
    /**
     * @brief Preprocess request to resolve wallet address from wallet name
     */
    QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const override {
        QVariantMap result = Web3Method::preprocessRequest(params, error);
        if (!error.isEmpty()) return result;
        if (!resolveWalletAddress(result, error)) return result;
        return result;
    }
};

REGISTER_WEB3_METHOD(SendTransactionMethod)

} // namespace Web3

#endif // SEND_TRANSACTION_METHOD_H

