/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef GET_NODE_STATUS_METHOD_H
#define GET_NODE_STATUS_METHOD_H

#include "Web3Method.h"

namespace Web3 {

class GetNodeStatusMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getNodeStatus"; }
    QStringList methodAliases() const override { return {"GetNodeStatus"}; }
    QString description() const override { return "Get node status"; }
    QString category() const override { return "node"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetNetworksStateCommand"; }
    
    // No parameters - empty ParamList uses auto-generated empty schema
};

REGISTER_WEB3_METHOD(GetNodeStatusMethod)

} // namespace Web3

#endif

