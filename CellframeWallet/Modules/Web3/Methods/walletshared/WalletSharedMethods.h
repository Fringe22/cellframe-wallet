/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * WalletShared category Web3 methods (multisig/shared funds)
 */

#ifndef WALLETSHARED_CATEGORY_METHODS_H
#define WALLETSHARED_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== TxSharedHold ====================
class TxSharedHoldMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_txSharedHold"; }
    QStringList methodAliases() const override { return {"TxSharedHold"}; }
    QString description() const override { return "Create shared hold transaction"; }
    QString category() const override { return "walletshared"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxSharedHold"; }
    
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
                .description("Token name"),
            Param::Required("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::AMOUNT)
                .description("Amount of tokens"),
            Param::Required("pKeyHashes", ParamType::String)
                .internalKey(Dap::KeysParam::PKEY_HASHES)
                .description("Public key hashes (comma-separated)"),
            Param::Required("signMinimum", ParamType::Number)
                .internalKey(Dap::KeysParam::SIGNS_MINIMUM)
                .description("Minimum signers required"),
            Param::Optional("tag", ParamType::String)
                .internalKey(Dap::KeysParam::TAG)
                .description("Tag label"),
            Param::Optional("fee", ParamType::String)
                .internalKey(Dap::KeysParam::FEE)
                .description("Fee (optional, uses median if not set)"),
        };
    }
    
};
REGISTER_WEB3_METHOD(TxSharedHoldMethod)

// ==================== TxSharedTake ====================
class TxSharedTakeMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_txSharedTake"; }
    QStringList methodAliases() const override { return {"TxSharedTake"}; }
    QString description() const override { return "Take from shared transaction"; }
    QString category() const override { return "walletshared"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxSharedTake"; }
    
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
                .aliases({"hashTx", "tx_hash"})
                .internalKey(Dap::KeysParam::TX_HASH)
                .description("Shared fund hash"),
            Param::Required("token", ParamType::String)
                .aliases({"tokenName"})
                .internalKey(Dap::KeysParam::TOKEN_NAME)
                .description("Token name"),
            Param::Required("address", ParamType::String)
                .aliases({"addr"})
                .internalKey(Dap::KeysParam::ADDR)
                .description("Recipient wallet address"),
            Param::Required("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::AMOUNT)
                .description("Amount of tokens"),
            Param::Optional("fee", ParamType::String)
                .internalKey(Dap::KeysParam::FEE)
                .description("Fee (optional, uses median if not set)"),
        };
    }
    
};
REGISTER_WEB3_METHOD(TxSharedTakeMethod)

// ==================== TxSharedRefill ====================
class TxSharedRefillMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_txSharedRefill"; }
    QStringList methodAliases() const override { return {"TxSharedRefill"}; }
    QString description() const override { return "Refill shared transaction"; }
    QString category() const override { return "walletshared"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxSharedRefill"; }
    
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
                .aliases({"hashTx", "tx_hash"})
                .internalKey(Dap::KeysParam::TX_HASH)
                .description("Shared fund hash"),
            Param::Required("tokenName", ParamType::String)
                .aliases({"token", "ticker"})
                .internalKey(Dap::KeysParam::TOKEN_NAME)
                .description("Token name"),
            Param::Required("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::AMOUNT)
                .description("Amount of tokens"),
            Param::Optional("fee", ParamType::String)
                .internalKey(Dap::KeysParam::FEE)
                .description("Fee (optional, uses median if not set)"),
            Param::Optional("tsdArray", ParamType::Array)
                .internalKey(Dap::KeysParam::TSD_ARRAY)
                .description("TSD sections"),
        };
    }
    
};
REGISTER_WEB3_METHOD(TxSharedRefillMethod)

// ==================== TxSharedSign ====================
class TxSharedSignMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_txSharedSign"; }
    QStringList methodAliases() const override { return {"TxSharedSign"}; }
    QString description() const override { return "Sign shared fund withdrawal transaction"; }
    QString category() const override { return "walletshared"; }
    bool requiresApproval() const override { return true; }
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
    
    QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const override {
        QVariantMap result = Web3Method::preprocessRequest(params, error);
        if (!error.isEmpty()) return result;
        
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

#endif // WALLETSHARED_CATEGORY_METHODS_H


