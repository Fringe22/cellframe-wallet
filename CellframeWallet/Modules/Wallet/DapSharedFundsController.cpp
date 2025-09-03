#include "DapSharedFundsController.h"
#include "handlers/Factory/DapTaskRunner.h"
#include "DapTransactionRunner.h"
#include "Helpers/CommandKeys.h"
#include "node_globals/NodeGlobals.h"
#include "DapWalletPathDefines.h"
#include "Workers/mathworker.h"
#include <QJsonDocument>
#include <QJsonObject>
#include "../../DapServiceController.h"
#include "DataManager/DapDataManager.h"

DapSharedFundsController::DapSharedFundsController(DapServiceController *serviceCtrl, QObject *parent)
    : QObject(parent),
      m_sharedFundsModel(new DapSharedFundsModel(this)),
      m_sharedFundsProxyModel(new DapSharedFundsProxyModel(this)),
      s_serviceCtrl(serviceCtrl),
      m_isTabActive(false),
      m_isFirstUpdateAfterActivation(true)
{
    // Set source model for proxy model
    m_sharedFundsProxyModel->setSourceModel(m_sharedFundsModel);

    // Initialize update timer for auto-refresh every minute
    m_updateTimer = new QTimer(this);
    m_updateTimer->setInterval(60000); // 60 seconds = 1 minute
    connect(m_updateTimer, &QTimer::timeout, this, &DapSharedFundsController::onUpdateTimer);
}

DapSharedFundsController::~DapSharedFundsController()
{
    // Stop the update timer
    if (m_updateTimer)
    {
        m_updateTimer->stop();
    }

    qDebug() << "[DapSharedFundsController] Destroyed, timer stopped";
}

void DapSharedFundsController::sharedHold(const QVariantMap &args)
{

    QString net = args.value("network").toString();
    QString walletAddr = args.value("wallet_address").toString();
    QString tokenTicker = args.value("token").toString();
    QString amount = args.value("amount").toString();
    QString userFee = args.value("fee").toString();
    QString signsMinimum = args.value("signs_minimum").toString();
    QString pkeyHashes = args.value("pkey_hashes").toString();
    QString tag = args.value("tag").toString();
    QString walletName = args.value("wallet_name").toString();

    if (net.isEmpty() || walletAddr.isEmpty() || tokenTicker.isEmpty() ||
        amount.isEmpty() || signsMinimum.isEmpty() || pkeyHashes.isEmpty() ||
        walletName.isEmpty())
    {
        qWarning() << "[DapSharedFundsController] Missing required parameters for sharedHold";
        return;
    }

    QString validatorFee = userFee.isEmpty() || userFee == "0.0" ? "0.001" : userFee;

    MathWorker mathWorker;
    amount = mathWorker.balanceToCoins(mathWorker.coinsToBalance(amount)).toString();

    QVariantMap request = {
        {Dap::KeysParam::NETWORK_NAME, net},
        {Dap::KeysParam::WALLET_ADDRESS, walletAddr},
        {Dap::KeysParam::WALLET_NAME, walletName},
        {Dap::KeysParam::TOKEN_TICKER, tokenTicker},
        {Dap::KeysParam::AMOUNT, amount},
        {Dap::KeysParam::FEE, validatorFee},
        {Dap::KeysParam::SIGNS_MINIMUM, signsMinimum},
        {Dap::KeysParam::PKEY_HASHES, pkeyHashes},
        {Dap::KeysParam::TAG, tag},
        {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()},
        {Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH},
        {Dap::KeysParam::NODE_MODE_KEY, DapNodeMode::getNodeModeString()}};

    DapTransactionRunner::run(
        {"DapSharedHoldCommand", "DapTxSharedHold"},
        request,
        this,
        &DapSharedFundsController::rcvSharedHold);
}

void DapSharedFundsController::sharedRefill(const QVariantMap &args)
{

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    request.insert(Dap::KeysParam::NODE_MODE_KEY, DapNodeMode::getNodeModeString());

    DapTaskRunner::run("DapTxSharedRefill", request, this, &DapSharedFundsController::rcvSharedRefill);
}

