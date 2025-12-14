/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "DapModuleWalletConnect.h"
#include "WcRelayWorker.h"
#include "../DapModulesController.h"
#include "DataManager/DapDataManager.h"
#include "DataManager/WalletsManager/DapWalletsManager.h"
#include "DapQrDecoder.h"
// Note: Using SDK structures from DataManager instead of local DapWalletInfo.h

#include <QJsonDocument>
#include <QJsonArray>
#include <QUrl>
#include <QUrlQuery>
#include <QRegularExpression>
#include <QDebug>
#include <QImage>
#include <QFile>
#include <QDir>
#include <QStandardPaths>
#include <QTimer>
#include <QGuiApplication>

#ifdef CAMERA_SCANNER_ENABLED
#include <QPermissions>
#endif

static const char* LOG_TAG = "[WalletConnect]";

// Transaction system
#include "wallet/Helpers/CommandKeys.h"
#include "node_globals/NodeGlobals.h"

#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QJniEnvironment>
#include <QCoreApplication>
#endif

#ifdef Q_OS_IOS
#include "../../../../os/ios/IOSWalletConnect.h"
#endif

using namespace WalletConnect;

// Static instance for platform-specific callbacks
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
static DapModuleWalletConnect* s_walletConnectInstance = nullptr;
#endif

DapModuleWalletConnect::DapModuleWalletConnect(DapModulesController* parent)
    : DapAbstractModule(parent)
    , m_modulesController(parent)
    , m_projectId(WalletConnect::DEFAULT_PROJECT_ID)
{
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    s_walletConnectInstance = this;
#endif
    
    m_sessionKeyPair = generateX25519KeyPair();
    qInfo() << "[WalletConnect] Module created with default Project ID:" << m_projectId;
    
    // Auto-initialize after app starts (delayed to not block startup)
    QTimer::singleShot(1000, this, [this]() {
        if (!m_initialized) {
            qInfo() << "[WalletConnect] Auto-initializing and restoring sessions...";
            initialize();
            
#ifdef Q_OS_ANDROID
            // Notify Android that Qt is ready to receive deep links
            notifyAndroidQtReady();
#endif

#ifdef Q_OS_IOS
            // Initialize iOS URL handler for deep links
            initIOSWalletConnectUrlHandler();
#endif
        }
    });
    
    // Periodic session expiry check (every hour)
    auto* expiryTimer = new QTimer(this);
    connect(expiryTimer, &QTimer::timeout, this, &DapModuleWalletConnect::checkSessionExpiry);
    expiryTimer->start(3600 * 1000);  // Check every hour
    
#ifdef Q_OS_ANDROID
    // Handle application state changes to keep event loop active in background
    // when WalletConnect session is active
    connect(qApp, &QGuiApplication::applicationStateChanged, this, [this](Qt::ApplicationState state) {
        handleApplicationStateChange(state);
    });
    
    // Timer to keep event loop processing in background
    m_backgroundKeepAliveTimer = new QTimer(this);
    m_backgroundKeepAliveTimer->setInterval(100);  // Process events every 100ms
    connect(m_backgroundKeepAliveTimer, &QTimer::timeout, this, []() {
        // Force event loop to process pending events
        QCoreApplication::processEvents(QEventLoop::AllEvents, 10);
    });
#endif
}

DapModuleWalletConnect::~DapModuleWalletConnect() {
    if (m_relay) {
        m_relay->disconnectFromRelay();
    }
}

void DapModuleWalletConnect::setProjectId(const QString& id) {
    if (m_projectId != id) {
        m_projectId = id;
        emit projectIdChanged();
    }
}

void DapModuleWalletConnect::initialize(const QString& projectId) {
    if (!projectId.isEmpty()) {
        m_projectId = projectId;
    }
    
    if (m_projectId.isEmpty()) {
        qWarning() << "[WalletConnect] Cannot initialize: projectId is empty";
        emit errorOccurred("WalletConnect project ID not configured");
        return;
    }
    
    if (m_initialized) {
        qInfo() << "[WalletConnect] Already initialized, reconnecting...";
        if (m_relay) {
            m_relay->connectToRelay();
        }
        return;
    }
    
    if (m_relay) {
        m_relay->deleteLater();
    }
    
    // Create relay worker - runs in dedicated thread for background operation
    m_relay = new WcRelayWorker(m_projectId, this);
    
    // Relay connection signals
    connect(m_relay, &WcRelayWorker::connected, this, &DapModuleWalletConnect::onRelayConnected);
    connect(m_relay, &WcRelayWorker::disconnected, this, &DapModuleWalletConnect::onRelayDisconnected);
    connect(m_relay, &WcRelayWorker::error, this, &DapModuleWalletConnect::onRelayError);
    connect(m_relay, &WcRelayWorker::subscribed, this, &DapModuleWalletConnect::onTopicSubscribed);
    
    // Message handling signals (processed on worker thread, forwarded here)
    connect(m_relay, &WcRelayWorker::sessionProposalReceived, this, &DapModuleWalletConnect::onWorkerSessionProposal);
    connect(m_relay, &WcRelayWorker::sessionRequestReceived, this, &DapModuleWalletConnect::onWorkerSessionRequest);
    connect(m_relay, &WcRelayWorker::responseSent, this, [this](qint64 id, const QJsonValue& result) {
        qInfo() << "[WalletConnect] Response sent for request:" << id;
        emit requestCompleted(id, true, result.toVariant());
    });
    connect(m_relay, &WcRelayWorker::processingError, this, [this](const QString& error) {
        qWarning() << "[WalletConnect] Processing error:" << error;
        emit errorOccurred(error);
    });
    
    // Keep raw message signal for monitoring/debugging
    connect(m_relay, &WcRelayWorker::messageReceived, this, [](const QString& topic, const QString& msg) {
        qDebug() << "[WalletConnect] Raw message on topic:" << topic.left(16) << "len:" << msg.length();
    });
    
    m_initialized = true;
    qInfo() << "[WalletConnect] Module initialized with project ID:" << m_projectId;
    
    // Load saved session before connecting
    loadSession();
    
    // Start worker thread
    m_relay->start();
    
    // Set up method callback for read-only methods (called on worker thread!)
    m_relay->setMethodCallback([this](const QString& method, const QJsonObject& params) -> QJsonValue {
        return executeMethodThreadSafe(method, params);
    });
    
    m_relay->connectToRelay();
}

// ============= Data Manager Integration =============

DapDataManager* DapModuleWalletConnect::getDataManager() const {
    if (m_modulesController && s_serviceCtrl) {
        return s_serviceCtrl->getDataManager();
    }
    return nullptr;
}

DapWalletsManager* DapModuleWalletConnect::getWalletsManager() const {
    auto* dm = getDataManager();
    if (dm) {
        return dm->getWalletManager();
    }
    return nullptr;
}

QStringList DapModuleWalletConnect::getAvailableWallets() const {
    QStringList wallets;
    auto* wm = getWalletsManager();
    if (wm) {
        const auto& walletsInfo = wm->getWalletsInfo();
        wallets = walletsInfo.keys();
    }
    
    if (wallets.isEmpty()) {
        qDebug() << "[WalletConnect] No wallets from DataManager, returning defaults";
        wallets << "MyWallet" << "StakingWallet";  // Fallback for testing
    }
    
    return wallets;
}

QStringList DapModuleWalletConnect::getAvailableNetworks() const {
    QStringList networks;
    auto* dm = getDataManager();
    if (dm) {
        auto* nm = dm->getNetworkManager();
        if (nm) {
            networks = nm->getNetworkList();
        }
    }
    
    if (networks.isEmpty()) {
        qDebug() << "[WalletConnect] No networks from DataManager, returning defaults";
        networks = CELLFRAME_NETWORKS;  // Fallback
    }
    
    return networks;
}

