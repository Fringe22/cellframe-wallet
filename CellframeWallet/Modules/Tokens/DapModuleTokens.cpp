#include "DapModuleTokens.h"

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

    s_serviceCtrl->requestToService("DapGetListTokensCommand", request);
}
