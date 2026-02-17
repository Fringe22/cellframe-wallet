#include "DapNodeDelStage.h"
#include "Modules/MasterNode/DapMasterNodeKeys.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "CommandKeys.h"
#include "NodeGlobals.h"

DapNodeDelStage::DapNodeDelStage()
    :DapAbstractMasterNodeCommand()
{
}

void DapNodeDelStage::tryDeleteNode(const QVariantMap& masterNodeInfo)
{
    setMasterNodeInfo(masterNodeInfo);
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, m_masterNodeInfo.value(MasterNode::NETWORK_KEY).toString()}
                           ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
                           ,{Dap::KeysParam::ADDR, m_masterNodeInfo.value(MasterNode::NODE_ADDR_KEY).toString()}};

    AppCommandRunner::runWithSession("DapNodeDel", request, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapNodeDelStage::deletedNode);
}

void DapNodeDelStage::deletedNode(const QVariant &rcvData)
{
    auto result = rcvData.toString();
    /// Regardless of the answer, we are completing the stage, the output has been implemented with errors so far.

    qInfo() << "[MasterNode] The node has been deleted";
    stageComplated();

    /// TODO: A memo for implementation after editing by the node.
    // if(result.contains("successfully"))
    // {
    //     qInfo() << "[MasterNode] The node has been deleted";
    //     stageComplated();
    // }
    // else
    // {
    //     qDebug() << "[MasterNode] problem delete : " << result;
    //     stopCreationMasterNode(18, "I couldn't deleted a node.");
    // }
}