QVariantMap DapModuleWalletConnect::getSessionInfo() const {
    QVariantMap info;
    
    if (m_activeSession.topic.isEmpty()) {
        info["active"] = false;
        return info;
    }
    
    info["active"] = true;
    info["topic"] = m_activeSession.topic;
    info["peerName"] = m_activeSession.peerMetadata.name;
    info["peerUrl"] = m_activeSession.peerMetadata.url;
    info["peerDescription"] = m_activeSession.peerMetadata.description;
    info["peerIcon"] = m_activeSession.peerMetadata.icons.isEmpty() 
                       ? "" : m_activeSession.peerMetadata.icons.first();
    
    // Expiry info
    info["expiry"] = m_activeSession.expiry.toSecsSinceEpoch();
    info["expiryDate"] = m_activeSession.expiry.toString("yyyy-MM-dd HH:mm");
    
    qint64 secsRemaining = QDateTime::currentDateTime().secsTo(m_activeSession.expiry);
    info["expiresInSecs"] = secsRemaining;
    
    if (secsRemaining <= 0) {
        info["expiresIn"] = "Expired";
        info["isExpired"] = true;
    } else if (secsRemaining < 3600) {
        info["expiresIn"] = QString("%1 min").arg(secsRemaining / 60);
        info["isExpired"] = false;
    } else if (secsRemaining < 86400) {
        info["expiresIn"] = QString("%1 hours").arg(secsRemaining / 3600);
        info["isExpired"] = false;
    } else {
        info["expiresIn"] = QString("%1 days").arg(secsRemaining / 86400);
        info["isExpired"] = false;
    }
    
    // Connected chains
    info["chains"] = connectedChains();
    
    return info;
}

void DapModuleWalletConnect::checkSessionExpiry() {
    if (m_activeSession.topic.isEmpty()) {
        return;
    }
    
    if (m_activeSession.isExpired()) {
        qInfo() << "[WalletConnect] Session expired, cleaning up...";
        
        // Notify peer about disconnect
        disconnectSession();
        
        // Clear saved session
        clearSavedSession();
        
        emit sessionStatusChanged();
    }
}

QString DapModuleWalletConnect::getWalletAddress(const QString& walletName, const QString& network) const {
    auto* wm = getWalletsManager();
    if (wm) {
        const auto& walletsInfo = wm->getWalletsInfo();
        if (walletsInfo.contains(walletName)) {
            const auto& walletInfo = walletsInfo[walletName];
            if (walletInfo.walletInfo.contains(network)) {
                return walletInfo.walletInfo[network].address;
            }
        }
    }
    return QString();
}

QJsonObject DapModuleWalletConnect::getWalletData(const QString& walletName) const {
    QJsonObject result;
    result["name"] = walletName;
    
    auto* wm = getWalletsManager();
    if (!wm) {
        result["error"] = "Wallet manager not available";
        return result;
    }
    
    // Get wallet info using SDK interface
    const auto& walletsInfo = wm->getWalletsInfo();
    if (!walletsInfo.contains(walletName)) {
        result["error"] = "Wallet not found";
        return result;
    }
    
    const auto& wallet = walletsInfo[walletName];
    result["status"] = wallet.status.isEmpty() ? "ok" : wallet.status;
    
    // Build networks data with addresses and balances
    QJsonObject networksData;
    QStringList networks = getAvailableNetworks();
    
    for (const QString& network : networks) {
        QJsonObject netData;
        
        if (wallet.walletInfo.contains(network)) {
            const auto& netInfo = wallet.walletInfo[network];
            netData["address"] = netInfo.address;
            netData["isLoaded"] = netInfo.isLoad;
            
            // Add token balances
            QJsonArray balances;
            for (const auto& token : netInfo.networkInfo) {
                if (!token.tokenName.isEmpty()) {
                    QJsonObject tokenObj;
                    tokenObj["token"] = token.tokenName;
                    tokenObj["value"] = token.value;
                    tokenObj["datoshi"] = token.datoshi;
                    tokenObj["ticker"] = token.ticker;
                    tokenObj["availableCoins"] = token.availableCoins;
                    tokenObj["availableDatoshi"] = token.availableDatoshi;
                    balances.append(tokenObj);
                }
            }
            netData["balances"] = balances;
        } else {
            // Network data not loaded yet
            netData["address"] = "";
            netData["isLoaded"] = false;
            netData["balances"] = QJsonArray();
        }
        
        networksData[network] = netData;
    }
    
    result["networks"] = networksData;
    
    qDebug() << "[WalletConnect] getWalletData for" << walletName 
             << "- networks with data:" << wallet.walletInfo.keys()
             << "available networks:" << networks;
    
    return result;
}

QJsonArray DapModuleWalletConnect::getTransactionHistory(const QString& address, const QString& network) const {
    QJsonArray result;
    // TODO: Implement transaction history fetching from DapDataManager
    // This would require accessing the history module
    return result;
}

bool DapModuleWalletConnect::isConnected() const {
    return m_relay && m_relay->isConnected();
}

bool DapModuleWalletConnect::isSessionActive() const {
    return !m_activeSession.topic.isEmpty() && !m_activeSession.isExpired();
}

QString DapModuleWalletConnect::currentSessionTopic() const {
    return m_activeSession.topic;
}

QString DapModuleWalletConnect::peerName() const {
    qDebug() << "[WalletConnect] peerName() called, value:" << m_activeSession.peerMetadata.name;
    return m_activeSession.peerMetadata.name;
}

QString DapModuleWalletConnect::peerUrl() const {
    return m_activeSession.peerMetadata.url;
}

QStringList DapModuleWalletConnect::connectedChains() const {
    QStringList chains;
    if (m_activeSession.namespaces.contains(CELLFRAME_NAMESPACE)) {
        chains = m_activeSession.namespaces[CELLFRAME_NAMESPACE].chains;
    }
    return chains;
}

bool DapModuleWalletConnect::pair(const QString& uri) {
    qInfo() << "[WalletConnect] Pairing with URI:" << uri.left(50) << "...";
    
    if (!uri.startsWith("wc:")) {
        emit errorOccurred("Invalid WalletConnect URI");
        return false;
    }
    
    // Parse URI: wc:topic@version?relay-protocol=irn&symKey=...
    QString uriBody = uri.mid(3);
    
    int atPos = uriBody.indexOf('@');
    if (atPos < 0) {
        emit errorOccurred("Invalid URI format: missing @");
        return false;
    }
    
    QString topic = uriBody.left(atPos);
    QString rest = uriBody.mid(atPos + 1);
    
    int questionPos = rest.indexOf('?');
    QUrl tempUrl("http://temp?" + (questionPos > 0 ? rest.mid(questionPos + 1) : ""));
    QUrlQuery query(tempUrl);
    
    // Get symKey with full URL decoding and trim whitespace/newlines
    QString symKey = query.queryItemValue("symKey", QUrl::FullyDecoded).trimmed();
    // Remove any remaining control characters
    symKey.remove(QRegularExpression("[\\r\\n\\s]"));
    
    if (topic.isEmpty() || symKey.isEmpty()) {
        emit errorOccurred("Invalid URI: missing topic or symKey");
        return false;
    }
    
    // symKey should be 64 hex chars = 32 bytes
    qDebug() << "[WalletConnect] Parsed URI: topic=" << topic.left(16) << "symKey=" << symKey.left(16) << "... (length:" << symKey.length() << ")";
    
    QByteArray symKeyBytes = QByteArray::fromHex(symKey.toLatin1());
    if (symKeyBytes.size() != 32) {
        qWarning() << "[WalletConnect] Invalid symKey size:" << symKeyBytes.size() << "bytes (expected 32)";
        qWarning() << "[WalletConnect] symKey hex:" << symKey;
        emit errorOccurred("Invalid symKey in URI");
        return false;
    }
    
    // Store pairing
    m_pairings[topic] = symKeyBytes;
    
    // Tell worker about the pairing key for background decryption
    m_relay->setPairingKey(topic, symKeyBytes);
    
    // Subscribe to pairing topic
    m_relay->subscribe(topic);
    
    qInfo() << "[WalletConnect] Pairing initiated for topic:" << topic.left(16);
    
    return true;
}

