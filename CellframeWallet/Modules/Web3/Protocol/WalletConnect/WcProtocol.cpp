/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "WcProtocol.h"
#include "WcCrypto.h"
#include "../../Core/Web3Method.h"
#include "../Web3ProtocolFactory.h"

#include <QJsonDocument>
#include <QJsonArray>
#include <QUrl>
#include <QUrlQuery>
#include <QRegularExpression>
#include <QFile>
#include <QDir>
#include <QStandardPaths>
#include <QDebug>

static const char* LOG_TAG = "[WcProtocol]";

namespace Web3 {

// Register protocol in factory
REGISTER_WEB3_PROTOCOL(WcProtocol, "walletconnect")

// ==================== Constructors ====================

WcProtocol::WcProtocol(const QVariantMap& config, QObject* parent)
    : WcProtocol(config.value("projectId").toString(), parent)
{
    // Store config for later access
    m_protocolConfig = config;
    
    // Apply additional config if present
    if (config.contains("wallets")) {
        setAvailableWallets(config.value("wallets").toStringList());
    }
    if (config.contains("networks")) {
        setAvailableNetworks(config.value("networks").toStringList());
    }
}

WcProtocol::WcProtocol(const QString& projectId, QObject* parent)
    : IWeb3Protocol(parent)
    , m_projectId(projectId)
{
    // Create session object
    m_session = new WcSession(this);
    m_session->generateKeyPair();
    
    // Create transport
    m_transport = new WcTransport(projectId, this);
    
    connect(m_transport, &WcTransport::connected, this, &WcProtocol::onTransportConnected);
    connect(m_transport, &WcTransport::disconnected, this, &WcProtocol::onTransportDisconnected);
    connect(m_transport, &WcTransport::error, this, &WcProtocol::onTransportError);
    connect(m_transport, &WcTransport::topicSubscribed, this, &WcProtocol::onTransportTopicSubscribed);
    connect(m_transport, &WcTransport::messageReceived, this, &WcProtocol::onTransportMessage);
    
    // Expiry timer
    m_expiryTimer = new QTimer(this);
    connect(m_expiryTimer, &QTimer::timeout, this, &WcProtocol::onSessionExpiryCheck);
    m_expiryTimer->start(3600 * 1000); // hourly
    
    // Pairing timeout timer
    m_pairingTimer = new QTimer(this);
    m_pairingTimer->setSingleShot(true);
    connect(m_pairingTimer, &QTimer::timeout, this, &WcProtocol::onPairingTimeout);
    
    // Store projectId in config
    m_protocolConfig["projectId"] = projectId;
    
    qInfo() << LOG_TAG << "Created with projectId:" << projectId.left(8);
}

WcProtocol::~WcProtocol() {
    stop();
}

// ==================== IWeb3Protocol Implementation ====================

void WcProtocol::start() {
    if (m_transport->isConnected()) return;
    
    loadSession();
    m_transport->connect();
    
    qInfo() << LOG_TAG << "Starting...";
}

void WcProtocol::stop() {
    if (m_transport) {
        m_transport->disconnect();
    }
    qInfo() << LOG_TAG << "Stopped";
}

bool WcProtocol::isRunning() const {
    return m_transport && m_transport->isConnected();
}

bool WcProtocol::isRelayConnected() const {
    return m_transport && m_transport->isConnected();
}

void WcProtocol::sendResponse(const QString& sessionId, const QString& requestId, 
                               const QJsonValue& result) {
    Q_UNUSED(sessionId)
    
    if (!m_session || m_session->topic().isEmpty()) {
        qWarning() << LOG_TAG << "No active session for response";
        return;
    }
    
    QJsonObject resp;
    resp["id"] = requestId.toLongLong();
    resp["jsonrpc"] = "2.0";
    resp["result"] = result;
    
    QByteArray json = QJsonDocument(resp).toJson(QJsonDocument::Compact);
    QByteArray encrypted = m_session->encrypt(m_session->topic(), json);
    m_transport->publish(m_session->topic(), QString::fromLatin1(encrypted.toBase64()), TAG_SESSION_REQUEST);
    
    qDebug() << LOG_TAG << "Sent response for request:" << requestId;
}

void WcProtocol::sendError(const QString& sessionId, const QString& requestId, 
                            int code, const QString& message) {
    Q_UNUSED(sessionId)
    
    if (!m_session || m_session->topic().isEmpty()) {
        qWarning() << LOG_TAG << "No active session for error response";
        return;
    }
    
    QJsonObject resp;
    resp["id"] = requestId.toLongLong();
    resp["jsonrpc"] = "2.0";
    resp["error"] = QJsonObject{{"code", code}, {"message", message}};
    
    QByteArray encrypted = m_session->encrypt(m_session->topic(),
        QJsonDocument(resp).toJson(QJsonDocument::Compact));
    m_transport->publish(m_session->topic(), QString::fromLatin1(encrypted.toBase64()), TAG_SESSION_REQUEST);
    
    qDebug() << LOG_TAG << "Sent error for request:" << requestId << "code:" << code;
}

QList<IWeb3Session*> WcProtocol::activeSessions() const {
    QList<IWeb3Session*> list;
    if (m_session && m_session->isActive()) {
        list.append(m_session);
    }
    return list;
}

IWeb3Session* WcProtocol::findSession(const QString& sessionId) const {
    if (m_session && m_session->sessionId() == sessionId) {
        return m_session;
    }
    return nullptr;
}

void WcProtocol::disconnectSession(const QString& sessionId) {
    if (!m_session || m_session->sessionId() != sessionId) return;
    if (m_session->topic().isEmpty()) return;
    
    // Send delete message
    QJsonObject payload;
    payload["id"] = QDateTime::currentMSecsSinceEpoch();
    payload["jsonrpc"] = "2.0";
    payload["method"] = "wc_sessionDelete";
    payload["params"] = QJsonObject{{"code", 6000}, {"message", "User disconnected"}};
    
    QByteArray encrypted = m_session->encrypt(m_session->topic(),
        QJsonDocument(payload).toJson(QJsonDocument::Compact));
    m_transport->publish(m_session->topic(), QString::fromLatin1(encrypted.toBase64()), TAG_SESSION_DELETE);
    
    QString topic = m_session->topic();
    m_transport->unsubscribe(topic);
    m_session->clear();
    clearSession();
    
    emit sessionClosed(sessionId, "User disconnected");
    
    qInfo() << LOG_TAG << "Session disconnected";
}

IWeb3Session* WcProtocol::anonymousSession() {
    if (!m_anonymousSession) {
        m_anonymousSession = new WcSession(this);
        m_anonymousSession->setPeerMetadata({"Anonymous", "Anonymous WalletConnect request", "", {}});
    }
    return m_anonymousSession;
}

// ==================== Pairing ====================

bool WcProtocol::initiatePairing(const QString& uri) {
    qInfo() << LOG_TAG << "Pairing:" << uri.left(50) << "...";
    
    if (!uri.startsWith("wc:")) {
        emit error("Invalid WalletConnect URI");
        return false;
    }
    
    // Parse URI: wc:topic@version?relay-protocol=irn&symKey=...
    QString body = uri.mid(3);
    int atPos = body.indexOf('@');
    if (atPos < 0) {
        emit error("Invalid URI: missing @");
        return false;
    }
    
    QString topic = body.left(atPos);
    QString rest = body.mid(atPos + 1);
    int qPos = rest.indexOf('?');
    
    QUrl tempUrl("http://t?" + (qPos > 0 ? rest.mid(qPos + 1) : ""));
    QUrlQuery query(tempUrl);
    QString symKey = query.queryItemValue("symKey", QUrl::FullyDecoded).trimmed();
    symKey.remove(QRegularExpression("[\\r\\n\\s]"));
    
    if (topic.isEmpty() || symKey.isEmpty()) {
        emit error("Invalid URI: missing topic or symKey");
        return false;
    }
    
    QByteArray symKeyBytes = QByteArray::fromHex(symKey.toLatin1());
    if (symKeyBytes.size() != 32) {
        emit error("Invalid symKey");
        return false;
    }
    
    m_session->setPairingKey(topic, symKeyBytes);
    m_transport->subscribe(topic);
    
    // Start pairing timeout
    m_pendingPairingTopic = topic;
    m_pairingTimer->start(PAIRING_TIMEOUT_MS);
    
    qInfo() << LOG_TAG << "Pairing initiated:" << topic.left(16);
    return true;
}

// ==================== Proposals ====================

QVariantList WcProtocol::pendingProposals() const {
    QVariantList list;
    for (auto it = m_pendingProposals.begin(); it != m_pendingProposals.end(); ++it) {
        QVariantMap info;
        info["id"] = QString::number(it.key());
        info["peerName"] = it->peerMetadata.name;
        info["peerUrl"] = it->peerMetadata.url;
        info["peerIcon"] = it->peerMetadata.icon();
        list.append(info);
    }
    return list;
}

void WcProtocol::approveProposal(const QString& proposalId, const QVariantMap& params) {
    qint64 id = proposalId.toLongLong();
    if (!m_pendingProposals.contains(id)) {
        qWarning() << LOG_TAG << "Unknown proposal:" << id;
        return;
    }
    
    Proposal proposal = m_pendingProposals.take(id);
    QStringList walletNames = params.value("wallets").toStringList();
    
    // Derive session key
    QByteArray proposerPubKey = QByteArray::fromHex(proposal.proposerPublicKey.toLatin1());
    QString sessionTopic = m_session->deriveSessionKey(proposerPubKey);
    if (sessionTopic.isEmpty()) {
        emit error("Failed to derive session key");
        return;
    }
    
    // Build namespaces
    buildSessionNamespaces(walletNames);
    
    // Set peer metadata and expiry
    m_session->setPeerMetadata(proposal.peerMetadata);
    m_session->setExpiry(QDateTime::currentDateTime().addDays(7));
    m_session->setController(m_session->publicKeyHex());
    
    // Subscribe to session topic
    m_transport->subscribe(sessionTopic);
    
    // Send propose response and session settle
    sendProposeResponse(proposal.id, proposal.pairingTopic);
    sendSessionSettle(sessionTopic);
    
    saveSession();
    
    QVariantMap sessionInfo = m_session->toVariantMap();
    emit sessionEstablished(m_session);
    
    qInfo() << LOG_TAG << "Session approved:" << sessionTopic.left(16);
}

void WcProtocol::rejectProposal(const QString& proposalId, const QString& reason) {
    qint64 id = proposalId.toLongLong();
    if (!m_pendingProposals.contains(id)) return;
    
    Proposal proposal = m_pendingProposals.take(id);
    
    QJsonObject resp;
    resp["id"] = id;
    resp["jsonrpc"] = "2.0";
    resp["error"] = QJsonObject{{"code", 4001}, {"message", reason}};
    
    QByteArray encrypted = m_session->encrypt(proposal.pairingTopic,
        QJsonDocument(resp).toJson(QJsonDocument::Compact));
    m_transport->publish(proposal.pairingTopic, QString::fromLatin1(encrypted.toBase64()));
    
    qInfo() << LOG_TAG << "Proposal rejected:" << id;
}

// ==================== Transport Callbacks ====================

void WcProtocol::onTransportConnected() {
    qInfo() << LOG_TAG << "Relay connected";
    
    // Re-subscribe to active session
    if (m_session && !m_session->topic().isEmpty()) {
        m_transport->subscribe(m_session->topic());
    }
    
    emit relayStatusChanged();
    emit statusChanged();
}

void WcProtocol::onTransportDisconnected() {
    qInfo() << LOG_TAG << "Relay disconnected";
    emit relayStatusChanged();
    emit statusChanged();
}

void WcProtocol::onTransportError(const QString& err) {
    qWarning() << LOG_TAG << "Transport error:" << err;
    emit error(err);
}

void WcProtocol::onTransportTopicSubscribed(const QString& topic) {
    qInfo() << LOG_TAG << "Subscribed to:" << topic.left(16);
}

void WcProtocol::onTransportMessage(const QString& topic, const QByteArray& encryptedData) {
    // Decrypt
    QByteArray decrypted = m_session->decrypt(topic, QByteArray::fromBase64(encryptedData));
    if (decrypted.isEmpty()) {
        qWarning() << LOG_TAG << "Decryption failed for topic:" << topic.left(16);
        return;
    }
    
    QJsonDocument doc = QJsonDocument::fromJson(decrypted);
    if (!doc.isObject()) {
        qWarning() << LOG_TAG << "Invalid JSON message";
        return;
    }
    
    processMessage(topic, doc.object());
}

void WcProtocol::onSessionExpiryCheck() {
    if (m_session && m_session->isExpired()) {
        qInfo() << LOG_TAG << "Session expired";
        QString sessionId = m_session->sessionId();
        m_session->clear();
        clearSession();
        emit sessionClosed(sessionId, "Session expired");
    }
}

// ==================== Message Processing ====================

void WcProtocol::processMessage(const QString& topic, const QJsonObject& payload) {
    QString method = payload["method"].toString();
    qDebug() << LOG_TAG << "Message:" << method;
    
    if (method == "wc_sessionPropose") {
        handleSessionPropose(topic, payload["id"].toVariant().toLongLong(), payload["params"].toObject());
    }
    else if (method == "wc_sessionRequest") {
        handleSessionRequest(payload["id"].toVariant().toLongLong(), payload["params"].toObject());
    }
    else if (method == "wc_sessionDelete") {
        handleSessionDelete(payload["params"].toObject());
    }
    else if (payload.contains("result")) {
        // Response to our request (e.g., settle acknowledgment)
        handleSessionSettleAck(payload["id"].toVariant().toLongLong());
    }
}

void WcProtocol::handleSessionPropose(const QString& topic, qint64 id, const QJsonObject& params) {
    // Stop pairing timeout - we received a proposal
    m_pairingTimer->stop();
    m_pendingPairingTopic.clear();
    
    QJsonObject proposer = params["proposer"].toObject();
    QJsonObject meta = proposer["metadata"].toObject();
    
    Proposal proposal;
    proposal.id = id;
    proposal.pairingTopic = params["pairingTopic"].toString();
    if (proposal.pairingTopic.isEmpty()) proposal.pairingTopic = topic;
    proposal.proposerPublicKey = proposer["publicKey"].toString();
    proposal.peerMetadata.name = meta["name"].toString();
    proposal.peerMetadata.description = meta["description"].toString();
    proposal.peerMetadata.url = meta["url"].toString();
    for (const auto& icon : meta["icons"].toArray()) {
        proposal.peerMetadata.icons.append(icon.toString());
    }
    
    m_pendingProposals[id] = proposal;
    
    QVariantMap info;
    info["id"] = QString::number(id);
    info["protocol"] = protocolId();
    info["peerName"] = proposal.peerMetadata.name;
    info["peerUrl"] = proposal.peerMetadata.url;
    info["peerIcon"] = proposal.peerMetadata.icon();
    info["peerDescription"] = proposal.peerMetadata.description;
    
    emit proposalReceived(info);
    
    qInfo() << LOG_TAG << "Proposal received from:" << proposal.peerMetadata.name;
}

void WcProtocol::handleSessionRequest(qint64 id, const QJsonObject& params) {
    QJsonObject request = params["request"].toObject();
    QString methodName = request["method"].toString();
    QJsonObject methodParams = request["params"].toObject();
    
    emit requestReceived(m_session, QString::number(id), methodName, methodParams);
    
    qDebug() << LOG_TAG << "Request:" << methodName << "id:" << id;
}

void WcProtocol::handleSessionDelete(const QJsonObject& params) {
    QString reason = params["message"].toString();
    QString sessionId = m_session->sessionId();
    
    m_session->clear();
    clearSession();
    
    emit sessionClosed(sessionId, reason);
    
    qInfo() << LOG_TAG << "Session deleted by peer:" << reason;
}

void WcProtocol::handleSessionSettleAck(qint64 id) {
    qDebug() << LOG_TAG << "Settle acknowledged:" << id;
}

// ==================== Session Building ====================

void WcProtocol::buildSessionNamespaces(const QStringList& walletNames) {
    WcSession::Namespace ns;
    
    // Build chains
    for (const QString& net : m_availableNetworks) {
        ns.chains.append(QString("%1:%2").arg(CELLFRAME_NAMESPACE, net));
    }
    
    // Get all registered methods from Web3MethodRegistry
    ns.methods = Web3MethodRegistry::instance()->getMethodNames();
    qInfo() << LOG_TAG << "Session namespace methods:" << ns.methods.size() << ns.methods;
    
    ns.events = {"accountsChanged", "chainChanged"};
    
    // Build accounts
    for (const QString& wallet : walletNames) {
        for (const QString& net : m_availableNetworks) {
            QString addr = m_addressGetter ? m_addressGetter(wallet, net) : QString();
            if (!addr.isEmpty()) {
                ns.accounts.append(buildCaip10Account(net, addr));
            }
        }
    }
    
    QHash<QString, WcSession::Namespace> namespaces;
    namespaces[CELLFRAME_NAMESPACE] = ns;
    m_session->setNamespaces(namespaces);
}

void WcProtocol::sendProposeResponse(qint64 proposalId, const QString& pairingTopic) {
    QJsonObject resp;
    resp["id"] = proposalId;
    resp["jsonrpc"] = "2.0";
    resp["result"] = QJsonObject{
        {"relay", QJsonObject{{"protocol", RELAY_PROTOCOL}}},
        {"responderPublicKey", m_session->publicKeyHex()}
    };
    
    QByteArray encrypted = m_session->encrypt(pairingTopic,
        QJsonDocument(resp).toJson(QJsonDocument::Compact));
    m_transport->publish(pairingTopic, QString::fromLatin1(encrypted.toBase64()), TAG_SESSION_PROPOSE);
}

void WcProtocol::sendSessionSettle(const QString& sessionTopic) {
    const auto& ns = m_session->namespaces()[CELLFRAME_NAMESPACE];
    
    QJsonObject namespacesJson;
    namespacesJson[CELLFRAME_NAMESPACE] = QJsonObject{
        {"chains", QJsonArray::fromStringList(ns.chains)},
        {"methods", QJsonArray::fromStringList(ns.methods)},
        {"events", QJsonArray::fromStringList(ns.events)},
        {"accounts", QJsonArray::fromStringList(ns.accounts)}
    };
    
    QJsonObject payload;
    payload["id"] = QDateTime::currentMSecsSinceEpoch() * 1000 + 1;
    payload["jsonrpc"] = "2.0";
    payload["method"] = "wc_sessionSettle";
    payload["params"] = QJsonObject{
        {"relay", QJsonObject{{"protocol", RELAY_PROTOCOL}}},
        {"namespaces", namespacesJson},
        {"controller", QJsonObject{
            {"publicKey", m_session->publicKeyHex()},
            {"metadata", QJsonObject{
                {"name", "Cellframe Wallet"},
                {"description", "Cellframe Desktop Wallet"},
                {"url", "https://cellframe.net"},
                {"icons", QJsonArray{"https://cellframe.net/favicon.ico"}}
            }}
        }},
        {"expiry", m_session->expiry().toSecsSinceEpoch()}
    };
    
    QByteArray encrypted = m_session->encrypt(sessionTopic,
        QJsonDocument(payload).toJson(QJsonDocument::Compact));
    m_transport->publish(sessionTopic, QString::fromLatin1(encrypted.toBase64()), TAG_SESSION_SETTLE);
}

// ==================== Persistence ====================

QString WcProtocol::sessionFilePath() const {
    QString path = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(path);
    return path + "/wc_session.json";
}

void WcProtocol::saveSession() {
    if (!m_session || m_session->topic().isEmpty()) {
        clearSession();
        return;
    }
    
    QFile file(sessionFilePath());
    if (file.open(QIODevice::WriteOnly)) {
        file.write(QJsonDocument(m_session->toJson()).toJson());
    }
}

void WcProtocol::loadSession() {
    QFile file(sessionFilePath());
    if (!file.exists() || !file.open(QIODevice::ReadOnly)) return;
    
    QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (doc.isObject() && m_session->fromJson(doc.object())) {
        qInfo() << LOG_TAG << "Session loaded:" << m_session->peerName();
        emit sessionEstablished(m_session);
    }
}

void WcProtocol::clearSession() {
    QFile::remove(sessionFilePath());
}

// ==================== Helpers ====================

void WcProtocol::setAvailableWallets(const QStringList& wallets) {
    m_availableWallets = wallets;
}

void WcProtocol::setAvailableNetworks(const QStringList& networks) {
    IWeb3Protocol::setAvailableNetworks(networks);
}

QString WcProtocol::buildCaip10Account(const QString& network, const QString& address) const {
    return QString("%1:%2:%3").arg(CELLFRAME_NAMESPACE, network, address);
}

void WcProtocol::onPairingTimeout() {
    if (m_pendingPairingTopic.isEmpty()) return;
    
    qWarning() << LOG_TAG << "Pairing timeout for topic:" << m_pendingPairingTopic.left(16);
    
    // Unsubscribe from the topic
    m_transport->unsubscribe(m_pendingPairingTopic);
    m_pendingPairingTopic.clear();
    
    emit error(tr("Connection timeout. The dApp did not respond. Please try again with a fresh QR code."));
}

} // namespace Web3

