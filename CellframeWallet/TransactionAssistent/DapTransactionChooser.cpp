#include "DapTransactionChooser.h"

#include "CommandKeys.h"
#include "DataManager/DapDataManager.h"
#include "DapWalletPathDefines.h"

#define DEBUG qDebug() << "[DapTransactionChooser] "
#define WARNING qWarning() << "[DapTransactionChooser] "

DapTransactionChooser::DapTransactionChooser(DapServiceControllerBase *service)
    : m_serviseController(service)
{}

void DapTransactionChooser::sendTx(const QString &nodeTx, const QString &appTx, const QVariantMap &request)
{
    QString walletName = request.value(Dap::KeysParam::WALLET_NAME).toString();
    if(walletName.isEmpty())
    {
        WARNING << " wallet name is empty.";
        return;
    }
    auto& walletsInfo = m_serviseController->getDataManager()->getWalletManager()->getWalletsInfo();
    if(!walletsInfo.contains(walletName))
    {
        WARNING << "The wallet was not found in the list.";
        return;
    }
    const auto& wallet = walletsInfo.value(walletName);
    QVariantMap requestMod = request;
    QString network = requestMod.value(Dap::KeysParam::NETWORK_NAME).toString();
    if(network.isEmpty())
    {
        WARNING << "The network was not found in the list.";
        return;
    }
    if(!wallet.walletInfo.contains(network))
    {
        WARNING << QString("There is no data about the wallet balance for the %1 network.").arg(network);
        return;
    }
    QString address = wallet.walletInfo.value(network).address;
    if(address.isEmpty())
    {
        WARNING << "The wallet address for the network was not found.";
        return;
    }
    requestMod.insert(Dap::KeysParam::WALLET_ADDRESS, address);
    bool isNodeWallet = wallet.isNodeWallet;
    if(isNodeWallet)
    {
        if(nodeTx.isEmpty())
        {
            WARNING << "There is no instruction for conducting a transaction through the node.";
            return;
        }
        m_serviseController->requestToService(nodeTx, requestMod);
    }
    else
    {
        if(appTx.isEmpty())
        {
            WARNING << "There is no instruction for conducting a transaction through the app.";
            return;
        }
        requestMod.insert(Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH);
        requestMod.insert(Dap::KeysParam::WALLET_PATH, wallet.path);
        m_serviseController->requestToService(appTx, requestMod);
    }
}
