/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * WalletShared category Web3 methods (multisig/shared funds)
 */

#ifndef WALLETSHARED_CATEGORY_METHODS_H
#define WALLETSHARED_CATEGORY_METHODS_H

#include "../Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"
#include "wallet/DataManager/DapDataManager.h"
#include "wallet/DataManager/WalletsManager/DapWalletsManager.h"
#include "DapWalletInterface.h"

namespace Web3 {

/**
 * @brief Helper to resolve wallet info (address, path, sign flag) from wallet name
 */
inline bool resolveWalletAddress(QVariantMap& result, QString& error) {
    QString walletName = result.value("wallet").toString();
    QString network = result.value(Dap::KeysParam::NETWORK_NAME).toString();
    
    if (walletName.isEmpty()) {
        error = "Wallet name is required";
        return false;
    }
    if (network.isEmpty()) {
        error = "Network is required";
        return false;
    }
    
    auto* dm = qobject_cast<DapDataManager*>(Web3Method::dataManager());
    if (!dm) {
        error = "DataManager not available";
        return false;
    }
    
    auto* wm = dm->getWalletManager();
    if (!wm) {
        error = "WalletsManager not available";
        return false;
    }
    
    const auto& walletsInfo = wm->getWalletsInfo();
    if (!walletsInfo.contains(walletName)) {
        error = QString("Wallet '%1' not found").arg(walletName);
        return false;
    }
    
    auto walletInfo = walletsInfo.value(walletName);
    QString walletPath = walletInfo.path;
    bool isNodeWallet = walletInfo.isNodeWallet;
    
    unsigned int res = 0;
    QString address = DapWalletInterface::getWalletAddress(walletName, walletPath, network, res);
    if (address.isEmpty()) {
        error = QString("Could not get address for wallet '%1' in network '%2'").arg(walletName, network);
        return false;
    }
    
    result[Dap::KeysParam::WALLET_ADDRESS] = address;
    result[Dap::KeysParam::WALLET_NAME] = walletName;
    result[Dap::KeysParam::NEED_SIGN_KEY] = !isNodeWallet;
    
    if (!isNodeWallet && !walletPath.isEmpty()) {
        result[Dap::KeysParam::WALLET_PATH] = walletPath;
    }
    
    return true;
}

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
                .internalKey(Dap::KeysParam::TOKEN_TICKER)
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
    
    QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const override {
        QVariantMap result = Web3Method::preprocessRequest(params, error);
        if (!error.isEmpty()) return result;
        if (!resolveWalletAddress(result, error)) return result;
        return result;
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
                .internalKey(Dap::KeysParam::TOKEN_TICKER)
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
    
    QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const override {
        QVariantMap result = Web3Method::preprocessRequest(params, error);
        if (!error.isEmpty()) return result;
        if (!resolveWalletAddress(result, error)) return result;
        return result;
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
    
    QVariantMap preprocessRequest(const QJsonObject& params, QString& error) const override {
        QVariantMap result = Web3Method::preprocessRequest(params, error);
        if (!error.isEmpty()) return result;
        if (!resolveWalletAddress(result, error)) return result;
        return result;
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