void DapSharedFundsController::sharedTake(const QVariantMap &args)
{

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    request.insert(Dap::KeysParam::NODE_MODE_KEY, DapNodeMode::getNodeModeString());

    DapTaskRunner::run("DapTxSharedTake", request, this, &DapSharedFundsController::rcvSharedTake);
}

void DapSharedFundsController::sharedSign(const QVariantMap &args)
{

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    request.insert(Dap::KeysParam::NODE_MODE_KEY, DapNodeMode::getNodeModeString());

    DapTaskRunner::run("DapTxSharedSign", request, this, &DapSharedFundsController::rcvSharedSign);
}

void DapSharedFundsController::sharedInfo(const QVariantMap &args)
{

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());

    DapTaskRunner::run("DapWalletSharedInfoCommand", request, this, &DapSharedFundsController::rcvSharedInfo);
}

void DapSharedFundsController::sharedList(const QVariantMap &args)
{

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());

    DapTaskRunner::run("DapWalletSharedListCommand", request, this, &DapSharedFundsController::rcvSharedList);
}

void DapSharedFundsController::rcvSharedHold(const QVariant &rcvData)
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

    emit sigSharedHold(resultObj);
}

void DapSharedFundsController::rcvSharedRefill(const QVariant &rcvData)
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

    emit sigSharedRefill(resultObj);
}

void DapSharedFundsController::rcvSharedTake(const QVariant &rcvData)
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

    emit sigSharedTake(resultObj);
}

void DapSharedFundsController::rcvSharedSign(const QVariant &rcvData)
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

    emit sigSharedSign(resultObj);
}

void DapSharedFundsController::rcvSharedInfo(const QVariant &rcvData)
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

    // Update account details (third layer)
    if (m_sharedFundsModel && !m_pendingDetailRequests.isEmpty())
    {
        // Handle both formats: result as array OR result.data as array
        QJsonArray dataArray;

        if (resultObj.contains("data"))
        {
            // Legacy format: result.data is array or object
            QJsonValue dataValue = resultObj["data"];
            if (dataValue.isObject())
            {
                // Handle case where data is a single object (e.g., empty or one item)
                QJsonObject dataObj = dataValue.toObject();
                if (!dataObj.isEmpty())
                {
                    dataArray = QJsonArray{dataObj};
                }
            }
        }
        else if (replyObj.value("result").isArray())
        {
            // New format: result is array directly
            dataArray = replyObj.value("result").toArray();
        }

        if (!dataArray.isEmpty())
        {

            for (const QJsonValue &value : dataArray)
            {
                if (value.isObject())
                {
                    QJsonObject obj = value.toObject();

                    QString txHash = obj["tx_hash"].toString();

                    // Get networks for this txHash from pending requests map (may be multiple)
                    const QList<QString> networks = m_pendingDetailRequests.values(txHash);
                    if (networks.isEmpty())
                    {
                        qWarning() << "[DapSharedFundsController] No networks found for txHash:" << txHash;
                        continue; // Skip this item
                    }

                    // Create details map for third layer
                    QVariantMap details;

                    // Parse tags
                    if (obj.contains("tags"))
                    {
                        QJsonArray tagsArray = obj["tags"].toArray();
                        if (!tagsArray.isEmpty())
                        {
                            details["tag"] = tagsArray[0].toString();
                        }
                        else
                        {
                            details["tag"] = "";
                        }
                    }

                    // Parse balance
                    if (obj.contains("balance"))
                    {
                        QJsonObject balanceObj = obj["balance"].toObject();
                        if (balanceObj.contains("coins"))
                        {
                            details["balance"] = balanceObj["coins"].toString();
                        }
                    }

                    // Parse token
                    if (obj.contains("token"))
                    {
                        QJsonObject tokenObj = obj["token"].toObject();
                        if (tokenObj.contains("ticker"))
                        {
                            details["token"] = tokenObj["ticker"].toString();
                        }
                    }

                    // Parse creator
                    if (obj.contains("creator"))
                    {
                        details["creator"] = obj["creator"].toString();
                    }

                    // Parse take_verify
                    if (obj.contains("take_verify"))
                    {
                        QJsonObject verifyObj = obj["take_verify"].toObject();
                        if (verifyObj.contains("signs_minimum"))
                        {
                            details["signatureThreshold"] = verifyObj["signs_minimum"].toInt();
                        }
                        if (verifyObj.contains("owner_hashes"))
                        {
                            QJsonArray hashesArray = verifyObj["owner_hashes"].toArray();
                            details["verificators"] = hashesArray.size();

                            QStringList ownersList;
                            for (const QJsonValue &ov : hashesArray)
                            {
                                ownersList << ov.toString();
                            }
                            details["ownerHashes"] = ownersList;
                        }
                    }

                    // Parse waiting operations
                    if (obj.contains("waiting_operations_count"))
                    {
                        details["waitingOperationsCount"] = obj["waiting_operations_count"].toInt();
                    }

                    // Parse tx_hash_final if provided
                    if (obj.contains("tx_hash_final"))
                    {
                        details["txHashFinal"] = obj["tx_hash_final"].toString();
                    }


                    // Update the account details for each pending network and remove each pair
                    for (const QString &networkName : networks)
                    {
                        m_sharedFundsModel->updateAccountDetails(txHash, networkName, details);
                        m_pendingDetailRequests.remove(txHash, networkName);
                    }
                }
            }
        }
        else
        {
            if (resultObj.contains("data"))
            {
                QJsonValue dataValue = resultObj["data"];
                if (dataValue.isObject())
                {
                    QJsonObject dataObj = dataValue.toObject();
                }
            }
        }
    }
}

