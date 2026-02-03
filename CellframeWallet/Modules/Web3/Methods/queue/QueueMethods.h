/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Queue category Web3 methods
 */

#ifndef QUEUE_CATEGORY_METHODS_H
#define QUEUE_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetQueueHash ====================
class GetQueueHashMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getQueueHash"; }
    QStringList methodAliases() const override { return {"GetQueueHash"}; }
    QString description() const override { return "Get queue transaction info"; }
    QString category() const override { return "queue"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapTransactionsInfoQueueCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("walletAddr", ParamType::String)
                .aliases({"wallet"})
                .internalKey(Dap::KeysParam::WALLET_ADDRESS)
                .description("Wallet address"),
            // Fixed: idQueue maps to HASH_QUEUE_KEY ("queueHash") which command expects
            Param::Optional("queueHash", ParamType::String)
                .internalKey(Dap::KeysParam::HASH_QUEUE_KEY)
                .description("Queue transaction ID"),
        };
    }
};
REGISTER_WEB3_METHOD(GetQueueHashMethod)

// ==================== RemoveItemQueue ====================
class RemoveItemQueueMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_removeItemQueue"; }
    QStringList methodAliases() const override { return {"RemoveItemQueue"}; }
    QString description() const override { return "Remove item from transaction queue"; }
    QString category() const override { return "queue"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapRemoveTransactionsQueueCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("walletAddr", ParamType::String)
                .aliases({"wallet"})
                .internalKey(Dap::KeysParam::WALLET_ADDRESS)
                .description("Wallet address"),
            Param::Required("type", ParamType::String)
                .internalKey(Dap::KeysParam::TYPE)
                .description("Removal type (single, all)"),
            // Fixed: idQueue maps to HASH_QUEUE_KEY ("queueHash") which command expects
            Param::Optional("idQueue", ParamType::String)
                .internalKey(Dap::KeysParam::HASH_QUEUE_KEY)
                .description("Queue transaction ID (required for type=single)"),
            Param::Optional("addParam", ParamType::String)
                .internalKey(Dap::KeysParam::ADD_PARAM)
                .description("Additional param (hard = allow removing 0th transaction)"),
        };
    }
};
REGISTER_WEB3_METHOD(RemoveItemQueueMethod)

} // namespace Web3

#endif // QUEUE_CATEGORY_METHODS_H


