/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WC_RELAY_H
#define WC_RELAY_H

#include <QObject>
#include <QWebSocket>
#include <QString>
#include <QJsonObject>
#include <QHash>
#include <QTimer>
#include <functional>

#include "WcAuth.h"
#include "WcTypes.h"

namespace WalletConnect {

/**
 * @brief WalletConnect Relay Client
 * 
 * Connects to WalletConnect relay server via WebSocket.
 * Handles subscription, publishing, and message routing.
 */
class WcRelay : public QObject {
    Q_OBJECT

public:
    explicit WcRelay(const QString& projectId, QObject* parent = nullptr);
    ~WcRelay();
    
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
     * @brief Check if connected
     * @return true if connected
     */
    bool isConnected() const;
    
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
     * @brief Emitted when connected to relay
     */
    void connected();
    
    /**
     * @brief Emitted when disconnected from relay
     */
    void disconnected();
    
    /**
     * @brief Emitted on connection error
     * @param error Error message
     */
    void error(const QString& error);
    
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

private slots:
    void onConnected();
    void onDisconnected();
    void onError(QAbstractSocket::SocketError error);
    void onTextMessageReceived(const QString& message);
    void onPingTimeout();

private:
    void sendRequest(const QString& method, const QJsonObject& params, 
                    std::function<void(const QJsonObject&)> callback = nullptr);
    void handleResponse(const QJsonObject& response);
    void handleSubscriptionMessage(const QJsonObject& message);
    
    QWebSocket* m_socket;
    QString m_projectId;
    QString m_relayUrl;
    QTimer* m_pingTimer;
    QTimer* m_reconnectTimer;
    Ed25519KeyPair m_authKeyPair;
    
    qint64 m_requestId = 1;
    QHash<qint64, std::function<void(const QJsonObject&)>> m_pendingRequests;
    QHash<QString, QString> m_subscriptions;  // topic -> subscriptionId
    
    bool m_shouldReconnect = true;
    int m_reconnectAttempts = 0;
    static constexpr int MAX_RECONNECT_ATTEMPTS = 5;
    static constexpr int PING_INTERVAL_MS = 30000;
};

} // namespace WalletConnect

#endif // WC_RELAY_H