void DapModuleWalletConnect::approveSession(qint64 proposalId, const QStringList& walletNames) {
    if (!m_pendingProposals.contains(proposalId)) {
        qWarning() << "[WalletConnect] Unknown proposal ID:" << proposalId;
        emit errorOccurred("Unknown session proposal");
        return;
    }
    
    SessionProposal proposal = m_pendingProposals.take(proposalId);
    
    // Get proposer's public key for X25519 DH
    QByteArray proposerPubKey = QByteArray::fromHex(proposal.proposerPublicKey.toLatin1());
    if (proposerPubKey.size() != 32) {
        qWarning() << "[WalletConnect] Invalid proposer public key size:" << proposerPubKey.size();
        emit errorOccurred("Invalid proposer public key");
        return;
    }
    
    qInfo() << "[WalletConnect] === Session Key Derivation ===";
    qInfo() << "[WalletConnect] Proposer public key (full):" << proposal.proposerPublicKey;
    qInfo() << "[WalletConnect] Responder public key (full):" << m_sessionKeyPair.publicKeyHex();
    qInfo() << "[WalletConnect] Responder private key (first 16):" << m_sessionKeyPair.privateKey.toHex().left(16);
    
    // Derive shared secret via X25519 DH
    QByteArray sharedSecret = deriveSharedSecret(m_sessionKeyPair.privateKey, proposerPubKey);
    if (sharedSecret.isEmpty()) {
        qWarning() << "[WalletConnect] Failed to derive shared secret";
        emit errorOccurred("Failed to derive session key");
        return;
    }
    
    qInfo() << "[WalletConnect] Raw shared secret (full):" << sharedSecret.toHex();
    
    // WalletConnect v2 key derivation (from @walletconnect/utils):
    // 1. symKey = HKDF-SHA256(sharedSecret, salt=empty, info=empty, length=32)
    // 2. topic = SHA256(symKey_as_bytes) where symKey_as_bytes is the hex string converted to bytes
    
    m_sessionSymKey = hkdfSha256(sharedSecret, 32);
    qInfo() << "[WalletConnect] Session symKey (HKDF, full):" << m_sessionSymKey.toHex();
    
    // hashKey in WalletConnect SDK: sha256(fromString(key, "base16"))
    // key is hex string, convert it to bytes then hash
    QByteArray topicHash = sha256(m_sessionSymKey);
    QString sessionTopic = QString::fromLatin1(topicHash.toHex());
    
    qInfo() << "[WalletConnect] Session topic (SHA256 of symKey):" << sessionTopic;
    
    // Configure worker with session key and topic for background decryption
    m_relay->setSessionKey(m_sessionSymKey);
    m_relay->setSessionTopic(sessionTopic);
    
    qInfo() << "[WalletConnect] Session topic (full):" << sessionTopic;
    qDebug() << "[WalletConnect] Proposer pub key:" << proposal.proposerPublicKey.left(16) << "...";
    qDebug() << "[WalletConnect] Responder pub key:" << m_sessionKeyPair.publicKeyHex().left(16) << "...";
    
    // Get available networks
    QStringList availableNetworks = getAvailableNetworks();
    
    // Build approved namespaces
    QHash<QString, SessionNamespace> approvedNamespaces;
    
    if (proposal.requiredNamespaces.contains(CELLFRAME_NAMESPACE) ||
        proposal.optionalNamespaces.contains(CELLFRAME_NAMESPACE)) {
        
        SessionNamespace ns;
        
        // Use available networks as chains
        for (const QString& network : availableNetworks) {
            ns.chains.append(QString("%1:%2").arg(CELLFRAME_NAMESPACE, network));
        }
        
        ns.methods = CELLFRAME_METHODS;
        ns.events = CELLFRAME_EVENTS;
        
        // Build accounts from real wallets
        for (const QString& walletName : walletNames) {
            for (const QString& network : availableNetworks) {
                QString address = getWalletAddress(walletName, network);
                if (!address.isEmpty()) {
                    ns.accounts.append(buildCaip10Account(network, address));
                    qDebug() << "[WalletConnect] Added account:" << walletName << network << address.left(20) << "...";
                } else {
                    qDebug() << "[WalletConnect] No address for wallet" << walletName << "on network" << network;
                }
            }
        }
        
        approvedNamespaces[CELLFRAME_NAMESPACE] = ns;
        
        qInfo() << "[WalletConnect] Approved session with" << ns.accounts.size() << "accounts on" << ns.chains.size() << "chains";
    }
    
    // Create session
    m_activeSession.topic = sessionTopic;
    m_activeSession.pairingTopic = proposal.pairingTopic;
    m_activeSession.peerMetadata = proposal.proposerMetadata;
    m_activeSession.namespaces = approvedNamespaces;
    m_activeSession.expiry = QDateTime::currentDateTime().addDays(7);
    m_activeSession.controller = m_sessionKeyPair.publicKeyHex();
    
    qInfo() << "[WalletConnect] Session created with peer:" << m_activeSession.peerMetadata.name
            << "url:" << m_activeSession.peerMetadata.url;
    
    // Subscribe to session topic
    m_relay->subscribe(sessionTopic);
    
    // Step 1: Send JSON-RPC response to session_propose on pairing topic
    QJsonObject proposeResponse;
    proposeResponse["id"] = proposalId;
    proposeResponse["jsonrpc"] = "2.0";
    
    QJsonObject proposeResult;
    proposeResult["relay"] = QJsonObject{{"protocol", RELAY_PROTOCOL}};
    proposeResult["responderPublicKey"] = m_sessionKeyPair.publicKeyHex();
    proposeResponse["result"] = proposeResult;
    
    sendEncrypted(proposal.pairingTopic, proposeResponse, TAG_SESSION_PROPOSE);
    
    // Step 2: Send wc_sessionSettle on session topic
    QJsonObject settlePayload;
    settlePayload["id"] = QDateTime::currentMSecsSinceEpoch() * 1000 + 1;
    settlePayload["jsonrpc"] = "2.0";
    settlePayload["method"] = "wc_sessionSettle";
    
    // Build namespaces for settle
    QJsonObject namespacesJson;
    for (auto it = approvedNamespaces.begin(); it != approvedNamespaces.end(); ++it) {
        QJsonObject nsJson;
        nsJson["chains"] = QJsonArray::fromStringList(it.value().chains);
        nsJson["methods"] = QJsonArray::fromStringList(it.value().methods);
        nsJson["events"] = QJsonArray::fromStringList(it.value().events);
        nsJson["accounts"] = QJsonArray::fromStringList(it.value().accounts);
        namespacesJson[it.key()] = nsJson;
    }
    
    // Build controller
    QJsonObject controller;
    controller["publicKey"] = m_sessionKeyPair.publicKeyHex();
    controller["metadata"] = QJsonObject{
        {"name", "Cellframe Wallet"},
        {"description", "Cellframe Desktop Wallet"},
        {"url", "https://cellframe.net"},
        {"icons", QJsonArray{"https://cellframe.net/favicon.ico"}}
    };
    
    QJsonObject settleParams;
    settleParams["relay"] = QJsonObject{{"protocol", RELAY_PROTOCOL}};
    settleParams["namespaces"] = namespacesJson;
    settleParams["controller"] = controller;
    settleParams["expiry"] = m_activeSession.expiry.toSecsSinceEpoch();
    
    settlePayload["params"] = settleParams;
    
    sendEncrypted(sessionTopic, settlePayload, TAG_SESSION_SETTLE);
    
    qInfo() << "[WalletConnect] Session approved:" << sessionTopic.left(16);
    
    // Save session for persistence
    saveSession();
    
    QVariantMap sessionInfo;
    sessionInfo["topic"] = sessionTopic;
    sessionInfo["peerName"] = proposal.proposerMetadata.name;
    sessionInfo["peerUrl"] = proposal.proposerMetadata.url;
    sessionInfo["chains"] = connectedChains();
    
    emit sessionEstablished(sessionInfo);
    emit sessionStatusChanged();
    
#ifdef Q_OS_ANDROID
    // Start background service to keep WebSocket alive
    startBackgroundService();
#endif
}

void DapModuleWalletConnect::rejectSession(qint64 proposalId, const QString& reason) {
    if (!m_pendingProposals.contains(proposalId)) {
        return;
    }
    
    SessionProposal proposal = m_pendingProposals.take(proposalId);
    
    QJsonObject response;
    response["id"] = proposalId;
    response["jsonrpc"] = "2.0";
    response["error"] = QJsonObject{
        {"code", ErrorCodes::USER_REJECTED},
        {"message", reason}
    };
    
    sendEncrypted(proposal.pairingTopic, response);
    
    qInfo() << "[WalletConnect] Session rejected:" << reason;
}

