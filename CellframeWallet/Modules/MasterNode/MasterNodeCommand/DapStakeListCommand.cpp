#include "DapStakeListCommand.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "NodeGlobals.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include "CommandKeys.h"

DapStakeListCommand::DapStakeListCommand()
    :DapAbstractMasterNodeCommand()
{
}

DapStakeListCommand::~DapStakeListCommand()
{
}

void DapStakeListCommand::getListKeys(const QString &network, const QString &nodeAddr)
{
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, network}
                          ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};
    m_requiredNode = nodeAddr;
    m_networkName = network;
    AppCommandRunner::runWithSession("DapGetListKeysCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapStakeListCommand::respondListKeys);
}

void DapStakeListCommand::respondListKeys(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    if(replyObj.contains("error"))
    {
        qWarning() << "[MasterNode] [DapStakeListCommand] Error message: " << replyObj["error"].toString();
        errorReceived(14, "[respondListKeys]" + replyObj["error"].toString());
        return;
    }
    if(replyObj["result"].isNull())
    {
        errorReceived(14, "[respondListKeys] The result is empty in the response.");
        return;
    }
    QJsonObject result = replyObj["result"].toObject();

    QString networkName = result.value("networkName").toString();

    if(networkName != m_networkName)
    {
        qDebug() << "[MasterNode] result network: " << networkName << "\tcurrent network: " << m_networkName;
        return;
    }
    if(!result.contains("keys"))
    {
                    qWarning() << "[MasterNode] [DapStakeListCommand] Unexpected problem, key -keys- was not found";
        errorReceived(14, "Other problems.");
        return;
    }

    auto keys = result["keys"].toArray();
    for(const auto& itemValue: std::as_const(keys))
    {
        auto item = itemValue.toObject();
        QString nodeAddr;
        if(item.contains("node addr"))
        {
            nodeAddr = item["node addr"].toString();
        }
        else
        {
            qWarning() << "[MasterNode] [DapStakeListCommand] Unexpected problem, key -node addr- was not found";
        }

        if(nodeAddr != m_requiredNode)
        {
            continue;
        }
        nodeFound(item);
        return;
    }

    nodeNotFound();
}

void DapStakeListCommand::nodeNotFound()
{
            qInfo() << QString("[MasterNode] The node with address %1 was not found in the list").arg(m_requiredNode);
}

void DapStakeListCommand::nodeFound(const QJsonObject& nodeInfo)
{
    emit responseRequest(nodeInfo);
}

void DapStakeListCommand::errorReceived(int errorNumber, const QString& message)
{
    emit errorResponse(errorNumber, message);
}
