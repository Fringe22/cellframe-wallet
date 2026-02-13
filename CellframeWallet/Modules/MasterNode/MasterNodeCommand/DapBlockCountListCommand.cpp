#include "DapBlockCountListCommand.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "NodeGlobals.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include "CommandKeys.h"

DapBlockCountListCommand::DapBlockCountListCommand()
    : DapAbstractMasterNodeCommand()
{
}

DapBlockCountListCommand::~DapBlockCountListCommand()
{
}

void DapBlockCountListCommand::getBlockCount(const QString &network, const QString &nodeAddr)
{
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, network}
                          ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};
    m_requiredNode = nodeAddr;
    m_networkName = network;
    AppCommandRunner::runWithSession("DapBlockCountCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapBlockCountListCommand::respondBlockCount);
}

void DapBlockCountListCommand::respondBlockCount(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    
    if(replyObj.contains("error"))
    {
        qWarning() << "[MasterNode] [DapBlockCountListCommand] Error message: " << replyObj["error"].toString();
        errorReceived(14, "[respondBlockCount]" + replyObj["error"].toString());
        return;
    }
    
    if(replyObj["result"].isNull())
    {
        errorReceived(14, "[respondBlockCount] The result is empty in the response.");
        return;
    }
    
    QJsonObject result = replyObj["result"].toObject();
    
    QString networkName = result.value("networkName").toString();
    
    if(networkName != m_networkName)
    {
        qDebug() << "[MasterNode] [DapBlockCountListCommand] result network: " << networkName << "\tcurrent network: " << m_networkName;
        return;
    }
    
    blockCountFound(result);
}

void DapBlockCountListCommand::blockCountNotFound()
{
    qInfo() << QString("[MasterNode] Block count for network %1 was not found").arg(m_networkName);
}

void DapBlockCountListCommand::blockCountFound(const QJsonObject& blockCountInfo)
{
    emit responseRequest(blockCountInfo);
}

void DapBlockCountListCommand::errorReceived(int errorNumber, const QString& message)
{
    emit errorResponse(errorNumber, message);
} 