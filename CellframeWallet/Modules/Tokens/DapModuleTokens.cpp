#include "DapModuleTokens.h"
#include "handlers/Factory/DapTaskRunner.h"

DapModuleTokens::DapModuleTokens(DapModulesController *parent)
    : DapAbstractModule(parent)
{
}

void DapModuleTokens::updateListTokens()
{
    QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL ? Dap::NodeMode::LOCAL_MODE : Dap::NodeMode::REMOTE_MODE;

    QVariantMap request = {
         {Dap::KeysParam::NODE_MODE_KEY, nodeMode}
        ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
    };
    DapTaskRunner::run("DapGetListTokensCommand", request, this, &DapModuleTokens::rcvTokenListSlot);
}

void DapModuleTokens::rcvTokenListSlot(const QVariant &rcvData)
{
    if(!rcvData.isValid())
        return ;

    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();

    if(replyObj["result"].isArray())
    {
        QJsonArray resultArr = replyObj["result"].toArray();
        QJsonDocument resultDoc(resultArr);
        emit signalTokensListReceived(rcvData);
    }
    else
    {
        qDebug() << "tokensListReceived isEqual";
        emit signalTokensListReceived("isEqual");
    }
}