void DapSharedFundsController::rcvSharedList(const QVariant &rcvData)
{

    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();

    // Parse the response and add networks/accounts (second layer)
    if (!m_sharedFundsModel)
    {
        return;
    }

    // Standard format: result is an object with data
    if (replyObj.contains("result") && replyObj.value("result").isObject())
    {
        QJsonObject resultObj = replyObj.value("result").toObject();

        if (resultObj.contains("data") && resultObj.value("data").isObject())
        {
            QJsonObject dataObj = resultObj.value("data").toObject();

            QString publicKeyHash = dataObj.value("pkey_hash").toString();

            if (dataObj.contains("tx_hashes") && dataObj.value("tx_hashes").isObject())
            {
                QJsonObject txHashesObj = dataObj.value("tx_hashes").toObject();

                for (auto it = txHashesObj.begin(); it != txHashesObj.end(); ++it)
                {
                    const QString networkName = it.key();
                    const QJsonArray txArray = it.value().toArray();

                    QStringList txHashes;
                    for (const QJsonValue &txValue : txArray)
                    {
                        QString txHash = txValue.toString();
                        if (!txHash.isEmpty())
                            txHashes.append(txHash);
                    }

                    if (!txHashes.isEmpty())
                    {
                        // Add networks and accounts to model (second layer)
                        m_sharedFundsModel->addNetworkAndAccounts(publicKeyHash, networkName, txHashes);

                        // Request details for each account (third layer)
                        for (const QString &txHash : txHashes)
                        {
                            m_pendingDetailRequests.insert(txHash, networkName);

                            QVariantMap infoArgs;
                            infoArgs.insert(Dap::KeysParam::NETWORK_NAME, networkName);
                            infoArgs.insert(Dap::KeysParam::TX_HASH, txHash);
                            infoArgs.insert(Dap::KeysParam::HASH_FORMAT, "hex");
                            sharedInfo(infoArgs);
                        }
                    }
                }
            }
        }
        return;
    }
}

