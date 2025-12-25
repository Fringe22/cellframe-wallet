/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WC_SESSION_H
#define WC_SESSION_H

#include "../../Core/IWeb3Session.h"
#include "WcCrypto.h"

#include <QHash>
#include <QStringList>
#include <QJsonObject>

namespace Web3 {

/**
 * @brief WalletConnect v2 session
 * 
 * Manages:
 * - Cryptographic keys (X25519 key pair, symmetric key)
 * - Session topic and pairing topic
 * - Peer metadata (dApp name, url, icon)
 * - Approved namespaces and accounts
 * - Session expiry
 * - Encrypt/decrypt messages
 */
class WcSession : public IWeb3Session {
    Q_OBJECT

public:
    /**
     * @brief Session namespace (approved methods, events, accounts)
     */
    struct Namespace {
        QStringList chains;
        QStringList methods;
        QStringList events;
        QStringList accounts;
    };
    
    /**
     * @brief Peer (dApp) metadata
     */
    struct PeerMetadata {
        QString name;
        QString description;
        QString url;
        QStringList icons;
        
        QString icon() const { return icons.isEmpty() ? QString() : icons.first(); }
    };
    
    explicit WcSession(IWeb3Protocol* owner);
    ~WcSession() override = default;
    
    // ==================== IWeb3Session ====================
    
    QString sessionId() const override { return m_topic; }
    QString protocolId() const override { return "walletconnect"; }
    IWeb3Protocol* ownerProtocol() const override { return m_ownerProtocol; }
    QString peerName() const override { return m_peerMetadata.name; }
    QString peerUrl() const override { return m_peerMetadata.url; }
    QString peerIcon() const override { return m_peerMetadata.icon(); }
    QString peerDescription() const override { return m_peerMetadata.description; }
    bool isActive() const override { return !m_topic.isEmpty() && !isExpired(); }
    QDateTime connectedAt() const override { return m_connectedAt; }
    QDateTime expiresAt() const override { return m_expiry; }
    QStringList connectedChains() const override;
    QStringList connectedAccounts() const override;
    
    QVariantMap toVariantMap() const override;
    
    // ==================== WC-specific Serialization ====================
    
    QJsonObject toJson() const;
    bool fromJson(const QJsonObject& json);
    
    // ==================== Session Topics ====================
    
    QString topic() const { return m_topic; }
    void setTopic(const QString& topic) { m_topic = topic; }
    
    QString pairingTopic() const { return m_pairingTopic; }
    void setPairingTopic(const QString& topic) { m_pairingTopic = topic; }
    
    // ==================== Cryptography ====================
    
    /**
     * @brief Generate new X25519 key pair for this session
     */
    void generateKeyPair();
    
    /**
     * @brief Get our public key (hex encoded)
     */
    QString publicKeyHex() const;
    
    /**
     * @brief Derive session symmetric key from peer's public key
     * @param peerPublicKey Peer's X25519 public key (32 bytes)
     * @return Session topic (hash of symmetric key)
     */
    QString deriveSessionKey(const QByteArray& peerPublicKey);
    
    /**
     * @brief Set pairing symmetric key (from WC URI)
     */
    void setPairingKey(const QString& topic, const QByteArray& symKey);
    
    /**
     * @brief Get symmetric key for topic (pairing or session)
     */
    QByteArray symKeyForTopic(const QString& topic) const;
    
    /**
     * @brief Encrypt message for topic
     */
    QByteArray encrypt(const QString& topic, const QByteArray& plaintext) const;
    
    /**
     * @brief Decrypt message from topic
     */
    QByteArray decrypt(const QString& topic, const QByteArray& ciphertext) const;
    
    // ==================== Peer & Namespaces ====================
    
    const PeerMetadata& peerMetadata() const { return m_peerMetadata; }
    void setPeerMetadata(const PeerMetadata& meta) { m_peerMetadata = meta; }
    
    const QHash<QString, Namespace>& namespaces() const { return m_namespaces; }
    void setNamespaces(const QHash<QString, Namespace>& ns) { m_namespaces = ns; }
    
    QStringList approvedMethods() const;
    
    // ==================== Expiry ====================
    
    QDateTime expiry() const { return m_expiry; }
    void setExpiry(const QDateTime& expiry) { m_expiry = expiry; }
    void setExpiry(qint64 timestamp) { m_expiry = QDateTime::fromSecsSinceEpoch(timestamp); }
    
    QString controller() const { return m_controller; }
    void setController(const QString& ctrl) { m_controller = ctrl; }
    
    // ==================== Lifecycle ====================
    
    /**
     * @brief Clear session data (on disconnect)
     */
    void clear();

private:
    IWeb3Protocol* m_ownerProtocol = nullptr;
    
    // Topics
    QString m_topic;           // Session topic
    QString m_pairingTopic;    // Pairing topic
    
    // Cryptography
    WcCrypto::X25519KeyPair m_keyPair;
    QHash<QString, QByteArray> m_pairingKeys;  // pairingTopic -> symKey
    QByteArray m_sessionSymKey;
    
    // Peer info
    PeerMetadata m_peerMetadata;
    QString m_controller;
    
    // Namespaces
    QHash<QString, Namespace> m_namespaces;
    
    // Timing
    QDateTime m_connectedAt;
    QDateTime m_expiry;
};

} // namespace Web3

#endif // WC_SESSION_H

