/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Staking category Web3 methods
 */

#ifndef STAKING_CATEGORY_METHODS_H
#define STAKING_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== Stake ====================
class StakeMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_stake"; }
    QStringList methodAliases() const override { return {"StakeLockHold"}; }
    QString description() const override { return "Lock tokens for staking"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxStakeLock"; }
    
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
            Param::Required("amount", ParamType::String)
                .aliases({"value"})
                .internalKey(Dap::KeysParam::AMOUNT)
                .description("Amount to stake (in datoshi)"),
            Param::Required("duration", ParamType::String)
                .aliases({"timeStaking"})
                .internalKey(Dap::KeysParam::TIME_STAKING)
                .description("Staking duration in YYMMDD format"),
            Param::Optional("reinvest", ParamType::Boolean)
                .internalKey(Dap::KeysParam::REINVEST)
                .description("Reinvest reward percentage"),
        };
    }
};
REGISTER_WEB3_METHOD(StakeMethod)

// ==================== Unstake ====================
class UnstakeMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_unstake"; }
    QStringList methodAliases() const override { return {"StakeLockTake", "Unstake"}; }
    QString description() const override { return "Withdraw staked tokens"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxStakeTake"; }
    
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
                .internalKey(Dap::KeysParam::TX_HASH)  // Fixed: was HASH, command expects TX_HASH
                .description("Stake transaction hash"),
        };
    }
};
REGISTER_WEB3_METHOD(UnstakeMethod)

// ==================== StakeLockHold (alias) ====================
class StakeLockHoldMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_stakeLockHold"; }
    QStringList methodAliases() const override { return {"StakeLockHold"}; }
    QString description() const override { return "Lock tokens for staking"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxStakeLock"; }
    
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
                .description("Amount to stake"),
            Param::Required("timeStaking", ParamType::String)
                .aliases({"duration"})
                .internalKey(Dap::KeysParam::TIME_STAKING)
                .description("Staking duration in YYMMDD format"),
            Param::Optional("reinvest", ParamType::Boolean)
                .internalKey(Dap::KeysParam::REINVEST)
                .description("Reinvest reward percentage"),
            Param::Optional("stakeNoBaseFlag", ParamType::Number)
                .internalKey(Dap::KeysParam::STAKE_NO_BASE_FLAG)
                .description("1 for no base transaction"),
        };
    }
};
REGISTER_WEB3_METHOD(StakeLockHoldMethod)

// ==================== StakeLockTake (alias) ====================
class StakeLockTakeMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_stakeLockTake"; }
    QStringList methodAliases() const override { return {"StakeLockTake"}; }
    QString description() const override { return "Withdraw staked tokens"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxStakeTake"; }
    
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
                .description("Stake transaction hash"),
        };
    }
};
REGISTER_WEB3_METHOD(StakeLockTakeMethod)

// ==================== Delegate ====================
class DelegateMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_delegate"; }
    QStringList methodAliases() const override { return {"Delegate"}; }
    QString description() const override { return "Delegate stake to validator node"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxStakeDelegate"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Required("cert", ParamType::String)
                .aliases({"certName"})
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Certificate name"),
            Param::Required("amount", ParamType::String)
                .aliases({"value"})
                .internalKey(Dap::KeysParam::VALUE)
                .description("Amount of m-tokens"),
            Param::Optional("nodeAddress", ParamType::String)
                .aliases({"nodeAddr"})
                .internalKey(Dap::KeysParam::NODE_ADDR)
                .description("Node address"),
        };
    }
};
REGISTER_WEB3_METHOD(DelegateMethod)

// ==================== SrvStakeDelegate ====================
class SrvStakeDelegateMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_srvStakeDelegate"; }
    QStringList methodAliases() const override { return {"SrvStakeDelegate"}; }
    QString description() const override { return "Delegate stake to validator"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxStakeDelegate"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Required("nodeAddr", ParamType::String)
                .aliases({"nodeAddress"})
                .internalKey(Dap::KeysParam::NODE_ADDR)
                .description("Node address"),
            Param::Optional("certName", ParamType::String)
                .aliases({"cert"})
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Certificate name"),
            Param::Optional("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::VALUE)
                .description("Amount of m-tokens"),
        };
    }
};
REGISTER_WEB3_METHOD(SrvStakeDelegateMethod)

// ==================== SrvStakeInvalidate ====================
class SrvStakeInvalidateMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_srvStakeInvalidate"; }
    QStringList methodAliases() const override { return {"SrvStakeInvalidate"}; }
    QString description() const override { return "Invalidate stake delegation"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxStakeInvalidate"; }
    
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
                .description("SrvStakeDelegate transaction hash"),
        };
    }
};
REGISTER_WEB3_METHOD(SrvStakeInvalidateMethod)

// ==================== CreateOrderStaker ====================
class CreateOrderStakerMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_createOrderStaker"; }
    QStringList methodAliases() const override { return {"CreateOrderStaker"}; }
    QString description() const override { return "Create staker order"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapTxOrderStaker"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name"),
            Param::Optional("value", ParamType::String)
                .aliases({"amount"})
                .internalKey(Dap::KeysParam::VALUE)
                .description("Amount of m-tokens"),
            Param::Optional("tax", ParamType::String)
                .internalKey(Dap::KeysParam::TAX)
                .description("Profit percentage (e.g. 20.0)"),
        };
    }
};
REGISTER_WEB3_METHOD(CreateOrderStakerMethod)

// ==================== CreateOrderValidator ====================
class CreateOrderValidatorMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_createOrderValidator"; }
    QStringList methodAliases() const override { return {"CreateOrderValidator"}; }
    QString description() const override { return "Create validator order"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapCreateOrderValidatorCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Optional("valueMin", ParamType::String)
                .internalKey(Dap::KeysParam::VALUE_MIN)
                .description("Minimum stake value"),
            Param::Optional("valueMax", ParamType::String)
                .internalKey(Dap::KeysParam::VALUE_MAX)
                .description("Maximum stake value"),
            Param::Optional("tax", ParamType::String)
                .internalKey(Dap::KeysParam::TAX)
                .description("Profit percentage (e.g. 20.0)"),
            Param::Optional("certName", ParamType::String)
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Private certificate name for block signing"),
        };
    }
};
REGISTER_WEB3_METHOD(CreateOrderValidatorMethod)

// ==================== GetStakeKeys ====================
class GetStakeKeysMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getStakeKeys"; }
    QStringList methodAliases() const override { return {"GetStakeKeys"}; }
    QString description() const override { return "Get list of stake keys"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListKeysCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetStakeKeysMethod)

// ==================== GetListKeys ====================
class GetListKeysMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getListKeys"; }
    QStringList methodAliases() const override { return {"GetListKeys"}; }
    QString description() const override { return "Get list of delegated keys in network"; }
    QString category() const override { return "staking"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListKeysCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};
REGISTER_WEB3_METHOD(GetListKeysMethod)

} // namespace Web3

#endif // STAKING_CATEGORY_METHODS_H


