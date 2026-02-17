#include "DapTxHistoryCommand.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "NodeGlobals.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include "CommandKeys.h"

DapTxHistoryCommand::DapTxHistoryCommand()
    : DapAbstractMasterNodeCommand()
{
}

DapTxHistoryCommand::~DapTxHistoryCommand()
{
}

void DapTxHistoryCommand::getTxHistory(const QString &network, const QString &txHash)
{
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, network}
                          ,{Dap::KeysParam::TX_HASH, txHash}
                          ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};
    m_requiredTxHash = txHash;
    m_networkName = network;
    AppCommandRunner::runWithSession("DapGetTxHistoryByTx", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapTxHistoryCommand::respondTxHistory);
}

void DapTxHistoryCommand::respondTxHistory(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    
    if(replyObj.contains("error"))
    {
        qWarning() << "[MasterNode] [DapTxHistoryCommand] Error message: " << replyObj["error"].toString();
        errorReceived(100, "[respondTxHistory]" + replyObj["error"].toString());
        return;
    }
    
    if(replyObj["result"].isNull())
    {
        errorReceived(101, "[respondTxHistory] The result is empty in the response.");
        return;
    }
    
    QJsonObject result = replyObj["result"].toObject();
    
    txHistoryFound(result);
}

void DapTxHistoryCommand::txHistoryNotFound()
{
    qInfo() << QString("[MasterNode] Transaction history for txHash %1 was not found").arg(m_requiredTxHash);
}

void DapTxHistoryCommand::txHistoryFound(const QJsonObject& txHistory)
{
    m_txHistoryData = txHistory.toVariantMap();
    emit responseRequest(txHistory);
}

void DapTxHistoryCommand::errorReceived(int errorNumber, const QString& message)
{
    emit errorResponse(errorNumber, message);
} 