void DapModuleWalletConnect::approveRequest(qint64 requestId) {
    if (!m_pendingRequests.contains(requestId)) {
        qWarning() << "[WalletConnect] Unknown request ID:" << requestId;
        return;
    }
    
    SessionRequest request = m_pendingRequests.take(requestId);
    QJsonObject paramsObj = request.params.toObject();
    
    // Check if this is a transaction method that needs the real transaction system
    if (request.method == "cellframe_sendTransaction") {
        // Build params for DapTxCreate
        QString net = paramsObj["net"].toString();
        QString walletName = paramsObj["walletName"].toString();
        QString toAddr = paramsObj["toAddr"].toString();
        QString tokenName = paramsObj["tokenName"].toString();
        QString value = paramsObj["value"].toString();
        
        // Get wallet address
        QString walletAddress = getWalletAddress(walletName, net);
        
        // Get fee
        DapDataManager* dm = getDataManager();
        QString fee = "0.01";  // Default fee
        if (dm) {
            const auto& feeInfo = dm->getFee(net);
            QVariant feeValue = feeInfo.validatorFee.value("median_fee_coins");
            if (feeValue.isValid()) {
                fee = feeValue.toString();
            }
        }
        
        QVariantMap txParams;
        txParams[Dap::KeysParam::WALLET_NAME] = walletName;
        txParams[Dap::KeysParam::WALLET_ADDRESS] = walletAddress;
        txParams[Dap::KeysParam::NETWORK_NAME] = net;
        txParams[Dap::KeysParam::ADDR] = toAddr;
        txParams[Dap::KeysParam::TOKEN_NAME] = tokenName;
        txParams[Dap::KeysParam::AMOUNT] = value;
        txParams[Dap::KeysParam::FEE] = fee;
        txParams[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
        txParams[Dap::KeysParam::NODE_MODE_KEY] = DapNodeMode::getNodeModeString();
        
        qInfo() << "[WalletConnect] Executing real transaction:" << value << tokenName 
                << "from" << walletName << "to" << toAddr.left(20);
        
        executeTransaction("DapTxCreate", txParams, request.topic, requestId);
        return;
    }
    else if (request.method == "cellframe_stakeLockHold") {
        // Build params for staking
        QVariantMap txParams;
        txParams[Dap::KeysParam::WALLET_NAME] = paramsObj["walletName"].toString();
        txParams[Dap::KeysParam::NETWORK_NAME] = paramsObj["net"].toString();
        txParams[Dap::KeysParam::AMOUNT] = paramsObj["value"].toString();
        txParams[Dap::KeysParam::TOKEN_NAME] = paramsObj["tokenName"].toString();
        txParams[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
        txParams[Dap::KeysParam::NODE_MODE_KEY] = DapNodeMode::getNodeModeString();
        
        executeTransaction("DapTxStakeLock", txParams, request.topic, requestId);
        return;
    }
    else if (request.method == "cellframe_votingVote") {
        QVariantMap txParams;
        txParams[Dap::KeysParam::WALLET_NAME] = paramsObj["walletName"].toString();
        txParams[Dap::KeysParam::NETWORK_NAME] = paramsObj["net"].toString();
        txParams["voting_hash"] = paramsObj["votingHash"].toString();
        txParams["option_index"] = paramsObj["optionIndex"].toString();
        txParams[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();
        txParams[Dap::KeysParam::NODE_MODE_KEY] = DapNodeMode::getNodeModeString();
        
        executeTransaction("DapTxVote", txParams, request.topic, requestId);
        return;
    }
    
    // For other methods, execute synchronously
    QJsonValue result = executeMethod(request.method, request.params);
    sendResponse(request.topic, requestId, result);
    emit requestCompleted(requestId, true, result.toVariant());
}

void DapModuleWalletConnect::rejectRequest(qint64 requestId, const QString& reason) {
    if (!m_pendingRequests.contains(requestId)) {
        return;
    }
    
    SessionRequest request = m_pendingRequests.take(requestId);
    
    sendError(request.topic, requestId, ErrorCodes::USER_REJECTED, reason);
    
    emit requestCompleted(requestId, false, reason);
}

void DapModuleWalletConnect::disconnectSession() {
    if (m_activeSession.topic.isEmpty()) {
        return;
    }
    
#ifdef Q_OS_ANDROID
    // Stop background service
    stopBackgroundService();
#endif
    
    QJsonObject payload;
    payload["id"] = QDateTime::currentMSecsSinceEpoch();
    payload["jsonrpc"] = "2.0";
    payload["method"] = "wc_sessionDelete";
    payload["params"] = QJsonObject{
        {"code", 6000},
        {"message", "User disconnected"}
    };
    
    sendEncrypted(m_activeSession.topic, payload, TAG_SESSION_DELETE);
    
    m_relay->unsubscribe(m_activeSession.topic);
    
    QString topic = m_activeSession.topic;
    m_activeSession = Session();
    m_sessionSymKey.clear();
    
    // Clear saved session
    clearSavedSession();
    
    qInfo() << "[WalletConnect] Session disconnected:" << topic.left(16);
    
    emit sessionDisconnected("User disconnected");
    emit sessionStatusChanged();
}

QVariantList DapModuleWalletConnect::getPendingProposals() const {
    QVariantList list;
    for (auto it = m_pendingProposals.begin(); it != m_pendingProposals.end(); ++it) {
        QVariantMap info;
        info["id"] = it.key();
        info["peerName"] = it->proposerMetadata.name;
        info["peerUrl"] = it->proposerMetadata.url;
        info["peerIcon"] = it->proposerMetadata.icons.isEmpty() ? "" : it->proposerMetadata.icons.first();
        
        QStringList chains;
        if (it->requiredNamespaces.contains(CELLFRAME_NAMESPACE)) {
            chains = it->requiredNamespaces[CELLFRAME_NAMESPACE].chains;
        }
        info["chains"] = chains;
        
        list.append(info);
    }
    return list;
}

QVariantList DapModuleWalletConnect::getPendingRequests() const {
    QVariantList list;
    for (auto it = m_pendingRequests.begin(); it != m_pendingRequests.end(); ++it) {
        QVariantMap info;
        info["id"] = it.key();
        info["method"] = it->method;
        info["chainId"] = it->chainId;
        info["params"] = it->params.toVariant();
        list.append(info);
    }
    return list;
}

void DapModuleWalletConnect::onRelayConnected() {
    qInfo() << "[WalletConnect] Connected to relay";
    
    // Re-subscribe to all active topics after reconnect
    // (subscriptions are cleared on disconnect, so we must re-subscribe)
    
    // 1. Re-subscribe to active session topic
    if (!m_activeSession.topic.isEmpty() && !m_sessionSymKey.isEmpty()) {
        qInfo() << "[WalletConnect] Re-subscribing to session topic:" << m_activeSession.topic.left(16);
        m_relay->subscribe(m_activeSession.topic);
    }
    
    // 2. Re-subscribe to active pairing topics (for pending proposals)
    for (auto it = m_pairings.begin(); it != m_pairings.end(); ++it) {
        const QString& pairingTopic = it.key();
        // Don't re-subscribe to session's pairing topic if session is already active
        if (pairingTopic != m_activeSession.pairingTopic || m_activeSession.topic.isEmpty()) {
            qInfo() << "[WalletConnect] Re-subscribing to pairing topic:" << pairingTopic.left(16);
            m_relay->subscribe(pairingTopic);
        }
    }
    
    emit connectionStatusChanged();
}

void DapModuleWalletConnect::onRelayDisconnected() {
    qInfo() << "[WalletConnect] Disconnected from relay";
    emit connectionStatusChanged();
}

void DapModuleWalletConnect::onRelayError(const QString& error) {
    qWarning() << "[WalletConnect] Relay error:" << error;
    emit errorOccurred(error);
}

void DapModuleWalletConnect::onRelayMessage(const QString& topic, const QString& encryptedMessage) {
    qInfo() << "[WalletConnect] Received message on topic:" << topic.left(16) << "length:" << encryptedMessage.length();
    
    QByteArray symKey = getSymKeyForTopic(topic);
    if (symKey.isEmpty()) {
        qWarning() << "[WalletConnect] No key for topic:" << topic.left(16);
        return;
    }
    
    // Decode and decrypt
    QByteArray ciphertext = QByteArray::fromBase64(encryptedMessage.toLatin1());
    qDebug() << "[WalletConnect] Ciphertext length:" << ciphertext.length();
    QByteArray plaintext = decrypt(ciphertext, symKey);
    
    if (plaintext.isEmpty()) {
        qWarning() << "[WalletConnect] Failed to decrypt message";
        emit errorOccurred("Failed to decrypt message from dApp");
        return;
    }
    
    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(plaintext, &parseError);
    if (parseError.error != QJsonParseError::NoError) {
        qWarning() << "[WalletConnect] Failed to parse decrypted message";
        return;
    }
    
    QJsonObject payload = doc.object();
    QString method = payload["method"].toString();
    
    qDebug() << "[WalletConnect] Received method:" << method;
    
    if (method == "wc_sessionPropose") {
        processSessionProposal(payload);
    } else if (method == "wc_sessionSettle") {
        processSessionSettle(payload);
    } else if (method == "wc_sessionRequest") {
        processSessionRequest(payload);
    } else if (method == "wc_sessionDelete") {
        processSessionDelete(payload);
    } else {
        qDebug() << "[WalletConnect] Unknown method:" << method;
    }
}

void DapModuleWalletConnect::onTopicSubscribed(const QString& topic) {
    qInfo() << "[WalletConnect] Successfully subscribed to topic:" << topic.left(16) << "- waiting for dApp session proposal...";
}

// Worker thread message handlers (received from WcMessageHandler via WcRelayWorker)
void DapModuleWalletConnect::onWorkerSessionProposal(const QJsonObject& payload) {
    qInfo() << "[WalletConnect] Received protocol message from worker thread";
    QString method = payload["method"].toString();
    
    if (method == "wc_sessionPropose") {
        processSessionProposal(payload);
    } else if (method == "wc_sessionSettle") {
        processSessionSettle(payload);
    } else if (method == "wc_sessionDelete") {
        processSessionDelete(payload);
    } else {
        qDebug() << "[WalletConnect] Protocol message:" << method;
    }
}

void DapModuleWalletConnect::onWorkerSessionRequest(const QString& method, const QJsonObject& params, qint64 requestId) {
    qInfo() << "[WalletConnect] Write request from worker thread:" << method << "id:" << requestId;
    
    // Store request for later approval
    SessionRequest request;
    request.id = requestId;
    request.topic = m_activeSession.topic;
    request.method = method;
    request.params = params;
    
    m_pendingRequests[requestId] = request;
    
    // Emit to UI for user approval
    QVariantMap requestInfo;
    requestInfo["id"] = requestId;
    requestInfo["method"] = method;
    requestInfo["chainId"] = params["chainId"].toString();
    requestInfo["params"] = params;
    
    emit requestReceived(requestInfo);
}

QJsonValue DapModuleWalletConnect::executeMethodThreadSafe(const QString& method, const QJsonObject& params) {
    // This is called from worker thread - use only thread-safe operations!
    // Read-only wallet data is accessed through getWalletsManager() which should be thread-safe
    qInfo() << "[WalletConnect] Executing method on worker thread:" << method;
    
    // Map WalletConnect methods to internal handlers
    if (method == "cellframe_listWallets" || method == "cellframe_getWallets") {
        QStringList wallets = getAvailableWallets();
        QJsonArray result;
        for (const QString& w : wallets) {
            result.append(w);
        }
        return result;
    }
    
    if (method == "cellframe_getWalletData") {
        QString walletName = params["wallet"].toString();
        if (walletName.isEmpty()) {
            return QJsonObject{{"error", "Missing wallet parameter"}};
        }
        return getWalletData(walletName);
    }
    
    if (method == "cellframe_getWalletsWithData") {
        QJsonArray result;
        QStringList wallets = getAvailableWallets();
        for (const QString& walletName : wallets) {
            result.append(getWalletData(walletName));
        }
        return result;
    }
    
    if (method == "cellframe_listNetworks" || method == "cellframe_getNetworks") {
        QStringList networks = getAvailableNetworks();
        QJsonArray result;
        for (const QString& n : networks) {
            result.append(n);
        }
        return result;
    }
    
    if (method == "cellframe_getBalance") {
        QString wallet = params["wallet"].toString();
        QString network = params["network"].toString();
        
        auto* wm = getWalletsManager();
        if (!wm) {
            return QJsonObject{{"error", "Wallet manager not available"}};
        }
        
        const auto& walletsInfo = wm->getWalletsInfo();
        if (!walletsInfo.contains(wallet)) {
            return QJsonObject{{"error", "Wallet not found"}};
        }
        
        const auto& walletInfo = walletsInfo[wallet];
        if (!walletInfo.walletInfo.contains(network)) {
            return QJsonObject{{"error", "Network not found"}};
        }
        
        const auto& netInfo = walletInfo.walletInfo[network];
        QJsonArray balances;
        for (const auto& token : netInfo.networkInfo) {
            if (!token.tokenName.isEmpty()) {
                QJsonObject tokenObj;
                tokenObj["token"] = token.tokenName;
                tokenObj["value"] = token.value;
                tokenObj["datoshi"] = token.datoshi;
                balances.append(tokenObj);
            }
        }
        
        QJsonObject result;
        result["wallet"] = wallet;
        result["network"] = network;
        result["address"] = netInfo.address;
        result["balances"] = balances;
        return result;
    }
    
    // Unknown method
    qWarning() << "[WalletConnect] Unknown method in worker:" << method;
    return QJsonObject{{"error", QString("Unknown method: %1").arg(method)}};
}

void DapModuleWalletConnect::processSessionProposal(const QJsonObject& payload) {
    qint64 id = payload["id"].toVariant().toLongLong();
    QJsonObject params = payload["params"].toObject();
    
    // Debug: log raw proposer metadata
    QJsonObject proposer = params["proposer"].toObject();
    QJsonObject metadata = proposer["metadata"].toObject();
    qDebug() << "[WalletConnect] Raw params keys:" << params.keys();
    qDebug() << "[WalletConnect] Proposer keys:" << proposer.keys();
    qDebug() << "[WalletConnect] Metadata keys:" << metadata.keys();
    qDebug() << "[WalletConnect] Proposer metadata name:" << metadata["name"].toString();
    qDebug() << "[WalletConnect] Proposer metadata url:" << metadata["url"].toString();
    qDebug() << "[WalletConnect] Full metadata JSON:" << QJsonDocument(metadata).toJson(QJsonDocument::Compact);
    
    SessionProposal proposal = SessionProposal::fromJson(params);
    proposal.id = id;
    
    qDebug() << "[WalletConnect] Parsed proposal - name:" << proposal.proposerMetadata.name 
             << "url:" << proposal.proposerMetadata.url;
    
    // Get pairing topic from proposal params (WalletConnect v2 format)
    proposal.pairingTopic = params["pairingTopic"].toString();
    
    // If not in params, try to find in our pairings (fallback)
    if (proposal.pairingTopic.isEmpty()) {
        for (auto it = m_pairings.begin(); it != m_pairings.end(); ++it) {
            proposal.pairingTopic = it.key();
            break;
        }
    }
    
    qDebug() << "[WalletConnect] Proposal pairing topic:" << proposal.pairingTopic.left(16);
    
    m_pendingProposals[id] = proposal;
    
    qInfo() << "[WalletConnect] Session proposal received from:" << proposal.proposerMetadata.name;
    
    QVariantMap proposalInfo;
    proposalInfo["id"] = id;
    proposalInfo["peerName"] = proposal.proposerMetadata.name;
    proposalInfo["peerUrl"] = proposal.proposerMetadata.url;
    proposalInfo["peerDescription"] = proposal.proposerMetadata.description;
    proposalInfo["peerIcon"] = proposal.proposerMetadata.icons.isEmpty() ? "" : proposal.proposerMetadata.icons.first();
    
    QStringList chains;
    QStringList methods;
    if (proposal.requiredNamespaces.contains(CELLFRAME_NAMESPACE)) {
        chains = proposal.requiredNamespaces[CELLFRAME_NAMESPACE].chains;
        methods = proposal.requiredNamespaces[CELLFRAME_NAMESPACE].methods;
    }
    proposalInfo["chains"] = chains;
    proposalInfo["methods"] = methods;
    
    emit sessionProposalReceived(proposalInfo);
}

void DapModuleWalletConnect::processSessionSettle(const QJsonObject& payload) {
    qDebug() << "[WalletConnect] Session settle received";
    // Handle session settle from peer (if we initiated)
}

void DapModuleWalletConnect::processSessionRequest(const QJsonObject& payload) {
    qint64 id = payload["id"].toVariant().toLongLong();
    QJsonObject params = payload["params"].toObject();
    
    SessionRequest request;
    request.id = id;
    request.topic = m_activeSession.topic;
    request.chainId = params["chainId"].toString();
    
    QJsonObject requestObj = params["request"].toObject();
    request.method = requestObj["method"].toString();
    request.params = requestObj["params"];
    
    qInfo() << "[WalletConnect] Request received:" << request.method;
    
    // Check if method requires user approval
    bool requiresApproval = request.method.startsWith("cellframe_send") ||
                           request.method.startsWith("cellframe_stake") ||
                           request.method.startsWith("cellframe_voting") ||
                           request.method.startsWith("cellframe_create") ||
                           request.method.contains("Transaction");
    
    if (requiresApproval) {
        m_pendingRequests[id] = request;
        
        QVariantMap requestInfo;
        requestInfo["id"] = id;
        requestInfo["method"] = request.method;
        requestInfo["chainId"] = request.chainId;
        requestInfo["params"] = request.params.toVariant();
        
        emit requestReceived(requestInfo);
    } else {
        // Auto-approve read-only methods
        QJsonValue result = executeMethod(request.method, request.params);
        sendResponse(request.topic, id, result);
        emit requestCompleted(id, true, result.toVariant());
    }
}

void DapModuleWalletConnect::processSessionDelete(const QJsonObject& payload) {
    QJsonObject params = payload["params"].toObject();
    QString reason = params["message"].toString();
    
    m_relay->unsubscribe(m_activeSession.topic);
    m_activeSession = Session();
    m_sessionSymKey.clear();
    
    // Clear saved session when peer disconnects
    clearSavedSession();
    
    qInfo() << "[WalletConnect] Session deleted by peer:" << reason;
    
    emit sessionDisconnected(reason);
    emit sessionStatusChanged();
}

QJsonValue DapModuleWalletConnect::executeMethod(const QString& method, const QJsonValue& params) {
    qDebug() << "[WalletConnect] Executing method:" << method;
    
    QJsonObject paramsObj = params.toObject();
    
    // ===== Read Methods =====
    
    if (method == "cellframe_getNetworks") {
        return QJsonArray::fromStringList(getAvailableNetworks());
    }
    else if (method == "cellframe_getWallets") {
        return QJsonArray::fromStringList(getAvailableWallets());
    }
    else if (method == "cellframe_getWalletData" || method == "cellframe_getDataWallet") {
        QString walletName = paramsObj["walletName"].toString();
        if (walletName.isEmpty()) {
            return QJsonObject{{"error", "walletName required"}};
        }
        return getWalletData(walletName);
    }
    else if (method == "cellframe_getWalletsWithData") {
        // Batch method: returns all wallets with their data and balances
        QJsonArray result;
        auto* wm = getWalletsManager();
        
        if (!wm) {
            qWarning() << "[WalletConnect] WalletsManager not available for batch request";
            return QJsonArray();
        }
        
        const auto& walletsInfo = wm->getWalletsInfo();
        QStringList networks = getAvailableNetworks();
        
        qDebug() << "[WalletConnect] Batch request - wallets:" << walletsInfo.size() 
                 << "networks:" << networks;
        
        for (auto it = walletsInfo.begin(); it != walletsInfo.end(); ++it) {
            const QString& walletName = it.key();
            const auto& wallet = it.value();
            
            QJsonObject walletObj;
            walletObj["name"] = walletName;
            walletObj["status"] = wallet.status;
            
            // Get data for each network including balances
            QJsonObject networksData;
            int totalTokens = 0;
            
            for (const QString& network : networks) {
                QJsonObject netData;
                
                if (wallet.walletInfo.contains(network)) {
                    const auto& netInfo = wallet.walletInfo[network];
                    netData["address"] = netInfo.address;
                    netData["isLoaded"] = netInfo.isLoad;
                    
                    // Add token balances
                    QJsonArray balances;
                    for (const auto& token : netInfo.networkInfo) {
                        if (!token.tokenName.isEmpty()) {
                            QJsonObject tokenObj;
                            tokenObj["token"] = token.tokenName;
                            tokenObj["value"] = token.value;
                            tokenObj["datoshi"] = token.datoshi;
                            tokenObj["ticker"] = token.ticker;
                            tokenObj["availableCoins"] = token.availableCoins;
                            tokenObj["availableDatoshi"] = token.availableDatoshi;
                            balances.append(tokenObj);
                            totalTokens++;
                        }
                    }
                    netData["balances"] = balances;
                } else {
                    // Network data not loaded yet
                    netData["address"] = "";
                    netData["isLoaded"] = false;
                    netData["balances"] = QJsonArray();
                }
                
                networksData[network] = netData;
            }
            
            walletObj["networks"] = networksData;
            result.append(walletObj);
            
            if (totalTokens > 0) {
                qDebug() << "[WalletConnect] Wallet" << walletName << "has" << totalTokens << "tokens";
            }
        }
        
        qDebug() << "[WalletConnect] Batch getWalletsWithData: returned" << result.size() << "wallets";
        return result;
    }
    else if (method == "cellframe_getTransactions") {
        QString addr = paramsObj["addr"].toString();
        QString net = paramsObj["net"].toString();
        return getTransactionHistory(addr, net);
    }
    else if (method == "cellframe_getNodeStatus") {
        // TODO: Get actual node status from DapDataManager
        return QJsonObject{
            {"status", "online"},
            {"connected", true}
        };
    }
    else if (method == "cellframe_getVersions") {
        // TODO: Get real versions from node
        return QJsonObject{
            {"wallet", DAP_VERSION},
            {"node", "5.6.0"},
            {"sdk", "unknown"}
        };
    }
    else if (method == "cellframe_getFee") {
        QString net = paramsObj["net"].toString();
        // TODO: Get actual fee from DapDataManager->getFeeManager()
        return QJsonObject{
            {"network", net},
            {"networkFee", "0.01"},
            {"validatorFee", "0.001"}
        };
    }
    
    // ===== Write Methods (handled asynchronously via Transaction system) =====
    // These return a special marker - actual response sent via callback
    
    else if (method == "cellframe_sendTransaction") {
        // Will be handled by processSessionRequest with async transaction
        return QJsonObject{{"_async", true}};
    }
    else if (method == "cellframe_stakeLockHold") {
        return QJsonObject{{"_async", true}};
    }
    else if (method == "cellframe_votingVote") {
        return QJsonObject{{"_async", true}};
    }
    
    // ===== DEX Methods =====
    
    else if (method == "cellframe_getDexPairs") {
        // TODO: Get from DEX module
        return QJsonArray();
    }
    else if (method == "cellframe_getDexOrderList") {
        // TODO: Get from DEX module
        return QJsonArray();
    }
    
    // ===== Certificate Methods =====
    
    else if (method == "cellframe_getCertificates") {
        QString category = paramsObj["categoryCert"].toString();
        // TODO: Get from certificates module
        return QJsonArray();
    }
    
    // ===== Unknown Method =====
    
    qWarning() << "[WalletConnect] Unknown method:" << method;
    return QJsonObject{
        {"error", QString("Unknown method: %1").arg(method)},
        {"params", params}
    };
}

void DapModuleWalletConnect::sendResponse(const QString& topic, qint64 id, const QJsonValue& result) {
    QJsonObject response;
    response["id"] = id;
    response["jsonrpc"] = "2.0";
    response["result"] = result;
    
    sendEncrypted(topic, response, TAG_SESSION_REQUEST);
}

void DapModuleWalletConnect::sendError(const QString& topic, qint64 id, int code, const QString& message) {
    QJsonObject response;
    response["id"] = id;
    response["jsonrpc"] = "2.0";
    response["error"] = QJsonObject{
        {"code", code},
        {"message", message}
    };
    
    sendEncrypted(topic, response);
}

void DapModuleWalletConnect::sendEncrypted(const QString& topic, const QJsonObject& payload, int tag) {
    QByteArray symKey = getSymKeyForTopic(topic);
    if (symKey.isEmpty()) {
        qWarning() << "[WalletConnect] No key for topic:" << topic.left(16);
        return;
    }
    
    QString json = QString::fromUtf8(QJsonDocument(payload).toJson(QJsonDocument::Compact));
    
    qDebug() << "[WalletConnect] Sending to topic:" << topic.left(16) << "tag:" << tag;
    qDebug() << "[WalletConnect] Payload JSON:" << json.left(500) << (json.length() > 500 ? "..." : "");
    qDebug() << "[WalletConnect] SymKey (first 8 bytes):" << symKey.toHex().left(16);
    
    QByteArray encrypted = encrypt(json.toUtf8(), symKey);
    if (encrypted.isEmpty()) {
        qWarning() << "[WalletConnect] Encryption failed!";
        return;
    }
    
    QString message = QString::fromLatin1(encrypted.toBase64());
    qDebug() << "[WalletConnect] Encrypted message length:" << message.length();
    
    m_relay->publish(topic, message, tag);
}

QByteArray DapModuleWalletConnect::getSymKeyForTopic(const QString& topic) const {
    if (m_pairings.contains(topic)) {
        return m_pairings[topic];
    }
    if (topic == m_activeSession.topic) {
        return m_sessionSymKey;
    }
    return QByteArray();
}

QString DapModuleWalletConnect::buildCaip10Account(const QString& network, const QString& address) const {
    return QString("%1:%2:%3").arg(CELLFRAME_NAMESPACE, network, address);
}

QString DapModuleWalletConnect::decodeQRFromImage(const QString& imagePath) {
    // Use QR decoder from qrscanner module
    return DapQrDecoder::instance().decodeFromFile(imagePath);
}

void DapModuleWalletConnect::requestCameraPermission() {
    qInfo() << LOG_TAG << "Requesting camera permission...";
    
#ifdef CAMERA_SCANNER_ENABLED
    QCameraPermission cameraPermission;
    qApp->requestPermission(cameraPermission, this, [this](const QPermission& permission) {
        bool granted = (permission.status() == Qt::PermissionStatus::Granted);
        qInfo() << LOG_TAG << "Camera permission result:" << granted;
        emit cameraPermissionResult(granted);
    });
#else
    qInfo() << LOG_TAG << "Camera scanner not available on this platform";
    emit cameraPermissionResult(false);
#endif
}

bool DapModuleWalletConnect::hasCameraPermission() const {
#ifdef CAMERA_SCANNER_ENABLED
    QCameraPermission cameraPermission;
    return qApp->checkPermission(cameraPermission) == Qt::PermissionStatus::Granted;
#else
    return false;
#endif
}

bool DapModuleWalletConnect::isCameraScannerAvailable() const {
#ifdef CAMERA_SCANNER_ENABLED
    return true;
#else
    return false;
#endif
}

// ============================================================================
// Session Persistence
// ============================================================================

QString DapModuleWalletConnect::getSessionFilePath() const {
    QString dataPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dataPath);
    return dataPath + "/walletconnect_session.json";
}

void DapModuleWalletConnect::saveSession() {
    if (m_activeSession.topic.isEmpty()) {
        clearSavedSession();
        return;
    }
    
    QJsonObject sessionObj;
    sessionObj["topic"] = m_activeSession.topic;
    sessionObj["pairingTopic"] = m_activeSession.pairingTopic;
    sessionObj["controller"] = m_activeSession.controller;
    sessionObj["expiry"] = m_activeSession.expiry.toSecsSinceEpoch();
    sessionObj["sessionSymKey"] = QString::fromLatin1(m_sessionSymKey.toHex());
    
    // Save peer metadata
    QJsonObject peerMeta;
    peerMeta["name"] = m_activeSession.peerMetadata.name;
    peerMeta["description"] = m_activeSession.peerMetadata.description;
    peerMeta["url"] = m_activeSession.peerMetadata.url;
    peerMeta["icons"] = QJsonArray::fromStringList(m_activeSession.peerMetadata.icons);
    sessionObj["peerMetadata"] = peerMeta;
    
    // Save namespaces
    QJsonObject namespacesObj;
    for (auto it = m_activeSession.namespaces.begin(); it != m_activeSession.namespaces.end(); ++it) {
        QJsonObject nsObj;
        nsObj["chains"] = QJsonArray::fromStringList(it->chains);
        nsObj["accounts"] = QJsonArray::fromStringList(it->accounts);
        nsObj["methods"] = QJsonArray::fromStringList(it->methods);
        nsObj["events"] = QJsonArray::fromStringList(it->events);
        namespacesObj[it.key()] = nsObj;
    }
    sessionObj["namespaces"] = namespacesObj;
    
    // Save pairing symKey
    if (m_pairings.contains(m_activeSession.pairingTopic)) {
        sessionObj["pairingSymKey"] = QString::fromLatin1(m_pairings[m_activeSession.pairingTopic].toHex());
    }
    
    QFile file(getSessionFilePath());
    if (file.open(QIODevice::WriteOnly)) {
        file.write(QJsonDocument(sessionObj).toJson());
        file.close();
        qInfo() << "[WalletConnect] Session saved to disk";
    } else {
        qWarning() << "[WalletConnect] Failed to save session:" << file.errorString();
    }
}

void DapModuleWalletConnect::loadSession() {
    QFile file(getSessionFilePath());
    if (!file.exists()) {
        qDebug() << "[WalletConnect] No saved session found";
        return;
    }
    
    if (!file.open(QIODevice::ReadOnly)) {
        qWarning() << "[WalletConnect] Failed to open session file:" << file.errorString();
        return;
    }
    
    QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    file.close();
    
    if (!doc.isObject()) {
        qWarning() << "[WalletConnect] Invalid session file format";
        clearSavedSession();
        return;
    }
    
    QJsonObject sessionObj = doc.object();
    
    // Check expiry
    qint64 expiry = sessionObj["expiry"].toVariant().toLongLong();
    if (QDateTime::fromSecsSinceEpoch(expiry) < QDateTime::currentDateTime()) {
        qInfo() << "[WalletConnect] Saved session has expired, clearing";
        clearSavedSession();
        return;
    }
    
    // Restore session
    m_activeSession.topic = sessionObj["topic"].toString();
    m_activeSession.pairingTopic = sessionObj["pairingTopic"].toString();
    m_activeSession.controller = sessionObj["controller"].toString();
    m_activeSession.expiry = QDateTime::fromSecsSinceEpoch(expiry);
    m_sessionSymKey = QByteArray::fromHex(sessionObj["sessionSymKey"].toString().toLatin1());
    
    // Restore peer metadata
    QJsonObject peerMeta = sessionObj["peerMetadata"].toObject();
    qDebug() << "[WalletConnect] Loading peerMeta from disk:" << QJsonDocument(peerMeta).toJson(QJsonDocument::Compact);
    m_activeSession.peerMetadata.name = peerMeta["name"].toString();
    m_activeSession.peerMetadata.description = peerMeta["description"].toString();
    m_activeSession.peerMetadata.url = peerMeta["url"].toString();
    qDebug() << "[WalletConnect] Restored peer name:" << m_activeSession.peerMetadata.name
             << "url:" << m_activeSession.peerMetadata.url;
    for (const auto& icon : peerMeta["icons"].toArray()) {
        m_activeSession.peerMetadata.icons.append(icon.toString());
    }
    
    // Restore namespaces
    QJsonObject namespacesObj = sessionObj["namespaces"].toObject();
    for (auto it = namespacesObj.begin(); it != namespacesObj.end(); ++it) {
        QJsonObject nsObj = it.value().toObject();
        SessionNamespace ns;
        for (const auto& chain : nsObj["chains"].toArray()) ns.chains.append(chain.toString());
        for (const auto& acc : nsObj["accounts"].toArray()) ns.accounts.append(acc.toString());
        for (const auto& method : nsObj["methods"].toArray()) ns.methods.append(method.toString());
        for (const auto& event : nsObj["events"].toArray()) ns.events.append(event.toString());
        m_activeSession.namespaces[it.key()] = ns;
    }
    
    // Restore pairing symKey
    if (sessionObj.contains("pairingSymKey")) {
        QByteArray pairingKey = QByteArray::fromHex(sessionObj["pairingSymKey"].toString().toLatin1());
        m_pairings[m_activeSession.pairingTopic] = pairingKey;
        
        // Configure worker with pairing key (for background decryption)
        if (m_relay) {
            m_relay->setPairingKey(m_activeSession.pairingTopic, pairingKey);
        }
    }
    
    // Configure worker with session key and topic (for background decryption)
    if (m_relay && !m_sessionSymKey.isEmpty()) {
        m_relay->setSessionKey(m_sessionSymKey);
        m_relay->setSessionTopic(m_activeSession.topic);
    }
    
    qInfo() << "[WalletConnect] Session restored from disk - peer:" << m_activeSession.peerMetadata.name
            << "topic:" << m_activeSession.topic.left(16);
    
    emit sessionStatusChanged();
    
#ifdef Q_OS_ANDROID
    // Start background service to keep WebSocket alive
    startBackgroundService();
#endif
}

void DapModuleWalletConnect::clearSavedSession() {
    QFile::remove(getSessionFilePath());
    qDebug() << "[WalletConnect] Cleared saved session";
}

// ============================================================================
// Transaction Execution via DapTransactionRunner
// ============================================================================

void DapModuleWalletConnect::executeTransaction(const QString& command, const QVariantMap& params, 
                                                 const QString& topic, qint64 requestId) {
    qInfo() << "[WalletConnect] Executing transaction via" << command << "requestId:" << requestId;
    
    // Run transaction through the standard wallet transaction system
    // This will show the native confirmation UI
    DapTransactionRunner::run(
        command,
        params,
        [this, topic, requestId](const QVariant& result) {
            onTransactionResult(result, topic, requestId);
        }
    );
}

void DapModuleWalletConnect::onTransactionResult(const QVariant& result, const QString& topic, qint64 requestId) {
    qInfo() << "[WalletConnect] Transaction result received for request:" << requestId;
    
    QJsonDocument doc = QJsonDocument::fromJson(result.toByteArray());
    QJsonObject resultObj = doc.object();
    
    // Check for errors
    if (resultObj.contains("error")) {
        QJsonObject errorObj = resultObj["error"].toObject();
        QString errorMessage = errorObj["message"].toString();
        if (errorMessage.isEmpty()) {
            errorMessage = resultObj["error"].toString();
        }
        
        qWarning() << "[WalletConnect] Transaction failed:" << errorMessage;
        sendError(topic, requestId, ErrorCodes::INTERNAL_ERROR, errorMessage);
        emit requestCompleted(requestId, false, errorMessage);
        return;
    }
    
    // Extract result
    QJsonValue resultValue = resultObj["result"];
    if (resultValue.isObject()) {
        QJsonObject resObj = resultValue.toObject();
        // Try to get hash from various possible fields
        QString hash = resObj["tx_hash"].toString();
        if (hash.isEmpty()) hash = resObj["hash"].toString();
        if (hash.isEmpty()) hash = resObj["result"].toString();
        
        QJsonObject response;
        response["status"] = "ok";
        response["hash"] = hash;
        response["message"] = "Transaction sent successfully";
        
        qInfo() << "[WalletConnect] Transaction successful, hash:" << hash.left(16);
        sendResponse(topic, requestId, response);
        emit requestCompleted(requestId, true, response.toVariantMap());
    } else {
        // Return raw result
        sendResponse(topic, requestId, resultValue);
        emit requestCompleted(requestId, true, resultValue.toVariant());
    }
}

// ============= Android Deep Link & Background Service Support =============
#ifdef Q_OS_ANDROID

void DapModuleWalletConnect::notifyAndroidQtReady() {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;"
    );
    
    if (activity.isValid()) {
        QJniObject::callStaticMethod<void>(
            "com/cellframe/wallet/WalletExportActivity",
            "setQtReady",
            "()V"
        );
        qInfo() << "[WalletConnect] Notified Android that Qt is ready for deep links";
    }
}

void DapModuleWalletConnect::startBackgroundService() {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;"
    );
    
    if (activity.isValid()) {
        QJniObject peerNameJava = QJniObject::fromString(m_activeSession.peerMetadata.name);
        
        QJniObject::callStaticMethod<void>(
            "com/cellframe/wallet/WalletConnectService",
            "startService",
            "(Landroid/content/Context;Ljava/lang/String;)V",
            activity.object<jobject>(),
            peerNameJava.object<jstring>()
        );
        qInfo() << "[WalletConnect] Started Android background service for:" << m_activeSession.peerMetadata.name;
    }
}

