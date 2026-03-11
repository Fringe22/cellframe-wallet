#include "NodeGlobals.h"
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
#include <QJsonDocument>
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "DWalletController.h"
#include "handlers/Core/SessionRegistry.h"
#include "DapPlatformNotifier.h"

DapModuleWallet::DapModuleWallet(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_tokenModel(new DapTokensWalletModel())
    , m_walletModel(new DapListWalletsModel())
    , m_infoWallet(new DapInfoWalletModel())
    , m_walletHashManager(new WalletHashManager())
    , m_walletController(new DWalletController(this))
    , m_sharedFundsController(new DapSharedFundsController(s_serviceCtrl, this))
    , m_outdatedChecker(new DapWalletOutdatedChecker(parent))
{
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("walletModelList", m_walletModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("walletModelInfo", m_infoWallet);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("walletTokensModel", m_tokenModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("sharedFundsController", m_sharedFundsController);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("sharedFundsModel", m_sharedFundsController->getSharedFundsModel());
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("sharedFundsProxyModel", m_sharedFundsController->getSharedFundsProxyModel());
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("sharedFundsSelectedItemModel", m_sharedFundsController->getSelectedSharedFundModel());
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("sharedFundsOperationsProxyModel", m_sharedFundsController->getWaitingOperationsProxyModel());

    auto *dataManager = s_serviceCtrl->getDataManager();

    connect(dataManager, &DapDataManager::networkListChanged, this, &DapModuleWallet::checkCurrentNetwork);

    // React to actual node state changes (works for all modes: LOCAL, REMOTE, LIGHT)
    // When node becomes unavailable → enable cache
    // When node becomes available → cache will be disabled automatically when live data arrives
    connect(m_modulesCtrl, &DapModulesController::nodeIsConnectedChanged, this, [this]()
    {
        bool nodeConnected = m_modulesCtrl->nodeIsConnected();

        // Node became unavailable — fall back to cache
        if (!nodeConnected && !isCachedData())
        {
            qDebug() << "[DapModuleWallet] Node unavailable — falling back to cache";
            getWalletManager()->fallbackToCache();

            // Re-populate UI from cached data
            if (isCachedData() && !getWalletsInfo().isEmpty())
            {
                walletListChangedSlot();
            }
        }
        // Node became available — live data will arrive and automatically transition from cache
    });

    auto *walletsManager = getWalletManager();

    connect(walletsManager, &DapWalletsManager::walletListChanged, this, &DapModuleWallet::walletListChangedSlot);
    connect(walletsManager, &DapWalletsManager::walletInfoChanged, this, &DapModuleWallet::walletInfoChangedSlot);
    connect(walletsManager, &DapWalletsManager::walletInfoUpdated, this, &DapModuleWallet::walletInfoUpdatedSlot);
    connect(walletsManager, &DapWalletsManager::walletRemoved, this, &DapModuleWallet::rcvRemoveWallet);
    connect(walletsManager, &DapWalletsManager::currentWalletChanged, this, &DapModuleWallet::currentWalletChangedSlot);
    connect(walletsManager, &DapWalletsManager::walletConfigSaveRequired, this, &DapModuleWallet::saveWalletConfig);
    connect(walletsManager, &DapWalletsManager::walletModelUpdateRequired, this, &DapModuleWallet::updateWalletModels);
    connect(walletsManager, &DapWalletsManager::cachedDataStateChanged, this, &DapModuleWallet::isCachedDataChanged);

    DapTransactionQueueController *controller =
        DapTransactionQueueController::getTransactionController();
    connect(controller, &DapTransactionQueueController::queueUpdated, this, [this](const QString &addr)
            { updateWalletInfo(); });

    connect(m_modulesCtrl, &DapModulesController::initDone, this, [this]()
            {
        qDebug() << "[DapModuleWallet] initDone";
        checkCurrentNetwork();

        // initCache() runs before the module is created, so the walletListChanged
        // signal is missed. If cached data is available, populate the UI now.
        if (isCachedData() && !getWalletsInfo().isEmpty())
        {
            qDebug() << "[DapModuleWallet] Populating UI from cached wallet data";
            walletListChangedSlot();
        }
    });

    // Connect to node mode change signal to reset outdated popup flag and clear wallet data
    connect(m_modulesCtrl, &DapModulesController::sigNodeModeChagned, this, [this] ()
    {
        qDebug() << "[DapModuleWallet] Node mode changed, clearing wallet data";
        if (m_outdatedChecker)
        {
            m_outdatedChecker->resetPopupShownFlag();
        }
        // Clear wallet models to remove stale data from previous mode
        m_walletModel->clear();
        m_infoWallet->clear();
        m_tokenModel->updateAllToken({});

        // Reset selection state so walletListChangedSlot triggers full wallet selection
        // (otherwise setCurrentWallet sees same wallet name and skips the update)
        m_isFirstUpdate = false;
        setCurrentWallet(-1);

        // configureService() already ran cleareAndUpdate() which loads cache
        // into m_walletsInfo. Re-populate UI from cached data if available,
        // so the user sees wallets while waiting for the new node connection.
        if (isCachedData() && !getWalletsInfo().isEmpty())
        {
            qDebug() << "[DapModuleWallet] Mode changed — restoring UI from cache";
            walletListChangedSlot();
        }
        else
        {
            // No cached data — show loader while new data loads
            setDataIsLoad(false);
        }
    });
    connect(dataManager->getFeeManager(), &DapFeeManagerBase::feeUpdated,
            this, &DapModuleWallet::slotFeeUpdated);

    // Connect wallet controller signals
    connect(m_walletController, &DWalletController::operationSuccess, this, &DapModuleWallet::walletOperationSuccess);
    connect(m_walletController, &DWalletController::operationError, this, &DapModuleWallet::walletOperationError);

    // Connect shared funds controller to wallet updates
    connect(walletsManager, &DapWalletsManager::walletListChanged, m_sharedFundsController, &DapSharedFundsController::smartUpdateWalletsSharedFunds);

    // Connect shared funds controller to network changes - CRITICAL!
    connect(dataManager, &DapDataManager::networkListChanged, m_sharedFundsController, &DapSharedFundsController::onNetworkListChanged);

    // Connect to network deletion for precise cleanup
    auto networkManager = dataManager->getNetworkManager();
    if (networkManager)
    {
        connect(networkManager, &DapNetworksManagerBase::deleteNetworksSignal, m_sharedFundsController, [this](const QStringList &deletedNetworks)
                {
            for (const QString &network : deletedNetworks)
            {
                qDebug() << "[DapModuleWallet] Network deleted:" << network << "- cleaning shared funds";
                m_sharedFundsController->getSharedFundsModel()->removeNetworkItems(network);
            } });
    }

    m_walletHashManager->setContext(m_modulesCtrl->getAppEngine()->rootContext());
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("walletHashManager", m_walletHashManager);

    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("walletOutdatedChecker", m_outdatedChecker);
}

DapModuleWallet::~DapModuleWallet()
{
    disconnect();

    delete m_walletController;
    delete m_walletHashManager;
    delete m_outdatedChecker;
    delete m_sharedFundsController;
    delete m_walletModel;
    delete m_infoWallet;
    delete m_tokenModel;
}

void DapModuleWallet::slotUpdateData()
{
    m_walletModel->clear();
    m_infoWallet->clear();
    m_tokenModel->updateAllToken({});

    // Node URL reset or data refresh — try to fall back to cache
    // so user sees wallet data while reconnecting.
    getWalletManager()->fallbackToCache();

    if (isCachedData() && !getWalletsInfo().isEmpty())
    {
        qDebug() << "[DapModuleWallet] Data update — restoring UI from cache";
        m_isFirstUpdate = false;
        setCurrentWallet(-1);
        walletListChangedSlot();
    }
    else
    {
        setDataIsLoad(false);
    }
}

void DapModuleWallet::slotFeeUpdated()
{
    emit sigFeeUpdated();
}

void DapModuleWallet::walletListChangedSlot()
{
    auto &walletsInfo = getWalletsInfo();

    // If no networks available AND no cached data AND no wallets in memory, clear wallet list
    if (getNetworkList().isEmpty() && !isCachedData() && walletsInfo.isEmpty())
    {
        m_walletModel->clear();
        m_infoWallet->clear();
        m_tokenModel->updateAllToken({});
        setCurrentWallet(-1);
        setDataIsLoad(true);
        emit listWalletChanged();
        return;
    }

    m_walletModel->updateWallets(walletsInfo);

    // For cached data, mark wallets as loaded so UI doesn't show infinite spinner
    if (isCachedData() && !walletsInfo.isEmpty())
    {
        setDataIsLoad(true);
    }

    int index = getIndexWallet(getCurrentWallet().second);
    if (!m_isFirstUpdate)
    {
        QString walletSaved = getSavedWallet();
        if (!walletsInfo.isEmpty())
        {
            if (!walletSaved.isEmpty())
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
            // No wallets - stop showing loader
            setDataIsLoad(true);
        }
        m_isFirstUpdate = true;
    }
    else if (walletsInfo.isEmpty())
    {
        setCurrentWallet(-1);
        // No wallets - stop showing loader
        setDataIsLoad(true);
    }
    else if (index == -1)
    {
        setCurrentWallet(0);
    }
    else
    {
        setCurrentWallet(index);
    }

    // In cached/offline mode, populate detail models directly from cache
    // (walletInfoChangedSlot won't fire without a node)
    {
        QString currentWalletName = getCurrentWallet().second;
        if (walletsInfo.contains(currentWalletName))
        {
            populateCachedDetailModels(walletsInfo[currentWalletName].walletInfo,
                                       getCurrentNetworkName());
        }
    }

    emit listWalletChanged();
    auto duplicateWallets = getWalletManager()->getDuplicateWallets();
    if (!m_isSendDoubleWallets && !duplicateWallets.isEmpty())
    {
        m_isSendDoubleWallets = true;
        emit duplicateWalletsAppeared(duplicateWallets);
    }
}

void DapModuleWallet::walletInfoChangedSlot(const QString &walletName, const QString &networkName)
{
    auto &walletsInfo = getWalletsInfo();

    if (walletsInfo.contains(walletName))
    {
        m_walletModel->updateWallet(walletsInfo.value(walletName));
        emit walletsModelChanged(walletName);
    }

    auto curWall = getCurrentWallet().second;
    if (curWall != walletName)
    {
        return;
    }

    if (walletsInfo.contains(curWall))
    {
        auto walletInfo = walletsInfo[curWall].walletInfo;

        m_infoWallet->updateModel(walletInfo);
        emit walletsModelChanged(walletName);

        QString currentNetwork = getCurrentNetworkName();
        setDataIsLoad(resolveNetworkLoadState(walletInfo, currentNetwork));
        setWalletTokenModel(currentNetwork);
    }
}

void DapModuleWallet::currentWalletChangedSlot()
{
    auto walletModel = getWalletsInfo();
    QString currentWalletName = getCurrentWallet().second;
    QString currentNetwork = getCurrentNetworkName();

    bool isLoad = false;
    if (walletModel.contains(currentWalletName))
    {
        auto walletInfo = walletModel[currentWalletName].walletInfo;
        isLoad = resolveNetworkLoadState(walletInfo, currentNetwork);
        populateCachedDetailModels(walletInfo, currentNetwork);
    }

    setDataIsLoad(isLoad);
    emit currentWalletChanged();
}

void DapModuleWallet::saveWalletConfig(const QString &walletName)
{
    ConfigDataManger().getSettings()->setValue("walletName", walletName);
}

void DapModuleWallet::updateWalletModels(const QString &walletName, const QString &networkName)
{
    if (!walletName.isEmpty())
    {
        auto &walletsInfo = getWalletsInfo();
        if (walletsInfo.contains(walletName))
        {
            auto walletInfo = walletsInfo[walletName].walletInfo;

            // In live mode, if walletInfo is empty, don't clear models — wait for data from node.
            if (walletInfo.isEmpty() && !isCachedData())
            {
                return;
            }

            m_infoWallet->updateModel(walletInfo);

            QString net = networkName.isEmpty() ? getCurrentNetworkName() : networkName;
            setDataIsLoad(resolveNetworkLoadState(walletInfo, net));
            setWalletTokenModel(net);
        }
    }
    else
    {
        qDebug() << "[DapModuleWallet::updateWalletModels] m_infoWallet->set empty model";
        m_infoWallet->updateModel({});
        setWalletTokenModel(networkName.isEmpty() ? getCurrentNetworkName() : networkName);
    }
}

const QMap<QString, CommonWallet::WalletInfo> &DapModuleWallet::getWalletsInfo() const
{
    auto *walletsManager = getWalletManager();
    return walletsManager->getWalletsInfo();
}

bool DapModuleWallet::isCachedData() const
{
    return getWalletManager()->isCachedData();
}

bool DapModuleWallet::resolveNetworkLoadState(
    const QMap<QString, CommonWallet::WalletNetworkInfo> &walletInfo,
    const QString &network) const
{
    if (!network.isEmpty() && walletInfo.contains(network))
    {
        return walletInfo[network].isLoad;
    }
    return isCachedData();
}

void DapModuleWallet::populateCachedDetailModels(
    const QMap<QString, CommonWallet::WalletNetworkInfo> &walletInfo,
    const QString &preferredNetwork)
{
    // Populate detail models if we have data — regardless of cached mode.
    // This ensures UI is updated immediately after transition from cache to live,
    // before the node sends fresh wallet info.
    if (walletInfo.isEmpty())
    {
        return;
    }

    m_infoWallet->updateModel(walletInfo);

    QString net = preferredNetwork;
    if ((net.isEmpty() || !walletInfo.contains(net)) && !walletInfo.isEmpty())
    {
        net = walletInfo.firstKey();
    }

    // Set current network so getCurrentAddressWallet() works
    if (getCurrentNetworkName() != net)
    {
        setCurrentNetworkName(net);
    }
    else
    {
        setWalletTokenModel(net);
    }

    setDataIsLoad(true);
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
    auto *walletsManager = getWalletManager();
    walletsManager->setCurrentWallet(index);
}

void DapModuleWallet::setCurrentWallet(const QString &walletName)
{
    auto *walletsManager = getWalletManager();
    walletsManager->setCurrentWallet(walletName);
}

int DapModuleWallet::getIndexWallet(const QString &walletName) const
{
    return getWalletManager()->getIndexWallet(walletName);
}

void DapModuleWallet::createTx(const QVariantMap &args)
{
    // Pass only user-provided bootstrap params
    // dataPath is a contextual param (filled by CommandRouter from current settings)
    AppCommandRunner::runUI("DapTxCreate", args, this, &DapModuleWallet::rcvCreateTx);
}

void DapModuleWallet::requestWalletTokenInfo(QStringList args)
{
}

void DapModuleWallet::createWallet(const QStringList &args)
{
    QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL ? Dap::NodeMode::LOCAL_MODE : Dap::NodeMode::REMOTE_MODE;
    QVariantMap request = {{Dap::KeysParam::NODE_MODE_KEY, nodeMode}, {Dap::KeysParam::WALLET_NAME, args[0]}, {Dap::KeysParam::SIGN, args[1]}, {Dap::KeysParam::HASH, args[2]}, {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}, {Dap::KeysParam::WALLET_PATH, Dap::WalletDefines::WalletStorage::WALLET_PATH}};
    bool isNode = false;
    int size = args.size();
    if (size >= 4)
    {
        QString location = args[3];
        if (location != "Wallet")
        {
            isNode = true;
        }
    }
    if (size == 5)
    {
        request.insert(Dap::KeysParam::WALLET_PASSWORD, args[4]);
    }
    if (size < 4)
    {
        qWarning() << "[DapModuleWallet] There is not enough data to send a request to create a wallet.";
        return;
    }
    if (isNode)
    {
        AppCommandRunner::runUI("DapCreateWalletNodeCommand", request, this, &DapModuleWallet::rcvCreateWallet);
    }
    else
    {
        AppCommandRunner::runUI("DapCreateWalletCommand", request, this, &DapModuleWallet::rcvCreateWallet);
    }
}

void DapModuleWallet::removeWallet(QStringList args)
{
    if (args.isEmpty())
    {
        return;
    }
    auto walletsInfo = getWalletsInfo();
    QVariantMap walletsList;
    for (const auto &wallet : args)
    {
        if (!walletsInfo.contains(wallet))
        {
            continue;
        }

        // Check if wallet belongs to node - node wallets cannot be removed
        if (walletsInfo.value(wallet).isNodeWallet)
        {
            qDebug() << "[DapModuleWallet::removeWallet] ERROR: Cannot remove node wallet:" << wallet;
            emit walletOperationError(tr("Remove error"));
            return;
        }

        QString path = walletsInfo.value(wallet).path;
        if (!path.isEmpty())
        {
            path += "/";
        }
        walletsList.insert(wallet, path);
    }
    getWalletManager()->removeWalletFromDisk(walletsList);
}

void DapModuleWallet::createPassword(QStringList args)
{
    if (args.isEmpty() && args.size() != 2)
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
    AppCommandRunner::runUI("DapCreatePassForWallet", request, this, &DapModuleWallet::rcvPasswordCreated);
}

void DapModuleWallet::activateOrDeactivateWallet(const QString &walletName,
                                                 const QString &target, const QString &pass,
                                                 const QString &ttl)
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
    if (!isNode)
    {
        QString walletPath = getWalletManager()->getWalletsInfo().value(walletName).path;
        request.insert(Dap::KeysParam::WALLET_PATH, walletPath);
    }

    AppCommandRunner::runUI("DapWalletActivateOrDeactivateCommand", request, this, &DapModuleWallet::rcvActivateOrDeActivateNode);
}

void DapModuleWallet::rcvCreateTx(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    QJsonObject resultObj = replyObj["result"].toObject();
    if (resultObj.contains(Dap::JsonKeys::NUMBER_ERROR))
    {
        int errorNumber = resultObj.value(Dap::JsonKeys::NUMBER_ERROR).toInt();
        if (errorNumber == 1)
        {
            return;
        }
    }

    // Notify about transaction result
    if (resultObj.value("success").toBool()) {
        bool toQueue = resultObj.value("toQueue").toBool();
        if (toQueue) {
            dapNotifyInfo(
                tr("Transaction placed in queue"));
        } else {
            dapNotifyInfo(
                tr("Transaction created successfully"));
        }
    } else if (resultObj.contains("error") || resultObj.contains("errorMessage")) {
        QString errMsg = resultObj.value("errorMessage").toString();
        if (errMsg.isEmpty())
            errMsg = resultObj.value("error").toString();
        dapNotifyError(
            tr("Transaction failed: %1").arg(errMsg));
    }

    emit sigTxCreate(resultObj);
}

void DapModuleWallet::rcvDefatultTxReply(const QVariant &rcvData)
{
    // TODO add queue processing

    QJsonObject rcvObj = QJsonDocument::fromJson(rcvData.toByteArray()).object();
    QJsonObject objResult = rcvObj["result"].toArray().at(0).toObject();

    QJsonObject reply;

    if (objResult.isEmpty() || rcvObj.contains("error"))
    {
        reply.insert("error", rcvObj["error"].toString());
        reply.insert("errorMessage", rcvObj["error"].toString());

        dapNotifyError(
            tr("Transaction failed: %1").arg(rcvObj["error"].toString()));
    }
    else
    {
        reply.insert("toQueue", false);
        reply.insert("success", objResult["tx_create"].toBool());
        reply.insert("tx_hash", objResult["hash"].toString());
        reply.insert("message", "Transaction created.");

        if (objResult["tx_create"].toBool()) {
            dapNotifyInfo(
                tr("Transaction created successfully"));
        }
    }

    qDebug() << reply;

    emit sigTxCreate(reply);
}

void DapModuleWallet::rcvCreateWallet(const QVariant &rcvData)
{
    qDebug() << "Wallet created. Send signal to QML. RcvData: " << rcvData.toByteArray();

    // Parse result and send notification
    QJsonObject json = QJsonDocument::fromJson(rcvData.toByteArray()).object();
    QJsonObject result = json["result"].toObject();
    if (result.value("success").toBool()) {
        QString walletName = result.value("walletName").toString();
        dapNotifyInfo(
            tr("Wallet '%1' created successfully").arg(walletName));
    } else if (json.contains("error")) {
        dapNotifyError(
            tr("Wallet creation failed: %1").arg(json["error"].toString()));
    }

    updateWalletList();
    emit sigWalletCreate(rcvData);
}

void DapModuleWallet::rcvRemoveWallet(const QVariant &rcvData)
{
    // Notify about wallet removal
    QJsonObject json = QJsonDocument::fromJson(rcvData.toByteArray()).object();
    QJsonObject result = json["result"].toObject();
    if (result.value("success").toBool()) {
        dapNotifyInfo(
            tr("Wallet removed successfully"));
    } else if (json.contains("error")) {
        dapNotifyError(
            tr("Wallet removal failed: %1").arg(json["error"].toString()));
    }

    emit sigWalletRemove(rcvData);

    // Force wallet list update to refresh statuses and paths
    updateWalletList();
}

QVariantMap DapModuleWallet::approveTx(QVariantMap data)
{
    QString amount = data.value("amount").toString();
    amount = amount.contains(".") ? amount.indexOf(".") == amount.length() - 1 ? amount + "0" : amount : amount + ".0";
    QVariantMap balanceInfo = getAvailableBalance(data);
    QString availBalance = balanceInfo.value("availBalance").toString();

    DapErrors err = (DapErrors)balanceInfo.value("error").toInt();

    if (err == DAP_NO_ERROR)
    {
        if (availBalance != amount)
        {
            Dap::Coin availableBalance(availBalance.toStdString());
            Dap::Coin amountValue(amount.toStdString());
            QString result = QString::fromStdString((availableBalance - amountValue).toCoinsString());
            if (result.isEmpty() || result == "0" || result == "0.0" || result == "0.00")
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
    QString net = data.value("network").toString();
    QString walletName = data.value("wallet_from").toString();
    QString addrTo = data.value("wallet_to").toString();
    QString amount = data.value("amount").toString();
    QString sendTicker = data.value("send_ticker").toString();
    QString userFee = data.value("validator_fee").toString();

    const auto &feeInfo = s_serviceCtrl->getDataManager()->getFee(net);
    QString fee = feeInfo.validatorFee.value("median_fee_coins");

    MathWorker mathWorker;
    QString amountDatoshi = mathWorker.coinsToBalance(amount).toString();
    QString validatorFee = userFee.isEmpty() || userFee == "0.0" ? fee : userFee;
    QString validatorFeeDatoshi = mathWorker.coinsToBalance(validatorFee).toString();

    // Bootstrap params - only user-provided transaction data
    // nodeUrl/nodeMode are contextual (filled by CommandRouter from current settings)
    QVariantMap request = {
        {Dap::KeysParam::NETWORK_NAME, net},
        {Dap::KeysParam::WALLET_NAME, walletName},
        {Dap::KeysParam::ADDR, addrTo},
        {Dap::KeysParam::TOKEN_NAME, sendTicker},
        {Dap::KeysParam::AMOUNT, amountDatoshi},
        {Dap::KeysParam::FEE, validatorFeeDatoshi}
    };
    createTx(request);
}

void DapModuleWallet::setWalletTokenModel(const QString &network)
{
    // Check if current wallet is active - if not, clear token model
    auto &walletsInfo = getWalletsInfo();
    QString currentWalletName = getCurrentWallet().second;
    if (walletsInfo.contains(currentWalletName))
    {
        QString status = walletsInfo.value(currentWalletName).status;
        // Only clear if explicitly non-Active (empty status means not yet loaded)
        if (status == "non-Active")
        {
            // Wallet is deactivated - clear token model by passing empty list
            m_tokenModel->setDataFromOtherModel({});
            emit tokenModelChanged();
            return;
        }
    }

    auto model = m_infoWallet->getModel(network);

    m_tokenModel->setDataFromOtherModel(model->getData());

    emit tokenModelChanged();
}

QString DapModuleWallet::getAddressWallet(const QString &network, const QString &walletName) const
{
    auto &walletsInfo = getWalletsInfo();
    QString name = walletName.isEmpty() ? getCurrentWallet().second : walletName;
    if (!walletsInfo.contains(name))
    {
        return QString();
    }
    const auto &info = walletsInfo[name];
    if (!info.walletInfo.contains(network))
    {
        return QString();
    }
    return info.walletInfo[network].address;
}

QString DapModuleWallet::getCurrentAddressWallet() const
{
    auto &walletsInfo = getWalletsInfo();
    QString name = getCurrentWallet().second;
    if (!walletsInfo.contains(name))
    {
        return QString();
    }
    const auto &info = walletsInfo[name];
    QString network = getCurrentNetworkName();
    if (!info.walletInfo.contains(network))
    {
        return QString();
    }
    return info.walletInfo[network].address;
}

QString DapModuleWallet::getCurrentPkeyWallet() const
{
    auto &walletsInfo = getWalletsInfo();
    QString name = getCurrentWallet().second;
    if (!walletsInfo.contains(name))
    {
        return QString();
    }
    return walletsInfo[name].publicKeyHash;
}

QString DapModuleWallet::getCurrentWalletName() const
{
    return getCurrentWallet().second;
}

QString DapModuleWallet::getWalletStatus(const QString &walletName) const
{
    auto &walletsInfo = getWalletsInfo();

    if (!walletsInfo.contains(walletName))
    {
        return QString();
    }

    return walletsInfo.value(walletName).status;
}

QString DapModuleWallet::getCurrentNetworkName() const
{
    auto *walletsManager = getWalletManager();
    return walletsManager->getCurrentNetwork();
}

void DapModuleWallet::setCurrentNetworkName(const QString &name)
{
    qDebug() << QString("[DapModuleWallet] set current network %1").arg(name);
    auto *walletsManager = getWalletManager();
    walletsManager->setCurrentNetwork(name);
    ConfigDataManger().getSettings()->setValue("networkName", name);
    emit currentNetworkChanged();

    setWalletTokenModel(name);
}

int DapModuleWallet::getCurrentIndex() const
{
    return getCurrentWallet().first;
}

const QPair<int, QString> &DapModuleWallet::getCurrentWallet() const
{
    auto *walletsManager = getWalletManager();
    return walletsManager->getCurrentWallet();
}

void DapModuleWallet::setCurrentWallet(const QPair<int, QString> &wallet)
{
    setDataIsLoad(false);
    auto *walletsManager = getWalletManager();
    walletsManager->setCurrentWallet(wallet);
}

bool DapModuleWallet::isConteinListWallets(const QString &walletName)
{
    return getWalletManager()->getWalletsInfo().contains(walletName);
}

QVariantMap DapModuleWallet::exportWallet(const QString &walletName, const QString &exportPath)
{
    QVariantMap result = m_walletController->exportWallet(walletName, exportPath);

    // Only emit signals if result is not empty (for non-async operations)
    if (!result.isEmpty())
    {
        if (result.value("success").toBool())
        {
            emit walletOperationSuccess(result.value("message").toString());
        }
        else
        {
            emit walletOperationError(result.value("error").toString());
        }
    }
    // For async operations (Android Intent), signals will be emitted via controller callbacks

    return result;
}

QVariantMap DapModuleWallet::importWallet(const QString &importPath)
{
    QVariantMap result = m_walletController->importWallet(importPath);

    // Only emit signals if result is not empty (for non-async operations)
    if (!result.isEmpty())
    {
        if (result.value("success").toBool())
        {
            updateWalletList();
            emit walletOperationSuccess(result.value("message").toString());
        }
        else
        {
            emit walletOperationError(result.value("error").toString());
        }
    }
    // For async operations (Android Intent), signals will be emitted via controller callbacks

    return result;
}

void DapModuleWallet::updateFee(const QString &network)
{
    auto feeManager = s_serviceCtrl->getDataManager()->getFeeManager();
    if (feeManager->isFeeNetEmpty(network))
        feeManager->requestFeeForNetwork(network);
}

DapWalletsManager *DapModuleWallet::getWalletManager() const
{
    Q_ASSERT_X(s_serviceCtrl, "DapModuleWallet", "ModuleController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager(), "DapModuleWallet", "ManagerController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager()->getWalletManager(), "DapModuleWallet", "WalletManager not found");
    return s_serviceCtrl->getDataManager()->getWalletManager();
}

void DapModuleWallet::updateWalletInfoByName(const QString &walletName)
{
    getWalletManager()->updateWalletInfo(walletName);
}

void DapModuleWallet::walletInfoUpdatedSlot(const QString &walletName)
{
    // auto info = getWalletManager()->getWalletsInfo();
    /// Wallet info updated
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
    if (netList.isEmpty())
    {
        return;
    }

    if (currentNetwork.isEmpty())
    {
        newNetwork = getSavedNetwork();
    }
    else if (!netList.contains(currentNetwork))
    {
        newNetwork = netList.first();
    }

    if (newNetwork.isEmpty())
    {
        newNetwork = netList.first();
    }

    if (currentNetwork != newNetwork)
    {
        setCurrentNetworkName(newNetwork);
    }

    if (!m_infoWallet->size())
    {
        walletInfoChangedSlot(getCurrentWalletName(), getCurrentNetworkName());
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