void DapSharedFundsController::smartUpdateWalletsSharedFunds()
{

    // Get wallet manager to access wallet data directly
    auto walletManager = s_serviceCtrl->getDataManager()->getWalletManager();
    if (!walletManager)
    {
        qWarning() << "[DapSharedFundsController] Wallet manager not available";
        return;
    }

    // Get current wallets info
    auto walletsInfo = walletManager->getWalletsInfo();

    // Get current shared funds wallets from model
    QStringList currentModelWallets;
    if (m_sharedFundsModel)
    {
        currentModelWallets = m_sharedFundsModel->getCurrentWalletPublicKeys();
    }

    // Process wallets that need to be added or updated
    QStringList processedWallets;

    for (const QString &walletName : walletsInfo.keys())
    {
        auto walletItem = walletsInfo[walletName];

        // Skip wallets without public key hash
        if (walletItem.publicKeyHash.isEmpty())
        {
            continue;
        }

        // Check if this wallet exists in the model
        bool walletExistsInModel = currentModelWallets.contains(walletItem.publicKeyHash);

        if (walletExistsInModel)
        {

            // Check if wallet structure changed (networks added/removed)
            QStringList currentNetworks = m_sharedFundsModel->getCurrentWalletNetworks(walletItem.publicKeyHash);
            QStringList walletNetworks = walletItem.walletInfo.keys();

            // Sort for comparison
            currentNetworks.sort();
            walletNetworks.sort();

            QString combinationKey = QString("changed:%1").arg(walletName);
            if (!processedWallets.contains(combinationKey))
            {
                processedWallets.append(combinationKey);

                QVariantMap listArgs;
                listArgs.insert(Dap::KeysParam::PKEY_HASH, walletItem.publicKeyHash);
                sharedList(listArgs);
            }
        }
        else
        {

            // New wallet - create structure first, then request data
            m_sharedFundsModel->createWalletStructure(walletItem.publicKeyHash, walletItem.walletName, walletItem.path);

            QString combinationKey = QString("new:%1").arg(walletName);
            if (!processedWallets.contains(combinationKey))
            {
                processedWallets.append(combinationKey);

                QVariantMap listArgs;
                listArgs.insert(Dap::KeysParam::PKEY_HASH, walletItem.publicKeyHash);
                // NOTE: No network needed when querying by public key - returns all networks

                sharedList(listArgs);
            }
        }
    }

    // Remove wallets that no longer exist in system
    for (const QString &modelWallet : currentModelWallets)
    {
        bool walletStillExists = false;
        for (const QString &walletName : walletsInfo.keys())
        {
            if (walletsInfo[walletName].publicKeyHash == modelWallet)
            {
                walletStillExists = true;
                break;
            }
        }

        if (!walletStillExists)
        {
            m_sharedFundsModel->removeWalletItems(modelWallet);
        }
    }
}

void DapSharedFundsController::onUpdateTimer()
{
    // Only update if tab is active
    if (!m_isTabActive)
    {
        return;
    }

    // Use smart incremental update instead of full update
    smartUpdateWalletsSharedFunds();
}

void DapSharedFundsController::startAutoUpdate()
{
    if (m_updateTimer && m_isTabActive)
    {
        m_updateTimer->start();
    }
}

void DapSharedFundsController::stopAutoUpdate()
{
    if (m_updateTimer)
    {
        m_updateTimer->stop();
    }
}

void DapSharedFundsController::setUpdateInterval(int seconds)
{
    if (m_updateTimer)
    {
        bool wasActive = m_updateTimer->isActive();
        m_updateTimer->stop();
        m_updateTimer->setInterval(seconds * 1000); // Convert to milliseconds
        if (wasActive && m_isTabActive)
        {
            m_updateTimer->start();
        }
    }
}

void DapSharedFundsController::activateTab()
{

    m_isTabActive = true;
    m_isFirstUpdateAfterActivation = true;

    // Start timer for periodic updates
    if (m_updateTimer && !m_updateTimer->isActive())
    {
        m_updateTimer->start();
    }

    // Trigger initial data load using smart update
    smartUpdateWalletsSharedFunds();
}

void DapSharedFundsController::deactivateTab()
{

    m_isTabActive = false;

    // Stop timer to save resources
    if (m_updateTimer && m_updateTimer->isActive())
    {
        m_updateTimer->stop();
    }

    // Clear pending requests
    m_pendingDetailRequests.clear();
}