void DapModuleWalletConnect::stopBackgroundService() {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative",
        "activity",
        "()Landroid/app/Activity;"
    );
    
    if (activity.isValid()) {
        QJniObject::callStaticMethod<void>(
            "com/cellframe/wallet/WalletConnectService",
            "stopService",
            "(Landroid/content/Context;)V",
            activity.object<jobject>()
        );
        qInfo() << "[WalletConnect] Stopped Android background service";
    }
}

void DapModuleWalletConnect::handleApplicationStateChange(Qt::ApplicationState state) {
    const char* stateStr = "Unknown";
    switch (state) {
        case Qt::ApplicationSuspended: stateStr = "Suspended"; break;
        case Qt::ApplicationHidden: stateStr = "Hidden"; break;
        case Qt::ApplicationInactive: stateStr = "Inactive"; break;
        case Qt::ApplicationActive: stateStr = "Active"; break;
    }
    
    qInfo() << "[WalletConnect] Application state changed to:" << stateStr 
            << "Session active:" << isSessionActive();
    
    if (isSessionActive()) {
        if (state == Qt::ApplicationSuspended || state == Qt::ApplicationHidden) {
            // App going to background with active session
            // Start the keep-alive timer to process events
            if (m_backgroundKeepAliveTimer && !m_backgroundKeepAliveTimer->isActive()) {
                qInfo() << "[WalletConnect] Starting background keep-alive timer";
                m_backgroundKeepAliveTimer->start();
            }
        } else if (state == Qt::ApplicationActive) {
            // App coming to foreground
            // Stop the keep-alive timer (event loop runs normally in foreground)
            if (m_backgroundKeepAliveTimer && m_backgroundKeepAliveTimer->isActive()) {
                qInfo() << "[WalletConnect] Stopping background keep-alive timer (app in foreground)";
                m_backgroundKeepAliveTimer->stop();
            }
        }
    } else {
        // No active session - stop timer if running
        if (m_backgroundKeepAliveTimer && m_backgroundKeepAliveTimer->isActive()) {
            m_backgroundKeepAliveTimer->stop();
        }
    }
}

