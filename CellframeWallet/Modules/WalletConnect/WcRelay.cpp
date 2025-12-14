/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "WcRelay.h"

#include <QJsonDocument>
#include <QJsonArray>
#include <QUrlQuery>
#include <QDebug>
#include <QDateTime>
#include <QRandomGenerator>
#include <QThread>

#define LOG_TAG "[WcRelay]"

namespace WalletConnect {

WcRelay::WcRelay(const QString& projectId, QObject* parent)
    : DapWebSocket::DapWsClient(parent)
    , m_projectId(projectId)
{
    // Generate Ed25519 key pair for relay authentication
    m_authKeyPair = generateEd25519KeyPair();
    
    // Configure base client
    DapWebSocket::ClientConfig cfg;
    cfg.pingIntervalMs = 30000;
    cfg.reconnectMaxAttempts = 5;
    cfg.autoReconnect = true;
    cfg.userAgent = "Cellframe-Wallet/1.0";
    cfg.origin = "https://cellframe.net";
    setConfig(cfg);
    
    // Handle incoming text messages
    QObject::connect(this, &DapWebSocket::DapWsClient::textMessageReceived,
                     this, &WcRelay::onTextMessageReceived);
    
    // Forward base class error signal
    QObject::connect(this, &DapWebSocket::DapWsClient::errorOccurred,
                     this, &WcRelay::error);
    
    qInfo() << LOG_TAG << "Created with project ID:" << m_projectId;
}

WcRelay::~WcRelay() {
    m_pendingRequests.clear();
}

void WcRelay::connectToRelay(const QString& relayUrl) {
    QString url = relayUrl.isEmpty() ? DEFAULT_RELAY_URL : relayUrl;
    m_relayUrl = url;
    
    qInfo() << LOG_TAG << "Connecting to relay:" << url;
    
    // Call base class connect
    connect(url);
}

void WcRelay::disconnectFromRelay() {
    disconnect(true);
}

void WcRelay::subscribe(const QString& topic) {
    if (!isConnected()) {
        qWarning() << LOG_TAG << "Cannot subscribe: not connected";
        emit error("Cannot subscribe: not connected to relay");
        return;
    }
    
    if (m_subscriptions.contains(topic)) {
        qDebug() << LOG_TAG << "Already subscribed to topic:" << topic.left(16);
        return;
    }
    
    QJsonObject params;
    params["topic"] = topic;
    
    sendJsonRpcRequest("irn_subscribe", params, [this, topic](const QJsonValue& result, 
                                                               const QJsonObject& err, 
                                                               qint64 /*id*/) {
        if (!err.isEmpty()) {
            QString errorMsg = err["message"].toString();
            qWarning() << LOG_TAG << "Subscribe error:" << errorMsg;
            emit error("Subscription failed: " + errorMsg);
            return;
        }
        
        QString subscriptionId = result.toString();
        m_subscriptions[topic] = subscriptionId;
        
        qInfo() << LOG_TAG << "Subscribed to topic:" << topic.left(16);
        emit subscribed(topic);
    });
}

void WcRelay::unsubscribe(const QString& topic) {
    if (!isConnected()) {
        return;
    }
    
    if (!m_subscriptions.contains(topic)) {
        return;
    }
    
    QString subscriptionId = m_subscriptions.take(topic);
    
    QJsonObject params;
    params["id"] = subscriptionId;
    
    sendJsonRpcRequest("irn_unsubscribe", params, [topic](const QJsonValue& /*result*/, 
                                                          const QJsonObject& err, 
                                                          qint64 /*id*/) {
        if (!err.isEmpty()) {
            qWarning() << LOG_TAG << "Unsubscribe error:" << err["message"].toString();
        } else {
            qDebug() << LOG_TAG << "Unsubscribed from topic:" << topic.left(16);
        }
    });
}

void WcRelay::publish(const QString& topic, const QString& message, 
                      int tag, int ttl, bool prompt) {
    if (!isConnected()) {
        qWarning() << LOG_TAG << "Cannot publish: not connected";
        emit error("Cannot publish: not connected to relay");
        return;
    }
    
    qInfo() << LOG_TAG << "Publishing to topic:" << topic.left(16) 
            << "tag:" << tag << "ttl:" << ttl << "msg_len:" << message.length();
    
    QJsonObject params;
    params["topic"] = topic;
    params["message"] = message;
    params["ttl"] = ttl;
    params["tag"] = tag;
    params["prompt"] = prompt;
    
    sendJsonRpcRequest("irn_publish", params, [this, topic, tag](const QJsonValue& /*result*/, 
                                                                  const QJsonObject& err, 
                                                                  qint64 /*id*/) {
        if (!err.isEmpty()) {
            QString errorMsg = err["message"].toString();
            qCritical() << LOG_TAG << "Publish FAILED to topic:" << topic.left(16) 
                       << "tag:" << tag << "error:" << errorMsg;
            emit error("Publish failed: " + errorMsg);
        } else {
            qInfo() << LOG_TAG << "Published OK to topic:" << topic.left(16) << "tag:" << tag;
        }
    });
}

QUrl WcRelay::buildConnectionUrl(const QString& baseUrl) {
    // Build authenticated URL with JWT
    QString authenticatedUrl = buildAuthenticatedRelayUrl(baseUrl, m_projectId, m_authKeyPair);
    
    if (authenticatedUrl.isEmpty()) {
        qCritical() << LOG_TAG << "Failed to build authenticated relay URL";
        return QUrl();
    }
    
    qDebug() << LOG_TAG << "Authenticated URL:" << authenticatedUrl.left(80) << "...";
    
    return QUrl(authenticatedUrl);
}

void WcRelay::configureRequest(QNetworkRequest& request) {
    // Call base implementation for default headers
    DapWebSocket::DapWsClient::configureRequest(request);
    
    // WalletConnect-specific headers are already in URL query params via JWT
}

void WcRelay::onConnectedInternal() {
    qInfo() << LOG_TAG << "Connected to relay server";
    
    // CRITICAL: Clear subscriptions - they are invalid after disconnect!
    // The relay server doesn't know about old subscription IDs after reconnect
    if (!m_subscriptions.isEmpty()) {
        qInfo() << LOG_TAG << "Clearing" << m_subscriptions.size() << "stale subscriptions";
        m_subscriptions.clear();
    }
    
    // Clear pending requests on reconnect
    m_pendingRequests.clear();
    
    // Call base implementation
    DapWebSocket::DapWsClient::onConnectedInternal();
}

void WcRelay::onDisconnectedInternal() {
    qInfo() << LOG_TAG << "Disconnected from relay server";
    
    // Clear subscriptions
    if (!m_subscriptions.isEmpty()) {
        qInfo() << LOG_TAG << "Clearing" << m_subscriptions.size() << "subscriptions on disconnect";
        m_subscriptions.clear();
    }
    
    // Clear pending requests
    m_pendingRequests.clear();
    
    // Call base implementation
    DapWebSocket::DapWsClient::onDisconnectedInternal();
}

// ============================================================================
// JSON-RPC Implementation (IRN Protocol)
// ============================================================================

void WcRelay::onTextMessageReceived(const QString& message) {
    qDebug() << LOG_TAG << "Text message received, length:" << message.length() 
             << "thread:" << QThread::currentThread()->objectName();
    
    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(message.toUtf8(), &parseError);
    
    if (parseError.error != QJsonParseError::NoError) {
        qWarning() << LOG_TAG << "Failed to parse JSON-RPC message:" << parseError.errorString();
        return;
    }
    
    if (!doc.isObject()) {
        qWarning() << LOG_TAG << "JSON-RPC message is not an object";
        return;
    }
    
    handleJsonRpcMessage(doc.object());
}

void WcRelay::handleJsonRpcMessage(const QJsonObject& msg) {
    // Check if it's a response (has "id" and "result"/"error")
    if (msg.contains("id") && (msg.contains("result") || msg.contains("error"))) {
        handleJsonRpcResponse(msg);
    }
    // Check if it's a notification (has "method" but no "id" or id is notification format)
    else if (msg.contains("method")) {
        handleJsonRpcNotification(msg);
    }
    else {
        qWarning() << LOG_TAG << "Unknown JSON-RPC message format";
    }
}

void WcRelay::handleJsonRpcResponse(const QJsonObject& response) {
    qint64 id = response["id"].toVariant().toLongLong();
    
    auto it = m_pendingRequests.find(id);
    if (it == m_pendingRequests.end()) {
        qDebug() << LOG_TAG << "Response for unknown request ID:" << id;
        return;
    }
    
    PendingRequest pending = it.value();
    m_pendingRequests.erase(it);
    
    if (!pending.callback) {
        return;
    }
    
    if (response.contains("error")) {
        QJsonObject error = response["error"].toObject();
        pending.callback(QJsonValue(), error, id);
    } else {
        pending.callback(response["result"], QJsonObject(), id);
    }
}

void WcRelay::handleJsonRpcNotification(const QJsonObject& notification) {
    QString method = notification["method"].toString();
    QJsonValue params = notification["params"];
    
    qInfo() << LOG_TAG << "Received JSON-RPC notification:" << method;
    
    if (method == "irn_subscription") {
        handleSubscriptionMessage(params);
    } else {
        qWarning() << LOG_TAG << "Unknown notification method:" << method;
    }
}

qint64 WcRelay::generateRequestId() {
    // WalletConnect uses timestamp-based IDs for compatibility
    return QDateTime::currentMSecsSinceEpoch() * 1000 + (QRandomGenerator::global()->bounded(1000));
}

qint64 WcRelay::sendJsonRpcRequest(const QString& method, const QJsonObject& params, 
                                    ResponseCallback callback) {
    qint64 id = generateRequestId();
    
    QJsonObject request;
    request["jsonrpc"] = "2.0";
    request["id"] = id;
    request["method"] = method;
    if (!params.isEmpty()) {
        request["params"] = params;
    }
    
    // Store pending request
    if (callback) {
        PendingRequest pending;
        pending.id = id;
        pending.method = method;
        pending.callback = callback;
        m_pendingRequests[id] = pending;
    }
    
    QString jsonStr = QString::fromUtf8(QJsonDocument(request).toJson(QJsonDocument::Compact));
    
    qDebug() << LOG_TAG << "Sent request:" << method << "id:" << id;
    
    sendTextMessage(jsonStr);
    
    return id;
}

void WcRelay::sendJsonRpcResponse(qint64 id, const QJsonValue& result) {
    QJsonObject response;
    response["jsonrpc"] = "2.0";
    response["id"] = id;
    response["result"] = result;
    
    QString jsonStr = QString::fromUtf8(QJsonDocument(response).toJson(QJsonDocument::Compact));
    sendTextMessage(jsonStr);
}

void WcRelay::handleSubscriptionMessage(const QJsonValue& params) {
    QJsonObject paramsObj = params.toObject();
    QJsonObject data = paramsObj["data"].toObject();
    
    QString topic = data["topic"].toString();
    QString payload = data["message"].toString();
    qint64 id = paramsObj["id"].toVariant().toLongLong();
    
    qInfo() << LOG_TAG << "Subscription message - topic:" << topic.left(16) 
            << "payload_len:" << payload.length() << "id:" << id;
    
    if (topic.isEmpty() || payload.isEmpty()) {
        qWarning() << LOG_TAG << "Invalid subscription message - topic empty:" << topic.isEmpty() 
                   << "payload empty:" << payload.isEmpty();
        return;
    }
    
    qInfo() << LOG_TAG << "Emitting messageReceived for topic:" << topic.left(16);
    
    // Acknowledge receipt
    sendAcknowledgement(id);
    
    emit messageReceived(topic, payload);
}

void WcRelay::sendAcknowledgement(qint64 id) {
    sendJsonRpcResponse(id, true);
}

} // namespace WalletConnect
