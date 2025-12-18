/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Conditional Transaction (tx_cond) Web3 methods
 */

#ifndef CONDTX_METHODS_H
#define CONDTX_METHODS_H

#include "Web3Method.h"
#include "SharedMethods.h"  // For resolveWalletAddress
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== CondTxRefill ====================
/**
 * @brief Refill conditional transaction
 * 
 * Adds more funds to an existing conditional transaction.
 * Requires user approval as it moves funds.
 */
class CondTxRefillMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_condTxRefill"; }
    QStringList methodAliases() const override { return {"CondTxRefill"}; }
    QString description() const override { return "Refill conditional transaction"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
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
            Param::Required("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::AMOUNT)
                .description("Amount to add in datoshi"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx", "tx_hash", "tx"})
                .internalKey(Dap::KeysParam::TX_HASH)
                .description("Conditional transaction hash to refill"),
            Param::Required("fee", ParamType::String)
                .internalKey(Dap::KeysParam::FEE)
                .description("Transaction fee in datoshi"),
        };
    }
    
    QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const override {
        QVariantMap result = Web3Method::preprocessRequest(params, error);
        if (!error.isEmpty()) return result;
        if (!resolveWalletAddress(result, error)) return result;
        return result;
    }
};
REGISTER_WEB3_METHOD(CondTxRefillMethod)

// ==================== CondTxRemove ====================
/**
 * @brief Remove conditional transaction
 * 
 * Returns remaining funds from conditional transaction back to owner.
 * Requires user approval as it affects funds.
 */
class CondTxRemoveMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_condTxRemove"; }
    QStringList methodAliases() const override { return {"CondTxRemove"}; }
    QString description() const override { return "Remove conditional transaction and return funds"; }
    QString category() const override { return "transaction"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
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
            Param::Required("fee", ParamType::String)
                .internalKey(Dap::KeysParam::FEE)
                .description("Transaction fee in datoshi"),
            Param::Required("srv_uid", ParamType::Number)
                .internalKey(Dap::KeysParam::SRV_UID)
                .description("Service UID (e.g., 1 for VPN)"),
        };
    }
    
    QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const override {
        QVariantMap result = Web3Method::preprocessRequest(params, error);
        if (!error.isEmpty()) return result;
        if (!resolveWalletAddress(result, error)) return result;
        return result;
    }
};
REGISTER_WEB3_METHOD(CondTxRemoveMethod)

// ==================== CondTxInfo ====================
/**
 * @brief Get information about conditional transaction
 * 
 * Returns details about a specific conditional transaction including
 * balance, owner, status, and related transaction hashes.
 */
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

// ==================== CondTxList ====================
/**
 * @brief List conditional transactions
 * 
 * Returns list of conditional transactions for a wallet, address or public key.
 * Can filter by status (all, spent, unspent).
 */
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
        };
    }
    
    QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const override {
        QVariantMap result = Web3Method::preprocessRequest(params, error);
        if (!error.isEmpty()) return result;
        
        // At least one of wallet/addr/pKeyHash must be specified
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

#endif // CONDTX_METHODS_H