// JNI Callback - called from Java when deep link is received
extern "C" JNIEXPORT void JNICALL
Java_com_cellframe_wallet_WalletExportActivity_handleWalletConnectUri(JNIEnv *env, jclass clazz, jstring wcUri)
{
    Q_UNUSED(clazz);
    
    if (!s_walletConnectInstance) {
        qWarning() << "[WalletConnect] JNI callback received but module instance is null";
        return;
    }
    
    const char* uriStr = env->GetStringUTFChars(wcUri, nullptr);
    QString qUri = QString::fromUtf8(uriStr);
    env->ReleaseStringUTFChars(wcUri, uriStr);
    
    // Use QMetaObject::invokeMethod to safely call from JNI thread
    QMetaObject::invokeMethod(s_walletConnectInstance, "handleDeepLinkUri", 
                              Qt::QueuedConnection, Q_ARG(QString, qUri));
}

#endif // Q_OS_ANDROID

// ============= iOS Deep Link Support =============
#ifdef Q_OS_IOS

// iOS Callback - called from Objective-C when deep link is received
extern "C" void handleIOSWalletConnectUri(const char* uri)
{
    if (!s_walletConnectInstance) {
        qWarning() << "[WalletConnect] iOS callback received but module instance is null";
        return;
    }
    
    QString qUri = QString::fromUtf8(uri);
    qInfo() << "[WalletConnect] iOS deep link received:" << qUri.left(50) << "...";
    
    // Use QMetaObject::invokeMethod to safely call from iOS thread
    QMetaObject::invokeMethod(s_walletConnectInstance, "handleDeepLinkUri", 
                              Qt::QueuedConnection, Q_ARG(QString, qUri));
}

#endif // Q_OS_IOS

// ============= Cross-platform Deep Link Handler =============
void DapModuleWalletConnect::handleDeepLinkUri(const QString& wcUri) {
    qInfo() << "[WalletConnect] Deep link received:" << wcUri.left(50) << "...";
    
    // Ensure module is initialized
    if (!m_initialized) {
        qInfo() << "[WalletConnect] Module not initialized, initializing now...";
        initialize();
    }
    
    // Process the WalletConnect URI
    if (pair(wcUri)) {
        qInfo() << "[WalletConnect] Deep link pairing initiated successfully";
        emit deepLinkReceived(wcUri);
    } else {
        qWarning() << "[WalletConnect] Failed to process deep link URI";
        emit errorOccurred(tr("Invalid WalletConnect link"));
    }
}

