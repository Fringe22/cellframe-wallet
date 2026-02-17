/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "WcTransport.h"
#include "WcCrypto.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QUrlQuery>
#include <QCryptographicHash>
#include <QRandomGenerator>
#include <QDateTime>
#include <QDebug>

static const char* LOG_TAG = "[WcTransport]";

namespace Web3 {

WcTransport::WcTransport(const QString& projectId, QObject* parent)
    : DapWebSocket::DapWsClient(parent)
    , m_projectId(projectId)
{
    // Generate Ed25519 key pair for relay authentication
    m_authKeyPair = WcCrypto::generateEd25519KeyPair();
    
    // Configure base client
    DapWebSocket::ClientConfig config;
    config.url = RELAY_URL;
    config.pingIntervalMs = 30000;
    config.autoReconnect = true;
    config.reconnectMaxAttempts = 10;
    config.reconnectBaseDelayMs = 1000;
    config.reconnectMaxDelayMs = 30000;
    config.userAgent = "Cellframe-Wallet/1.0";
    setConfig(config);
    
    // Connect to text message signal for JSON-RPC handling
    QObject::connect(this, &DapWebSocket::DapWsClient::textMessageReceived,
                     this, &WcTransport::onTextMessage);
    
    // Forward errors
    QObject::connect(this, &DapWebSocket::DapWsClient::errorOccurred,
                     this, &WcTransport::error);
    
    qInfo() << LOG_TAG << "Created with projectId:" << projectId.left(8);
}

WcTransport::~WcTransport() {
    disconnect(true);
}

// ==================== Connection ====================

QUrl WcTransport::buildConnectionUrl(const QString& baseUrl) {
    Q_UNUSED(baseUrl)
    
    // Build authenticated URL with JWT
    QString authenticatedUrl = WcCrypto::buildAuthenticatedRelayUrl(RELAY_URL, m_projectId, m_authKeyPair);
    
    if (authenticatedUrl.isEmpty()) {
        qCritical() << LOG_TAG << "Failed to build authenticated relay URL";
        emit error("Authentication failed");
        return QUrl(RELAY_URL);
    }
    
    qDebug() << LOG_TAG << "Connection URL:" << authenticatedUrl.left(80) << "...";
    return QUrl(authenticatedUrl);
}

void WcTransport::onConnectedInternal() {
    qInfo() << LOG_TAG << "Connected to relay";
    
    // Resubscribe to all topics
    for (const QString& topic : m_subscriptions) {
        qDebug() << LOG_TAG << "Resubscribing to:" << topic.left(16);
        
        qint64 id = generateRequestId();
        m_pendingSubscriptions[id] = topic;
        
        sendJsonRpc("irn_subscribe", {{"topic", topic}}, id);
    }
}

// ==================== Topics ====================

void WcTransport::subscribe(const QString& topic) {
    if (m_subscriptions.contains(topic)) {
        qDebug() << LOG_TAG << "Already subscribed to:" << topic.left(16);
        return;
    }
    
    m_subscriptions.insert(topic);
    
    if (isConnected()) {
        qint64 id = generateRequestId();
        m_pendingSubscriptions[id] = topic;
        
        sendJsonRpc("irn_subscribe", {{"topic", topic}}, id);
        
        qDebug() << LOG_TAG << "Subscribing to:" << topic.left(16);
    }
}

void WcTransport::unsubscribe(const QString& topic) {
    if (!m_subscriptions.contains(topic)) return;
    
    m_subscriptions.remove(topic);
    
    if (isConnected()) {
        sendJsonRpc("irn_unsubscribe", {{"topic", topic}}, generateRequestId());
        qDebug() << LOG_TAG << "Unsubscribed from:" << topic.left(16);
    }
}

// ==================== Messaging ====================

void WcTransport::publish(const QString& topic, const QString& message, int tag) {
    if (!isConnected()) {
        qWarning() << LOG_TAG << "Cannot publish: not connected";
        return;
    }
    
    QVariantMap params;
    params["topic"] = topic;
    params["message"] = message;
    params["ttl"] = 86400;  // 24 hours
    params["prompt"] = true;
    
    if (tag > 0) {
        params["tag"] = tag;
    }
    
    sendJsonRpc("irn_publish", params, generateRequestId());
    
    qDebug() << LOG_TAG << "Published to:" << topic.left(16) << "size:" << message.length();
}

// ==================== JSON-RPC ====================

qint64 WcTransport::generateRequestId() {
    // WalletConnect v2 requires timestamp-based request IDs
    // Format: timestamp in milliseconds * 1000 + counter
    qint64 timestamp = QDateTime::currentMSecsSinceEpoch();
    return timestamp * 1000 + (m_requestCounter++ % 1000);
}

void WcTransport::sendJsonRpc(const QString& method, const QVariantMap& params, qint64 id) {
    QJsonObject request;
    request["id"] = static_cast<double>(id);  // JSON doesn't have int64, use double
    request["jsonrpc"] = "2.0";
    request["method"] = method;
    request["params"] = QJsonObject::fromVariantMap(params);
    
    QString json = QString::fromUtf8(QJsonDocument(request).toJson(QJsonDocument::Compact));
    sendTextMessage(json);
}

void WcTransport::onTextMessage(const QString& message) {
    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(message.toUtf8(), &parseError);
    
    if (parseError.error != QJsonParseError::NoError) {
        qWarning() << LOG_TAG << "Invalid JSON:" << parseError.errorString();
        return;
    }
    
    QJsonObject obj = doc.object();
    
    // Check if it's a subscription response
    qint64 responseId = static_cast<qint64>(obj["id"].toDouble());
    if (obj.contains("id") && m_pendingSubscriptions.contains(responseId)) {
        handleSubscription(obj);
        return;
    }
    
    // Check if it's a publish (incoming message)
    if (obj.contains("method") && obj["method"].toString() == "irn_subscription") {
        handlePublish(obj);
        return;
    }
    
    // Log other responses (e.g., publish acknowledgments or errors)
    if (obj.contains("id")) {
        if (obj.contains("error")) {
            QJsonObject err = obj["error"].toObject();
            qWarning() << LOG_TAG << "Relay error - code:" << err["code"].toInt() 
                       << "message:" << err["message"].toString();
        } else if (obj.contains("result")) {
            // Publish acknowledgment - success
            qDebug() << LOG_TAG << "Relay acknowledged message";
        }
    }
}

void WcTransport::handleSubscription(const QJsonObject& response) {
    qint64 id = static_cast<qint64>(response["id"].toDouble());
    QString topic = m_pendingSubscriptions.take(id);
    
    if (response.contains("result")) {
        qInfo() << LOG_TAG << "Subscribed to:" << topic.left(16);
        emit topicSubscribed(topic);
    } else if (response.contains("error")) {
        QString err = response["error"].toObject()["message"].toString();
        qWarning() << LOG_TAG << "Subscription failed:" << err;
        m_subscriptions.remove(topic);
        emit error("Subscription failed: " + err);
    }
}

void WcTransport::handlePublish(const QJsonObject& message) {
    QJsonObject params = message["params"].toObject();
    QJsonObject data = params["data"].toObject();
    
    QString topic = data["topic"].toString();
    QString encryptedMessage = data["message"].toString();
    
    if (topic.isEmpty() || encryptedMessage.isEmpty()) {
        qWarning() << LOG_TAG << "Invalid publish message";
        return;
    }
    
    qDebug() << LOG_TAG << "Received on:" << topic.left(16) << "size:" << encryptedMessage.length();
    emit messageReceived(topic, encryptedMessage.toUtf8());
}

} // namespace Web3
