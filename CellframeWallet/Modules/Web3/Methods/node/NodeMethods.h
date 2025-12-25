/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Node category Web3 methods
 */

#ifndef NODE_CATEGORY_METHODS_H
#define NODE_CATEGORY_METHODS_H

#include "../../Core/Web3Method.h"
#include "wallet/Helpers/CommandKeys.h"

namespace Web3 {

// ==================== GetNodeStatus ====================
class GetNodeStatusMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getNodeStatus"; }
    QStringList methodAliases() const override { return {"GetNodeStatus"}; }
    QString description() const override { return "Get node status"; }
    QString category() const override { return "node"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetNetworksStateCommand"; }
};
REGISTER_WEB3_METHOD(GetNodeStatusMethod)

// ==================== GetNodeIP ====================
class GetNodeIPMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_getNodeIP"; }
    QStringList methodAliases() const override { return {"GetNodeIP"}; }
    QString description() const override { return "Get node IP address"; }
    QString category() const override { return "node"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapGetNodeIPCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Optional("address", ParamType::String)
                .aliases({"addr"})
                .internalKey(Dap::KeysParam::ADDR)
                .description("Node address in network"),
            Param::Optional("jsonArray", ParamType::Array)
                .internalKey(Dap::KeysParam::JSON_ARRAY)
                .description("Array of node addresses"),
        };
    }
};
REGISTER_WEB3_METHOD(GetNodeIPMethod)

// ==================== NodeDump ====================
class NodeDumpMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_nodeDump"; }
    QStringList methodAliases() const override { return {"NodeDump"}; }
    QString description() const override { return "Dump node information"; }
    QString category() const override { return "node"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapNodeDumpCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};
REGISTER_WEB3_METHOD(NodeDumpMethod)

// ==================== NodeList ====================
class NodeListMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_nodeList"; }
    QStringList methodAliases() const override { return {"NodeList"}; }
    QString description() const override { return "Get list of nodes"; }
    QString category() const override { return "node"; }
    bool requiresApproval() const override { return false; }
    QString commandClass() const override { return "DapNodeListCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
        };
    }
};
REGISTER_WEB3_METHOD(NodeListMethod)

// ==================== NodeAdd ====================
class NodeAddMethod : public Web3Method {
public:
    QString methodName() const override { return "cellframe_nodeAdd"; }
    QStringList methodAliases() const override { return {"NodeAdd"}; }
    QString description() const override { return "Add a new node"; }
    QString category() const override { return "node"; }
    bool requiresApproval() const override { return true; }
    QString commandClass() const override { return "DapAddNodeCommand"; }
    
    ParamList parameters() const override {
        return {
            Param::Required("network", ParamType::String)
                .aliases({"net"})
                .internalKey(Dap::KeysParam::NETWORK_NAME)
                .description("Network name"),
            Param::Required("address", ParamType::String)
                .aliases({"addr"})
                .internalKey(Dap::KeysParam::ADDR)
                .description("Node address in network"),
            Param::Optional("ip", ParamType::String)
                .internalKey(Dap::KeysParam::IP)
                .description("Public IP address"),
            Param::Optional("port", ParamType::String)
                .internalKey(Dap::KeysParam::PORT)
                .description("Port number"),
        };
    }
};
REGISTER_WEB3_METHOD(NodeAddMethod)

} // namespace Web3

#endif // NODE_CATEGORY_METHODS_H


