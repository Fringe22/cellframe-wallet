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

// Android JNI imports for Content URI handling
#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QJniEnvironment>
#include <QCoreApplication>
#endif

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
        
        // Check if wallet belongs to node - node wallets cannot be removed
        if(walletsInfo.value(wallet).isNodeWallet)
        {
            qDebug() << "[DapModuleWallet::removeWallet] ERROR: Cannot remove node wallet:" << wallet;
            emit walletOperationError(tr("Remove error"));
            return;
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
    qDebug() << "[DapModuleWallet::exportWallet] Wallet name:" << walletName;
    qDebug() << "[DapModuleWallet::exportWallet] Export path:" << exportPath;
    
    QVariantMap result;
    
    if(walletName.isEmpty())
    {
        qDebug() << "[DapModuleWallet::exportWallet] ERROR: Wallet name is empty";
        result.insert("success", false);
        result.insert("error", tr("No wallet selected for export"));
        emit walletOperationError(tr("No wallet selected for export"));
        return result;
    }
    
    if(exportPath.isEmpty())
    {
        qDebug() << "[DapModuleWallet::exportWallet] ERROR: Export path is empty";
        result.insert("success", false);
        result.insert("error", tr("Export path not provided"));
        emit walletOperationError(tr("Export path not provided"));
        return result;
    }
    
    auto& walletsInfo = getWalletsInfo();
    qDebug() << "[DapModuleWallet::exportWallet] Available wallets count:" << walletsInfo.size();
    
    if(!walletsInfo.contains(walletName))
    {
        qDebug() << "[DapModuleWallet::exportWallet] ERROR: Wallet not found in walletsInfo";
        qDebug() << "[DapModuleWallet::exportWallet] Available wallet names:" << walletsInfo.keys();
        result.insert("success", false);
        result.insert("error", tr("Wallet '%1' not found").arg(walletName));
        emit walletOperationError(tr("Wallet '%1' not found").arg(walletName));
        return result;
    }

    const auto& walletInfo = walletsInfo.value(walletName);
    qDebug() << "[DapModuleWallet::exportWallet] Wallet info isNodeWallet:" << walletInfo.isNodeWallet;
    
    // Check if wallet belongs to node - node wallets cannot be exported
    if(walletInfo.isNodeWallet)
    {
        qDebug() << "[DapModuleWallet::exportWallet] ERROR: Cannot export node wallet";
        result.insert("success", false);
        result.insert("error", tr("Export error"));
        emit walletOperationError(tr("Export error"));
        return result;
    }
    
    QString fileName = convertFileUrlToLocalPath(exportPath);
    qDebug() << "[DapModuleWallet::exportWallet] Converted file path:" << fileName;
    
    // For content URIs, don't add extension as it's handled by the system
    // For regular file paths, ensure .dwallet extension
    if(!fileName.startsWith("content://"))
    {
        if(!fileName.endsWith(".dwallet", Qt::CaseInsensitive))
        {
            fileName += ".dwallet";
            qDebug() << "[DapModuleWallet::exportWallet] Added .dwallet extension:" << fileName;
        }
    }
    else
    {
        qDebug() << "[DapModuleWallet::exportWallet] Content URI detected, not adding extension:" << fileName;
    }
    
    qDebug() << "[DapModuleWallet::exportWallet] Wallet info path:" << walletInfo.path;
    qDebug() << "[DapModuleWallet::exportWallet] Wallet info name:" << walletInfo.walletName;
    qDebug() << "[DapModuleWallet::exportWallet] Wallet info status:" << walletInfo.status;
    
    QString sourcePath = walletInfo.path;
    
    if(!sourcePath.isEmpty() && !sourcePath.endsWith("/"))
    {
        sourcePath += "/";
    }
    sourcePath += walletName;
    qDebug() << "[DapModuleWallet::exportWallet] Initial source path:" << sourcePath;
    
    // Check if source file exists without extension first, then try with .dwallet extension
    if(!QFile::exists(sourcePath))
    {
        qDebug() << "[DapModuleWallet::exportWallet] Source file without extension not found, trying with .dwallet";
        QString sourcePathWithExt = sourcePath + ".dwallet";
        qDebug() << "[DapModuleWallet::exportWallet] Checking path with extension:" << sourcePathWithExt;
        if(QFile::exists(sourcePathWithExt))
        {
            sourcePath = sourcePathWithExt;
            qDebug() << "[DapModuleWallet::exportWallet] Found source file with extension:" << sourcePath;
        }
        else
        {
            qDebug() << "[DapModuleWallet::exportWallet] Source file with extension also not found";
        }
    }
    else
    {
        qDebug() << "[DapModuleWallet::exportWallet] Source file found without extension:" << sourcePath;
    }
    
    if(!QFile::exists(sourcePath))
    {
        qDebug() << "[DapModuleWallet::exportWallet] ERROR: Final source file not found:" << sourcePath;
        result.insert("success", false);
        result.insert("error", tr("Source wallet file not found"));
        emit walletOperationError(tr("Source wallet file not found"));
        return result;
    }
    
    // Check source file size
    QFileInfo sourceFileInfo(sourcePath);
    qint64 sourceSize = sourceFileInfo.size();
    qDebug() << "[DapModuleWallet::exportWallet] Source file size:" << sourceSize << "bytes";
    qDebug() << "[DapModuleWallet::exportWallet] Source file readable:" << sourceFileInfo.isReadable();
    qDebug() << "[DapModuleWallet::exportWallet] Source file permissions:" << sourceFileInfo.permissions();
    
    if(sourceSize == 0)
    {
        qDebug() << "[DapModuleWallet::exportWallet] WARNING: Source file is empty!";
    }
    
    // Check destination directory
    QFileInfo destFileInfo(fileName);
    QString destDir = destFileInfo.absolutePath();
    qDebug() << "[DapModuleWallet::exportWallet] Destination directory:" << destDir;
    qDebug() << "[DapModuleWallet::exportWallet] Destination directory exists:" << QDir(destDir).exists();
    qDebug() << "[DapModuleWallet::exportWallet] Destination directory writable:" << QFileInfo(destDir).isWritable();
    
    // Remove destination file if it exists
    if(QFile::exists(fileName))
    {
        qDebug() << "[DapModuleWallet::exportWallet] Destination file already exists, removing:" << fileName;
        if(!QFile::remove(fileName))
        {
            qDebug() << "[DapModuleWallet::exportWallet] ERROR: Failed to remove existing destination file";
        }
    }
    
    // Copy wallet file
    qDebug() << "[DapModuleWallet::exportWallet] Attempting to copy from:" << sourcePath;
    qDebug() << "[DapModuleWallet::exportWallet] Attempting to copy to:" << fileName;
    
    bool copySuccess = false;
    
    // Copy wallet file using appropriate method based on path type
    if(fileName.startsWith("content://"))
    {
#ifdef Q_OS_ANDROID
        qDebug() << "[DapModuleWallet::exportWallet] Using Android Content URI copy";
        copySuccess = copyFileToContentUri(sourcePath, fileName);
#else
        qDebug() << "[DapModuleWallet::exportWallet] ERROR: Content URI not supported on this platform";
        copySuccess = false;
#endif
    }
    else
    {
        qDebug() << "[DapModuleWallet::exportWallet] Using regular file copy";
        copySuccess = QFile::copy(sourcePath, fileName);
    }
    
    if(copySuccess)
    {
        qDebug() << "[DapModuleWallet::exportWallet] Copy successful!";
        
        // Verify copied file size
        QFileInfo copiedFileInfo(fileName);
        qint64 copiedSize = copiedFileInfo.size();
        qDebug() << "[DapModuleWallet::exportWallet] Copied file size:" << copiedSize << "bytes";
        
        if(copiedSize != sourceSize)
        {
            qDebug() << "[DapModuleWallet::exportWallet] WARNING: Copied file size differs from source!";
            qDebug() << "[DapModuleWallet::exportWallet] Source size:" << sourceSize << "Copied size:" << copiedSize;
        }
        
        result.insert("success", true);
        result.insert("message", tr("Exported"));
        emit walletOperationSuccess(tr("Exported"));
        qDebug() << "[DapModuleWallet::exportWallet] Export completed successfully";
    }
    else
    {
        qDebug() << "[DapModuleWallet::exportWallet] ERROR: Copy failed";
        qDebug() << "[DapModuleWallet::exportWallet] Source exists:" << QFile::exists(sourcePath);
        qDebug() << "[DapModuleWallet::exportWallet] Destination dir writable:" << QFileInfo(destDir).isWritable();
        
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
        result.insert("error", tr("Path not provided"));
        emit walletOperationError(tr("Path not provided"));
        return result;
    }
    
    QString fileName = convertFileUrlToLocalPath(importPath);
    
    QVariantMap result;
    QFileInfo fileInfo(fileName);
    
    if(!fileInfo.exists())
    {
        result.insert("success", false);
        result.insert("error", tr("File does not exist"));
        emit walletOperationError(tr("File does not exist"));
        return result;
    }
    
    if(fileInfo.suffix().toLower() != "dwallet")
    {
        result.insert("success", false);
        result.insert("error", tr("Invalid file format"));
        emit walletOperationError(tr("Invalid file format"));
        return result;
    }
    
    QString walletName = fileInfo.baseName();
    QString walletPath = Dap::WalletDefines::WalletStorage::WALLET_PATH;
    QString destinationPath = walletPath + QDir::separator() + fileInfo.fileName(); // Keep the .dwallet extension
    
    // Check if wallet already exists
    if(QFile::exists(destinationPath))
    {
        result.insert("success", false);
        result.insert("error", tr("Wallet already exists").arg(walletName));
        emit walletOperationError(tr("Wallet already exists").arg(walletName));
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

// copyToContentUri function removed - no longer needed with manifest permissions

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

#ifdef Q_OS_ANDROID
// Static instance for JNI callback
static DapModuleWallet* s_walletModuleInstance = nullptr;

void DapModuleWallet::exportWalletWithAndroidIntent(const QString& walletName)
{
    // Store current wallet name for callback
    m_currentExportWallet = walletName;
    s_walletModuleInstance = this;
    
    try {
        // Get Android Activity
        QJniObject activity = QJniObject::callStaticObjectMethod("org/qtproject/qt/android/QtNative", 
                                                                 "activity", 
                                                                 "()Landroid/app/Activity;");
        if (!activity.isValid()) {
            qDebug() << "[DapModuleWallet::exportWalletWithAndroidIntent] ERROR: Failed to get Android activity";
            emit walletOperationError(tr("System error"));
            return;
        }
        
        // Store wallet name in activity intent for retrieval in onActivityResult
        QJniObject currentIntent = activity.callObjectMethod("getIntent", "()Landroid/content/Intent;");
        if (currentIntent.isValid()) {
            currentIntent.callObjectMethod("putExtra", "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
                                         QJniObject::fromString("walletName").object<jstring>(),
                                         QJniObject::fromString(walletName).object<jstring>());
        }
        
        // Create ACTION_CREATE_DOCUMENT Intent
        QJniObject intent = QJniObject("android/content/Intent", "(Ljava/lang/String;)V", 
                                      QJniObject::fromString("android.intent.action.CREATE_DOCUMENT").object<jstring>());
        
        // Add category OPENABLE
        intent.callObjectMethod("addCategory", "(Ljava/lang/String;)Landroid/content/Intent;", 
                               QJniObject::fromString("android.intent.category.OPENABLE").object<jstring>());
        
        // Set MIME type for .dwallet files
        intent.callObjectMethod("setType", "(Ljava/lang/String;)Landroid/content/Intent;", 
                               QJniObject::fromString("application/octet-stream").object<jstring>());
        
        // Set suggested filename
        QString suggestedName = walletName + ".dwallet";
        intent.callObjectMethod("putExtra", "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
                               QJniObject::fromString("android.intent.extra.TITLE").object<jstring>(),
                               QJniObject::fromString(suggestedName).object<jstring>());
        
        // Start activity for result
        jint requestCode = 12345; // Unique request code for wallet export
        activity.callMethod<void>("startActivityForResult", "(Landroid/content/Intent;I)V", 
                                 intent.object<jobject>(), requestCode);
        
    } catch (const std::exception& e) {
        qDebug() << "[DapModuleWallet::exportWalletWithAndroidIntent] Exception:" << e.what();
        emit walletOperationError(tr("Export error"));
    } catch (...) {
        qDebug() << "[DapModuleWallet::exportWalletWithAndroidIntent] Unknown exception occurred";
        emit walletOperationError(tr("Export error"));
    }
}

// JNI callback function
extern "C" JNIEXPORT void JNICALL
Java_com_cellframe_wallet_WalletExportActivity_handleExportResult(JNIEnv *env, jclass clazz, jstring walletName, jstring contentUri)
{
    if (!s_walletModuleInstance) {
        qDebug() << "[JNI] handleExportResult: No wallet module instance available";
        return;
    }
    
    const char* walletNameStr = env->GetStringUTFChars(walletName, nullptr);
    const char* contentUriStr = env->GetStringUTFChars(contentUri, nullptr);
    
    QString qWalletName = QString::fromUtf8(walletNameStr);
    QString qContentUri = QString::fromUtf8(contentUriStr);
    
    // Call the actual export function
    s_walletModuleInstance->handleAndroidExportResult(qWalletName, qContentUri);
    
    env->ReleaseStringUTFChars(walletName, walletNameStr);
    env->ReleaseStringUTFChars(contentUri, contentUriStr);
}

void DapModuleWallet::handleAndroidExportResult(const QString& walletName, const QString& contentUri)
{
    // Get wallet info
    auto& walletsInfo = getWalletsInfo();
    if(!walletsInfo.contains(walletName))
    {
        qDebug() << "[DapModuleWallet::handleAndroidExportResult] ERROR: Wallet not found:" << walletName;
        emit walletOperationError(tr("Wallet not found"));
        return;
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
        qDebug() << "[DapModuleWallet::handleAndroidExportResult] ERROR: Final source file not found:" << sourcePath;
        emit walletOperationError(tr("Wallet file not found"));
        return;
    }
    
    // Copy file to Content URI
    if (copyFileToContentUri(sourcePath, contentUri)) {
        emit walletOperationSuccess(tr("Exported"));
    } else {
        qDebug() << "[DapModuleWallet::handleAndroidExportResult] ERROR: Failed to copy wallet file";
        emit walletOperationError(tr("Export error"));
    }
}

bool DapModuleWallet::copyFileToContentUri(const QString& sourcePath, const QString& contentUri)
{
    try {
        // Get Android Context
        QJniObject activity = QJniObject::callStaticObjectMethod("org/qtproject/qt/android/QtNative", 
                                                                 "activity", 
                                                                 "()Landroid/app/Activity;");
        if (!activity.isValid()) {
            qDebug() << "[DapModuleWallet::copyFileToContentUri] ERROR: Failed to get Android activity";
            return false;
        }
        
        // Get ContentResolver
        QJniObject contentResolver = activity.callObjectMethod("getContentResolver", "()Landroid/content/ContentResolver;");
        if (!contentResolver.isValid()) {
            qDebug() << "[DapModuleWallet::copyFileToContentUri] ERROR: Failed to get ContentResolver";
            return false;
        }
        
        // Parse Content URI
        QJniObject uri = QJniObject::callStaticObjectMethod("android/net/Uri", "parse", "(Ljava/lang/String;)Landroid/net/Uri;",
                                                           QJniObject::fromString(contentUri).object<jstring>());
        if (!uri.isValid()) {
            qDebug() << "[DapModuleWallet::copyFileToContentUri] ERROR: Failed to parse URI";
            return false;
        }
        
        // Open OutputStream for writing
        QJniObject outputStream = contentResolver.callObjectMethod("openOutputStream", "(Landroid/net/Uri;)Ljava/io/OutputStream;", uri.object<jobject>());
        if (!outputStream.isValid()) {
            qDebug() << "[DapModuleWallet::copyFileToContentUri] ERROR: Failed to open OutputStream";
            return false;
        }
        
        // Read source file
        QFile sourceFile(sourcePath);
        if (!sourceFile.open(QIODevice::ReadOnly)) {
            qDebug() << "[DapModuleWallet::copyFileToContentUri] ERROR: Failed to open source file";
            outputStream.callMethod<void>("close", "()V");
            return false;
        }
        
        QByteArray data = sourceFile.readAll();
        sourceFile.close();
        
        // Get JNI Environment
        QJniEnvironment env;
        if (!env.isValid()) {
            qDebug() << "[DapModuleWallet::copyFileToContentUri] ERROR: Failed to get JNI environment";
            outputStream.callMethod<void>("close", "()V");
            return false;
        }
        
        // Create Java byte array
        jbyteArray javaByteArray = env->NewByteArray(data.size());
        if (!javaByteArray) {
            qDebug() << "[DapModuleWallet::copyFileToContentUri] ERROR: Failed to create Java byte array";
            outputStream.callMethod<void>("close", "()V");
            return false;
        }
        
        // Copy data to Java array
        env->SetByteArrayRegion(javaByteArray, 0, data.size(), reinterpret_cast<const jbyte*>(data.constData()));
        
        // Write data to OutputStream
        outputStream.callMethod<void>("write", "([B)V", javaByteArray);
        outputStream.callMethod<void>("flush", "()V");
        outputStream.callMethod<void>("close", "()V");
        
        // Clean up resources
        env->DeleteLocalRef(javaByteArray);
        
        return true;
        
    } catch (const std::exception& e) {
        qDebug() << "[DapModuleWallet::copyFileToContentUri] Exception:" << e.what();
        return false;
    } catch (...) {
        qDebug() << "[DapModuleWallet::copyFileToContentUri] Unknown exception occurred";
        return false;
    }
}


#endif
