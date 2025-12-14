/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "WcMessageHandler.h"
#include "WcRelay.h"
#include "WcTypes.h"

#include <QJsonDocument>
#include <QJsonArray>
#include <QDebug>
#include <sodium.h>

#define LOG_TAG "[WcMessageHandler]"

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
    
    // ChaCha20-Poly1305 decryption
    // Format: nonce (12 bytes) + tag (16 bytes) + ciphertext
    if (ciphertext.size() < crypto_aead_chacha20poly1305_ietf_NPUBBYTES + 
                            crypto_aead_chacha20poly1305_ietf_ABYTES) {
        qWarning() << LOG_TAG << "Ciphertext too short";
        return QByteArray();
    }
    
    const unsigned char* nonce = reinterpret_cast<const unsigned char*>(ciphertext.constData());
    const unsigned char* tag = nonce + crypto_aead_chacha20poly1305_ietf_NPUBBYTES;
    const unsigned char* encrypted = tag + crypto_aead_chacha20poly1305_ietf_ABYTES;
    
    int encryptedLen = ciphertext.size() - crypto_aead_chacha20poly1305_ietf_NPUBBYTES - 
                       crypto_aead_chacha20poly1305_ietf_ABYTES;
    
    // Combine tag + ciphertext for libsodium (it expects ciphertext + tag)
    QByteArray combined;
    combined.append(reinterpret_cast<const char*>(encrypted), encryptedLen);
    combined.append(reinterpret_cast<const char*>(tag), crypto_aead_chacha20poly1305_ietf_ABYTES);
    
    QByteArray plaintext(encryptedLen, 0);
    unsigned long long plaintextLen;
    
    int result = crypto_aead_chacha20poly1305_ietf_decrypt(
        reinterpret_cast<unsigned char*>(plaintext.data()),
        &plaintextLen,
        nullptr,  // nsec (not used)
        reinterpret_cast<const unsigned char*>(combined.constData()),
        combined.size(),
        nullptr, 0,  // additional data
        nonce,
        reinterpret_cast<const unsigned char*>(symKey.constData())
    );
    
    if (result != 0) {
        qWarning() << LOG_TAG << "Decryption failed";
        return QByteArray();
    }
    
    plaintext.resize(plaintextLen);
    return plaintext;
}

QByteArray WcMessageHandler::encryptMessage(const QString& topic, const QByteArray& plaintext) {
    QByteArray symKey = getKeyForTopic(topic);
    if (symKey.isEmpty()) {
        qWarning() << LOG_TAG << "No key for topic:" << topic.left(16);
        return QByteArray();
    }
    
    // Generate random nonce
    unsigned char nonce[crypto_aead_chacha20poly1305_ietf_NPUBBYTES];
    randombytes_buf(nonce, sizeof(nonce));
    
    // Encrypt
    QByteArray ciphertext(plaintext.size() + crypto_aead_chacha20poly1305_ietf_ABYTES, 0);
    unsigned long long ciphertextLen;
    
    crypto_aead_chacha20poly1305_ietf_encrypt(
        reinterpret_cast<unsigned char*>(ciphertext.data()),
        &ciphertextLen,
        reinterpret_cast<const unsigned char*>(plaintext.constData()),
        plaintext.size(),
        nullptr, 0,  // additional data
        nullptr,     // nsec
        nonce,
        reinterpret_cast<const unsigned char*>(symKey.constData())
    );
    
    ciphertext.resize(ciphertextLen);
    
    // Extract tag from end of ciphertext
    QByteArray tag = ciphertext.right(crypto_aead_chacha20poly1305_ietf_ABYTES);
    QByteArray encryptedData = ciphertext.left(ciphertext.size() - crypto_aead_chacha20poly1305_ietf_ABYTES);
    
    // Format: nonce + tag + ciphertext
    QByteArray result;
    result.append(reinterpret_cast<const char*>(nonce), sizeof(nonce));
    result.append(tag);
    result.append(encryptedData);
    
    return result;
}

void WcMessageHandler::processMessage(const QString& topic, const QString& encryptedMessage) {
    qInfo() << LOG_TAG << "Processing message on topic:" << topic.left(16) 
            << "on thread:" << QThread::currentThread()->objectName();
    
    // Decrypt
    QByteArray plaintext = decryptMessage(topic, encryptedMessage);
    if (plaintext.isEmpty()) {
        emit processingError("Failed to decrypt message");
        return;
    }
    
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
                result = m_methodCallback(requestMethod, requestParams.toObject());
            } else {
                qWarning() << LOG_TAG << "No method callback set!";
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

