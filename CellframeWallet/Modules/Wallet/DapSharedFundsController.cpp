#include "DapSharedFundsController.h"
#include "DapModuleWallet.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "Helpers/CommandKeys.h"
#include "NodeGlobals.h"
#include "DapWalletPathDefines.h"
#include "Workers/mathworker.h"
#include <QJsonDocument>
#include <QJsonObject>
#include "../../DapServiceController.h"
#include "DataManager/DapDataManager.h"
#include "DapNotificationController.h"

DapSharedFundsController::DapSharedFundsController(DapServiceController *serviceCtrl, QObject *parent)
    : QObject(parent),
      m_sharedFundsModel(new DapSharedFundsModel(this)),
      m_sharedFundsProxyModel(new DapSharedFundsProxyModel(this)),
      m_waitingOpsModel(new DapSharedFundsWaitingOperationsModel(this)),
      m_waitingOpsProxyModel(new DapSharedFundsWaitingOperationsProxyModel(this)),
      m_selectedSharedFundModel(new DapSharedFundsModel(this)),
      s_serviceCtrl(serviceCtrl),
      m_isTabActive(false),
      m_isFirstUpdateAfterActivation(true)
{
    // Set source model for proxy models
    m_sharedFundsProxyModel->setSourceModel(m_sharedFundsModel);
    m_waitingOpsProxyModel->setSourceModel(m_waitingOpsModel);

    // Initialize update timer for auto-refresh every minute
    m_updateTimer = new QTimer(this);
    m_updateTimer->setInterval(60000); // 60 seconds = 1 minute
    connect(m_updateTimer, &QTimer::timeout, this, &DapSharedFundsController::onUpdateTimer);

    // Connect to model changes for soft update of selected fund
    connect(m_sharedFundsModel, &DapSharedFundsModel::accountDetailsUpdated, this, &DapSharedFundsController::onAccountDetailsUpdated);
}

