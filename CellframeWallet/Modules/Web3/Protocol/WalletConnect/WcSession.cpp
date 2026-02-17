/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "WcSession.h"
#include "WcCrypto.h"
#include "../../Core/IWeb3Protocol.h"

#include <QJsonArray>
#include <QDebug>

namespace Web3 {

WcSession::WcSession(IWeb3Protocol* owner)
    : IWeb3Session(owner)  // owner is also parent
    , m_ownerProtocol(owner)
{
    m_connectedAt = QDateTime::currentDateTime();
}

void WcSession::generateKeyPair() {
    m_keyPair = WcCrypto::generateKeyPair();
}

QString WcSession::publicKeyHex() const {
    return m_keyPair.publicKeyHex();
}

QString WcSession::deriveSessionKey(const QByteArray& peerPublicKey) {
    if (peerPublicKey.size() != 32) {
        qWarning() << "[WcSession] Invalid peer public key size";
        return QString();
    }
    
    // Derive shared secret via X25519 DH
    QByteArray sharedSecret = WcCrypto::deriveSharedSecret(m_keyPair.privateKey, peerPublicKey);
    if (sharedSecret.isEmpty()) {
        qWarning() << "[WcSession] Failed to derive shared secret";
        return QString();
    }
    
    // WalletConnect v2: symKey = HKDF-SHA256(sharedSecret)
    m_sessionSymKey = WcCrypto::hkdfSha256(sharedSecret, 32);
    
    // Topic = SHA256(symKey)
    m_topic = WcCrypto::deriveSessionTopic(m_sessionSymKey);
    
    return m_topic;
}

void WcSession::setPairingKey(const QString& topic, const QByteArray& symKey) {
    m_pairingKeys[topic] = symKey;
    m_pairingTopic = topic;
}

QByteArray WcSession::symKeyForTopic(const QString& topic) const {
    if (m_pairingKeys.contains(topic)) {
        return m_pairingKeys[topic];
    }
    if (topic == m_topic) {
        return m_sessionSymKey;
    }
    return QByteArray();
}

QByteArray WcSession::encrypt(const QString& topic, const QByteArray& plaintext) const {
    QByteArray key = symKeyForTopic(topic);
    if (key.isEmpty()) {
        qWarning() << "[WcSession] No key for topic:" << topic.left(16);
        return QByteArray();
    }
    return WcCrypto::encrypt(plaintext, key);
}

QByteArray WcSession::decrypt(const QString& topic, const QByteArray& ciphertext) const {
    QByteArray key = symKeyForTopic(topic);
    if (key.isEmpty()) {
        qWarning() << "[WcSession] No key for topic:" << topic.left(16);
        return QByteArray();
    }
    return WcCrypto::decrypt(ciphertext, key);
}

QStringList WcSession::connectedChains() const {
    QStringList chains;
    for (auto it = m_namespaces.begin(); it != m_namespaces.end(); ++it) {
        chains.append(it->chains);
    }
    return chains;
}

QStringList WcSession::connectedAccounts() const {
    QStringList accounts;
    for (auto it = m_namespaces.begin(); it != m_namespaces.end(); ++it) {
        accounts.append(it->accounts);
    }
    return accounts;
}

QStringList WcSession::approvedMethods() const {
    QStringList methods;
    for (auto it = m_namespaces.begin(); it != m_namespaces.end(); ++it) {
        methods.append(it->methods);
    }
    return methods;
}

void WcSession::clear() {
    m_topic.clear();
    m_pairingTopic.clear();
    m_pairingKeys.clear();
    m_sessionSymKey.clear();
    m_peerMetadata = PeerMetadata();
    m_namespaces.clear();
    m_controller.clear();
    m_expiry = QDateTime();
    
    emit stateChanged();
}

QVariantMap WcSession::toVariantMap() const {
    QVariantMap map = IWeb3Session::toVariantMap();
    map["topic"] = m_topic;
    map["controller"] = m_controller;
    map["methods"] = approvedMethods();
    map["expiryTimestamp"] = m_expiry.isValid() ? m_expiry.toSecsSinceEpoch() : 0;
    return map;
}

QJsonObject WcSession::toJson() const {
    QJsonObject json;
    json["topic"] = m_topic;
    json["pairingTopic"] = m_pairingTopic;
    json["sessionSymKey"] = QString::fromLatin1(m_sessionSymKey.toHex());
    json["privateKey"] = QString::fromLatin1(m_keyPair.privateKey.toHex());
    json["publicKey"] = QString::fromLatin1(m_keyPair.publicKey.toHex());
    json["controller"] = m_controller;
    json["expiry"] = m_expiry.toSecsSinceEpoch();
    json["connectedAt"] = m_connectedAt.toSecsSinceEpoch();
    
    // Peer metadata
    QJsonObject peer;
    peer["name"] = m_peerMetadata.name;
    peer["description"] = m_peerMetadata.description;
    peer["url"] = m_peerMetadata.url;
    peer["icons"] = QJsonArray::fromStringList(m_peerMetadata.icons);
    json["peer"] = peer;
    
    // Namespaces
    QJsonObject nsJson;
    for (auto it = m_namespaces.begin(); it != m_namespaces.end(); ++it) {
        QJsonObject ns;
        ns["chains"] = QJsonArray::fromStringList(it->chains);
        ns["methods"] = QJsonArray::fromStringList(it->methods);
        ns["events"] = QJsonArray::fromStringList(it->events);
        ns["accounts"] = QJsonArray::fromStringList(it->accounts);
        nsJson[it.key()] = ns;
    }
    json["namespaces"] = nsJson;
    
    // Pairing keys
    QJsonObject pairingKeysJson;
    for (auto it = m_pairingKeys.begin(); it != m_pairingKeys.end(); ++it) {
        pairingKeysJson[it.key()] = QString::fromLatin1(it.value().toHex());
    }
    json["pairingKeys"] = pairingKeysJson;
    
    return json;
}

bool WcSession::fromJson(const QJsonObject& json) {
    m_topic = json["topic"].toString();
    m_pairingTopic = json["pairingTopic"].toString();
    m_sessionSymKey = QByteArray::fromHex(json["sessionSymKey"].toString().toLatin1());
    m_keyPair.privateKey = QByteArray::fromHex(json["privateKey"].toString().toLatin1());
    m_keyPair.publicKey = QByteArray::fromHex(json["publicKey"].toString().toLatin1());
    m_controller = json["controller"].toString();
    m_expiry = QDateTime::fromSecsSinceEpoch(json["expiry"].toVariant().toLongLong());
    m_connectedAt = QDateTime::fromSecsSinceEpoch(json["connectedAt"].toVariant().toLongLong());
    
    // Peer metadata
    QJsonObject peer = json["peer"].toObject();
    m_peerMetadata.name = peer["name"].toString();
    m_peerMetadata.description = peer["description"].toString();
    m_peerMetadata.url = peer["url"].toString();
    for (const auto& icon : peer["icons"].toArray()) {
        m_peerMetadata.icons.append(icon.toString());
    }
    
    // Namespaces
    m_namespaces.clear();
    QJsonObject nsJson = json["namespaces"].toObject();
    for (auto it = nsJson.begin(); it != nsJson.end(); ++it) {
        Namespace ns;
        QJsonObject nsObj = it.value().toObject();
        for (const auto& v : nsObj["chains"].toArray()) ns.chains.append(v.toString());
        for (const auto& v : nsObj["methods"].toArray()) ns.methods.append(v.toString());
        for (const auto& v : nsObj["events"].toArray()) ns.events.append(v.toString());
        for (const auto& v : nsObj["accounts"].toArray()) ns.accounts.append(v.toString());
        m_namespaces[it.key()] = ns;
    }
    
    // Pairing keys
    m_pairingKeys.clear();
    QJsonObject pairingKeysJson = json["pairingKeys"].toObject();
    for (auto it = pairingKeysJson.begin(); it != pairingKeysJson.end(); ++it) {
        m_pairingKeys[it.key()] = QByteArray::fromHex(it.value().toString().toLatin1());
    }
    
    emit stateChanged();
    return !m_topic.isEmpty();
}

} // namespace Web3

