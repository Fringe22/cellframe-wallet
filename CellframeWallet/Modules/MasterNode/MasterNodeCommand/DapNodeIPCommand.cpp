#include "DapNodeIPCommand.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "NodeGlobals.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include "CommandKeys.h"

DapNodeIPCommand::DapNodeIPCommand()
    : DapAbstractMasterNodeCommand()
{
}

DapNodeIPCommand::~DapNodeIPCommand()
{
}

void DapNodeIPCommand::getNodeIP(const QString &network, const QString &nodeAddr)
{
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, network}
                          ,{Dap::KeysParam::ADDR, nodeAddr}
                          ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};
    m_requiredNode = nodeAddr;
    m_networkName = network;
    m_nodeIPData.clear();
    
    qInfo() << QString("[DapNodeIPCommand] Requesting node IP for network: %1, address: %2")
               .arg(network, nodeAddr);
    
    AppCommandRunner::runWithSession("DapGetNodeIPCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapNodeIPCommand::respondNodeIP);
}

void DapNodeIPCommand::respondNodeIP(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    
    if(replyObj.contains("error"))
    {
        qWarning() << "[DapNodeIPCommand] [respondNodeIP] Error message. " << replyObj["error"].toString();
        errorReceived(200, "[respondNodeIP]" + replyObj["error"].toString());
        return;
    }
    
    if(replyObj["result"].isNull())
    {
        errorReceived(201, "[respondNodeIP] The result is empty in the response.");
        return;
    }
    
    QJsonObject result = replyObj["result"].toObject();
    
    QString nodeIP = "";
    QString port = "";
    if (result.contains(m_requiredNode))
    {
        nodeIP = result[m_requiredNode].toString();
        qInfo() << QString("[DapNodeIPCommand] Found IP '%1' for node address '%2'")
                   .arg(nodeIP, m_requiredNode);
    }
    else
    {
        qWarning() << QString("[DapNodeIPCommand] Node address '%1' not found in result").arg(m_requiredNode);
        nodeIPNotFound();
        return;
    }

    if(result.contains("port"))
    {
        port = result["port"].toString();
    }

    m_nodeIPData.clear();
    m_nodeIPData[Dap::JsonKeys::NODE_IP] = nodeIP;

    QJsonObject ipResult;
    ipResult[Dap::JsonKeys::NODE_IP] = nodeIP;
    ipResult[Dap::JsonKeys::NODE_PORT] = port;
    nodeIPFound(ipResult);
}

void DapNodeIPCommand::nodeIPNotFound()
{
    qInfo() << QString("[MasterNode] The node IP for address %1 was not found").arg(m_requiredNode);
}

void DapNodeIPCommand::nodeIPFound(const QJsonObject& nodeInfo)
{
    qInfo() << QString("[DapNodeIPCommand] Node IP found for address: %1").arg(m_requiredNode);
    emit responseRequest(nodeInfo);
}

void DapNodeIPCommand::errorReceived(int errorNumber, const QString& message)
{
    emit errorResponse(errorNumber, message);
} 