DapSharedFundsController::~DapSharedFundsController()
{
    if(m_updateTimer)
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

    if(net.isEmpty() || walletAddr.isEmpty() || tokenTicker.isEmpty() ||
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

    AppCommandRunner::runUI("DapTxSharedHold", request, this, &DapSharedFundsController::rcvSharedHold);
}

void DapSharedFundsController::sharedRefill(const QVariantMap &args)
{
    QString net = args.value("network").toString();
    QString walletAddr = args.value("wallet_address").toString();
    QString walletName = args.value("wallet_name").toString();
    QString value = args.value("value").toString();
    QString userFee = args.value("fee").toString();
    QString txHash = args.value("transaction_hash").toString();
    QString tokenTicker = args.value("token").toString();

    if(net.isEmpty() || walletAddr.isEmpty() || walletName.isEmpty() ||
        value.isEmpty() || txHash.isEmpty())
    {
        qWarning() << "[DapSharedFundsController] Missing required parameters for sharedRefill";
        return;
    }

    QString validatorFee = userFee.isEmpty() || userFee == "0.0" ? "0.001" : userFee;

    MathWorker mathWorker;
    // Convert value to coins format if needed
    value = mathWorker.balanceToCoins(mathWorker.coinsToBalance(value)).toString();

    QVariantMap request = {
        {Dap::KeysParam::NETWORK_NAME, net},
        {Dap::KeysParam::WALLET_ADDRESS, walletAddr},
        {Dap::KeysParam::WALLET_NAME, walletName},
        {Dap::KeysParam::AMOUNT, value},
        {Dap::KeysParam::FEE, validatorFee},
        {Dap::KeysParam::TX_HASH, txHash},
        {Dap::KeysParam::TOKEN_TICKER, tokenTicker},
        {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()},
        {Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH}};

    AppCommandRunner::runUI("DapTxSharedRefill", request, this, &DapSharedFundsController::rcvSharedRefill);
}

void DapSharedFundsController::sharedTake(const QVariantMap &args)
{
    QString net = args.value("network").toString();
    QString walletAddr = args.value("wallet_address").toString();
    QString walletName = args.value("wallet_name").toString();
    QString txHash = args.value("transaction_hash").toString();
    QString toAddr = args.value("to_addr").toString();
    QString value = args.value("value").toString();
    QString userFee = args.value("fee").toString();
    QString tokenTicker = args.value("token").toString();

    if(net.isEmpty() || walletAddr.isEmpty() || walletName.isEmpty() ||
        txHash.isEmpty() || toAddr.isEmpty() || value.isEmpty())
    {
        qWarning() << "[DapSharedFundsController] Missing required parameters for sharedTake";
        return;
    }

    QString validatorFee = userFee.isEmpty() || userFee == "0.0" ? "0.001" : userFee;

    QVariantMap request = {
        {Dap::KeysParam::NETWORK_NAME, net},
        {Dap::KeysParam::WALLET_ADDRESS, walletAddr},
        {Dap::KeysParam::WALLET_NAME, walletName},
        {Dap::KeysParam::TOKEN_TICKER, tokenTicker},
        {Dap::KeysParam::TX_HASH, txHash},
        {Dap::KeysParam::FEE, validatorFee},
        {Dap::KeysParam::AMOUNT, value},
        {Dap::KeysParam::ADDR, toAddr},
        {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()},
        {Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH}};

    AppCommandRunner::runUI("DapTxSharedTake", request, this, &DapSharedFundsController::rcvSharedTake);
}

void DapSharedFundsController::sharedSign(const QVariantMap &args)
{
    QString net = args.value("network").toString();
    QString walletName = args.value("wallet_name").toString();
    QString certName = args.value("cert_name").toString();
    QString txHash = args.value("transaction_hash").toString();

    if(net.isEmpty() || txHash.isEmpty())
    {
        qWarning() << "[DapSharedFundsController] Missing required parameters for sharedSign";
        return;
    }

    if(walletName.isEmpty() && certName.isEmpty())
    {
        qWarning() << "[DapSharedFundsController] Either wallet_name OR cert_name must be provided for sharedSign";
        return;
    }

    if(!walletName.isEmpty() && !certName.isEmpty())
    {
        qWarning() << "[DapSharedFundsController] Only one of wallet_name OR cert_name should be provided for sharedSign";
        return;
    }

    QVariantMap request = {
        {Dap::KeysParam::NETWORK_NAME, net},
        {Dap::KeysParam::TX_HASH, txHash},
        {Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH},
        {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    if(!walletName.isEmpty())
    {
        request.insert(Dap::KeysParam::WALLET_NAME, walletName);
    }
    else if(!certName.isEmpty())
    {
        request.insert(Dap::KeysParam::CERT_NAME, certName);
    }

    // Note: isNoQueue=true was passed before - this should be handled via command descriptor
    AppCommandRunner::runUI("DapTxSharedSign", request, this, &DapSharedFundsController::rcvSharedSign);
}

void DapSharedFundsController::sharedList(const QVariantMap &args)
{
    // Q_INVOKABLE - called from UI
    executeSharedList(args, CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapSharedFundsController::executeSharedList(const QVariantMap &args, CommandExecution::IExecutionSession* session)
{
    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());

    AppCommandRunner::runWithSession("DapWalletSharedListCommand", request, session, this, &DapSharedFundsController::rcvSharedList);
}

void DapSharedFundsController::rcvSharedHold(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    QJsonObject resultObj = replyObj["result"].toObject();

    if(resultObj.contains(Dap::JsonKeys::NUMBER_ERROR))
    {
        int errorNumber = resultObj.value(Dap::JsonKeys::NUMBER_ERROR).toInt();
        if(errorNumber == 1)
        {
            return;
        }
    }

    if (resultObj.value("success").toBool())
        DapNotificationController::instance()->info(tr("Shared fund created successfully"));
    else if (resultObj.contains("error"))
        DapNotificationController::instance()->error(
            tr("Shared fund creation failed: %1").arg(resultObj["error"].toString()));

    emit sigSharedHold(resultObj);
}

void DapSharedFundsController::rcvSharedRefill(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    QJsonObject resultObj = replyObj["result"].toObject();

    if(resultObj.contains(Dap::JsonKeys::NUMBER_ERROR))
    {
        int errorNumber = resultObj.value(Dap::JsonKeys::NUMBER_ERROR).toInt();
        if(errorNumber == 1)
        {
            return;
        }
    }

    if (resultObj.value("success").toBool())
        DapNotificationController::instance()->info(tr("Shared fund refilled successfully"));
    else if (resultObj.contains("error"))
        DapNotificationController::instance()->error(
            tr("Shared fund refill failed: %1").arg(resultObj["error"].toString()));

    emit sigSharedRefill(resultObj);
}

void DapSharedFundsController::rcvSharedTake(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    QJsonObject resultObj = replyObj["result"].toObject();

    if(resultObj.contains(Dap::JsonKeys::NUMBER_ERROR))
    {
        int errorNumber = resultObj.value(Dap::JsonKeys::NUMBER_ERROR).toInt();
        if(errorNumber == 1)
        {
            return;
        }
    }

    if (resultObj.value("success").toBool())
        DapNotificationController::instance()->info(tr("Shared fund withdrawal successful"));
    else if (resultObj.contains("error"))
        DapNotificationController::instance()->error(
            tr("Shared fund withdrawal failed: %1").arg(resultObj["error"].toString()));

    emit sigSharedTake(resultObj);
}

void DapSharedFundsController::rcvSharedSign(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    QJsonObject resultObj = replyObj["result"].toObject();

    if(resultObj.contains(Dap::JsonKeys::NUMBER_ERROR))
    {
        int errorNumber = resultObj.value(Dap::JsonKeys::NUMBER_ERROR).toInt();
        if(errorNumber == 1)
        {
            return;
        }
    }

    if (resultObj.value("success").toBool())
        DapNotificationController::instance()->info(tr("Shared fund signed successfully"));
    else if (resultObj.contains("error"))
        DapNotificationController::instance()->error(
            tr("Shared fund signing failed: %1").arg(resultObj["error"].toString()));

    emit sigSharedSign(resultObj);
}

void DapSharedFundsController::rcvSharedInfo(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    QJsonObject resultObj = replyObj["result"].toObject();

    if(resultObj.contains(Dap::JsonKeys::NUMBER_ERROR))
    {
        int errorNumber = resultObj.value(Dap::JsonKeys::NUMBER_ERROR).toInt();
        if(errorNumber == 1)
        {
            return;
        }
    }

    if(m_sharedFundsModel && !m_pendingDetailRequests.isEmpty())
    {
        // Handle both formats: result as array OR result.data as array
        QJsonArray dataArray;

        if(resultObj.contains("data"))
        {
            // Legacy format: result.data is array or object
            QJsonValue dataValue = resultObj["data"];
            if(dataValue.isObject())
            {
                // Handle case where data is a single object (e.g., empty or one item)
                QJsonObject dataObj = dataValue.toObject();
                if(!dataObj.isEmpty())
                {
                    dataArray = QJsonArray{dataObj};
                }
            }
        }
        else if(replyObj.value("result").isArray())
        {
            dataArray = replyObj.value("result").toArray();
        }
        QString txHash;
        if(!dataArray.isEmpty())
        {

            for(const QJsonValue &value : dataArray)
            {
                if(value.isObject())
                {
                    QJsonObject obj = value.toObject();

                    txHash = obj["tx_hash"].toString();

                    const QList<QString> networks = m_pendingDetailRequests.values(txHash);
                    if(networks.isEmpty())
                    {
                        qWarning() << "[DapSharedFundsController] No networks found for txHash:" << txHash;
                        continue; // Skip this item
                    }

                    QVariantMap details;

                    // Parse tags
                    if(obj.contains("tags"))
                    {
                        QJsonArray tagsArray = obj["tags"].toArray();
                        if(!tagsArray.isEmpty())
                        {
                            details["tag"] = tagsArray[0].toString();
                        }
                        else
                        {
                            details["tag"] = "";
                        }
                    }

                    // Parse balance
                    if(obj.contains("balance"))
                    {
                        QJsonObject balanceObj = obj["balance"].toObject();
                        if(balanceObj.contains("coins"))
                        {
                            details["balance"] = balanceObj["coins"].toString();
                        }
                    }

                    // Parse token
                    if(obj.contains("token"))
                    {
                        QJsonObject tokenObj = obj["token"].toObject();
                        if(tokenObj.contains("ticker"))
                        {
                            details["token"] = tokenObj["ticker"].toString();
                        }
                    }

                    // Parse creator
                    if(obj.contains("creator"))
                    {
                        details["creator"] = obj["creator"].toString();
                    }

                    // Parse take_verify
                    if(obj.contains("take_verify"))
                    {
                        QJsonObject verifyObj = obj["take_verify"].toObject();
                        if(verifyObj.contains("signs_minimum"))
                        {
                            details["signatureThreshold"] = verifyObj["signs_minimum"].toInt();
                        }
                        if(verifyObj.contains("owner_hashes"))
                        {
                            QJsonArray hashesArray = verifyObj["owner_hashes"].toArray();
                            details["verificators"] = hashesArray.size();

                            QStringList ownersList;
                            for(const QJsonValue &ov : hashesArray)
                            {
                                ownersList << ov.toString();
                            }
                            details["ownerHashes"] = ownersList;
                        }
                    }

                    // Parse waiting operations count
                    int waitingOpsCount = -1;
                    if(obj.contains("waiting_operations_count"))
                    {
                        waitingOpsCount = obj["waiting_operations_count"].toInt();
                        details["waitingOperationsCount"] = waitingOpsCount;
                    }

                    // Parse waiting operations hashes (may be empty)
                    QStringList waitingHashes;
                    if(obj.contains("waiting_operations_hashes"))
                    {
                        QJsonArray hashesArray = obj["waiting_operations_hashes"].toArray();
                        for(const QJsonValue &hashValue : hashesArray)
                        {
                            waitingHashes.append(hashValue.toString());
                        }
                        details["waitingOperationsHashes"] = waitingHashes;
                    }

                    updateWaitingOperations(txHash, waitingHashes);

                    // Parse tx_hash_final if provided
                    if(obj.contains("tx_hash_final"))
                    {
                        details["txHashFinal"] = obj["tx_hash_final"].toString();
                    }

                    // Update the account details for each pending network and remove each pair
                    for(const QString &networkName : networks)
                    {
                        m_sharedFundsModel->updateAccountDetails(txHash, networkName, details);
                        m_pendingDetailRequests.remove(txHash, networkName);
                    }
                }
            }
        }

        if(txHash.isEmpty())
        {
            qWarning() << "[DapSharedFundsController] [rcvSharedInfo] Hash not found";
        }

        if(m_infoRequestConteiner.isEmpty())
        {
            m_isRequestInfo = false;
            qWarning() << "[DapSharedFundsController] [rcvSharedInfo] There was a crash and the list of requests is empty.";
            return;
        }

        if(m_infoRequestConteiner.head().hash != txHash)
        {
            qWarning() << "[DapSharedFundsController] [rcvSharedInfo] The current response does not match the last request, or the output has been changed.";
        }
        m_infoRequestConteiner.dequeue();
        sendInfoRequest();
    }
}

void DapSharedFundsController::rcvSharedList(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();

    // Parse the response and add networks/accounts (second layer)
    if(!m_sharedFundsModel)
    {
        return;
    }

    // Standard format: result is an object with data
    if(replyObj.contains("result") && replyObj.value("result").isObject())
    {
        QJsonObject resultObj = replyObj.value("result").toObject();

        if(resultObj.contains("data") && resultObj.value("data").isObject())
        {
            QJsonObject dataObj = resultObj.value("data").toObject();

            QString publicKeyHash = dataObj.value("pkey_hash").toString();

            if(dataObj.contains("tx_hashes") && dataObj.value("tx_hashes").isObject())
            {
                QJsonObject txHashesObj = dataObj.value("tx_hashes").toObject();

                for(auto it = txHashesObj.begin(); it != txHashesObj.end(); ++it)
                {
                    const QString networkName = it.key();
                    const QJsonArray txArray = it.value().toArray();

                    QStringList txHashes;
                    for(const QJsonValue &txValue : txArray)
                    {
                        QString txHash = txValue.toString();
                        if(!txHash.isEmpty())
                            txHashes.append(txHash);
                    }

                    if(!txHashes.isEmpty())
                    {
                        // Add networks and accounts to model (second layer)
                        m_sharedFundsModel->addNetworkAndAccounts(publicKeyHash, networkName, txHashes);

                        // Request details for each account (third layer)
                        for(const QString &txHash : txHashes)
                        {
                            m_pendingDetailRequests.insert(txHash, networkName);
                            m_infoRequestConteiner.enqueue({txHash, networkName});
                        }
                    }
                }
                if(!m_isRequestInfo)
                {
                    sendInfoRequest();
                }
            }

            if(publicKeyHash.isEmpty())
            {
                qWarning() << "[DapSharedFundsController] [rcvSharedInfo] publicKeyHash not found";
            }

            if(m_walletRequestConteiner.isEmpty())
            {
                m_isRequestWallet = false;
                qWarning() << "[DapSharedFundsController] [rcvSharedInfo] There was a crash and the list of requests is empty.";
                return;
            }

            if(m_walletRequestConteiner.head() != publicKeyHash)
            {
                qWarning() << "[DapSharedFundsController] [rcvSharedInfo] The current response does not match the last request, or the output has been changed.";
            }

            m_walletRequestConteiner.dequeue();
            sendWalletRequest();
        }
    }
}

void DapSharedFundsController::sharedInfo(const QVariantMap &args)
{
    // Q_INVOKABLE - called from UI
    executeSharedInfo(args, CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapSharedFundsController::executeSharedInfo(const QVariantMap &args, CommandExecution::IExecutionSession* session)
{
    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());

    AppCommandRunner::runWithSession("DapWalletSharedInfoCommand", request, session, this, &DapSharedFundsController::rcvSharedInfo);
}

void DapSharedFundsController::smartUpdateWalletsSharedFunds()
{
    if(!m_isTabActive)
    {
        return;
    }

    // Get wallet manager to access wallet data directly
    auto walletManager = s_serviceCtrl->getDataManager()->getWalletManager();
    if(!walletManager)
    {
        qWarning() << "[DapSharedFundsController] Wallet manager not available";
        return;
    }

    // Get current wallets info
    auto walletsInfo = walletManager->getWalletsInfo();

    // Get current shared funds wallets from model
    QStringList currentModelWallets;
    if(m_sharedFundsModel)
    {
        currentModelWallets = m_sharedFundsModel->getCurrentWalletPublicKeys();
    }

    // Process wallets that need to be added or updated
    QStringList processedWallets;

    for(const QString &walletName : walletsInfo.keys())
    {
        auto walletItem = walletsInfo[walletName];

        // Skip wallets without public key hash
        if(walletItem.publicKeyHash.isEmpty())
        {
            continue;
        }

        // Check if this wallet exists in the model
        bool walletExistsInModel = currentModelWallets.contains(walletItem.publicKeyHash);

        QString combinationKey;
        if(walletExistsInModel)
        {
            // Check if wallet structure changed (networks added/removed)
            QStringList currentNetworks = m_sharedFundsModel->getCurrentWalletNetworks(walletItem.publicKeyHash);
            QStringList walletNetworks = walletItem.walletInfo.keys();

            // Sort for comparison
            currentNetworks.sort();
            walletNetworks.sort();

            combinationKey = QString("changed:%1").arg(walletName);
        }
        else
        {
            // New wallet - create structure first, then request data
            m_sharedFundsModel->createWalletStructure(walletItem.publicKeyHash, walletItem.walletName, walletItem.path);

            combinationKey = QString("new:%1").arg(walletName);
        }

        if(!processedWallets.contains(combinationKey))
        {
            processedWallets.append(combinationKey);
            m_walletRequestConteiner.enqueue(walletItem.publicKeyHash);
        }

    }
    if(!m_isRequestWallet)
    {
        sendWalletRequest();
    }

    // Remove wallets that no longer exist in system
    for(const QString &modelWallet : currentModelWallets)
    {
        bool walletStillExists = false;
        for(const QString &walletName : walletsInfo.keys())
        {
            if(walletsInfo[walletName].publicKeyHash == modelWallet)
            {
                walletStillExists = true;
                break;
            }
        }

        if(!walletStillExists)
        {
            m_sharedFundsModel->removeWalletItems(modelWallet);
        }
    }
}

void DapSharedFundsController::updateSelectedWalletKeyData()
{
	// Update accounts only for the currently selected wallet
	auto dataManager = s_serviceCtrl ? s_serviceCtrl->getDataManager() : nullptr;
	if (!dataManager)
	{
		qWarning() << "[DapSharedFundsController] Data manager not available";
		return;
	}

	auto walletManager = dataManager->getWalletManager();
	if (!walletManager)
	{
		qWarning() << "[DapSharedFundsController] Wallet manager not available";
		return;
	}

	const auto currentWallet = walletManager->getCurrentWallet();
	const QString walletName = currentWallet.second;
	if (walletName.isEmpty())
	{
		qWarning() << "[DapSharedFundsController] Current wallet is empty";
		return;
	}

	const auto walletsInfo = walletManager->getWalletsInfo();
	if (!walletsInfo.contains(walletName))
	{
		qWarning() << "[DapSharedFundsController] Current wallet not found in walletsInfo" << walletName;
		return;
	}

	const auto walletInfo = walletsInfo.value(walletName);
	const QString publicKeyHash = walletInfo.publicKeyHash;
	if (publicKeyHash.isEmpty())
	{
		qWarning() << "[DapSharedFundsController] Public key hash is empty for current wallet" << walletName;
		return;
	}

	// Ensure wallet structure exists in the model
	if (m_sharedFundsModel)
	{
		const QStringList existingWallets = m_sharedFundsModel->getCurrentWalletPublicKeys();
		if (!existingWallets.contains(publicKeyHash))
		{
			m_sharedFundsModel->createWalletStructure(publicKeyHash, walletInfo.walletName, walletInfo.path);
		}
	}

	// Request shared funds list only for the current wallet (by public key hash)
	QVariantMap listArgs;
	listArgs.insert(Dap::KeysParam::PKEY_HASH, publicKeyHash);
	sharedList(listArgs);
}

void DapSharedFundsController::onUpdateTimer()
{
    // Only update if tab is active
    if(!m_isTabActive)
    {
        return;
    }
    
    m_isRequestInfo = false;
    m_isRequestWallet = false;
    m_walletRequestConteiner.clear();
    m_infoRequestConteiner.clear();

    // Use smart incremental update instead of full update
    smartUpdateWalletsSharedFunds();
}

void DapSharedFundsController::startAutoUpdate()
{
    if(m_updateTimer && m_isTabActive)
    {
        m_updateTimer->start();
    }
}

void DapSharedFundsController::stopAutoUpdate()
{
    if(m_updateTimer)
    {
        m_updateTimer->stop();
    }
}

void DapSharedFundsController::setUpdateInterval(int seconds)
{
    if(m_updateTimer)
    {
        bool wasActive = m_updateTimer->isActive();
        m_updateTimer->stop();
        m_updateTimer->setInterval(seconds * 1000); // Convert to milliseconds
        if(wasActive && m_isTabActive)
        {
            m_updateTimer->start();
        }
    }
}

void DapSharedFundsController::activateTab()
{
    m_isTabActive = true;
    m_isFirstUpdateAfterActivation = true;
    m_isRequestInfo = false;
    m_isRequestWallet = false;
    m_walletRequestConteiner.clear();
    m_infoRequestConteiner.clear();
    // Start timer for periodic updates
    if(m_updateTimer && !m_updateTimer->isActive())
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
    if(m_updateTimer && m_updateTimer->isActive())
    {
        m_updateTimer->stop();
    }

    // Clear pending requests
    m_pendingDetailRequests.clear();
}

void DapSharedFundsController::setSelectedSharedFund(const QString &txHash, const QString &network)
{
    // Find the shared fund in the main model and copy it to selected fund model
    if(m_sharedFundsModel && m_selectedSharedFundModel)
    {
        // Clear the selected fund model first
        m_selectedSharedFundModel->clear();

        for(int i = 0; i < m_sharedFundsModel->size(); ++i)
        {
            auto item = m_sharedFundsModel->getItem(i);
            if(item.txHash == txHash && item.network == network)
            {
                // Found the item, add it to selected fund model
                m_selectedSharedFundModel->addItem(item);

                qDebug() << "[DapSharedFundsController] Selected shared fund:" << txHash << "network:" << network;
                emit pendingCountForSelectedChanged();
                break;
            }
        }
    }
}

void DapSharedFundsController::clearSelectedSharedFund()
{
    if(m_selectedSharedFundModel)
    {
        m_selectedSharedFundModel->clear();
        qDebug() << "[DapSharedFundsController] Cleared selected shared fund";
        emit pendingCountForSelectedChanged();
    }
}

// Private method for soft update of selected fund
void DapSharedFundsController::softUpdateSelectedSharedFund()
{
    if(!m_selectedSharedFundModel || !m_sharedFundsModel || m_selectedSharedFundModel->size() == 0)
    {
        return;
    }

    // Get current selected fund data
    auto selectedItem = m_selectedSharedFundModel->getItem(0);

    // Find the updated data in the main model
    for(int i = 0; i < m_sharedFundsModel->size(); ++i)
    {
        auto mainItem = m_sharedFundsModel->getItem(i);
        if(mainItem.txHash == selectedItem.txHash && mainItem.network == selectedItem.network)
        {
            // Check if data actually changed before updating
            bool dataChanged = false;

            if(selectedItem.tag != mainItem.tag ||
                selectedItem.balance != mainItem.balance ||
                selectedItem.token != mainItem.token ||
                selectedItem.creator != mainItem.creator ||
                selectedItem.signatureThreshold != mainItem.signatureThreshold ||
                selectedItem.verificators != mainItem.verificators ||
                selectedItem.waitingOperationsCount != mainItem.waitingOperationsCount ||
                selectedItem.txHashFinal != mainItem.txHashFinal ||
                selectedItem.ownerHashes != mainItem.ownerHashes)
            {
                dataChanged = true;
            }

            if(dataChanged)
            {
                // Update the single item using the model's public method
                m_selectedSharedFundModel->updateSingleItem(0, mainItem);

                qDebug() << "[DapSharedFundsController] Soft updated selected shared fund:" << selectedItem.txHash;
                emit pendingCountForSelectedChanged();
            }
            break;
        }
    }
}

void DapSharedFundsController::forceFullUpdate()
{

    // Clear model completely
    if(m_sharedFundsModel)
    {
        m_sharedFundsModel->clear();
    }

    m_isRequestInfo = false;
    m_isRequestWallet = false;
    m_walletRequestConteiner.clear();
    m_infoRequestConteiner.clear();

    // Reset first update flag to ensure clean state
    m_isFirstUpdateAfterActivation = true;

    // Use smart update instead of full update for better performance
    smartUpdateWalletsSharedFunds();
}

void DapSharedFundsController::onNetworkListChanged()
{

    // When networks change, we MUST do full refresh to avoid stale data
    if(m_isTabActive)
    {
        forceFullUpdate();
    }
    else
    {
        m_isFirstUpdateAfterActivation = true; // Force refresh on next activation
    }
}

// Simple update waiting operations
void DapSharedFundsController::updateWaitingOperations(const QString &sharedFundHash, const QStringList &operationHashes)
{
    if(!m_waitingOpsModel)
    {
        return;
    }

    QString network = getNetworkForSharedFund(sharedFundHash);

    QList<DapSharedFundsWaitingOperationsModel::WaitingOperationItem> currentOps =
        m_waitingOpsModel->getOperationsForSharedFund(sharedFundHash);

    // Create set of current hashes for fast lookup
    QSet<QString> currentHashes;
    for(const auto &op : currentOps)
    {
        currentHashes.insert(op.operationHash);
    }

    // Create set of new hashes
    QSet<QString> newHashes(operationHashes.begin(), operationHashes.end());

    // Remove operations that are no longer in the new list
    for(const auto &op : currentOps)
    {
        if(!newHashes.contains(op.operationHash))
        {
            m_waitingOpsModel->removeOperation(op.operationHash);
            qDebug() << "[WaitingOps] Removed completed/stale operation:" << op.operationHash;
        }
    }

    // Add new operations or update existing ones
    for(const QString &hash : operationHashes)
    {
        if(currentHashes.contains(hash))
        {
            // Operation exists, update it softly
            updateExistingOperation(sharedFundHash, hash);
        }
        else
        {
            // New operation, add it
            createNewWaitingOperation(sharedFundHash, hash, network);
        }
    }

    qDebug() << "[DapSharedFundsController] Updated waiting operations for" << sharedFundHash << "count:" << operationHashes.size();

    // Notify UI that counter could change
    emit pendingCountForSelectedChanged();
}

void DapSharedFundsController::onMempoolCheckReceived(const QString &operationHash, const QString &network, const QVariant &data)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(data.toByteArray());
    if(replyDoc.isNull())
        return;
    
    QJsonObject replyObj = replyDoc.object();
    QJsonObject result = replyObj["result"].toObject();

    if(result["find"].toBool() && result["source"].toString() == "mempool")
    {
        QJsonObject datumObj = result["datum"].toObject()["datum"].toObject();

        if(datumObj.contains("items"))
        {
            QJsonArray itemsArray = datumObj["items"].toArray();

            QVariantMap operationData;
            QVariantList outputs;
            QSet<QString> uniqueAddrs;
            Dap::Coin totalAmount("0.0");
            QStringList signedKeys;
            bool isTakeOperation = false;
            QString mainToken;
            auto walletModule = qobject_cast<DapModuleWallet *>(parent());
            const auto &feeInfo = walletModule->getFee(network);
            QString netFeeAddr = feeInfo["network_fee_addr"].toString();

            qint64 mempoolTsMs = 0;
            QString timeStr;

            if(datumObj.contains("tx_created"))
                timeStr = datumObj.value("tx_created").toString();

            if(!timeStr.isEmpty())
            {
                QDateTime dt = QDateTime::fromString(timeStr, Qt::RFC2822Date);
                if(dt.isValid())
                    mempoolTsMs = dt.toUTC().toMSecsSinceEpoch();
            }

            // First pass: find writeoff amount from WALLET_SHARED output
            QString writeoffAmount;
            for(const QJsonValue &itemValue : itemsArray)
            {
                QJsonObject itemObj = itemValue.toObject();
                QString type = itemObj["item_type"].toString();
                QString subtype = itemObj["subtype"].toString();
                
                if(type == "out_cond" && subtype == "DAP_CHAIN_TX_OUT_COND_SUBTYPE_WALLET_SHARED")
                {
                    QJsonArray operationArray = itemObj["operation"].toArray();
                    for(const QJsonValue &opValue : operationArray)
                    {
                        QJsonObject opObj = opValue.toObject();
                        if(opObj["type"].toString() == "writeoff")
                        {
                            writeoffAmount = opObj["coins"].toString();
                            break;
                        }
                    }
                }
            }

            // Second pass: process all items
            for(const QJsonValue &itemValue : itemsArray)
            {
                QJsonObject itemObj = itemValue.toObject();
                QString type = itemObj["item_type"].toString();

                if(type == "in_cond")
                {
                    isTakeOperation = true;
                }
                else if(type == "out_std" || type == "out_cond")
                {
                    QString coins = itemObj["coins"].toString();
                    QString token = itemObj["token"].toString();
                    QString addr = itemObj["addr"].toString();
                    QString subtype = itemObj["subtype"].toString();

                    if(netFeeAddr == addr || subtype == "DAP_CHAIN_TX_OUT_COND_SUBTYPE_FEE" || subtype == "DAP_CHAIN_TX_OUT_COND_SUBTYPE_WALLET_SHARED")
                        continue;

                    if(itemObj.contains("time_unlock"))
                    {
                        QVariantMap out;
                        out["amount"] = coins;
                        out["token"] = token;
                        out["toAddr"] = addr;
                        out["time_unlock"] = itemObj.value("time_unlock").toVariant();
                        outputs.append(out);

                        if(mainToken.isEmpty() && !token.isEmpty())
                            mainToken = token;
                        
                        if(!addr.isEmpty())
                            uniqueAddrs.insert(addr);
                    }
                }
                else if(type == "sign")
                {
                    QString pkeyHash = itemObj["pkey_hash"].toString();
                    signedKeys.append(pkeyHash);
                }
            }
            
            // Use writeoff amount from WALLET_SHARED if available
            if(!writeoffAmount.isEmpty())
                totalAmount = Dap::Coin(writeoffAmount.toStdString());
            else if(!outputs.isEmpty())
            {
                const QVariantMap first = outputs.first().toMap();
                totalAmount = Dap::Coin(first.value("amount").toString().toStdString());
            }
            
            if(isTakeOperation && (!outputs.isEmpty() || !operationData.isEmpty()))
            {
                if(!outputs.isEmpty())
                {
                    operationData["outputs"] = outputs;
                    operationData["amount_total"] = QString::fromStdString(totalAmount.toCoinsString());
                    operationData["addresses"] = QStringList(uniqueAddrs.begin(), uniqueAddrs.end()).join(",");
                    operationData["token"] = mainToken.isEmpty() ? "CELL" : mainToken;
                }
                if(mempoolTsMs > 0)
                    operationData["mempool_timestamp_ms"] = mempoolTsMs;
                
                updateOperationWithDetails(operationHash, operationData, signedKeys);
            }
        }
    }
}

void DapSharedFundsController::updateOperationWithDetails(const QString &operationHash, const QVariantMap &operationData, const QStringList &signedKeys)
{
    for(int i = 0; i < m_waitingOpsModel->size(); ++i)
    {
        auto item = m_waitingOpsModel->getItem(i);
        if(item.operationHash == operationHash)
        {
            QStringList ownerHashes = getOwnerHashesFromSharedFund(item.parentSharedFundHash);

            QMap<QString, bool> votingStatus;
            for(const QString &owner : ownerHashes)
                votingStatus[owner] = signedKeys.contains(owner);

            DapSharedFundsWaitingOperationsModel::WaitingOperationItem updatedItem = item;
            updatedItem.operationData = operationData;
            if(operationData.contains("outputs"))
            {
                updatedItem.outputs = operationData.value("outputs").toList();
            }
            updatedItem.votingStatus = votingStatus;
            {
                QStringList pairs;
                for(auto it = votingStatus.cbegin(); it != votingStatus.cend(); ++it)
                {
                    pairs << QString("%1:%2").arg(it.key(), it.value() ? "1" : "0");
                }
                updatedItem.votingStatusString = pairs.join(',');
            }
            updatedItem.currentSignatures = signedKeys.size();
            updatedItem.isLoad = true;

            if(operationData.contains("mempool_timestamp_ms"))
            {
                const qint64 ts = operationData.value("mempool_timestamp_ms").toLongLong();
                QDateTime dt = QDateTime::fromMSecsSinceEpoch(ts, Qt::UTC).toLocalTime();
                updatedItem.createdTimestamp = dt;
                updatedItem.createdDate = dt.date().toString("yyyy-MM-dd");
                updatedItem.createdTime = dt.time().toString("hh:mm:ss");
            }

            m_waitingOpsModel->updateOperation(operationHash, updatedItem);
            emit pendingCountForSelectedChanged();
            break;
        }
    }
}

void DapSharedFundsController::setWaitingOperationsUserFilter(const QString &userPublicKeyHash)
{
    if(m_waitingOpsProxyModel)
    {
        m_waitingOpsProxyModel->setUserPublicKeyHash(userPublicKeyHash);
        qDebug() << "[WaitingOps] Set user filter:" << userPublicKeyHash;
        emit pendingCountForSelectedChanged();
    }
}

void DapSharedFundsController::setWaitingOperationsTxFilter(const QString &txHash)
{
    if(m_waitingOpsProxyModel)
    {
        m_waitingOpsProxyModel->setTxHash(txHash);
        qDebug() << "[WaitingOps] Set tx filter:" << txHash;
        emit pendingCountForSelectedChanged();
    }
}

void DapSharedFundsController::setWaitingOperationsShowOnlyUser(bool showOnly)
{
    if(m_waitingOpsProxyModel)
    {
        m_waitingOpsProxyModel->setShowOnlyUserOperations(showOnly);
        qDebug() << "[WaitingOps] Show only user operations:" << showOnly;
        emit pendingCountForSelectedChanged();
    }
}

void DapSharedFundsController::updateExistingOperation(const QString &sharedFundHash, const QString &operationHash)
{
    auto existingOp = m_waitingOpsModel->getOperationByHash(operationHash);
    if(existingOp.operationHash.isEmpty())
        return;

    QStringList ownerHashes = getOwnerHashesFromSharedFund(sharedFundHash);
    int requiredSignatures = getRequiredSignatures(sharedFundHash);

    DapSharedFundsWaitingOperationsModel::WaitingOperationItem updatedOp = existingOp;
    updatedOp.requiredSignatures = requiredSignatures;

    QMap<QString, bool> updatedVotingStatus;
    bool preserveVotingStatus = !existingOp.votingStatus.isEmpty();
    
    for(const QString &owner : ownerHashes)
    {
        if(preserveVotingStatus && existingOp.votingStatus.contains(owner))
            updatedVotingStatus[owner] = existingOp.votingStatus.value(owner, false);
        else
            updatedVotingStatus[owner] = false;
    }
    updatedOp.votingStatus = updatedVotingStatus;
    {
        QStringList pairs;
        int current = 0;
        for(auto it = updatedVotingStatus.cbegin(); it != updatedVotingStatus.cend(); ++it)
        {
            if(it.value())
                ++current;
            pairs << QString("%1:%2").arg(it.key(), it.value() ? "1" : "0");
        }
        updatedOp.votingStatusString = pairs.join(',');
        updatedOp.currentSignatures = current;
    }

    // Network stays the same, don't update it

    // Update in model
    m_waitingOpsModel->updateOperation(operationHash, updatedOp);
}

void DapSharedFundsController::createNewWaitingOperation(const QString &sharedFundHash, const QString &operationHash, const QString &network)
{
    DapSharedFundsWaitingOperationsModel::WaitingOperationItem item;

    // Basic operation data
    item.operationHash = operationHash;
    item.operationType = "take";
    item.parentSharedFundHash = sharedFundHash;
    item.network = network; // Set network directly

    // Placeholder data (will be updated when user requests details)
    item.operationData["amount"] = "0.00";
    item.operationData["toAddr"] = "unknown";
    item.operationData["token"] = "CELL";

    // Get signature requirements
    item.requiredSignatures = getRequiredSignatures(sharedFundHash);
    item.currentSignatures = 0;
    item.createdTimestamp = QDateTime::currentDateTime();

    // Set formatted date and time
    item.createdDate = item.createdTimestamp.date().toString("yyyy-MM-dd");
    item.createdTime = item.createdTimestamp.time().toString("hh:mm:ss");

    QStringList ownerHashes = getOwnerHashesFromSharedFund(sharedFundHash);
    for(const QString &owner : ownerHashes)
        item.votingStatus[owner] = false;
    {
        QStringList pairs;
        for(auto it = item.votingStatus.cbegin(); it != item.votingStatus.cend(); ++it)
        {
            pairs << QString("%1:%2").arg(it.key(), it.value() ? "1" : "0");
        }
        item.votingStatusString = pairs.join(',');
    }

    m_waitingOpsModel->addOperation(item);
}

void DapSharedFundsController::loadWaitingOperationDetailsForUser(const QString &userPublicKeyHash)
{
    if(!m_waitingOpsModel || userPublicKeyHash.isEmpty())
        return;

    for(int i = 0; i < m_waitingOpsModel->size(); ++i)
    {
        auto item = m_waitingOpsModel->getItem(i);

        if(item.isLoad || item.operationHash.isEmpty())
            continue;

        // If votingStatus is empty, load details to populate it
        // Otherwise, skip if user doesn't have voting rights
        if(!item.votingStatus.isEmpty() && !item.votingStatus.contains(userPublicKeyHash))
            continue;

        QString network = item.network;
        if(network.isEmpty())
            network = getNetworkForSharedFund(item.parentSharedFundHash);

        QVariantMap request = {
            {Dap::KeysParam::NETWORK_NAME, network},
            {Dap::KeysParam::TX_HASH, item.operationHash},
            {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

        const QString opHash = item.operationHash;
        QPointer<DapSharedFundsController> self = this;
        AppCommandRunner::runUI("MempoolCheckCommand", request, [self, opHash, network](const QVariant &rcv)
                           { if(self) self->onMempoolCheckReceived(opHash, network, rcv); });
    }
    emit pendingCountForSelectedChanged();
}

QStringList DapSharedFundsController::getOwnerHashesFromSharedFund(const QString &sharedFundHash) const
{
    for(int i = 0; i < m_sharedFundsModel->size(); ++i)
    {
        auto item = m_sharedFundsModel->getItem(i);
        if(item.txHash == sharedFundHash)
            return item.ownerHashes;
    }
    return QStringList();
}

QString DapSharedFundsController::getNetworkForSharedFund(const QString &sharedFundHash) const
{
    // Find shared fund in model and get network
    for(int i = 0; i < m_sharedFundsModel->size(); ++i)
    {
        auto item = m_sharedFundsModel->getItem(i);
        if(item.txHash == sharedFundHash)
        {
            return item.network;
        }
    }
    return "riemann"; // fallback to default network
}

int DapSharedFundsController::getRequiredSignatures(const QString &sharedFundHash) const
{
    // Find shared fund in model and get signature threshold
    for(int i = 0; i < m_sharedFundsModel->size(); ++i)
    {
        auto item = m_sharedFundsModel->getItem(i);
        if(item.txHash == sharedFundHash)
        {
            return item.signatureThreshold;
        }
    }
    return 1; // Default fallback
}

void DapSharedFundsController::onAccountDetailsUpdated(const QString &txHash, const QString &network,
                                                       const QVariantMap &details)
{
    Q_UNUSED(details)

    // Check if we have a selected fund
    if(!m_selectedSharedFundModel || m_selectedSharedFundModel->size() == 0)
    {
        return;
    }

    // Get current selected fund data
    auto selectedItem = m_selectedSharedFundModel->getItem(0);

    if(txHash == selectedItem.txHash && network == selectedItem.network)
    {
        // Our selected fund details were updated, trigger soft update
        qDebug() << "[DapSharedFundsController] Selected fund details updated, triggering soft update";
        softUpdateSelectedSharedFund();
    }
}

void DapSharedFundsController::refreshWaitingOperationDetails(const QString &operationHash)
{
    requestOperationDetails(operationHash);
}

void DapSharedFundsController::requestOperationDetails(const QString &operationHash)
{
    if(!m_waitingOpsModel || operationHash.isEmpty())
        return;

    QString network;
    QString parentHash;
    for(int i = 0; i < m_waitingOpsModel->size(); ++i)
    {
        auto item = m_waitingOpsModel->getItem(i);
        if(item.operationHash == operationHash)
        {
            network = item.network;
            parentHash = item.parentSharedFundHash;
            break;
        }
    }

    if(network.isEmpty() && !parentHash.isEmpty())
        network = getNetworkForSharedFund(parentHash);
    
    if(network.isEmpty())
        return;

    QVariantMap request = {
        {Dap::KeysParam::NETWORK_NAME, network},
        {Dap::KeysParam::TX_HASH, operationHash},
        {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    QPointer<DapSharedFundsController> self = this;
    AppCommandRunner::runUI("MempoolCheckCommand", request, [self, operationHash, network](const QVariant &rcv)
                       { if(self) self->onMempoolCheckReceived(operationHash, network, rcv); });
}

void DapSharedFundsController::sendWalletRequest()
{
    if(m_walletRequestConteiner.isEmpty())
    {
        m_isRequestWallet = false;
        return;
    }

    QVariantMap listArgs;
    listArgs.insert(Dap::KeysParam::PKEY_HASH, m_walletRequestConteiner.head());
    // Background operation - use systemSession
    executeSharedList(listArgs, CommandExecution::SessionRegistry::instance()->systemSession());
    m_isRequestWallet = true;
}

void DapSharedFundsController::sendInfoRequest()
{
    if(m_infoRequestConteiner.isEmpty())
    {
        m_isRequestInfo = false;
        return;
    }
    auto& item = m_infoRequestConteiner.head();

    QVariantMap request;
    request.insert(Dap::KeysParam::NETWORK_NAME, item.network);
    request.insert(Dap::KeysParam::TX_HASH, item.hash);
    request.insert(Dap::KeysParam::HASH_FORMAT, "hex");
    // Background operation - use systemSession
    executeSharedInfo(request, CommandExecution::SessionRegistry::instance()->systemSession());
    m_isRequestInfo = true;
}

int DapSharedFundsController::pendingCountForSelected() const
{
    if(!m_selectedSharedFundModel || m_selectedSharedFundModel->size() == 0 || !m_waitingOpsModel)
        return 0;

    const auto selected = m_selectedSharedFundModel->getItem(0);
    int count = 0;
    for(int i = 0; i < m_waitingOpsModel->size(); ++i)
    {
        const auto item = m_waitingOpsModel->getItem(i);
        if(item.parentSharedFundHash == selected.txHash)
            ++count;
    }
    return count;
}
