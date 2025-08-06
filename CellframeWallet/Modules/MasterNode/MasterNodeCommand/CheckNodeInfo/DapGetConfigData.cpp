#include "DapGetConfigData.h"
#include "CellframeNode.h"

DapGetConfigData::DapGetConfigData()
    : QObject()
{
}

QVariantMap DapGetConfigData::getMasterNodeData(const QString &network)
{
    QString rewardWalletAddress = getConfigValue(network, "esbocs" , "fee_addr");
    QString certName = getConfigValue(network, "esbocs" , "blocks-sign-cert");
    QString nodeRole = getConfigValue(network, "general" , "node-role");
    return {{"rewardWalletAddress", rewardWalletAddress}
            ,{"certName", certName}
            ,{"nodeRole", nodeRole}};
}

QString DapGetConfigData::getConfigValue(QString config, QString group, QString param)
{
    std::string std_config = config.toStdString();
    std::string std_group = group.toStdString();
    std::string std_param = param.toStdString();

    return QString::fromStdString(cellframe_node::getCellframeNodeInterface("local")->configValue(std_config, std_group, std_param));
}
