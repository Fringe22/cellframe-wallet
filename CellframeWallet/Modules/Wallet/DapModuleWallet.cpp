#include "DapModuleWallet.h"
#include "DapWalletPathDefines.h"
#include "ConfigData/ConfigDataManger.h"
#include "TransactionQueue/DapQueueTransactionChooser.h"
#include <QFileDialog>
#include <QFile>
#include <QDir>
#include <QFileInfo>
#include <QStandardPaths>
#include <QUrl>
#include "handlers/Factory/DapTaskRunner.h"

DapModuleWallet::DapModuleWallet(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_tokenModel(new DapTokensWalletModel())
    , m_walletModel(new DapListWalletsModel())
    , m_infoWallet (new DapInfoWalletModel())
    , m_walletHashManager(new WalletHashManager())
{
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("walletModelList", m_walletModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("walletModelInfo", m_infoWallet);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("walletTokensModel", m_tokenModel);

    auto* dataManager = s_serviceCtrl->getDataManager();

    connect(dataManager, &DapDataManager::networkListChanged,      this, &DapModuleWallet::checkCurrentNetwork);

    auto* walletsManager = getWalletManager();

    connect(walletsManager, &DapWalletsManager::walletListChanged, this, &DapModuleWallet::walletListChangedSlot);
    connect(walletsManager, &DapWalletsManager::walletInfoChanged, this, &DapModuleWallet::walletInfoChangedSlot);
    connect(walletsManager, &DapWalletsManager::currentWalletChanged, this, &DapModuleWallet::currentWalletChangedSlot);

    connect(s_serviceCtrl, &DapServiceController::transactionCreated, this, &DapModuleWallet::rcvCreateTx, Qt::QueuedConnection);
    connect(s_serviceCtrl, &DapServiceController::queueUpdated, this, [this]
            {
                updateWalletInfo();
            });

    connect(m_modulesCtrl, &DapModulesController::initDone, this, [this] ()
    {
        qDebug() << "[DapModuleWallet] initDone";
        checkCurrentNetwork();
    });

    m_walletHashManager->setContext(m_modulesCtrl->getAppEngine()->rootContext());
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("walletHashManager", m_walletHashManager);
}

DapModuleWallet::~DapModuleWallet()
{
    disconnect();

    delete m_walletHashManager;
    delete m_walletModel;
    delete m_infoWallet;
    delete m_tokenModel;
}

void DapModuleWallet::slotUpdateData()
{
    m_walletModel->clear();
    m_infoWallet->clear();
}

void DapModuleWallet::walletListChangedSlot()
{
    auto& walletsInfo = getWalletsInfo();
    m_walletModel->updateWallets(walletsInfo);
    int index = getIndexWallet(getCurrentWallet().second);
    if(!m_isFirstUpdate)
    {
        QString walletSaved = getSavedWallet();
        if(!walletsInfo.isEmpty())
        {
            if(!walletSaved.isEmpty())
            {
                int indexSave = getIndexWallet(walletSaved);
                setCurrentWallet(indexSave);
            }
            else
            {
                setCurrentWallet(0);
            }
        }
        else
        {
            setCurrentWallet(-1);
        }
        m_isFirstUpdate = true;
    }
    else if(walletsInfo.isEmpty())
    {
        setCurrentWallet(-1);
    }
    else if(index == -1)
    {
        setCurrentWallet(0);
    }
    else
    {
        setCurrentWallet(index);
    }

    emit listWalletChanged();
    auto duplicateWallets = getWalletManager()->getDuplicateWallets();
    if(!m_isSendDoubleWallets && !duplicateWallets.isEmpty())
    {
        m_isSendDoubleWallets = true;
        emit duplicateWalletsAppeared(duplicateWallets);
    }
}

void DapModuleWallet::walletInfoChangedSlot(const QString& walletName, const QString& networkName)
{
    auto& walletsInfo = getWalletsInfo();
    if(walletsInfo.contains(walletName))
    {
        m_walletModel->updateWallet(walletsInfo.value(walletName));
    }

    auto curWall = getCurrentWallet().second;
    if(curWall != walletName)
    {
        return;
    }

    if(walletsInfo.contains(curWall))
    {
        auto walletInfo = walletsInfo[curWall].walletInfo;
        m_infoWallet->updateModel(walletInfo);
        emit walletsModelChanged(walletName);

        setDataIsLoad(walletInfo[getCurrentNetworkName()].isLoad);

        setWalletTokenModel(getCurrentNetworkName());
    }
}

void DapModuleWallet::currentWalletChangedSlot()
{
    auto walletModel = getWalletsInfo();
    auto walletInfo = walletModel[getCurrentWallet().second].walletInfo;
    setDataIsLoad(walletInfo[getCurrentNetworkName()].isLoad);

    emit currentWalletChanged();
}

const QMap<QString, CommonWallet::WalletInfo>& DapModuleWallet::getWalletsInfo() const
{
    auto* walletsManager = getWalletManager();
    return walletsManager->getWalletsInfo();
}

void DapModuleWallet::updateWalletList()
{
    getWalletManager()->updateListWallets();
}

void DapModuleWallet::updateWalletInfo()
{
    getWalletManager()->updateWalletInfo();
}

QString DapModuleWallet::getSavedWallet()
{
    QString walletName = ConfigDataManger().getSettings()->value("walletName", "").toString();
    return walletName;
}

QString DapModuleWallet::getSavedNetwork()
{
    QString networkName = ConfigDataManger().getSettings()->value("networkName", "").toString();
    return networkName;
}

void DapModuleWallet::setCurrentWallet(int index)
{
    QPair<int,QString> newWallet;
    auto& walletsInfo = getWalletsInfo();
    if(index == -1 || walletsInfo.isEmpty())
    {
        newWallet = {-1, ""};
    }
    else if(walletsInfo.size() > index)
    {
        QStringList list = walletsInfo.keys();
        newWallet = {index, list[index]};
    }
    else
    {
        newWallet = {0, walletsInfo.first().walletName};
    }
    setNewCurrentWallet(std::move(newWallet));
}

void DapModuleWallet::setCurrentWallet(const QString& walletName)
{
    QPair<int,QString> newWallet;
    auto& walletsInfo = getWalletsInfo();
    if(walletsInfo.isEmpty())
    {
        newWallet = {-1, ""};
    }
    else if(walletName.isEmpty() || walletName.trimmed().isEmpty())
    {
        newWallet = {0, walletsInfo.first().walletName};
    }
    else if(walletsInfo.contains(walletName))
    {
        int index = getIndexWallet(walletName);
        newWallet = {index, walletName};
    }
    else
    {
        newWallet = {0, walletsInfo.first().walletName};
    }
    setNewCurrentWallet(std::move(newWallet));
}

int DapModuleWallet::getIndexWallet(const QString& walletName) const
{
    auto& walletsInfo = getWalletsInfo();
    QStringList walletsList = walletsInfo.keys();
    int index = -1;
    for(int i = 0; i < walletsList.size(); i++)
    {
        if(walletName == walletsList[i])
        {
            index = i;
            break;
        }
    }
    return index;
}

void DapModuleWallet::setNewCurrentWallet(const QPair<int,QString> newWallet)
{
    QString currentWalletName = getCurrentWallet().second;
    QString newWalletName = newWallet.second;

    if(currentWalletName == newWalletName)
    {
        if(newWallet.first != getCurrentWallet().first)
        {
            auto currentWallet = getCurrentWallet();
            currentWallet.first = newWallet.first;
            setCurrentWallet(std::move(currentWallet));
        }
        return;
    }
    setCurrentWallet(newWallet);
    ConfigDataManger().getSettings()->setValue("walletName", newWalletName);
    if(!newWalletName.isEmpty())
    {
        auto& walletsInfo = getWalletsInfo();
        if(walletsInfo.contains(newWalletName))
        {
            auto walletInfo = walletsInfo[newWalletName].walletInfo;
            m_infoWallet->updateModel(walletInfo);

            setDataIsLoad(walletInfo[getCurrentNetworkName()].isLoad);

            setWalletTokenModel(getCurrentNetworkName());
        }
    }
    else
    {
        qDebug()<<"[DapModuleWallet::setNewCurrentWallet] m_infoWallet->set empty model";
        m_infoWallet->updateModel({});
        setWalletTokenModel(getCurrentNetworkName());
    }
}

void DapModuleWallet::createTx(const QVariantMap& args)
{
    QVariantMap request = args;
    QString walletName = request.value(Dap::KeysParam::WALLET_NAME).toString();
    auto walletInfo = s_serviceCtrl->getDataManager()->getWalletManager()->getWalletInfo(walletName);
    request.insert(Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH);
    /// If you need to use a transaction queue, then use DapQueueTransactionChooser if you need to send a transaction immediately, then DapTransactionChooser
    DapQueueTransactionChooser::sendTx("DapCreateTransactionCommand", "DapTxCreate", request, walletInfo, this, &DapModuleWallet::rcvCreateTx);
}

void DapModuleWallet::requestWalletTokenInfo(QStringList args)
{

}

void DapModuleWallet::createWallet(const QStringList& args)
{
    QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL ? Dap::NodeMode::LOCAL_MODE : Dap::NodeMode::REMOTE_MODE;
    QVariantMap request = {{Dap::KeysParam::NODE_MODE_KEY, nodeMode}
                          ,{Dap::KeysParam::WALLET_NAME, args[0]}
                          ,{Dap::KeysParam::SIGN, args[1]}
                          ,{Dap::KeysParam::HASH, args[2]}
                          ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
                          ,{Dap::KeysParam::WALLET_PATH, Dap::WalletDefines::WalletStorage::WALLET_PATH}
                          };
    bool isNode = false;
    int size = args.size();
    if(size >= 4)
    {
        QString location = args[3];
        if(location != "Wallet")
        {
            isNode = true;
        }
    }
    if(size == 5)
    {
        request.insert(Dap::KeysParam::WALLET_PASSWORD, args[4]);
    }
    if(size < 4)
    {
        qWarning() << "[DapModuleWallet] There is not enough data to send a request to create a wallet.";
        return;
    }
    if(isNode)
    {
        DapTaskRunner::run("DapCreateWalletNodeCommand", request, this, &DapModuleWallet::rcvCreateWallet);
    }
    else
    {
        DapTaskRunner::run("DapCreateWalletCommand", request, this, &DapModuleWallet::rcvCreateWallet);
    }
}

void DapModuleWallet::removeWallet(QStringList args)
{
    if(args.isEmpty())
    {
        return;
    }
    QVariantMap request;
    auto walletsInfo = getWalletManager()->getWalletsInfo();
    QVariantMap walletsList;
    for(const auto& wallet: args)
    {
        if(!walletsInfo.contains(wallet))
        {
            continue;
        }
        QString path = walletsInfo.value(wallet).path;
        if(!path.isEmpty())
        {
            path += "/";
        }
        walletsList.insert(wallet, path);
        // getWalletManager()->removeWallet(wallet);
    }
    request.insert("walletList", walletsList);
    DapTaskRunner::run("DapRemoveWalletCommand", request, this, &DapModuleWallet::rcvRemoveWallet);
}

void DapModuleWallet::createPassword(QStringList args)
{
    if(args.isEmpty() && args.size() != 2)
    {
        return;
    }
    QVariantMap request;
    QString walletName = args[0];
    auto walletsInfo = getWalletManager()->getWalletsInfo();
    request.insert(Dap::KeysParam::WALLET_NAME, walletName);
    request.insert(Dap::KeysParam::WALLET_PASSWORD, args[1]);
    request.insert(Dap::KeysParam::WALLET_PATH, walletsInfo.value(walletName).path);

    QString nodeMade = DapNodeMode::getNodeModeString();
    request.insert(Dap::KeysParam::IS_NODE_WALLET, walletsInfo.value(walletName).isNodeWallet);
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    DapTaskRunner::run("DapCreatePassForWallet", request, this, &DapModuleWallet::rcvPasswordCreated);
}

void DapModuleWallet::activateOrDeactivateWallet(const QString& walletName,
                                                 const QString& target, const QString& pass,
                                                 const QString& ttl)
{
    QVariantMap request;
    request.insert(Dap::CommandParamKeys::COMMAND_KEY, target);
    request.insert(Dap::KeysParam::WALLET_NAME, walletName);
    request.insert(Dap::JsonKeys::PASSWORD, pass);
    request.insert(Dap::JsonKeys::TTL, ttl);
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    request.insert(Dap::KeysParam::NODE_MODE_KEY, DapNodeMode::getNodeModeString());

    bool isNode = getWalletManager()->getWalletsInfo().value(walletName).isNodeWallet;
    request.insert(Dap::KeysParam::IS_NODE_WALLET, isNode);
    if(!isNode)
    {
        QString walletPath = getWalletManager()->getWalletsInfo().value(walletName).path;
        request.insert(Dap::KeysParam::WALLET_PATH, walletPath);
    }

    DapTaskRunner::run("DapWalletActivateOrDeactivateCommand", request, this, &DapModuleWallet::rcvActivateOrDeActivateNode);
}

void DapModuleWallet::rcvCreateTx(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    QJsonObject resultObj = replyObj["result"].toObject();

    emit sigTxCreate(resultObj);
}

void DapModuleWallet::rcvDefatultTxReply(const QVariant &rcvData)
{
    //TODO add queue processing

    QJsonObject rcvObj = QJsonDocument::fromJson(rcvData.toByteArray()).object();
    QJsonObject objResult = rcvObj["result"].toArray().first().toObject();

    QJsonObject reply;

    if(objResult.isEmpty() || rcvObj.contains("error"))
    {
        reply.insert("error", rcvObj["error"].toString());
        reply.insert("errorMessage", rcvObj["error"].toString());
    }
    else
    {
        reply.insert("toQueue", false);
        reply.insert("success", objResult["tx_create"].toBool());
        reply.insert("tx_hash", objResult["hash"].toString());
        reply.insert("message", "Transaction created.");
    }

    qDebug()<<reply;

    emit sigTxCreate(reply);
}

void DapModuleWallet::rcvCreateWallet(const QVariant &rcvData)
{
    qDebug()<<"Wallet created. Send signal to QML. RcvData: " << rcvData.toByteArray();
    updateWalletList();
    emit sigWalletCreate(rcvData);
}

void DapModuleWallet::rcvRemoveWallet(const QVariant &rcvData)
{
    emit sigWalletRemove(rcvData);
    
    // Force wallet list update to refresh statuses and paths
    updateWalletList();
}

QVariantMap DapModuleWallet::approveTx(QVariantMap data)
{
    QString amount = data.value("amount").toString();
    amount = amount.contains(".")?
             amount.indexOf(".") == amount.length()-1 ? amount + "0": amount : amount + ".0";
    QVariantMap balanceInfo = getAvailableBalance(data);
    QString availBalance = balanceInfo.value("availBalance").toString();

    DapErrors err = (DapErrors)balanceInfo.value("error").toInt();

    if(err == DAP_NO_ERROR)
    {
        if(availBalance != amount)
        {
            Dap::Coin availableBalance(availBalance);
            Dap::Coin amountValue(amount);
            QString result = (availableBalance - amountValue).toCoinsString();
            if(result.isEmpty() || result == "0" || result == "0.0" || result == "0.00")
                err = DAP_NOT_ENOUGHT_TOKENS;
        }

        QVariantMap mapResult;
        mapResult.insert("error", (int)err);
        mapResult.insert("availBalance", availBalance);

        return mapResult;
    }

    return balanceInfo;
}

void DapModuleWallet::sendTx(QVariantMap data)
{
    QString net           = data.value("network").toString();
    QString walletName    = data.value("wallet_from").toString();
    QString addrTo        = data.value("wallet_to").toString();
    QString amount        = data.value("amount").toString();
    QString sendTicker    = data.value("send_ticker").toString();
    QString userFee       = data.value("validator_fee").toString();

    const auto& feeInfo = s_serviceCtrl->getDataManager()->getFee(net);
    QString fee           = feeInfo.validatorFee.value("median_fee_coins");

    MathWorker mathWorker;
    amount = mathWorker.balanceToCoins(mathWorker.coinsToBalance(amount)).toString();
    QString validatorFee         = userFee.isEmpty() || userFee == "0.0" ? fee : userFee;
    QString validatorFeeDatoshi  = mathWorker.coinsToBalance(validatorFee).toString();

    auto& wallets = getWalletsInfo();
    QString nodeMode = DapNodeMode::getNodeModeString();
    QString url = DapNodeMode::getNodeUrl();
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, net}
                           ,{Dap::KeysParam::WALLET_NAME, walletName}
                           ,{Dap::KeysParam::ADDR, addrTo}
                           ,{Dap::KeysParam::TOKEN_NAME, sendTicker}
                           ,{Dap::KeysParam::AMOUNT, amount}
                           ,{Dap::KeysParam::FEE, validatorFeeDatoshi}
                           ,{Dap::KeysParam::NODE_URL, url}
                           ,{Dap::KeysParam::NODE_MODE_KEY, nodeMode}};
    createTx(request);
}

