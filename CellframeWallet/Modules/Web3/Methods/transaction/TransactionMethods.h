/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Transaction category Web3 methods
 */

#ifndef TRANSACTION_CATEGORY_METHODS_H
#define TRANSACTION_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetTransactions ====================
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

// ==================== GetLedgerTxHash ====================
class GetLedgerTxHashMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getLedgerTxHash"; }
    QStringList methodAliases() const override { return {"GetLedgerTxHash"}; }
    QString description() const override { return "Get transaction from ledger by hash"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapLedgerTxHashCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx"})
                .internalKey(Dap::KeysParam::TX_HASH)
                .description("Transaction hash"),
        };
    }
};
REGISTER_WEB3_METHOD(GetLedgerTxHashMethod)

// ==================== SendTransaction ====================
class SendTransactionMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_sendTransaction"; }
    QStringList methodAliases() const override { return {"SendTransaction"}; }
    QString description() const override { return "Send token transfer transaction"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return true; }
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
                .internalKey(Dap::KeysParam::TOKEN_NAME)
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
    
};
REGISTER_WEB3_METHOD(SendTransactionMethod)

// ==================== TxCreateJson ====================
class TxCreateJsonMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_txCreateJson"; }
    QStringList methodAliases() const override { return {"TxCreateJson"}; }
    QString description() const override { return "Create transaction from JSON"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return true; }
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
                .internalKey(Dap::KeysParam::TOKEN_NAME)
                .description("Token name"),
            Param::Optional("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::AMOUNT)
                .description("Amount in datoshi"),
            Param::Optional("certName", ParamType::String)
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Public certificate name"),
            Param::Optional("pKeyHash", ParamType::String)
                .internalKey(Dap::KeysParam::PKEY_HASH)
                .description("Public key certificate"),
            Param::Optional("unit", ParamType::String)
                .internalKey(Dap::KeysParam::UNIT)
                .description("Unit type (mb, kb, b, sec, day)"),
            Param::Optional("srv_uid", ParamType::String)
                .internalKey(Dap::KeysParam::SRV_UID)
                .description("Service UID (1 for VPN)"),
        };
    }
};
REGISTER_WEB3_METHOD(CondTxCreateMethod)

// ==================== CondTxRefill ====================
class CondTxRefillMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_condTxRefill"; }
    QStringList methodAliases() const override { return {"CondTxRefill"}; }
    QString description() const override { return "Refill conditional transaction"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxCondRefill"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Required("token", ParamType::String)
                .aliases({"tokenName"})
                .internalKey(Dap::KeysParam::TOKEN_NAME)
                .description("Token name for refill"),
            Param::Required("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::AMOUNT)
                .description("Amount to add in datoshi"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx", "tx_hash", "tx"})
                .internalKey(Dap::KeysParam::TX_HASH)
                .description("Conditional transaction hash to refill"),
            Param::Optional("fee", ParamType::String)
                .internalKey(Dap::KeysParam::FEE)
                .description("Transaction fee (optional, uses median if not set)"),
        };
    }
    
};
REGISTER_WEB3_METHOD(CondTxRefillMethod)

// ==================== CondTxRemove ====================
class CondTxRemoveMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_condTxRemove"; }
    QStringList methodAliases() const override { return {"CondTxRemove"}; }
    QString description() const override { return "Remove conditional transaction and return funds"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxCondRemove"; }
    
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
                .aliases({"hashTx", "tx_hash", "hashes"})
                .internalKey(Dap::KeysParam::TX_HASH)
                .description("Conditional transaction hash(es) to remove"),
            Param::Optional("fee", ParamType::String)
                .internalKey(Dap::KeysParam::FEE)
                .description("Transaction fee (optional, uses median if not set)"),
            Param::Required("srv_uid", ParamType::String)
                .internalKey(Dap::KeysParam::SRV_UID)
                .description("Service UID (e.g., 1 for VPN)"),
        };
    }
    
};
REGISTER_WEB3_METHOD(CondTxRemoveMethod)

