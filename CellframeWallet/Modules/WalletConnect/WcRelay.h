/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * WalletConnect Relay Client - WebSocket client with WalletConnect-specific
 * IRN protocol (JSON-RPC based) and Ed25519 JWT authentication
 */

#ifndef WC_RELAY_H
#define WC_RELAY_H

#include <QObject>
#include <QString>
#include <QHash>
#include <QJsonObject>
#include <QJsonValue>
#include <functional>

#include "DapWsClient.h"
#include "WcAuth.h"
#include "WcTypes.h"

namespace WalletConnect {

/**
 * @brief WalletConnect Relay Client
 * 
 * WebSocket client for WalletConnect relay servers with:
 * - Ed25519 JWT authentication
 * - IRN protocol methods (subscribe, publish, unsubscribe)
 * - JSON-RPC request/response handling
 * - Subscription management
 */
class WcRelay : public DapWebSocket::DapWsClient {
    Q_OBJECT

public:
    /**
     * @brief Callback for JSON-RPC responses
     * @param result Result value (or null if error)
     * @param error Error object (or null if success)
     * @param id Request ID
     */
    using ResponseCallback = std::function<void(const QJsonValue& result, 
                                                 const QJsonObject& error,
                                                 qint64 id)>;

    explicit WcRelay(const QString& projectId, QObject* parent = nullptr);
    ~WcRelay() override;
    
    /**
     * @brief Connect to relay server
     * @param relayUrl Relay server URL (default: wss://relay.walletconnect.org)
     */
    void connectToRelay(const QString& relayUrl = DEFAULT_RELAY_URL);
    
    /**
     * @brief Disconnect from relay server
     */
    void disconnectFromRelay();
    
    /**
     * @brief Subscribe to a topic
     * @param topic Topic to subscribe to
     */
    void subscribe(const QString& topic);
    
    /**
     * @brief Unsubscribe from a topic
     * @param topic Topic to unsubscribe from
     */
    void unsubscribe(const QString& topic);
    
    /**
     * @brief Publish a message to a topic
     * @param topic Topic to publish to
     * @param message Encrypted message (base64)
     * @param tag Message tag
     * @param ttl Time to live in seconds
     * @param prompt Whether to prompt for acknowledgement
     */
    void publish(const QString& topic, const QString& message, 
                 int tag = 0, int ttl = 300, bool prompt = false);
    
    /**
     * @brief Get authentication key pair
     * @return Ed25519 key pair used for relay auth
     */
    const Ed25519KeyPair& authKeyPair() const { return m_authKeyPair; }

signals:
    /**
     * @brief Emitted when a message is received
     * @param topic Message topic
     * @param message Encrypted message (base64)
     */
    void messageReceived(const QString& topic, const QString& message);
    
    /**
     * @brief Emitted when subscribed to a topic
     * @param topic Topic subscribed to
     */
    void subscribed(const QString& topic);
    
    /**
     * @brief Emitted on error
     */
    void error(const QString& error);

protected:
    /**
     * @brief Build authenticated URL with JWT
     */
    QUrl buildConnectionUrl(const QString& baseUrl) override;
    
    /**
     * @brief Configure request headers
     */
    void configureRequest(QNetworkRequest& request) override;
    
    /**
     * @brief Handle reconnection - clear stale subscriptions
     */
    void onConnectedInternal() override;
    
    /**
     * @brief Handle disconnection - clear state
     */
    void onDisconnectedInternal() override;

private slots:
    void onTextMessageReceived(const QString& message);

private:
    // JSON-RPC methods (IRN protocol specific)
    qint64 sendJsonRpcRequest(const QString& method, const QJsonObject& params, 
                               ResponseCallback callback = nullptr);
    void sendJsonRpcResponse(qint64 id, const QJsonValue& result);
    void handleJsonRpcMessage(const QJsonObject& msg);
    void handleJsonRpcResponse(const QJsonObject& response);
    void handleJsonRpcNotification(const QJsonObject& notification);
    
    // IRN protocol handlers
    void handleSubscriptionMessage(const QJsonValue& params);
    void sendAcknowledgement(qint64 id);
    
    // Generate unique request ID (timestamp-based for WalletConnect compatibility)
    qint64 generateRequestId();
    
    QString m_projectId;
    QString m_relayUrl;
    Ed25519KeyPair m_authKeyPair;
    
    // topic -> subscriptionId
    QHash<QString, QString> m_subscriptions;
    
    // Pending JSON-RPC requests
    struct PendingRequest {
        qint64 id;
        QString method;
        ResponseCallback callback;
    };
    QHash<qint64, PendingRequest> m_pendingRequests;
};

} // namespace WalletConnect

#endif // WC_RELAY_H
