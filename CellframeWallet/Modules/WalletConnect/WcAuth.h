/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WC_AUTH_H
#define WC_AUTH_H

#include <QString>
#include <QByteArray>
#include <QJsonObject>

namespace WalletConnect {

/**
 * @brief Ed25519 key pair for relay authentication
 */
struct Ed25519KeyPair {
    QByteArray publicKey;   // 32 bytes (crypto_sign_PUBLICKEYBYTES)
    QByteArray privateKey;  // 64 bytes (crypto_sign_SECRETKEYBYTES)
    
    bool isValid() const {
        return publicKey.size() == 32 && privateKey.size() == 64;
    }
    
    QString publicKeyHex() const {
        return QString::fromLatin1(publicKey.toHex());
    }
};

/**
 * @brief X25519 key pair for encryption
 */
struct X25519KeyPair {
    QByteArray publicKey;   // 32 bytes
    QByteArray privateKey;  // 32 bytes
    
    bool isValid() const {
        return publicKey.size() == 32 && privateKey.size() == 32;
    }
    
    QString publicKeyHex() const {
        return QString::fromLatin1(publicKey.toHex());
    }
};

/**
 * @brief Generate Ed25519 key pair for relay authentication
 * @return Key pair
 */
Ed25519KeyPair generateEd25519KeyPair();

/**
 * @brief Generate X25519 key pair for encryption
 * @return Key pair
 */
X25519KeyPair generateX25519KeyPair();

/**
 * @brief Convert public key to did:key format
 * @param publicKey Ed25519 public key (32 bytes)
 * @return did:key string (e.g., "did:key:z6Mk...")
 */
QString publicKeyToDidKey(const QByteArray& publicKey);

/**
 * @brief Generate client identifier from public key
 * @param publicKey Ed25519 public key
 * @return Hex-encoded SHA256 of public key
 */
QString generateClientId(const QByteArray& publicKey);

/**
 * @brief Sign data with Ed25519 private key
 * @param data Data to sign
 * @param privateKey Ed25519 private key (64 bytes)
 * @return Signature (64 bytes)
 */
QByteArray ed25519Sign(const QByteArray& data, const QByteArray& privateKey);

/**
 * @brief Base64url encode (no padding)
 * @param data Data to encode
 * @return Base64url encoded string
 */
QString base64UrlEncode(const QByteArray& data);

/**
 * @brief Base64url decode
 * @param data Base64url encoded string
 * @return Decoded data
 */
QByteArray base64UrlDecode(const QString& data);

/**
 * @brief Create JWT for relay authentication
 * @param keyPair Ed25519 key pair
 * @param relayUrl Relay URL (audience)
 * @return JWT string
 */
QString createRelayAuthJwt(const Ed25519KeyPair& keyPair, const QString& relayUrl);

/**
 * @brief Build full relay URL with authentication
 * @param baseUrl Base relay URL (wss://relay.walletconnect.org)
 * @param projectId WalletConnect project ID
 * @param keyPair Ed25519 key pair for authentication
 * @return Full URL with auth parameters
 */
QString buildAuthenticatedRelayUrl(const QString& baseUrl, 
                                   const QString& projectId,
                                   const Ed25519KeyPair& keyPair);

/**
 * @brief Generate random topic (32 bytes hex)
 * @return Random topic string
 */
QString generateTopic();

/**
 * @brief Generate symmetric key (32 bytes hex)
 * @return Random symmetric key
 */
QString generateSymKey();

/**
 * @brief Derive shared secret using X25519
 * @param privateKey Our private key
 * @param publicKey Peer's public key  
 * @return Shared secret (32 bytes)
 */
QByteArray deriveSharedSecret(const QByteArray& privateKey, const QByteArray& publicKey);

/**
 * @brief Compute SHA256 hash
 * @param data Input data
 * @return SHA256 hash (32 bytes)
 */
QByteArray sha256(const QByteArray& data);

/**
 * @brief HKDF-SHA256 key derivation (simplified - no salt, no info)
 * @param ikm Input key material
 * @param length Output length (default 32)
 * @return Derived key
 */
QByteArray hkdfSha256(const QByteArray& ikm, int length = 32);

/**
 * @brief Encrypt message with ChaCha20-Poly1305
 * @param plaintext Message to encrypt
 * @param key Symmetric key (32 bytes)
 * @return Encrypted message with nonce prepended
 */
QByteArray encrypt(const QByteArray& plaintext, const QByteArray& key);

/**
 * @brief Decrypt message with ChaCha20-Poly1305
 * @param ciphertext Encrypted message with nonce prepended
 * @param key Symmetric key (32 bytes)
 * @return Decrypted message
 */
QByteArray decrypt(const QByteArray& ciphertext, const QByteArray& key);

} // namespace WalletConnect

#endif // WC_AUTH_H