// ==================== CondTxInfo ====================
class CondTxInfoMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_condTxInfo"; }
    QStringList methodAliases() const override { return {"CondTxInfo"}; }
    QString description() const override { return "Get conditional transaction info"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapTxCondInfoCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx", "tx_hash", "tx"})
                .internalKey(Dap::KeysParam::TX_HASH)
                .description("Conditional transaction hash"),
            Param::Optional("hashFormat", ParamType::String)
                .aliases({"H"})
                .internalKey(Dap::KeysParam::HASH_FORMAT)
                .description("Hash output format (base58, hex)"),
        };
    }
};
REGISTER_WEB3_METHOD(CondTxInfoMethod)

// ==================== CondTxHistory ====================
class CondTxHistoryMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_condTxHistory"; }
    QStringList methodAliases() const override { return {"CondTxHistory"}; }
    QString description() const override { return "Get conditional transaction history"; }
    QString category() const override { return "info"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapTxCondHistoryCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx", "tx_hash", "tx"})
                .internalKey(Dap::KeysParam::TX_HASH)
                .description("Conditional transaction hash"),
            Param::Optional("action", ParamType::String)
                .internalKey(Dap::KeysParam::ACTION)
                .description("Filter by action: all, refill, spend"),
            Param::Optional("hashFormat", ParamType::String)
                .aliases({"H"})
                .internalKey(Dap::KeysParam::HASH_FORMAT)
                .description("Hash output format (base58, hex)"),
        };
    }
};
REGISTER_WEB3_METHOD(CondTxHistoryMethod)

// ==================== CondTxList ====================
class CondTxListMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_condTxList"; }
    QStringList methodAliases() const override { return {"CondTxList"}; }
    QString description() const override { return "List conditional transactions"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapTxCondListCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Optional("wallet", ParamType::String)
                .aliases({"walletName", "w"})
                .internalKey(Dap::KeysParam::WALLET_NAME)
                .description("Wallet name (one of wallet/addr/pKeyHash required)"),
            Param::Optional("addr", ParamType::String)
                .aliases({"address"})
                .internalKey(Dap::KeysParam::ADDR)
                .description("Wallet address"),
            Param::Optional("pKeyHash", ParamType::String)
                .aliases({"pkey"})
                .internalKey(Dap::KeysParam::PKEY_HASH)
                .description("Public key hash"),
            Param::Optional("status", ParamType::String)
                .internalKey(Dap::KeysParam::STATUS)
                .description("Filter by status: all, spent, unspent"),
            Param::Optional("hashFormat", ParamType::String)
                .aliases({"H"})
                .internalKey(Dap::KeysParam::HASH_FORMAT)
                .description("Hash output format (base58, hex)"),
            Param::Optional("pKeyCert", ParamType::String)
                .aliases({"pkey_cert"})
                .internalKey(Dap::KeysParam::PKEY_CERT)
                .description("Filter by condition public key hash"),
        };
    }
    
    QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const override {
        QVariantMap result = Web3Method::preprocessRequest(params, error);
        if (!error.isEmpty()) return result;
        
        bool hasWallet = result.contains(Dap::KeysParam::WALLET_NAME) && 
                         !result.value(Dap::KeysParam::WALLET_NAME).toString().isEmpty();
        bool hasAddr = result.contains(Dap::KeysParam::ADDR) && 
                       !result.value(Dap::KeysParam::ADDR).toString().isEmpty();
        bool hasPkey = result.contains(Dap::KeysParam::PKEY_HASH) && 
                       !result.value(Dap::KeysParam::PKEY_HASH).toString().isEmpty();
        
        if (!hasWallet && !hasAddr && !hasPkey) {
            error = "One of wallet, addr or pKeyHash must be specified";
            return result;
        }
        
        return result;
    }
};
REGISTER_WEB3_METHOD(CondTxListMethod)

} // namespace Web3

#endif // TRANSACTION_CATEGORY_METHODS_H


