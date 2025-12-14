/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "WcMessageHandler.h"
#include "WcRelay.h"
#include "WcAuth.h"  // For encrypt/decrypt functions (OpenSSL-based)

#include <QJsonDocument>
#include <QJsonArray>
#include <QDebug>

#define LOG_TAG "[WcMessageHandler]"

using namespace WalletConnect;

namespace WalletConnect {

WcMessageHandler::WcMessageHandler(QObject* parent)
    : QObject(parent)
{
    qInfo() << LOG_TAG << "Created";
}

void WcMessageHandler::setSessionKey(const QByteArray& symKey) {
    QMutexLocker locker(&m_mutex);
    m_sessionKey = symKey;
    qInfo() << LOG_TAG << "Session key set, length:" << symKey.size();
}

void WcMessageHandler::setPairingKey(const QString& topic, const QByteArray& symKey) {
    QMutexLocker locker(&m_mutex);
    m_pairingKeys[topic] = symKey;
    qInfo() << LOG_TAG << "Pairing key set for topic:" << topic.left(16);
}

void WcMessageHandler::setRelay(WcRelay* relay) {
    m_relay = relay;
}

void WcMessageHandler::setMethodCallback(MethodCallback callback) {
    QMutexLocker locker(&m_mutex);
    m_methodCallback = callback;
    qInfo() << LOG_TAG << "Method callback" << (callback ? "SET" : "CLEARED") 
            << "on thread:" << QThread::currentThread()->objectName();
}

void WcMessageHandler::setSessionTopic(const QString& topic) {
    QMutexLocker locker(&m_mutex);
    m_sessionTopic = topic;
    qInfo() << LOG_TAG << "Session topic set:" << topic.left(16);
}

QByteArray WcMessageHandler::getKeyForTopic(const QString& topic) {
    QMutexLocker locker(&m_mutex);
    
    // Check if it's the session topic
    if (topic == m_sessionTopic && !m_sessionKey.isEmpty()) {
        return m_sessionKey;
    }
    
    // Check pairing keys
    if (m_pairingKeys.contains(topic)) {
        return m_pairingKeys[topic];
    }
    
    return QByteArray();
}

QByteArray WcMessageHandler::decryptMessage(const QString& topic, const QString& encryptedBase64) {
    QByteArray symKey = getKeyForTopic(topic);
    if (symKey.isEmpty()) {
        qWarning() << LOG_TAG << "No key for topic:" << topic.left(16);
        return QByteArray();
    }
    
    QByteArray ciphertext = QByteArray::fromBase64(encryptedBase64.toLatin1());
    
    // Use the existing decrypt function from WcAuth (OpenSSL-based)
    return decrypt(ciphertext, symKey);
}

QByteArray WcMessageHandler::encryptMessage(const QString& topic, const QByteArray& plaintext) {
    QByteArray symKey = getKeyForTopic(topic);
    if (symKey.isEmpty()) {
        qWarning() << LOG_TAG << "No key for topic:" << topic.left(16);
        return QByteArray();
    }
    
    // Use the existing encrypt function from WcAuth (OpenSSL-based)
    return encrypt(plaintext, symKey);
}

void WcMessageHandler::processMessage(const QString& topic, const QString& encryptedMessage) {
    qInfo() << LOG_TAG << "=== processMessage CALLED ===" 
            << "topic:" << topic.left(16) 
            << "msg_len:" << encryptedMessage.length()
            << "thread:" << QThread::currentThread()->objectName();
    
    // Check if we have a key for this topic
    QByteArray key = getKeyForTopic(topic);
    if (key.isEmpty()) {
        qWarning() << LOG_TAG << "No decryption key for topic:" << topic.left(16)
                   << "sessionTopic:" << m_sessionTopic.left(16)
                   << "pairingKeys count:" << m_pairingKeys.size();
        emit processingError("No key for topic");
        return;
    }
    
    qDebug() << LOG_TAG << "Found key for topic, length:" << key.size();
    
    // Decrypt
    QByteArray plaintext = decryptMessage(topic, encryptedMessage);
    if (plaintext.isEmpty()) {
        qWarning() << LOG_TAG << "Decryption failed for topic:" << topic.left(16);
        emit processingError("Failed to decrypt message");
        return;
    }
    
    qInfo() << LOG_TAG << "Decrypted message, length:" << plaintext.size();
    
    // Parse JSON
    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(plaintext, &parseError);
    if (parseError.error != QJsonParseError::NoError) {
        emit processingError("Failed to parse decrypted message");
        return;
    }
    
    QJsonObject payload = doc.object();
    QString method = payload["method"].toString();
    qint64 id = payload["id"].toVariant().toLongLong();
    
    qInfo() << LOG_TAG << "Received method:" << method << "id:" << id;
    
    // Session proposals MUST go to main thread (user approval required)
    if (method == "wc_sessionPropose") {
        qInfo() << LOG_TAG << "Forwarding session proposal to main thread";
        emit sessionProposalReceived(payload);
        return;
    }
    
    // Session requests
    if (method == "wc_sessionRequest") {
        QJsonObject params = payload["params"].toObject();
        QJsonObject requestObj = params["request"].toObject();
        QString requestMethod = requestObj["method"].toString();
        QJsonValue requestParams = requestObj["params"];
        
        // Check if method requires user approval (write operations)
        bool requiresApproval = requestMethod.startsWith("cellframe_send") ||
                               requestMethod.startsWith("cellframe_stake") ||
                               requestMethod.startsWith("cellframe_voting") ||
                               requestMethod.startsWith("cellframe_create") ||
                               requestMethod.contains("Transaction");
        
        if (requiresApproval) {
            // Forward to main thread for user approval
            qInfo() << LOG_TAG << "Method requires approval, forwarding to main thread:" << requestMethod;
            emit sessionRequestReceived(requestMethod, requestParams.toObject(), id);
            return;
        }
        
        // Read-only method - process here on worker thread!
        qInfo() << LOG_TAG << "Auto-processing read-only method:" << requestMethod;
        
        QJsonValue result;
        {
            QMutexLocker locker(&m_mutex);
            if (m_methodCallback) {
                qInfo() << LOG_TAG << "Calling method callback for:" << requestMethod;
                result = m_methodCallback(requestMethod, requestParams.toObject());
                qInfo() << LOG_TAG << "Method callback returned for:" << requestMethod;
            } else {
                qCritical() << LOG_TAG << "NO METHOD CALLBACK SET! Cannot process:" << requestMethod;
                sendError(topic, id, -32601, "Method handler not available");
                return;
            }
        }
        
        // Send response
        sendResponse(topic, id, result);
        emit responseSent(id, result);
        return;
    }
    
    // Other WalletConnect protocol messages
    if (method == "wc_sessionSettle" || method == "wc_sessionDelete" || 
        method == "wc_sessionPing" || method == "wc_sessionEvent") {
        // Forward to main thread for protocol handling
        emit sessionProposalReceived(payload);  // Reuse signal for all protocol messages
        return;
    }
    
    qWarning() << LOG_TAG << "Unknown method:" << method;
}

void WcMessageHandler::sendResponse(const QString& topic, qint64 requestId, const QJsonValue& result) {
    if (!m_relay) {
        qWarning() << LOG_TAG << "No relay set, cannot send response";
        return;
    }
    
    QJsonObject response;
    response["id"] = requestId;
    response["jsonrpc"] = "2.0";
    response["result"] = result;
    
    QByteArray plaintext = QJsonDocument(response).toJson(QJsonDocument::Compact);
    QByteArray encrypted = encryptMessage(topic, plaintext);
    
    if (encrypted.isEmpty()) {
        qWarning() << LOG_TAG << "Failed to encrypt response";
        return;
    }
    
    QString message = QString::fromLatin1(encrypted.toBase64());
    
    qInfo() << LOG_TAG << "Sending response for request:" << requestId;
    m_relay->publish(topic, message, 1108);  // Tag 1108 for session response
}

void WcMessageHandler::sendError(const QString& topic, qint64 requestId, int code, const QString& message) {
    if (!m_relay) {
        qWarning() << LOG_TAG << "No relay set, cannot send error";
        return;
    }
    
    QJsonObject error;
    error["code"] = code;
    error["message"] = message;
    
    QJsonObject response;
    response["id"] = requestId;
    response["jsonrpc"] = "2.0";
    response["error"] = error;
    
    QByteArray plaintext = QJsonDocument(response).toJson(QJsonDocument::Compact);
    QByteArray encrypted = encryptMessage(topic, plaintext);
    
    if (encrypted.isEmpty()) {
        qWarning() << LOG_TAG << "Failed to encrypt error response";
        return;
    }
    
    QString msg = QString::fromLatin1(encrypted.toBase64());
    m_relay->publish(topic, msg, 1108);
}

} // namespace WalletConnect

