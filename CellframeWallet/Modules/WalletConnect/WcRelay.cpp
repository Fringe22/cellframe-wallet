/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "WcRelay.h"

#include <QJsonDocument>
#include <QJsonArray>
#include <QUrlQuery>
#include <QNetworkRequest>
#include <QDateTime>
#include <QDebug>
#include <QSslConfiguration>
#include <QSslSocket>
#include <QSslError>

namespace WalletConnect {

WcRelay::WcRelay(const QString& projectId, QObject* parent)
    : QObject(parent)
    , m_socket(new QWebSocket(QString(), QWebSocketProtocol::VersionLatest, this))
    , m_projectId(projectId)
    , m_pingTimer(new QTimer(this))
    , m_reconnectTimer(new QTimer(this))
{
    // Generate Ed25519 key pair for relay authentication
    m_authKeyPair = generateEd25519KeyPair();
    
    // Verify SSL support at runtime
    if (!QSslSocket::supportsSsl()) {
        qCritical() << "[WcRelay] SSL NOT SUPPORTED!";
        qCritical() << "[WcRelay] Build version:" << QSslSocket::sslLibraryBuildVersionString();
        qCritical() << "[WcRelay] Runtime version:" << QSslSocket::sslLibraryVersionString();
    } else {
        qInfo() << "[WcRelay] SSL supported:" << QSslSocket::sslLibraryVersionString();
    }
    
    connect(m_socket, &QWebSocket::connected, this, &WcRelay::onConnected);
    connect(m_socket, &QWebSocket::disconnected, this, &WcRelay::onDisconnected);
    connect(m_socket, &QWebSocket::errorOccurred, this, &WcRelay::onError);
    connect(m_socket, &QWebSocket::textMessageReceived, this, &WcRelay::onTextMessageReceived);
    
    // Handle SSL errors
    connect(m_socket, &QWebSocket::sslErrors, this, [this](const QList<QSslError>& errors) {
        for (const QSslError& err : errors) {
            qWarning() << "[WcRelay] SSL Error:" << err.errorString();
        }
    });
    
    m_pingTimer->setInterval(PING_INTERVAL_MS);
    connect(m_pingTimer, &QTimer::timeout, this, &WcRelay::onPingTimeout);
    
    m_reconnectTimer->setSingleShot(true);
    connect(m_reconnectTimer, &QTimer::timeout, this, [this]() {
        qInfo() << "[WcRelay] Attempting reconnect" << m_reconnectAttempts << "/" << MAX_RECONNECT_ATTEMPTS;
        connectToRelay(m_relayUrl);
    });
}

WcRelay::~WcRelay() {
    m_shouldReconnect = false;
    m_pingTimer->stop();
    m_reconnectTimer->stop();
    
    if (m_socket->state() == QAbstractSocket::ConnectedState) {
        m_socket->close();
    }
}

void WcRelay::connectToRelay(const QString& relayUrl) {
    QString url = relayUrl.isEmpty() ? DEFAULT_RELAY_URL : relayUrl;
    m_relayUrl = url;
    
    // Verify SSL support for wss:// connections
    if (url.startsWith("wss://") && !QSslSocket::supportsSsl()) {
        QString errorMsg = "SSL not supported. Build: " + 
                          QSslSocket::sslLibraryBuildVersionString() +
                          ", Runtime: " + QSslSocket::sslLibraryVersionString();
        qCritical() << "[WcRelay]" << errorMsg;
        emit error(errorMsg);
        return;
    }
    
    // Build authenticated URL with JWT
    QString authenticatedUrl = buildAuthenticatedRelayUrl(url, m_projectId, m_authKeyPair);
    
    if (authenticatedUrl.isEmpty()) {
        qCritical() << "[WcRelay] Failed to build authenticated relay URL";
        emit error("Authentication failed");
        return;
    }
    
    qInfo() << "[WcRelay] Connecting to relay:" << authenticatedUrl.left(80) << "...";
    
    QUrl wsUrl(authenticatedUrl);
    
    // Create request with required headers
    QNetworkRequest request(wsUrl);
    request.setRawHeader("Origin", "https://cellframe.net");
    request.setRawHeader("User-Agent", "Cellframe-Wallet/1.0");
    
    // Configure SSL for secure connections
    if (wsUrl.scheme() == "wss") {
        QSslConfiguration sslConfig = QSslConfiguration::defaultConfiguration();
        sslConfig.setPeerVerifyMode(QSslSocket::VerifyPeer);
        sslConfig.setProtocol(QSsl::TlsV1_2OrLater);
        request.setSslConfiguration(sslConfig);
        qDebug() << "[WcRelay] SSL configured for wss:// connection";
    }
    
    m_socket->open(request);
}

void WcRelay::disconnectFromRelay() {
    m_shouldReconnect = false;
    m_pingTimer->stop();
    m_reconnectTimer->stop();
    
    if (m_socket->state() == QAbstractSocket::ConnectedState) {
        m_socket->close();
    }
}

bool WcRelay::isConnected() const {
    return m_socket->state() == QAbstractSocket::ConnectedState;
}

void WcRelay::subscribe(const QString& topic) {
    if (!isConnected()) {
        qWarning() << "[WcRelay] Cannot subscribe: not connected";
        emit error("Cannot subscribe: not connected to relay");
        return;
    }
    
    if (m_subscriptions.contains(topic)) {
        qDebug() << "[WcRelay] Already subscribed to topic:" << topic.left(16);
        return;
    }
    
    QJsonObject params;
    params["topic"] = topic;
    
    sendRequest("irn_subscribe", params, [this, topic](const QJsonObject& response) {
        if (response.contains("error")) {
            QString errorMsg = response["error"].toObject()["message"].toString();
            qWarning() << "[WcRelay] Subscribe error:" << errorMsg;
            emit error("Subscription failed: " + errorMsg);
            return;
        }
        
        QString subscriptionId = response["result"].toString();
        m_subscriptions[topic] = subscriptionId;
        
        qInfo() << "[WcRelay] Subscribed to topic:" << topic.left(16);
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
    
    sendRequest("irn_unsubscribe", params, [topic](const QJsonObject& response) {
        if (response.contains("error")) {
            qWarning() << "[WcRelay] Unsubscribe error:" << response["error"].toObject()["message"].toString();
        } else {
            qDebug() << "[WcRelay] Unsubscribed from topic:" << topic.left(16);
        }
    });
}

void WcRelay::publish(const QString& topic, const QString& message, 
                      int tag, int ttl, bool prompt) {
    if (!isConnected()) {
        qWarning() << "[WcRelay] Cannot publish: not connected";
        emit error("Cannot publish: not connected to relay");
        return;
    }
    
    qInfo() << "[WcRelay] Publishing to topic:" << topic.left(16) << "..."
            << "tag:" << tag << "ttl:" << ttl << "msg_len:" << message.length();
    
    QJsonObject params;
    params["topic"] = topic;
    params["message"] = message;
    params["ttl"] = ttl;
    params["tag"] = tag;
    params["prompt"] = prompt;
    
    sendRequest("irn_publish", params, [this, topic, tag](const QJsonObject& response) {
        if (response.contains("error")) {
            QString errorMsg = response["error"].toObject()["message"].toString();
            qCritical() << "[WcRelay] Publish FAILED to topic:" << topic.left(16) 
                       << "tag:" << tag << "error:" << errorMsg;
            emit error("Publish failed: " + errorMsg);
        } else {
            qInfo() << "[WcRelay] Published OK to topic:" << topic.left(16) << "tag:" << tag;
        }
    });
}

void WcRelay::onConnected() {
    qInfo() << "[WcRelay] Connected to relay server";
    m_reconnectAttempts = 0;
    m_pingTimer->start();
    emit connected();
}

void WcRelay::onDisconnected() {
    qInfo() << "[WcRelay] Disconnected from relay server";
    m_pingTimer->stop();
    
    // CRITICAL: Clear subscriptions - they are invalid after disconnect!
    // The relay server doesn't know about old subscription IDs after reconnect
    if (!m_subscriptions.isEmpty()) {
        qInfo() << "[WcRelay] Clearing" << m_subscriptions.size() << "stale subscriptions";
        m_subscriptions.clear();
    }
    
    // Also clear pending requests - they won't get responses
    if (!m_pendingRequests.isEmpty()) {
        qWarning() << "[WcRelay] Clearing" << m_pendingRequests.size() << "pending requests";
        m_pendingRequests.clear();
    }
    
    emit disconnected();
    
    // Attempt reconnect if appropriate
    if (m_shouldReconnect && m_reconnectAttempts < MAX_RECONNECT_ATTEMPTS) {
        m_reconnectAttempts++;
        int delay = qMin(1000 * (1 << m_reconnectAttempts), 30000);  // Exponential backoff, max 30s
        qInfo() << "[WcRelay] Scheduling reconnect in" << delay << "ms";
        m_reconnectTimer->start(delay);
    }
}

void WcRelay::onError(QAbstractSocket::SocketError socketError) {
    QString errorMsg = m_socket->errorString();
    qCritical() << "[WcRelay] WebSocket error:" << socketError << "-" << errorMsg;
    emit error(errorMsg);
}

void WcRelay::onTextMessageReceived(const QString& message) {
    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(message.toUtf8(), &parseError);
    
    if (parseError.error != QJsonParseError::NoError) {
        qWarning() << "[WcRelay] Failed to parse message:" << parseError.errorString();
        return;
    }
    
    QJsonObject obj = doc.object();
    
    // Check if it's a response to our request
    if (obj.contains("id") && m_pendingRequests.contains(obj["id"].toVariant().toLongLong())) {
        handleResponse(obj);
    }
    // Check if it's a subscription message
    else if (obj.contains("method") && obj["method"].toString() == "irn_subscription") {
        handleSubscriptionMessage(obj);
    }
    else {
        qDebug() << "[WcRelay] Unknown message type:" << message.left(100);
    }
}

void WcRelay::onPingTimeout() {
    if (!isConnected()) {
        return;
    }
    
    m_socket->ping();
}

void WcRelay::sendRequest(const QString& method, const QJsonObject& params, 
                          std::function<void(const QJsonObject&)> callback) {
    // WalletConnect v2 requires timestamp-based request IDs
    // Format: timestamp in milliseconds * 1000 + counter
    qint64 timestamp = QDateTime::currentMSecsSinceEpoch();
    qint64 id = timestamp * 1000 + (m_requestId++ % 1000);
    
    QJsonObject request;
    request["id"] = id;
    request["jsonrpc"] = "2.0";
    request["method"] = method;
    request["params"] = params;
    
    if (callback) {
        m_pendingRequests[id] = callback;
    }
    
    QString json = QString::fromUtf8(QJsonDocument(request).toJson(QJsonDocument::Compact));
    m_socket->sendTextMessage(json);
    
    qDebug() << "[WcRelay] Sent request:" << method << "id:" << id;
}

void WcRelay::handleResponse(const QJsonObject& response) {
    qint64 id = response["id"].toVariant().toLongLong();
    
    auto callback = m_pendingRequests.take(id);
    if (callback) {
        callback(response);
    }
}

void WcRelay::handleSubscriptionMessage(const QJsonObject& message) {
    QJsonObject params = message["params"].toObject();
    QJsonObject data = params["data"].toObject();
    
    QString topic = data["topic"].toString();
    QString payload = data["message"].toString();
    
    if (topic.isEmpty() || payload.isEmpty()) {
        qWarning() << "[WcRelay] Invalid subscription message";
        return;
    }
    
    qDebug() << "[WcRelay] Received message on topic:" << topic.left(16);
    
    // Acknowledge receipt
    qint64 id = message["id"].toVariant().toLongLong();
    QJsonObject ack;
    ack["id"] = id;
    ack["jsonrpc"] = "2.0";
    ack["result"] = true;
    
    QString ackJson = QString::fromUtf8(QJsonDocument(ack).toJson(QJsonDocument::Compact));
    m_socket->sendTextMessage(ackJson);
    
    emit messageReceived(topic, payload);
}

} // namespace WalletConnect

