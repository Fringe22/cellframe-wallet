/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WC_TRANSPORT_H
#define WC_TRANSPORT_H

#include "DapWsClient.h"
#include "WcCrypto.h"

#include <QSet>
#include <QHash>

namespace Web3 {

/**
 * @brief WalletConnect transport - WebSocket to relay
 * 
 * Inherits from DapWsClient for automatic reconnection and keepalive.
 * Adds WalletConnect-specific:
 * - JWT authentication
 * - IRN protocol (subscribe/publish)
 * - Topic management
 */
class WcTransport : public DapWebSocket::DapWsClient {
    Q_OBJECT

public:
    explicit WcTransport(const QString& projectId, QObject* parent = nullptr);
    ~WcTransport() override;
    
    // ==================== Topics ====================
    
    /**
     * @brief Subscribe to topic
     */
    void subscribe(const QString& topic);
    
    /**
     * @brief Unsubscribe from topic
     */
    void unsubscribe(const QString& topic);
    
    /**
     * @brief Get subscribed topics
     */
    QStringList subscribedTopics() const { return m_subscriptions.values(); }
    
    // ==================== Messaging ====================
    
    /**
     * @brief Publish message to topic
     * @param topic Topic to publish to
     * @param message Base64-encoded encrypted message
     * @param tag Protocol tag (optional)
     */
    void publish(const QString& topic, const QString& message, int tag = 0);

signals:
    /**
     * @brief Topic subscribed successfully
     */
    void topicSubscribed(const QString& topic);
    
    /**
     * @brief Message received on topic
     * @param topic Topic the message was received on
     * @param message Base64-encoded encrypted message
     */
    void messageReceived(const QString& topic, const QByteArray& message);
    
    /**
     * @brief Connection error
     */
    void error(const QString& error);

protected:
    // ==================== DapWsClient overrides ====================
    
    /**
     * @brief Build relay URL with JWT authentication
     */
    QUrl buildConnectionUrl(const QString& baseUrl) override;
    
    /**
     * @brief Called when connected - resubscribe to topics
     */
    void onConnectedInternal() override;

private slots:
    void onTextMessage(const QString& message);

private:
    void sendJsonRpc(const QString& method, const QVariantMap& params, qint64 id = 0);
    void handleSubscription(const QJsonObject& response);
    void handlePublish(const QJsonObject& message);
    qint64 generateRequestId();  // Timestamp-based request ID
    
    QString m_projectId;
    WcCrypto::Ed25519KeyPair m_authKeyPair;  // For JWT authentication
    
    QSet<QString> m_subscriptions;
    QHash<qint64, QString> m_pendingSubscriptions;  // requestId -> topic
    int m_requestCounter = 0;
    
    static constexpr const char* RELAY_URL = "wss://relay.walletconnect.org";
};

} // namespace Web3

#endif // WC_TRANSPORT_H
