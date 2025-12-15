/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_TRANSACTIONS_METHOD_H
#define GET_TRANSACTIONS_METHOD_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

/**
 * @brief Get transaction history for address
 * 
 * Request: { "network": "Backbone", "address": "..." }
 * Response: [{ "hash": "...", "amount": "...", ... }, ...]
 */
class GetTransactionsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getTransactions"; }
    QStringList methodAliases() const override { return {"GetTransactions"}; }
    QString description() const override { return "Get transaction history"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapTransactionListCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Optional("address", ParamType::String)
                .aliases({"addr"})
                .internalKey(Dap::KeysParam::ADDR)
                .description("Wallet address"),
        };
    }
};

REGISTER_WEB3_METHOD(GetTransactionsMethod)

} // namespace Web3

#endif // GET_TRANSACTIONS_METHOD_H

