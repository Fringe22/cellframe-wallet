/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_VERSIONS_METHOD_H
#define GET_VERSIONS_METHOD_H

#include "Web3Method.h"

namespace Web3 {

/**
 * @brief Get wallet, node and SDK versions
 * 
 * Request: {}
 * Response: { "node": "5.2", "sdk": "5.2", "wallet": "4.4" }
 */
class GetVersionsMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getVersions"; }
    QStringList methodAliases() const override { return {"GetVersions"}; }
    QString description() const override { return "Get node, SDK and wallet versions"; }
    QString category() const override { return "info"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetNodeVersionCommand"; }
    
    // No parameters - empty ParamList uses auto-generated empty schema
};

REGISTER_WEB3_METHOD(GetVersionsMethod)

} // namespace Web3

#endif // GET_VERSIONS_METHOD_H

