/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WC_MESSAGE_HANDLER_H
#define WC_MESSAGE_HANDLER_H

#include <QObject>
#include <QJsonObject>
#include <QMutex>
#include <QThread>
#include <functional>

#include "WcTypes.h"

namespace WalletConnect {

class WcRelay;

/**
 * @brief Handles WalletConnect message processing on worker thread
 * 
 * This class processes incoming messages (decrypt, parse, respond)
 * entirely on the worker thread to ensure background operation.
 */
class WcMessageHandler : public QObject {
    Q_OBJECT

public:
    explicit WcMessageHandler(QObject* parent = nullptr);
    
    /**
     * @brief Set the session symmetric key for encryption/decryption
     */
    void setSessionKey(const QByteArray& symKey);
    
    /**
     * @brief Set the pairing symmetric key
     */
    void setPairingKey(const QString& topic, const QByteArray& symKey);
    
    /**
     * @brief Set the session topic
     */
    void setSessionTopic(const QString& topic);
    
    /**
     * @brief Set relay for sending responses
     */
    void setRelay(WcRelay* relay);
    
    /**
     * @brief Set callback for method execution
     * Called on worker thread, must be thread-safe!
     */
    using MethodCallback = std::function<QJsonValue(const QString& method, const QJsonObject& params)>;
    void setMethodCallback(MethodCallback callback);

public slots:
    /**
     * @brief Process incoming message (called on worker thread)
     */
    void processMessage(const QString& topic, const QString& encryptedMessage);

signals:
    /**
     * @brief Emitted when a session request is received
     * For UI notification (not for processing)
     */
    void sessionRequestReceived(const QString& method, const QJsonObject& params, qint64 requestId);
    
    /**
     * @brief Emitted when a session proposal is received
     * This MUST be handled on main thread (user approval)
     */
    void sessionProposalReceived(const QJsonObject& proposal);
    
    /**
     * @brief Emitted when response was sent
     */
    void responseSent(qint64 requestId, const QJsonValue& result);
    
    /**
     * @brief Emitted on processing error
     */
    void processingError(const QString& error);

private:
    QByteArray decryptMessage(const QString& topic, const QString& encryptedBase64);
    QByteArray encryptMessage(const QString& topic, const QByteArray& plaintext);
    void sendResponse(const QString& topic, qint64 requestId, const QJsonValue& result);
    void sendError(const QString& topic, qint64 requestId, int code, const QString& message);
    QByteArray getKeyForTopic(const QString& topic);
    
    WcRelay* m_relay = nullptr;
    QByteArray m_sessionKey;
    QString m_sessionTopic;
    QHash<QString, QByteArray> m_pairingKeys;  // topic -> symKey
    MethodCallback m_methodCallback;
    mutable QMutex m_mutex;
};

} // namespace WalletConnect

#endif // WC_MESSAGE_HANDLER_H

