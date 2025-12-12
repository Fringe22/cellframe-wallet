/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * WalletConnect cryptographic primitives using OpenSSL
 */

#include "WcAuth.h"

#include <QCryptographicHash>
#include <QDateTime>
#include <QJsonDocument>
#include <QUrlQuery>
#include <QDebug>

#include <openssl/evp.h>
#include <openssl/rand.h>
#include <openssl/err.h>
#include <openssl/kdf.h>
#include <openssl/core_names.h>

namespace WalletConnect {

// Multicodec prefix for Ed25519 public key
static const QByteArray ED25519_MULTICODEC_PREFIX = QByteArray::fromHex("ed01");

// Base58 alphabet (Bitcoin style)
static const char* BASE58_ALPHABET = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz";

// Key sizes
static constexpr int X25519_KEY_SIZE = 32;
static constexpr int ED25519_PUBKEY_SIZE = 32;
static constexpr int ED25519_PRIVKEY_SIZE = 64;
static constexpr int ED25519_SIGNATURE_SIZE = 64;
static constexpr int CHACHA20_POLY1305_KEY_SIZE = 32;
static constexpr int CHACHA20_POLY1305_NONCE_SIZE = 12;
static constexpr int CHACHA20_POLY1305_TAG_SIZE = 16;

static QString getOpenSSLError() {
    char buf[256];
    ERR_error_string_n(ERR_get_error(), buf, sizeof(buf));
    return QString::fromUtf8(buf);
}

static QString base58Encode(const QByteArray& data) {
    QString result;
    
    int leadingZeros = 0;
    for (int i = 0; i < data.size() && data[i] == 0; ++i) {
        leadingZeros++;
    }
    
    std::vector<unsigned char> digits;
    digits.reserve(data.size() * 138 / 100 + 1);
    
    for (int i = 0; i < data.size(); ++i) {
        int carry = static_cast<unsigned char>(data[i]);
        for (size_t j = 0; j < digits.size(); ++j) {
            carry += digits[j] << 8;
            digits[j] = carry % 58;
            carry /= 58;
        }
        while (carry) {
            digits.push_back(carry % 58);
            carry /= 58;
        }
    }
    
    for (int i = 0; i < leadingZeros; ++i) {
        result.append('1');
    }
    
    for (auto it = digits.rbegin(); it != digits.rend(); ++it) {
        result.append(BASE58_ALPHABET[*it]);
    }
    
    return result;
}

Ed25519KeyPair generateEd25519KeyPair() {
    Ed25519KeyPair kp;
    
    EVP_PKEY* pkey = nullptr;
    EVP_PKEY_CTX* ctx = EVP_PKEY_CTX_new_id(EVP_PKEY_ED25519, nullptr);
    
    if (!ctx) {
        qCritical() << "[WcAuth] Failed to create Ed25519 context:" << getOpenSSLError();
        return kp;
    }
    
    if (EVP_PKEY_keygen_init(ctx) <= 0 || EVP_PKEY_keygen(ctx, &pkey) <= 0) {
        qCritical() << "[WcAuth] Failed to generate Ed25519 key pair:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    // Extract raw public key
    size_t pubLen = ED25519_PUBKEY_SIZE;
    unsigned char pubKey[ED25519_PUBKEY_SIZE];
    if (EVP_PKEY_get_raw_public_key(pkey, pubKey, &pubLen) <= 0) {
        qCritical() << "[WcAuth] Failed to extract Ed25519 public key:" << getOpenSSLError();
        EVP_PKEY_free(pkey);
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    // Extract raw private key (seed)
    size_t privLen = ED25519_PUBKEY_SIZE;  // Ed25519 seed is 32 bytes
    unsigned char privKey[ED25519_PUBKEY_SIZE];
    if (EVP_PKEY_get_raw_private_key(pkey, privKey, &privLen) <= 0) {
        qCritical() << "[WcAuth] Failed to extract Ed25519 private key:" << getOpenSSLError();
        EVP_PKEY_free(pkey);
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    // Store the full private key (seed + public key) for compatibility
    kp.publicKey = QByteArray(reinterpret_cast<const char*>(pubKey), ED25519_PUBKEY_SIZE);
    // For Ed25519 signing with OpenSSL we only need the seed, but store full for compatibility
    QByteArray fullPrivKey(reinterpret_cast<const char*>(privKey), privLen);
    fullPrivKey.append(kp.publicKey);  // seed + pubkey = 64 bytes like libsodium
    kp.privateKey = fullPrivKey;
    
    EVP_PKEY_free(pkey);
    EVP_PKEY_CTX_free(ctx);
    
    qDebug() << "[WcAuth] Generated Ed25519 key pair";
    return kp;
}

X25519KeyPair generateX25519KeyPair() {
    X25519KeyPair kp;
    
    EVP_PKEY* pkey = nullptr;
    EVP_PKEY_CTX* ctx = EVP_PKEY_CTX_new_id(EVP_PKEY_X25519, nullptr);
    
    if (!ctx) {
        qCritical() << "[WcAuth] Failed to create X25519 context:" << getOpenSSLError();
        return kp;
    }
    
    if (EVP_PKEY_keygen_init(ctx) <= 0 || EVP_PKEY_keygen(ctx, &pkey) <= 0) {
        qCritical() << "[WcAuth] Failed to generate X25519 key pair:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    // Extract raw public key
    size_t pubLen = X25519_KEY_SIZE;
    unsigned char pubKey[X25519_KEY_SIZE];
    if (EVP_PKEY_get_raw_public_key(pkey, pubKey, &pubLen) <= 0) {
        qCritical() << "[WcAuth] Failed to extract X25519 public key:" << getOpenSSLError();
        EVP_PKEY_free(pkey);
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    // Extract raw private key
    size_t privLen = X25519_KEY_SIZE;
    unsigned char privKey[X25519_KEY_SIZE];
    if (EVP_PKEY_get_raw_private_key(pkey, privKey, &privLen) <= 0) {
        qCritical() << "[WcAuth] Failed to extract X25519 private key:" << getOpenSSLError();
        EVP_PKEY_free(pkey);
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    kp.publicKey = QByteArray(reinterpret_cast<const char*>(pubKey), X25519_KEY_SIZE);
    kp.privateKey = QByteArray(reinterpret_cast<const char*>(privKey), X25519_KEY_SIZE);
    
    EVP_PKEY_free(pkey);
    EVP_PKEY_CTX_free(ctx);
    
    qDebug() << "[WcAuth] Generated X25519 key pair";
    return kp;
}

QString publicKeyToDidKey(const QByteArray& publicKey) {
    if (publicKey.size() != ED25519_PUBKEY_SIZE) {
        qWarning() << "[WcAuth] Invalid public key size for did:key:" << publicKey.size();
        return QString();
    }
    
    QByteArray multicodecData = ED25519_MULTICODEC_PREFIX + publicKey;
    QString encoded = "z" + base58Encode(multicodecData);
    
    return "did:key:" + encoded;
}

QString generateClientId(const QByteArray& publicKey) {
    QByteArray hash = QCryptographicHash::hash(publicKey, QCryptographicHash::Sha256);
    return QString::fromLatin1(hash.toHex());
}

QByteArray ed25519Sign(const QByteArray& data, const QByteArray& privateKey) {
    // Extract seed (first 32 bytes) from the private key
    QByteArray seed = privateKey.left(32);
    
    EVP_PKEY* pkey = EVP_PKEY_new_raw_private_key(EVP_PKEY_ED25519, nullptr,
                                                   reinterpret_cast<const unsigned char*>(seed.constData()),
                                                   seed.size());
    if (!pkey) {
        qCritical() << "[WcAuth] Failed to create Ed25519 key for signing:" << getOpenSSLError();
        return QByteArray();
    }
    
    EVP_MD_CTX* mdCtx = EVP_MD_CTX_new();
    if (!mdCtx) {
        EVP_PKEY_free(pkey);
        qCritical() << "[WcAuth] Failed to create MD context:" << getOpenSSLError();
        return QByteArray();
    }
    
    size_t sigLen = ED25519_SIGNATURE_SIZE;
    unsigned char sig[ED25519_SIGNATURE_SIZE];
    
    if (EVP_DigestSignInit(mdCtx, nullptr, nullptr, nullptr, pkey) <= 0 ||
        EVP_DigestSign(mdCtx, sig, &sigLen, 
                       reinterpret_cast<const unsigned char*>(data.constData()), 
                       data.size()) <= 0) {
        qCritical() << "[WcAuth] Ed25519 signing failed:" << getOpenSSLError();
        EVP_MD_CTX_free(mdCtx);
        EVP_PKEY_free(pkey);
        return QByteArray();
    }
    
    EVP_MD_CTX_free(mdCtx);
    EVP_PKEY_free(pkey);
    
    return QByteArray(reinterpret_cast<const char*>(sig), sigLen);
}

QString base64UrlEncode(const QByteArray& data) {
    QString base64 = QString::fromLatin1(data.toBase64());
    base64.replace('+', '-');
    base64.replace('/', '_');
    base64.remove('=');
    return base64;
}

QByteArray base64UrlDecode(const QString& data) {
    QString base64 = data;
    base64.replace('-', '+');
    base64.replace('_', '/');
    
    // Add padding
    int padding = 4 - (base64.length() % 4);
    if (padding < 4) {
        base64.append(QString(padding, '='));
    }
    
    return QByteArray::fromBase64(base64.toLatin1());
}

QString createRelayAuthJwt(const Ed25519KeyPair& keyPair, const QString& relayUrl) {
    if (!keyPair.isValid()) {
        qWarning() << "[WcAuth] Invalid key pair for JWT";
        return QString();
    }
    
    qint64 now = QDateTime::currentSecsSinceEpoch();
    qint64 expiry = now + 86400;  // 24 hours
    
    // JWT Header
    QJsonObject header;
    header["alg"] = "EdDSA";
    header["typ"] = "JWT";
    
    QString headerJson = QString::fromUtf8(QJsonDocument(header).toJson(QJsonDocument::Compact));
    QString headerB64 = base64UrlEncode(headerJson.toUtf8());
    
    // JWT Payload
    QJsonObject payload;
    payload["iss"] = publicKeyToDidKey(keyPair.publicKey);
    payload["sub"] = generateClientId(keyPair.publicKey);
    payload["aud"] = relayUrl;
    payload["iat"] = now;
    payload["exp"] = expiry;
    
    QString payloadJson = QString::fromUtf8(QJsonDocument(payload).toJson(QJsonDocument::Compact));
    QString payloadB64 = base64UrlEncode(payloadJson.toUtf8());
    
    // Sign: header.payload
    QString message = headerB64 + "." + payloadB64;
    QByteArray signature = ed25519Sign(message.toUtf8(), keyPair.privateKey);
    
    if (signature.isEmpty()) {
        qCritical() << "[WcAuth] Failed to create JWT signature";
        return QString();
    }
    
    QString signatureB64 = base64UrlEncode(signature);
    
    return message + "." + signatureB64;
}

QString buildAuthenticatedRelayUrl(const QString& baseUrl, 
                                   const QString& projectId,
                                   const Ed25519KeyPair& keyPair) {
    QString cleanUrl = baseUrl;
    int queryPos = cleanUrl.indexOf('?');
    if (queryPos >= 0) {
        cleanUrl = cleanUrl.left(queryPos);
    }
    
    QString jwt = createRelayAuthJwt(keyPair, cleanUrl);
    if (jwt.isEmpty()) {
        return QString();
    }
    
    QUrlQuery query;
    query.addQueryItem("auth", jwt);
    query.addQueryItem("projectId", projectId);
    query.addQueryItem("ua", "wc-2/cellframe-wallet-1.0/desktop");
    
    return cleanUrl + "?" + query.toString(QUrl::FullyEncoded);
}

QString generateTopic() {
    unsigned char buf[32];
    if (RAND_bytes(buf, 32) != 1) {
        qCritical() << "[WcAuth] Failed to generate random bytes:" << getOpenSSLError();
        return QString();
    }
    return QString::fromLatin1(QByteArray(reinterpret_cast<const char*>(buf), 32).toHex());
}

QString generateSymKey() {
    unsigned char buf[32];
    if (RAND_bytes(buf, 32) != 1) {
        qCritical() << "[WcAuth] Failed to generate random bytes:" << getOpenSSLError();
        return QString();
    }
    return QString::fromLatin1(QByteArray(reinterpret_cast<const char*>(buf), 32).toHex());
}

QByteArray deriveSharedSecret(const QByteArray& privateKey, const QByteArray& publicKey) {
    if (privateKey.size() != X25519_KEY_SIZE || publicKey.size() != X25519_KEY_SIZE) {
        qWarning() << "[WcAuth] Invalid key sizes for X25519: private=" << privateKey.size() 
                   << "public=" << publicKey.size();
        return QByteArray();
    }
    
    // Create EVP_PKEY from raw private key
    EVP_PKEY* privPkey = EVP_PKEY_new_raw_private_key(EVP_PKEY_X25519, nullptr,
                                                       reinterpret_cast<const unsigned char*>(privateKey.constData()),
                                                       privateKey.size());
    if (!privPkey) {
        qCritical() << "[WcAuth] Failed to create X25519 private key:" << getOpenSSLError();
        return QByteArray();
    }
    
    // Create EVP_PKEY from raw public key
    EVP_PKEY* pubPkey = EVP_PKEY_new_raw_public_key(EVP_PKEY_X25519, nullptr,
                                                     reinterpret_cast<const unsigned char*>(publicKey.constData()),
                                                     publicKey.size());
    if (!pubPkey) {
        qCritical() << "[WcAuth] Failed to create X25519 public key:" << getOpenSSLError();
        EVP_PKEY_free(privPkey);
        return QByteArray();
    }
    
    // Create derivation context
    EVP_PKEY_CTX* ctx = EVP_PKEY_CTX_new(privPkey, nullptr);
    if (!ctx) {
        qCritical() << "[WcAuth] Failed to create derivation context:" << getOpenSSLError();
        EVP_PKEY_free(pubPkey);
        EVP_PKEY_free(privPkey);
        return QByteArray();
    }
    
    if (EVP_PKEY_derive_init(ctx) <= 0) {
        qCritical() << "[WcAuth] Failed to init derivation:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        EVP_PKEY_free(pubPkey);
        EVP_PKEY_free(privPkey);
        return QByteArray();
    }
    
    if (EVP_PKEY_derive_set_peer(ctx, pubPkey) <= 0) {
        qCritical() << "[WcAuth] Failed to set peer key:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        EVP_PKEY_free(pubPkey);
        EVP_PKEY_free(privPkey);
        return QByteArray();
    }
    
    // Determine shared secret length
    size_t secretLen = 0;
    if (EVP_PKEY_derive(ctx, nullptr, &secretLen) <= 0) {
        qCritical() << "[WcAuth] Failed to get secret length:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        EVP_PKEY_free(pubPkey);
        EVP_PKEY_free(privPkey);
        return QByteArray();
    }
    
    // Derive shared secret
    unsigned char secret[32];
    secretLen = 32;
    if (EVP_PKEY_derive(ctx, secret, &secretLen) <= 0) {
        qCritical() << "[WcAuth] X25519 key agreement failed:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        EVP_PKEY_free(pubPkey);
        EVP_PKEY_free(privPkey);
        return QByteArray();
    }
    
    EVP_PKEY_CTX_free(ctx);
    EVP_PKEY_free(pubPkey);
    EVP_PKEY_free(privPkey);
    
    qDebug() << "[WcAuth] X25519 DH computed, shared secret (first 8 bytes):" 
             << QByteArray(reinterpret_cast<const char*>(secret), 8).toHex();
    
    return QByteArray(reinterpret_cast<const char*>(secret), secretLen);
}

QByteArray encrypt(const QByteArray& plaintext, const QByteArray& key) {
    if (key.size() != CHACHA20_POLY1305_KEY_SIZE) {
        qWarning() << "[WcAuth] Invalid key size for encryption:" << key.size();
        return QByteArray();
    }
    
    // Generate random nonce (12 bytes)
    unsigned char nonce[CHACHA20_POLY1305_NONCE_SIZE];
    if (RAND_bytes(nonce, sizeof(nonce)) != 1) {
        qCritical() << "[WcAuth] Failed to generate nonce:" << getOpenSSLError();
        return QByteArray();
    }
    
    EVP_CIPHER_CTX* ctx = EVP_CIPHER_CTX_new();
    if (!ctx) {
        qCritical() << "[WcAuth] Failed to create cipher context:" << getOpenSSLError();
        return QByteArray();
    }
    
    if (EVP_EncryptInit_ex(ctx, EVP_chacha20_poly1305(), nullptr,
                           reinterpret_cast<const unsigned char*>(key.constData()),
                           nonce) != 1) {
        qCritical() << "[WcAuth] Failed to init encryption:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    
    // Allocate output buffer (plaintext + tag)
    QByteArray ciphertext(plaintext.size() + CHACHA20_POLY1305_TAG_SIZE, 0);
    int outLen = 0;
    int totalLen = 0;
    
    // Encrypt
    if (EVP_EncryptUpdate(ctx, reinterpret_cast<unsigned char*>(ciphertext.data()), &outLen,
                          reinterpret_cast<const unsigned char*>(plaintext.constData()),
                          plaintext.size()) != 1) {
        qCritical() << "[WcAuth] Encryption failed:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    totalLen = outLen;
    
    // Finalize
    if (EVP_EncryptFinal_ex(ctx, reinterpret_cast<unsigned char*>(ciphertext.data()) + totalLen, &outLen) != 1) {
        qCritical() << "[WcAuth] Encryption finalization failed:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    totalLen += outLen;
    
    // Get tag
    unsigned char tag[CHACHA20_POLY1305_TAG_SIZE];
    if (EVP_CIPHER_CTX_ctrl(ctx, EVP_CTRL_AEAD_GET_TAG, CHACHA20_POLY1305_TAG_SIZE, tag) != 1) {
        qCritical() << "[WcAuth] Failed to get authentication tag:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    
    EVP_CIPHER_CTX_free(ctx);
    
    // Append tag to ciphertext
    ciphertext.resize(totalLen);
    ciphertext.append(reinterpret_cast<const char*>(tag), CHACHA20_POLY1305_TAG_SIZE);
    
    // WalletConnect Type0 envelope format: type(1) + iv(12) + sealed(ciphertext + tag)
    QByteArray envelope;
    envelope.append(static_cast<char>(0x00));  // Type 0 = symmetric encryption
    envelope.append(reinterpret_cast<const char*>(nonce), sizeof(nonce));
    envelope.append(ciphertext);
    
    return envelope;
}

QByteArray decrypt(const QByteArray& ciphertext, const QByteArray& key) {
    if (key.size() != CHACHA20_POLY1305_KEY_SIZE) {
        qWarning() << "[WcAuth] Invalid key size for decryption:" << key.size() 
                   << "expected" << CHACHA20_POLY1305_KEY_SIZE;
        return QByteArray();
    }
    
    if (ciphertext.size() < 1) {
        qWarning() << "[WcAuth] Ciphertext too short";
        return QByteArray();
    }
    
    unsigned char envelopeType = static_cast<unsigned char>(ciphertext[0]);
    qDebug() << "[WcAuth] Envelope type:" << envelopeType;
    
    const unsigned char* data = reinterpret_cast<const unsigned char*>(ciphertext.constData());
    size_t offset = 1;  // Skip type byte
    
    if (envelopeType == 1) {
        // Type 1: skip sender's public key (32 bytes)
        if (ciphertext.size() < 1 + 32 + CHACHA20_POLY1305_NONCE_SIZE + CHACHA20_POLY1305_TAG_SIZE) {
            qWarning() << "[WcAuth] Type1 ciphertext too short";
            return QByteArray();
        }
        offset += 32;  // Skip public key
        qDebug() << "[WcAuth] Type1 envelope - skipped pubkey";
    }
    
    if (ciphertext.size() < offset + CHACHA20_POLY1305_NONCE_SIZE + CHACHA20_POLY1305_TAG_SIZE) {
        qWarning() << "[WcAuth] Ciphertext too short after envelope parsing";
        return QByteArray();
    }
    
    // Extract nonce (12 bytes)
    const unsigned char* nonce = data + offset;
    offset += CHACHA20_POLY1305_NONCE_SIZE;
    
    // Rest is cipher + tag
    const unsigned char* cipher = data + offset;
    size_t cipherLen = ciphertext.size() - offset;
    
    qDebug() << "[WcAuth] Decrypting:" << cipherLen << "bytes of ciphertext";
    
    if (cipherLen < CHACHA20_POLY1305_TAG_SIZE) {
        qWarning() << "[WcAuth] Cipher too short for tag";
        return QByteArray();
    }
    
    // Separate ciphertext and tag
    size_t actualCipherLen = cipherLen - CHACHA20_POLY1305_TAG_SIZE;
    const unsigned char* tag = cipher + actualCipherLen;
    
    EVP_CIPHER_CTX* ctx = EVP_CIPHER_CTX_new();
    if (!ctx) {
        qCritical() << "[WcAuth] Failed to create cipher context:" << getOpenSSLError();
        return QByteArray();
    }
    
    if (EVP_DecryptInit_ex(ctx, EVP_chacha20_poly1305(), nullptr,
                           reinterpret_cast<const unsigned char*>(key.constData()),
                           nonce) != 1) {
        qCritical() << "[WcAuth] Failed to init decryption:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    
    // Set expected tag
    if (EVP_CIPHER_CTX_ctrl(ctx, EVP_CTRL_AEAD_SET_TAG, CHACHA20_POLY1305_TAG_SIZE, 
                            const_cast<unsigned char*>(tag)) != 1) {
        qCritical() << "[WcAuth] Failed to set authentication tag:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    
    QByteArray plaintext(actualCipherLen, 0);
    int outLen = 0;
    int totalLen = 0;
    
    // Decrypt
    if (EVP_DecryptUpdate(ctx, reinterpret_cast<unsigned char*>(plaintext.data()), &outLen,
                          cipher, actualCipherLen) != 1) {
        qCritical() << "[WcAuth] Decryption failed:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    totalLen = outLen;
    
    // Verify tag and finalize
    if (EVP_DecryptFinal_ex(ctx, reinterpret_cast<unsigned char*>(plaintext.data()) + totalLen, &outLen) != 1) {
        qCritical() << "[WcAuth] Decryption failed (invalid MAC) - key or data mismatch";
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    totalLen += outLen;
    
    EVP_CIPHER_CTX_free(ctx);
    
    plaintext.resize(totalLen);
    qDebug() << "[WcAuth] Decryption successful, plaintext size:" << totalLen;
    return plaintext;
}

QByteArray sha256(const QByteArray& data) {
    unsigned char hash[32];
    unsigned int hashLen = 32;
    
    EVP_MD_CTX* ctx = EVP_MD_CTX_new();
    if (!ctx) {
        qCritical() << "[WcAuth] Failed to create digest context:" << getOpenSSLError();
        return QByteArray();
    }
    
    if (EVP_DigestInit_ex(ctx, EVP_sha256(), nullptr) != 1 ||
        EVP_DigestUpdate(ctx, data.constData(), data.size()) != 1 ||
        EVP_DigestFinal_ex(ctx, hash, &hashLen) != 1) {
        qCritical() << "[WcAuth] SHA256 failed:" << getOpenSSLError();
        EVP_MD_CTX_free(ctx);
        return QByteArray();
    }
    
    EVP_MD_CTX_free(ctx);
    return QByteArray(reinterpret_cast<const char*>(hash), hashLen);
}

QByteArray hkdfSha256(const QByteArray& ikm, int length) {
    // HKDF-SHA256 with empty salt and empty info (matches @noble/hashes/hkdf)
    
    EVP_KDF* kdf = EVP_KDF_fetch(nullptr, "HKDF", nullptr);
    if (!kdf) {
        qCritical() << "[WcAuth] Failed to fetch HKDF:" << getOpenSSLError();
        return QByteArray();
    }
    
    EVP_KDF_CTX* ctx = EVP_KDF_CTX_new(kdf);
    EVP_KDF_free(kdf);
    
    if (!ctx) {
        qCritical() << "[WcAuth] Failed to create HKDF context:" << getOpenSSLError();
        return QByteArray();
    }
    
    // Set parameters
    OSSL_PARAM params[5];
    int paramIdx = 0;
    
    params[paramIdx++] = OSSL_PARAM_construct_utf8_string(OSSL_KDF_PARAM_DIGEST, 
                                                          const_cast<char*>("SHA256"), 0);
    params[paramIdx++] = OSSL_PARAM_construct_octet_string(OSSL_KDF_PARAM_KEY,
                                                           const_cast<char*>(ikm.constData()), 
                                                           ikm.size());
    // Empty salt (use default)
    // Empty info (use default)
    params[paramIdx++] = OSSL_PARAM_construct_end();
    
    QByteArray okm(length, 0);
    
    if (EVP_KDF_derive(ctx, reinterpret_cast<unsigned char*>(okm.data()), length, params) != 1) {
        qCritical() << "[WcAuth] HKDF derivation failed:" << getOpenSSLError();
        EVP_KDF_CTX_free(ctx);
        return QByteArray();
    }
    
    EVP_KDF_CTX_free(ctx);
    return okm;
}

} // namespace WalletConnect
