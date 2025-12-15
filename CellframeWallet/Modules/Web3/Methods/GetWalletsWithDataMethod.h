/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_WALLETS_WITH_DATA_METHOD_H
#define GET_WALLETS_WITH_DATA_METHOD_H

#include "Web3Method.h"

namespace Web3 {

/**
 * @brief Get all wallets with their full data in one request
 */
class GetWalletsWithDataMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getWalletsWithData"; }
    QString description() const override { return "Get all wallets with balances in one request"; }
    QString category() const override { return "wallet"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetListWalletManager"; }
    
    // No parameters - empty ParamList uses auto-generated empty schema
};

REGISTER_WEB3_METHOD(GetWalletsWithDataMethod)

} // namespace Web3

#endif