void DapModuleWallet::setWalletTokenModel(const QString& network)
{
    auto model = m_infoWallet->getModel(network);

    m_tokenModel->setDataFromOtherModel(model->getData());

    emit tokenModelChanged();
}

QString DapModuleWallet::getAddressWallet(const QString &network, const QString& walletName) const
{
    auto& walletsInfo = getWalletsInfo();
    QString name = walletName.isEmpty() ? getCurrentWallet().second : walletName;
    if(!walletsInfo.contains(name))
    {
        return QString();
    }
    const auto& info = walletsInfo[name];
    if(!info.walletInfo.contains(network))
    {
        return QString();
    }
    return info.walletInfo[network].address;
}

QString DapModuleWallet::getCurrentAddressWallet() const
{
    auto& walletsInfo = getWalletsInfo();
    QString name = getCurrentWallet().second;
    if(!walletsInfo.contains(name))
    {
        return QString();
    }
    const auto& info = walletsInfo[name];
    QString network = getCurrentNetworkName();
    if(!info.walletInfo.contains(network))
    {
        return QString();
    }
    return info.walletInfo[network].address;
}

QString DapModuleWallet::getCurrentWalletName() const
{
    return getCurrentWallet().second;
}

QString DapModuleWallet::getWalletStatus(const QString &walletName) const
{
    auto& walletsInfo = getWalletsInfo();

    if(!walletsInfo.contains(walletName))
    {
        return QString();
    }

    return walletsInfo.value(walletName).status;
}

