/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Transaction-related Web3 methods
 */

#ifndef TRANSACTIONS_METHODS_H
#define TRANSACTIONS_METHODS_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetTransactions ====================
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

// ==================== TxCreateJson ====================
class TxCreateJsonMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_txCreateJson"; }
    QStringList methodAliases() const override { return {"TxCreateJson"}; }
    QString description() const override { return "Create transaction from JSON"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    QString commandClass() const override { return "DapTxJson"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("json", ParamType::Object)
                .internalKey(Dap::KeysParam::JSON)
                .description("Transaction JSON structure with net, chain, and items array"),
        };
    }
};
REGISTER_WEB3_METHOD(TxCreateJsonMethod)

// ==================== CondTxCreate ====================
class CondTxCreateMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_condTxCreate"; }
    QStringList methodAliases() const override { return {"CondTxCreate"}; }
    QString description() const override { return "Create conditional transaction"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    QString commandClass() const override { return "DapTxCond"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Optional("token", ParamType::String)
                .aliases({"tokenName"})
                .internalKey(Dap::KeysParam::TOKEN_TICKER)
                .description("Token name"),
            Param::Optional("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::VALUE)
                .description("Amount in datoshi"),
            Param::Optional("certName", ParamType::String)
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Public certificate name"),
            Param::Optional("unit", ParamType::String)
                .internalKey(Dap::KeysParam::UNIT)
                .description("Unit type (mb, kb, b, sec, day)"),
            Param::Optional("srv_uid", ParamType::Number)
                .internalKey(Dap::KeysParam::SRV_UID)
                .description("Service UID (1 for VPN)"),
        };
    }
};
REGISTER_WEB3_METHOD(CondTxCreateMethod)

// ==================== CreateCertificate ====================
class CreateCertificateMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_createCertificate"; }
    QStringList methodAliases() const override { return {"CreateCertificate"}; }
    QString description() const override { return "Create new certificate"; }
    QString category() const override { return "certificate"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    QString commandClass() const override { return "CreateCertificateCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("certName", ParamType::String)
                .aliases({"name"})
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Certificate name"),
            Param::Optional("certType", ParamType::String)
                .aliases({"type"})
                .internalKey(Dap::KeysParam::CERT_TYPE)
                .description("Certificate type (sig_dil, sig_bliss, sig_picnic)"),
            Param::Optional("category", ParamType::String)
                .aliases({"categoryCert"})
                .internalKey(Dap::KeysParam::CATEGORY_CERT)
                .description("Certificate category (private, public)"),
        };
    }
};
REGISTER_WEB3_METHOD(CreateCertificateMethod)

// ==================== CreateOrder ====================
class CreateOrderMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_createOrder"; }
    QStringList methodAliases() const override { return {"CreateOrder"}; }
    QString description() const override { return "Create VPN order"; }
    QString category() const override { return "orders"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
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
                .internalKey(Dap::KeysParam::TOKEN_TICKER)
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

#endif // TRANSACTIONS_METHODS_H

