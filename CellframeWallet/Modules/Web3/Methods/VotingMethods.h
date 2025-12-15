/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Voting-related Web3 methods
 */

#ifndef VOTING_METHODS_H
#define VOTING_METHODS_H

#include "Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== VotingList ====================
class VotingListMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_votingList"; }
    QStringList methodAliases() const override { return {"VotingList"}; }
    QString description() const override { return "Get list of votings"; }
    QString category() const override { return "voting"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapVoitingListCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};
REGISTER_WEB3_METHOD(VotingListMethod)

// ==================== VotingDump ====================
class VotingDumpMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_votingDump"; }
    QStringList methodAliases() const override { return {"VotingDump"}; }
    QString description() const override { return "Dump voting details"; }
    QString category() const override { return "voting"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapVoitingDumpCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx"})
                .internalKey(Dap::KeysParam::HASH)
                .description("Voting transaction hash"),
        };
    }
};
REGISTER_WEB3_METHOD(VotingDumpMethod)

// ==================== VotingCreate (requires approval) ====================
class VotingCreateMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_votingCreate"; }
    QStringList methodAliases() const override { return {"VotingCreate"}; }
    QString description() const override { return "Create new voting"; }
    QString category() const override { return "voting"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    QString commandClass() const override { return "DapTxVoting"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name for fee payment"),
            Param::Required("question", ParamType::String)
                .internalKey(Dap::KeysParam::QUESTION)
                .description("Voting topic/question"),
            Param::Required("voteOptions", ParamType::Array)
                .internalKey(Dap::KeysParam::VOTE_OPTIONS)
                .description("Answer options"),
            Param::Optional("expire", ParamType::String)
                .internalKey(Dap::KeysParam::EXPIRE)
                .description("Expiration time in RFC822 format"),
            Param::Optional("maxVotesCount", ParamType::Number)
                .internalKey(Dap::KeysParam::MAX_VOTES_COUNT)
                .description("Maximum accepted votes"),
            Param::Optional("delegatedKeyRequired", ParamType::Boolean)
                .internalKey(Dap::KeysParam::DELEGATED_KEY_REQUIRED)
                .description("Only delegated key holders can vote"),
            Param::Optional("voteChangingAllowed", ParamType::Boolean)
                .internalKey(Dap::KeysParam::VOTE_CHANGING_ALLOWED)
                .description("Allow changing vote"),
        };
    }
};
REGISTER_WEB3_METHOD(VotingCreateMethod)

// ==================== VotingVote (requires approval) ====================
class VotingVoteMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_votingVote"; }
    QStringList methodAliases() const override { return {"VotingVote"}; }
    QString description() const override { return "Vote on a poll"; }
    QString category() const override { return "voting"; }
    bool requiresApproval() const override { return true; }
    bool canExecuteInBackground() const override { return false; }
    QString commandClass() const override { return "DapTxVote"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("wallet", ParamType::String)
                .aliases({"walletName"})
                .description("Wallet name for fee payment"),
            Param::Required("hash", ParamType::String)
                .aliases({"hashTx"})
                .internalKey(Dap::KeysParam::HASH)
                .description("Voting transaction hash"),
            Param::Required("optionIdx", ParamType::Number)
                .internalKey(Dap::KeysParam::OPTION_IDX)
                .description("Answer option index (0-based)"),
            Param::Optional("certName", ParamType::String)
                .internalKey(Dap::KeysParam::CERT_NAME)
                .description("Certificate for signing"),
        };
    }
};
REGISTER_WEB3_METHOD(VotingVoteMethod)

} // namespace Web3

#endif