QString DapModuleWallet::getCurrentNetworkName() const
{
    auto* walletsManager = getWalletManager();
    return walletsManager->getCurrentNetwork();
}

void DapModuleWallet::setCurrentNetworkName(const QString &name)
{
    qDebug() << QString("[DapModuleWallet] set current network %1").arg(name);
    auto* walletsManager = getWalletManager();
    walletsManager->setCurrentNetwork(name);
    ConfigDataManger().getSettings()->setValue("networkName", name);
    emit currentNetworkChanged();

    setWalletTokenModel(name);
}

int DapModuleWallet::getCurrentIndex() const
{
    return getCurrentWallet().first;
}

const QPair<int,QString>& DapModuleWallet::getCurrentWallet() const
{
    auto* walletsManager = getWalletManager();
    return walletsManager->getCurrentWallet();
}

void DapModuleWallet::setCurrentWallet(const QPair<int,QString>& wallet)
{
    setDataIsLoad(false);
    auto* walletsManager = getWalletManager();
    walletsManager->setCurrentWallet(wallet);
}

bool DapModuleWallet::isConteinListWallets(const QString& walletName)
{
    return getWalletManager()->getWalletsInfo().contains(walletName);
}

QVariantMap DapModuleWallet::exportWallet(const QString &walletName, const QString &exportPath)
{
    QVariantMap result;
    
    if(walletName.isEmpty())
    {
        result.insert("success", false);
        result.insert("error", tr("No wallet selected for export"));
        emit walletOperationError(tr("No wallet selected for export"));
        return result;
    }
    
    if(exportPath.isEmpty())
    {
        result.insert("success", false);
        result.insert("error", tr("Export path not provided"));
        emit walletOperationError(tr("Export path not provided"));
        return result;
    }
    
    auto& walletsInfo = getWalletsInfo();
    
    if(!walletsInfo.contains(walletName))
    {
        result.insert("success", false);
        result.insert("error", tr("Wallet '%1' not found").arg(walletName));
        emit walletOperationError(tr("Wallet '%1' not found").arg(walletName));
        return result;
    }
    
    QString fileName = convertFileUrlToLocalPath(exportPath);
    
    // Ensure .dwallet extension
    if(!fileName.endsWith(".dwallet", Qt::CaseInsensitive))
    {
        fileName += ".dwallet";
    }
    
    const auto& walletInfo = walletsInfo.value(walletName);
    QString sourcePath = walletInfo.path;
    
    if(!sourcePath.isEmpty() && !sourcePath.endsWith("/"))
    {
        sourcePath += "/";
    }
    sourcePath += walletName;
    
    // Check if source file exists without extension first, then try with .dwallet extension
    if(!QFile::exists(sourcePath))
    {
        QString sourcePathWithExt = sourcePath + ".dwallet";
        if(QFile::exists(sourcePathWithExt))
        {
            sourcePath = sourcePathWithExt;
        }
    }
    
    if(!QFile::exists(sourcePath))
    {
        result.insert("success", false);
        result.insert("error", tr("Source wallet file not found"));
        emit walletOperationError(tr("Source wallet file not found"));
        return result;
    }
    
    // Copy wallet file
    if(QFile::copy(sourcePath, fileName))
    {
        result.insert("success", true);
        result.insert("message", tr("Exported"));
        emit walletOperationSuccess(tr("Exported"));
    }
    else
    {
        result.insert("success", false);
        result.insert("error", tr("Export error"));
        emit walletOperationError(tr("Export error"));
    }
    
    return result;
}

