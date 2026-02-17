/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WC_CRYPTO_H
#define WC_CRYPTO_H

#include <QByteArray>
#include <QString>

namespace Web3 {
namespace WcCrypto {

/**
 * @brief X25519 key pair for Diffie-Hellman
 */
struct X25519KeyPair {
    QByteArray publicKey;   // 32 bytes
    QByteArray privateKey;  // 32 bytes
    
    QString publicKeyHex() const { return QString::fromLatin1(publicKey.toHex()); }
    bool isValid() const { return publicKey.size() == 32 && privateKey.size() == 32; }
};

/**
 * @brief Ed25519 key pair for JWT signing
 */
struct Ed25519KeyPair {
    QByteArray publicKey;   // 32 bytes
    QByteArray privateKey;  // 64 bytes (seed + pubkey)
    
    QString publicKeyHex() const { return QString::fromLatin1(publicKey.toHex()); }
    bool isValid() const { return publicKey.size() == 32 && privateKey.size() == 64; }
};

/**
 * @brief Generate X25519 key pair
 */
X25519KeyPair generateKeyPair();

/**
 * @brief Generate Ed25519 key pair for relay authentication
 */
Ed25519KeyPair generateEd25519KeyPair();

/**
 * @brief Derive shared secret via X25519 Diffie-Hellman
 * @param privateKey Our private key (32 bytes)
 * @param peerPublicKey Peer's public key (32 bytes)
 * @return Shared secret (32 bytes) or empty on error
 */
QByteArray deriveSharedSecret(const QByteArray& privateKey, const QByteArray& peerPublicKey);

/**
 * @brief HKDF-SHA256 key derivation
 * @param secret Input key material
 * @param length Output key length
 * @param salt Optional salt (empty = all zeros)
 * @param info Optional context info (empty = none)
 * @return Derived key
 */
QByteArray hkdfSha256(const QByteArray& secret, int length, 
                      const QByteArray& salt = QByteArray(),
                      const QByteArray& info = QByteArray());

/**
 * @brief SHA-256 hash
 */
QByteArray sha256(const QByteArray& data);

/**
 * @brief ChaCha20-Poly1305 encryption (WalletConnect envelope)
 * @param plaintext Data to encrypt
 * @param key Symmetric key (32 bytes)
 * @return Encrypted envelope (nonce + ciphertext + tag)
 */
QByteArray encrypt(const QByteArray& plaintext, const QByteArray& key);

/**
 * @brief ChaCha20-Poly1305 decryption
 * @param envelope Encrypted data (nonce + ciphertext + tag)
 * @param key Symmetric key (32 bytes)
 * @return Decrypted plaintext or empty on error
 */
QByteArray decrypt(const QByteArray& envelope, const QByteArray& key);

/**
 * @brief Derive session topic from symmetric key
 * topic = hex(SHA256(symKey))
 */
QString deriveSessionTopic(const QByteArray& symKey);

// ==================== JWT Authentication ====================

/**
 * @brief Sign data with Ed25519
 * @param data Data to sign
 * @param privateKey Ed25519 private key (64 bytes)
 * @return Signature (64 bytes) or empty on error
 */
QByteArray ed25519Sign(const QByteArray& data, const QByteArray& privateKey);

/**
 * @brief Base64url encode (RFC 4648, no padding)
 */
QString base64UrlEncode(const QByteArray& data);

/**
 * @brief Convert Ed25519 public key to did:key format
 */
QString publicKeyToDidKey(const QByteArray& publicKey);

/**
 * @brief Generate client ID from public key (SHA256 hex)
 */
QString generateClientId(const QByteArray& publicKey);

/**
 * @brief Create JWT for WalletConnect relay authentication
 * @param keyPair Ed25519 key pair
 * @param audience Relay URL (wss://relay.walletconnect.org)
 * @return JWT string or empty on error
 */
QString createRelayAuthJwt(const Ed25519KeyPair& keyPair, const QString& audience);

/**
 * @brief Build full relay URL with JWT authentication
 * @param baseUrl Base relay URL
 * @param projectId WalletConnect project ID
 * @param keyPair Ed25519 key pair
 * @return Authenticated URL or empty on error
 */
QString buildAuthenticatedRelayUrl(const QString& baseUrl,
                                    const QString& projectId,
                                    const Ed25519KeyPair& keyPair);

} // namespace WcCrypto
} // namespace Web3

#endif // WC_CRYPTO_H