void DapSharedFundsController::setSelectedSharedFund(const QString &txHash, const QString &network)
{
    // Find the shared fund in the model
    if (m_sharedFundsModel)
    {
        for (int i = 0; i < m_sharedFundsModel->size(); ++i)
        {
            auto item = m_sharedFundsModel->getItem(i);
            if (item.txHash == txHash && item.network == network)
            {
                // Found the item, copy data to selected fund
                m_selectedSharedFund.publicKeyHash = item.publicKeyHash;
                m_selectedSharedFund.walletName = item.walletName;
                m_selectedSharedFund.walletPath = item.walletPath;
                m_selectedSharedFund.network = item.network;
                m_selectedSharedFund.txHash = item.txHash;
                m_selectedSharedFund.txHashFinal = item.txHashFinal;
                m_selectedSharedFund.tag = item.tag;
                m_selectedSharedFund.balance = item.balance;
                m_selectedSharedFund.token = item.token;
                m_selectedSharedFund.creator = item.creator;
                m_selectedSharedFund.signatureThreshold = item.signatureThreshold;
                m_selectedSharedFund.verificators = item.verificators;
                m_selectedSharedFund.waitingOperationsCount = item.waitingOperationsCount;
                m_selectedSharedFund.waitingOperationsHashes = item.waitingOperationsHashes;
                m_selectedSharedFund.ownerHashes = item.ownerHashes;
                m_selectedSharedFund.haveFunds = item.haveFunds;
                m_selectedSharedFund.isValid = true;

                qDebug() << "[DapSharedFundsController] Selected shared fund:" << txHash << "network:" << network;
                break;
            }
        }
    }
}

void DapSharedFundsController::clearSelectedSharedFund()
{
    m_selectedSharedFund = SelectedSharedFundData(); // Reset to default (all fields cleared, isValid = false)
    qDebug() << "[DapSharedFundsController] Cleared selected shared fund";
}

QVariantMap DapSharedFundsController::getSelectedSharedFundData() const
{
    QVariantMap data;

    if (m_selectedSharedFund.isValid)
    {
        data["publicKeyHash"] = m_selectedSharedFund.publicKeyHash;
        data["walletName"] = m_selectedSharedFund.walletName;
        data["walletPath"] = m_selectedSharedFund.walletPath;
        data["walletAddress"] = m_selectedSharedFund.walletAddress;
        data["network"] = m_selectedSharedFund.network;
        data["txHash"] = m_selectedSharedFund.txHash;
        data["txHashFinal"] = m_selectedSharedFund.txHashFinal;
        data["tag"] = m_selectedSharedFund.tag;
        data["balance"] = m_selectedSharedFund.balance;
        data["token"] = m_selectedSharedFund.token;
        data["creator"] = m_selectedSharedFund.creator;
        data["signatureThreshold"] = m_selectedSharedFund.signatureThreshold;
        data["verificators"] = m_selectedSharedFund.verificators;
        data["waitingOperationsCount"] = m_selectedSharedFund.waitingOperationsCount;
        data["waitingOperationsHashes"] = m_selectedSharedFund.waitingOperationsHashes;
        data["ownerHashes"] = m_selectedSharedFund.ownerHashes;
        data["haveFunds"] = m_selectedSharedFund.haveFunds;
    }

    return data;
}

void DapSharedFundsController::forceFullUpdate()
{

    // Clear model completely
    if (m_sharedFundsModel)
    {
        m_sharedFundsModel->clear();
    }

    // Reset first update flag to ensure clean state
    m_isFirstUpdateAfterActivation = true;

    // Use smart update instead of full update for better performance
    smartUpdateWalletsSharedFunds();
}

void DapSharedFundsController::onNetworkListChanged()
{

    // When networks change, we MUST do full refresh to avoid stale data
    if (m_isTabActive)
    {
        forceFullUpdate();
    }
    else
    {
        m_isFirstUpdateAfterActivation = true; // Force refresh on next activation
    }
}
