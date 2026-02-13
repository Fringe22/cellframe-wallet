#include "DapBlockListSignedListCommand.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "NodeGlobals.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include "CommandKeys.h"

DapBlockListSignedListCommand::DapBlockListSignedListCommand(QObject *parent)
    : DapAbstractMasterNodeCommand()
{
}

void DapBlockListSignedListCommand::getBlockListSigned(const QString& network, const QString& pKeyHash)
{
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, network},
                          {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()},
                          {Dap::KeysParam::PKEY_HASH, pKeyHash}};
    m_networkName = network;
    m_pKeyHash = pKeyHash;
    AppCommandRunner::runWithSession("DapBlockListSignedCommand", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapBlockListSignedListCommand::respondBlockListSigned);
}

void DapBlockListSignedListCommand::respondBlockListSigned(const QVariant& rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    
    if(replyObj.contains("error"))
    {
        qWarning() << "[MasterNode] [DapBlockListSignedListCommand] Error message: " << replyObj["error"].toString();
        errorReceived(14, "[respondBlockListSigned]" + replyObj["error"].toString());
        return;
    }
    
    if(replyObj["result"].isNull())
    {
        errorReceived(14, "[respondBlockListSigned] The result is empty in the response.");
        return;
    }
    
    QJsonObject result = replyObj["result"].toObject();
    
    QString networkName = result.value(Dap::JsonKeys::NETWORK_NAME).toString();
    
    if(networkName != m_networkName)
    {
        qDebug() << "[MasterNode] [DapBlockListSignedListCommand] result network: " << networkName << "\tcurrent network: " << m_networkName;
        return;
    }
    
    blockListSignedFound(result);
}

void DapBlockListSignedListCommand::blockListSignedFound(const QJsonObject& blockListSignedInfo)
{
    emit responseRequest(blockListSignedInfo);
}

void DapBlockListSignedListCommand::errorReceived(int errorNumber, const QString& message)
{
    emit errorResponse(errorNumber, message);
}

void DapBlockListSignedListCommand::blockListSignedNotFound()
{
    qInfo() << QString("[MasterNode] Block list signed for network %1 was not found").arg(m_networkName);
} 