QVariantMap DapModuleWallet::importWallet(const QString &importPath)
{
    if(importPath.isEmpty())
    {
        QVariantMap result;
        result.insert("success", false);
        result.insert("error", tr("Import path not provided"));
        emit walletOperationError(tr("Import path not provided"));
        return result;
    }
    
    QString fileName = convertFileUrlToLocalPath(importPath);
    
    QVariantMap result;
    QFileInfo fileInfo(fileName);
    
    if(!fileInfo.exists())
    {
        result.insert("success", false);
        result.insert("error", tr("Selected file does not exist"));
        emit walletOperationError(tr("Selected file does not exist"));
        return result;
    }
    
    if(fileInfo.suffix().toLower() != "dwallet")
    {
        result.insert("success", false);
        result.insert("error", tr("Invalid file format. Only .dwallet files are supported"));
        emit walletOperationError(tr("Invalid file format. Only .dwallet files are supported"));
        return result;
    }
    
    QString walletName = fileInfo.baseName();
    QString walletPath = Dap::WalletDefines::WalletStorage::WALLET_PATH;
    QString destinationPath = walletPath + QDir::separator() + fileInfo.fileName(); // Keep the .dwallet extension
    
    // Check if wallet already exists
    if(QFile::exists(destinationPath))
    {
        result.insert("success", false);
        result.insert("error", tr("Wallet with name '%1' already exists").arg(walletName));
        emit walletOperationError(tr("Wallet with name '%1' already exists").arg(walletName));
        return result;
    }
    
    // Create destination directory if it doesn't exist
    QDir().mkpath(walletPath);
    
    // Copy wallet file
    if(QFile::copy(fileName, destinationPath))
    {
        updateWalletList();
        result.insert("success", true);
        result.insert("message", tr("Imported"));
        emit walletOperationSuccess(tr("Imported"));
        qDebug() << "[DapModuleWallet] Wallet imported:" << walletName;
    }
    else
    {
        result.insert("success", false);
        result.insert("error", tr("Import error"));
        emit walletOperationError(tr("Import error"));
        qDebug() << "[DapModuleWallet] Failed to import wallet:" << walletName;
    }
    
    return result;
}

