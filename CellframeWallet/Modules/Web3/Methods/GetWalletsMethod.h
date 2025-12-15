/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_WALLETS_METHOD_H
#define GET_WALLETS_METHOD_H

#include "Web3Method.h"

namespace Web3 {

/**
 * @brief Get list of available wallets
 * 
 * Request: {}
 * Response: ["wallet1", "wallet2", ...]
 */
class GetWalletsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWallets"; }
    QStringList methodAliases() const override { return {"GetWallets"}; }
    QString description() const override { return "Get list of available wallet names"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListWalletManager"; }
    
    // No parameters - empty ParamList uses auto-generated empty schema
};

REGISTER_WEB3_METHOD(GetWalletsMethod)

} // namespace Web3

#endif // GET_WALLETS_METHOD_H

