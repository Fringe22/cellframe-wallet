/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * Worker that runs WcRelay in a dedicated thread using DapWsClientWorker
 */

#ifndef WC_RELAY_WORKER_H
#define WC_RELAY_WORKER_H

#include <QObject>
#include <QThread>
#include <QMutex>
#include <QWaitCondition>
#include <QMap>

#include "DapWsClientWorker.h"
#include "WcRelay.h"
#include "WcMessageHandler.h"

namespace WalletConnect {

/**
 * @brief Worker that runs WcRelay in a dedicated thread
 * 
 * This ensures WebSocket communication continues even when
 * the main Qt event loop is paused (e.g., on Android background).
 * 
 * Uses DapWsClientWorker infrastructure with WalletConnect-specific extensions.
 */
class WcRelayWorker : public QObject {
    Q_OBJECT

public:
    explicit WcRelayWorker(const QString& projectId, QObject* parent = nullptr);
    ~WcRelayWorker() override;
    
    /**
     * @brief Start the worker thread
     */
    void start();
    
    /**
     * @brief Stop the worker thread
     */
    void stop();
    
    /**
     * @brief Check if relay is connected
     */
    bool isConnected() const;
    
    /**
     * @brief Get the underlying relay (for direct access if needed)
     * Note: Must be accessed thread-safely
     */
    WcRelay* relay() const { return m_relay; }
    
    /**
     * @brief Get auth key pair from relay
     */
    Ed25519KeyPair authKeyPair() const;
    
    /**
     * @brief Get message handler for configuration
     */
    WcMessageHandler* messageHandler() const { return m_messageHandler; }
    
    /**
     * @brief Set session key for message encryption/decryption
     */
    void setSessionKey(const QByteArray& symKey);
    
    /**
     * @brief Set session topic
     */
    void setSessionTopic(const QString& topic);
    
    /**
     * @brief Set pairing key
     */
    void setPairingKey(const QString& topic, const QByteArray& symKey);
    
    /**
     * @brief Set callback for method execution (called on worker thread!)
     */
    void setMethodCallback(WcMessageHandler::MethodCallback callback);

public slots:
    // Thread-safe slots that forward to WcRelay
    void connectToRelay(const QString& relayUrl = DEFAULT_RELAY_URL);
    void disconnectFromRelay();
    void subscribe(const QString& topic);
    void unsubscribe(const QString& topic);
    void publish(const QString& topic, const QString& message, 
                 int tag = 0, int ttl = 300, bool prompt = false);

signals:
    // Forwarded signals from WcRelay
    void connected();
    void disconnected();
    void error(const QString& error);
    void messageReceived(const QString& topic, const QString& message);
    void subscribed(const QString& topic);
    
    // Signals from WcMessageHandler (processed on worker thread)
    void sessionProposalReceived(const QJsonObject& proposal);
    void sessionRequestReceived(const QString& method, const QJsonObject& params, qint64 requestId);
    void responseSent(qint64 requestId, const QJsonValue& result);
    void processingError(const QString& error);
    
    // Internal signals for thread communication
    void doConnect(const QString& relayUrl);
    void doDisconnect();
    void doSubscribe(const QString& topic);
    void doUnsubscribe(const QString& topic);
    void doPublish(const QString& topic, const QString& message, 
                   int tag, int ttl, bool prompt);

private:
    void setupConnections();
    void applyPendingKeys();  // Apply stored keys after m_messageHandler is created
    
    QThread* m_thread = nullptr;
    WcRelay* m_relay = nullptr;
    WcMessageHandler* m_messageHandler = nullptr;
    QString m_projectId;
    mutable QMutex m_mutex;
    bool m_started = false;
    
    // Pending keys stored before m_messageHandler is created
    QByteArray m_pendingSessionKey;
    QString m_pendingSessionTopic;
    QMap<QString, QByteArray> m_pendingPairingKeys;
    WcMessageHandler::MethodCallback m_pendingMethodCallback;
};

} // namespace WalletConnect

#endif // WC_RELAY_WORKER_H