QString DapModuleWallet::convertFileUrlToLocalPath(const QString& filePath)
{
    QString path = filePath;
    
    // Handle file:// URL format if present
    if(path.startsWith("file:///"))
    {
        path = QUrl(path).toLocalFile();
    }
    else if(path.startsWith("file://"))
    {
        path = QUrl(path).toLocalFile();
    }
    
    return path;
}

DapWalletsManager* DapModuleWallet::getWalletManager() const
{
    Q_ASSERT_X(s_serviceCtrl, "DapModuleWallet", "ModuleController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager(), "DapModuleWallet", "ManagerController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager()->getWalletManager(), "DapModuleWallet", "WalletManager not found");
    return s_serviceCtrl->getDataManager()->getWalletManager();
}

void DapModuleWallet::rcvPasswordCreated(const QVariant &rcvData)
{
    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());

    QString result = byteArrayData.constData();
    emit passwordCreated(result);
}

void DapModuleWallet::checkCurrentNetwork()
{
    QString currentNetwork = getCurrentNetworkName();
    QString newNetwork;
    QStringList netList = getNetworkList();
    if(netList.isEmpty())
    {
        return;
    }
    if(currentNetwork.isEmpty())
    {
        newNetwork = getSavedNetwork();
    }
    else if(!netList.contains(currentNetwork))
    {
        newNetwork = netList.first();
    }

    if(newNetwork.isEmpty())
    {
        newNetwork = netList.first();
    }

    if(currentNetwork != newNetwork)
    {
        setCurrentNetworkName(newNetwork);
    }
}

void DapModuleWallet::rcvActivateOrDeActivateNode(const QVariant &rcvData)
{
    emit rcvActivateOrDeactivateReply(rcvData);
}

const QStringList &DapModuleWallet::getNetworkList() const
{
    return s_serviceCtrl->getDataManager()->getNetworkList();
}
