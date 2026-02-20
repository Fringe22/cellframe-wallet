/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 * 
 * WalletConnect cryptographic primitives using OpenSSL
 */

#include "WcCrypto.h"

#include <QDebug>
#include <QDateTime>
#include <QJsonDocument>
#include <QJsonObject>
#include <QUrlQuery>
#include <vector>
#include <openssl/opensslv.h>
#include <openssl/evp.h>
#include <openssl/rand.h>
#include <openssl/err.h>
#include <openssl/kdf.h>
#if OPENSSL_VERSION_NUMBER >= 0x30000000L
#include <openssl/core_names.h>
#endif

namespace Web3 {
namespace WcCrypto {

// Key sizes
static constexpr int X25519_KEY_SIZE = 32;
static constexpr int CHACHA20_POLY1305_KEY_SIZE = 32;
static constexpr int CHACHA20_POLY1305_NONCE_SIZE = 12;
static constexpr int CHACHA20_POLY1305_TAG_SIZE = 16;

static QString getOpenSSLError() {
    char buf[256];
    ERR_error_string_n(ERR_get_error(), buf, sizeof(buf));
    return QString::fromUtf8(buf);
}

X25519KeyPair generateKeyPair() {
    X25519KeyPair kp;
    
    EVP_PKEY* pkey = nullptr;
    EVP_PKEY_CTX* ctx = EVP_PKEY_CTX_new_id(EVP_PKEY_X25519, nullptr);
    
    if (!ctx) {
        qCritical() << "[WcCrypto] Failed to create X25519 context:" << getOpenSSLError();
        return kp;
    }
    
    if (EVP_PKEY_keygen_init(ctx) <= 0 || EVP_PKEY_keygen(ctx, &pkey) <= 0) {
        qCritical() << "[WcCrypto] Failed to generate X25519 key pair:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    // Extract raw public key
    size_t pubLen = X25519_KEY_SIZE;
    unsigned char pubKey[X25519_KEY_SIZE];
    if (EVP_PKEY_get_raw_public_key(pkey, pubKey, &pubLen) <= 0) {
        qCritical() << "[WcCrypto] Failed to extract X25519 public key:" << getOpenSSLError();
        EVP_PKEY_free(pkey);
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    // Extract raw private key
    size_t privLen = X25519_KEY_SIZE;
    unsigned char privKey[X25519_KEY_SIZE];
    if (EVP_PKEY_get_raw_private_key(pkey, privKey, &privLen) <= 0) {
        qCritical() << "[WcCrypto] Failed to extract X25519 private key:" << getOpenSSLError();
        EVP_PKEY_free(pkey);
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    kp.publicKey = QByteArray(reinterpret_cast<const char*>(pubKey), X25519_KEY_SIZE);
    kp.privateKey = QByteArray(reinterpret_cast<const char*>(privKey), X25519_KEY_SIZE);
    
    EVP_PKEY_free(pkey);
    EVP_PKEY_CTX_free(ctx);
    
    qDebug() << "[WcCrypto] Generated X25519 key pair";
    return kp;
}

QByteArray deriveSharedSecret(const QByteArray& privateKey, const QByteArray& peerPublicKey) {
    if (privateKey.size() != X25519_KEY_SIZE || peerPublicKey.size() != X25519_KEY_SIZE) {
        qWarning() << "[WcCrypto] Invalid key sizes for DH";
        return QByteArray();
    }
    
    // Create EVP_PKEY from raw private key
    EVP_PKEY* privPkey = EVP_PKEY_new_raw_private_key(EVP_PKEY_X25519, nullptr,
        reinterpret_cast<const unsigned char*>(privateKey.constData()), X25519_KEY_SIZE);
    if (!privPkey) {
        qCritical() << "[WcCrypto] Failed to load private key:" << getOpenSSLError();
        return QByteArray();
    }
    
    // Create EVP_PKEY from raw peer public key
    EVP_PKEY* peerPkey = EVP_PKEY_new_raw_public_key(EVP_PKEY_X25519, nullptr,
        reinterpret_cast<const unsigned char*>(peerPublicKey.constData()), X25519_KEY_SIZE);
    if (!peerPkey) {
        qCritical() << "[WcCrypto] Failed to load peer public key:" << getOpenSSLError();
        EVP_PKEY_free(privPkey);
        return QByteArray();
    }
    
    // Derive shared secret
    EVP_PKEY_CTX* ctx = EVP_PKEY_CTX_new(privPkey, nullptr);
    if (!ctx) {
        qCritical() << "[WcCrypto] Failed to create derive context:" << getOpenSSLError();
        EVP_PKEY_free(privPkey);
        EVP_PKEY_free(peerPkey);
        return QByteArray();
    }
    
    if (EVP_PKEY_derive_init(ctx) <= 0) {
        qCritical() << "[WcCrypto] Failed to init derive:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        EVP_PKEY_free(privPkey);
        EVP_PKEY_free(peerPkey);
        return QByteArray();
    }
    
    if (EVP_PKEY_derive_set_peer(ctx, peerPkey) <= 0) {
        qCritical() << "[WcCrypto] Failed to set peer key:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        EVP_PKEY_free(privPkey);
        EVP_PKEY_free(peerPkey);
        return QByteArray();
    }
    
    // Determine required buffer size
    size_t secretLen = 0;
    if (EVP_PKEY_derive(ctx, nullptr, &secretLen) <= 0) {
        qCritical() << "[WcCrypto] Failed to get secret size:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        EVP_PKEY_free(privPkey);
        EVP_PKEY_free(peerPkey);
        return QByteArray();
    }
    
    QByteArray sharedSecret(static_cast<int>(secretLen), 0);
    if (EVP_PKEY_derive(ctx, reinterpret_cast<unsigned char*>(sharedSecret.data()), &secretLen) <= 0) {
        qCritical() << "[WcCrypto] X25519 DH failed:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        EVP_PKEY_free(privPkey);
        EVP_PKEY_free(peerPkey);
        return QByteArray();
    }
    
    EVP_PKEY_CTX_free(ctx);
    EVP_PKEY_free(privPkey);
    EVP_PKEY_free(peerPkey);
    
    return sharedSecret;
}

QByteArray hkdfSha256(const QByteArray& secret, int length,
                      const QByteArray& salt,
                      const QByteArray& info) {
    Q_UNUSED(salt)
    Q_UNUSED(info)

#if OPENSSL_VERSION_NUMBER >= 0x30000000L
    EVP_KDF* kdf = EVP_KDF_fetch(nullptr, "HKDF", nullptr);
    if(!kdf)
    {
        qCritical() << "[WcCrypto] Failed to fetch HKDF:" << getOpenSSLError();
        return QByteArray();
    }

    EVP_KDF_CTX* ctx = EVP_KDF_CTX_new(kdf);
    EVP_KDF_free(kdf);

    if(!ctx)
    {
        qCritical() << "[WcCrypto] Failed to create HKDF context:" << getOpenSSLError();
        return QByteArray();
    }

    OSSL_PARAM params[4];
    int paramIdx = 0;

    params[paramIdx++] = OSSL_PARAM_construct_utf8_string(OSSL_KDF_PARAM_DIGEST,
                                                          const_cast<char*>("SHA256"), 0);
    params[paramIdx++] = OSSL_PARAM_construct_octet_string(OSSL_KDF_PARAM_KEY,
                                                           const_cast<char*>(secret.constData()),
                                                           secret.size());
    params[paramIdx++] = OSSL_PARAM_construct_end();

    QByteArray okm(length, 0);

    if(EVP_KDF_derive(ctx, reinterpret_cast<unsigned char*>(okm.data()), length, params) != 1)
    {
        qCritical() << "[WcCrypto] HKDF derivation failed:" << getOpenSSLError();
        EVP_KDF_CTX_free(ctx);
        return QByteArray();
    }

    EVP_KDF_CTX_free(ctx);
    return okm;
#else
    // OpenSSL 1.1.x: HKDF via EVP_PKEY_CTX
    EVP_PKEY_CTX* pctx = EVP_PKEY_CTX_new_id(EVP_PKEY_HKDF, nullptr);
    if(!pctx)
    {
        qCritical() << "[WcCrypto] Failed to create HKDF context:" << getOpenSSLError();
        return QByteArray();
    }

    if(EVP_PKEY_derive_init(pctx) <= 0)
    {
        qCritical() << "[WcCrypto] Failed to init HKDF:" << getOpenSSLError();
        EVP_PKEY_CTX_free(pctx);
        return QByteArray();
    }

    if(EVP_PKEY_CTX_set_hkdf_md(pctx, EVP_sha256()) <= 0)
    {
        qCritical() << "[WcCrypto] Failed to set HKDF digest:" << getOpenSSLError();
        EVP_PKEY_CTX_free(pctx);
        return QByteArray();
    }

    if(EVP_PKEY_CTX_set1_hkdf_key(pctx,
        reinterpret_cast<const unsigned char*>(secret.constData()), secret.size()) <= 0)
    {
        qCritical() << "[WcCrypto] Failed to set HKDF key:" << getOpenSSLError();
        EVP_PKEY_CTX_free(pctx);
        return QByteArray();
    }

    size_t outLen = static_cast<size_t>(length);
    QByteArray okm(length, 0);

    if(EVP_PKEY_derive(pctx, reinterpret_cast<unsigned char*>(okm.data()), &outLen) <= 0)
    {
        qCritical() << "[WcCrypto] HKDF derivation failed:" << getOpenSSLError();
        EVP_PKEY_CTX_free(pctx);
        return QByteArray();
    }

    EVP_PKEY_CTX_free(pctx);
    return okm;
#endif
}

QByteArray sha256(const QByteArray& data) {
    unsigned char hash[32];
    unsigned int hashLen = 32;
    
    EVP_MD_CTX* ctx = EVP_MD_CTX_new();
    if (!ctx) {
        qCritical() << "[WcCrypto] Failed to create digest context:" << getOpenSSLError();
        return QByteArray();
    }
    
    if (EVP_DigestInit_ex(ctx, EVP_sha256(), nullptr) != 1 ||
        EVP_DigestUpdate(ctx, data.constData(), data.size()) != 1 ||
        EVP_DigestFinal_ex(ctx, hash, &hashLen) != 1) {
        qCritical() << "[WcCrypto] SHA256 failed:" << getOpenSSLError();
        EVP_MD_CTX_free(ctx);
        return QByteArray();
    }
    
    EVP_MD_CTX_free(ctx);
    return QByteArray(reinterpret_cast<const char*>(hash), hashLen);
}

QByteArray encrypt(const QByteArray& plaintext, const QByteArray& key) {
    if (key.size() != CHACHA20_POLY1305_KEY_SIZE) {
        qWarning() << "[WcCrypto] Invalid key size for encryption:" << key.size();
        return QByteArray();
    }
    
    // Generate random nonce
    unsigned char nonce[CHACHA20_POLY1305_NONCE_SIZE];
    if (RAND_bytes(nonce, sizeof(nonce)) != 1) {
        qCritical() << "[WcCrypto] Failed to generate random nonce:" << getOpenSSLError();
        return QByteArray();
    }
    
    EVP_CIPHER_CTX* ctx = EVP_CIPHER_CTX_new();
    if (!ctx) {
        qCritical() << "[WcCrypto] Failed to create cipher context:" << getOpenSSLError();
        return QByteArray();
    }
    
    if (EVP_EncryptInit_ex(ctx, EVP_chacha20_poly1305(), nullptr,
                           reinterpret_cast<const unsigned char*>(key.constData()),
                           nonce) != 1) {
        qCritical() << "[WcCrypto] Failed to init encryption:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    
    QByteArray ciphertext(plaintext.size(), 0);
    int outLen = 0;
    int totalLen = 0;
    
    // Encrypt
    if (EVP_EncryptUpdate(ctx, reinterpret_cast<unsigned char*>(ciphertext.data()), &outLen,
                          reinterpret_cast<const unsigned char*>(plaintext.constData()),
                          plaintext.size()) != 1) {
        qCritical() << "[WcCrypto] Encryption failed:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    totalLen = outLen;
    
    // Finalize
    if (EVP_EncryptFinal_ex(ctx, reinterpret_cast<unsigned char*>(ciphertext.data()) + totalLen, &outLen) != 1) {
        qCritical() << "[WcCrypto] Encryption finalization failed:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    totalLen += outLen;
    
    // Get tag
    unsigned char tag[CHACHA20_POLY1305_TAG_SIZE];
    if (EVP_CIPHER_CTX_ctrl(ctx, EVP_CTRL_AEAD_GET_TAG, CHACHA20_POLY1305_TAG_SIZE, tag) != 1) {
        qCritical() << "[WcCrypto] Failed to get authentication tag:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    
    EVP_CIPHER_CTX_free(ctx);
    
    // Append tag to ciphertext
    ciphertext.resize(totalLen);
    ciphertext.append(reinterpret_cast<const char*>(tag), CHACHA20_POLY1305_TAG_SIZE);
    
    // WalletConnect Type0 envelope format: type(1) + nonce(12) + sealed(ciphertext + tag)
    QByteArray envelope;
    envelope.append(static_cast<char>(0x00));  // Type 0 = symmetric encryption
    envelope.append(reinterpret_cast<const char*>(nonce), sizeof(nonce));
    envelope.append(ciphertext);
    
    return envelope;
}

QByteArray decrypt(const QByteArray& envelope, const QByteArray& key) {
    if (key.size() != CHACHA20_POLY1305_KEY_SIZE) {
        qWarning() << "[WcCrypto] Invalid key size for decryption:" << key.size();
        return QByteArray();
    }
    
    if (envelope.size() < 1) {
        qWarning() << "[WcCrypto] Envelope too short";
        return QByteArray();
    }
    
    unsigned char envelopeType = static_cast<unsigned char>(envelope[0]);
    
    const unsigned char* data = reinterpret_cast<const unsigned char*>(envelope.constData());
    size_t offset = 1;  // Skip type byte
    
    if (envelopeType == 1) {
        // Type 1: skip sender's public key (32 bytes)
        if (envelope.size() < 1 + 32 + CHACHA20_POLY1305_NONCE_SIZE + CHACHA20_POLY1305_TAG_SIZE) {
            qWarning() << "[WcCrypto] Type1 envelope too short";
            return QByteArray();
        }
        offset += 32;  // Skip public key
    }
    
    if (envelope.size() < static_cast<int>(offset) + CHACHA20_POLY1305_NONCE_SIZE + CHACHA20_POLY1305_TAG_SIZE) {
        qWarning() << "[WcCrypto] Envelope too short after parsing";
        return QByteArray();
    }
    
    // Extract nonce (12 bytes)
    const unsigned char* nonce = data + offset;
    offset += CHACHA20_POLY1305_NONCE_SIZE;
    
    // Rest is cipher + tag
    const unsigned char* cipher = data + offset;
    size_t cipherLen = envelope.size() - offset;
    
    if (cipherLen < CHACHA20_POLY1305_TAG_SIZE) {
        qWarning() << "[WcCrypto] Cipher too short for tag";
        return QByteArray();
    }
    
    // Separate ciphertext and tag
    size_t actualCipherLen = cipherLen - CHACHA20_POLY1305_TAG_SIZE;
    const unsigned char* tag = cipher + actualCipherLen;
    
    EVP_CIPHER_CTX* ctx = EVP_CIPHER_CTX_new();
    if (!ctx) {
        qCritical() << "[WcCrypto] Failed to create cipher context:" << getOpenSSLError();
        return QByteArray();
    }
    
    if (EVP_DecryptInit_ex(ctx, EVP_chacha20_poly1305(), nullptr,
                           reinterpret_cast<const unsigned char*>(key.constData()),
                           nonce) != 1) {
        qCritical() << "[WcCrypto] Failed to init decryption:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    
    // Set expected tag
    if (EVP_CIPHER_CTX_ctrl(ctx, EVP_CTRL_AEAD_SET_TAG, CHACHA20_POLY1305_TAG_SIZE, 
                            const_cast<unsigned char*>(tag)) != 1) {
        qCritical() << "[WcCrypto] Failed to set authentication tag:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    
    QByteArray plaintext(static_cast<int>(actualCipherLen), 0);
    int outLen = 0;
    int totalLen = 0;
    
    // Decrypt
    if (EVP_DecryptUpdate(ctx, reinterpret_cast<unsigned char*>(plaintext.data()), &outLen,
                          cipher, static_cast<int>(actualCipherLen)) != 1) {
        qCritical() << "[WcCrypto] Decryption failed:" << getOpenSSLError();
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    totalLen = outLen;
    
    // Verify tag and finalize
    if (EVP_DecryptFinal_ex(ctx, reinterpret_cast<unsigned char*>(plaintext.data()) + totalLen, &outLen) != 1) {
        qCritical() << "[WcCrypto] Decryption failed (invalid MAC)";
        EVP_CIPHER_CTX_free(ctx);
        return QByteArray();
    }
    totalLen += outLen;
    
    EVP_CIPHER_CTX_free(ctx);
    
    plaintext.resize(totalLen);
    return plaintext;
}

QString deriveSessionTopic(const QByteArray& symKey) {
    QByteArray hash = sha256(symKey);
    return QString::fromLatin1(hash.toHex());
}

// ==================== Ed25519 & JWT Authentication ====================

static constexpr int ED25519_PUBKEY_SIZE = 32;
static constexpr int ED25519_SIGNATURE_SIZE = 64;

// Multicodec prefix for Ed25519 public key (ed01 in hex)
static const QByteArray ED25519_MULTICODEC_PREFIX = QByteArray::fromHex("ed01");

// Base58 alphabet (Bitcoin style)
static const char* BASE58_ALPHABET = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz";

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
        qCritical() << "[WcCrypto] Failed to create Ed25519 context:" << getOpenSSLError();
        return kp;
    }
    
    if (EVP_PKEY_keygen_init(ctx) <= 0 || EVP_PKEY_keygen(ctx, &pkey) <= 0) {
        qCritical() << "[WcCrypto] Failed to generate Ed25519 key pair:" << getOpenSSLError();
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    // Extract raw public key
    size_t pubLen = ED25519_PUBKEY_SIZE;
    unsigned char pubKey[ED25519_PUBKEY_SIZE];
    if (EVP_PKEY_get_raw_public_key(pkey, pubKey, &pubLen) <= 0) {
        qCritical() << "[WcCrypto] Failed to extract Ed25519 public key:" << getOpenSSLError();
        EVP_PKEY_free(pkey);
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    // Extract raw private key (seed - 32 bytes)
    size_t privLen = ED25519_PUBKEY_SIZE;
    unsigned char privKey[ED25519_PUBKEY_SIZE];
    if (EVP_PKEY_get_raw_private_key(pkey, privKey, &privLen) <= 0) {
        qCritical() << "[WcCrypto] Failed to extract Ed25519 private key:" << getOpenSSLError();
        EVP_PKEY_free(pkey);
        EVP_PKEY_CTX_free(ctx);
        return kp;
    }
    
    kp.publicKey = QByteArray(reinterpret_cast<const char*>(pubKey), ED25519_PUBKEY_SIZE);
    // Full private key = seed + pubkey (64 bytes for compatibility)
    QByteArray fullPrivKey(reinterpret_cast<const char*>(privKey), privLen);
    fullPrivKey.append(kp.publicKey);
    kp.privateKey = fullPrivKey;
    
    EVP_PKEY_free(pkey);
    EVP_PKEY_CTX_free(ctx);
    
    qDebug() << "[WcCrypto] Generated Ed25519 key pair";
    return kp;
}

QByteArray ed25519Sign(const QByteArray& data, const QByteArray& privateKey) {
    // Extract seed (first 32 bytes) from the private key
    QByteArray seed = privateKey.left(32);
    
    EVP_PKEY* pkey = EVP_PKEY_new_raw_private_key(EVP_PKEY_ED25519, nullptr,
        reinterpret_cast<const unsigned char*>(seed.constData()), seed.size());
    if (!pkey) {
        qCritical() << "[WcCrypto] Failed to create Ed25519 key for signing:" << getOpenSSLError();
        return QByteArray();
    }
    
    EVP_MD_CTX* mdCtx = EVP_MD_CTX_new();
    if (!mdCtx) {
        EVP_PKEY_free(pkey);
        qCritical() << "[WcCrypto] Failed to create MD context:" << getOpenSSLError();
        return QByteArray();
    }
    
    size_t sigLen = ED25519_SIGNATURE_SIZE;
    unsigned char sig[ED25519_SIGNATURE_SIZE];
    
    if (EVP_DigestSignInit(mdCtx, nullptr, nullptr, nullptr, pkey) <= 0 ||
        EVP_DigestSign(mdCtx, sig, &sigLen, 
                       reinterpret_cast<const unsigned char*>(data.constData()), 
                       data.size()) <= 0) {
        qCritical() << "[WcCrypto] Ed25519 signing failed:" << getOpenSSLError();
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

QString publicKeyToDidKey(const QByteArray& publicKey) {
    if (publicKey.size() != ED25519_PUBKEY_SIZE) {
        qWarning() << "[WcCrypto] Invalid public key size for did:key:" << publicKey.size();
        return QString();
    }
    
    QByteArray multicodecData = ED25519_MULTICODEC_PREFIX + publicKey;
    QString encoded = "z" + base58Encode(multicodecData);
    
    return "did:key:" + encoded;
}

QString generateClientId(const QByteArray& publicKey) {
    QByteArray hash = sha256(publicKey);
    return QString::fromLatin1(hash.toHex());
}

QString createRelayAuthJwt(const Ed25519KeyPair& keyPair, const QString& audience) {
    if (!keyPair.isValid()) {
        qWarning() << "[WcCrypto] Invalid key pair for JWT";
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
    payload["aud"] = audience;
    payload["iat"] = now;
    payload["exp"] = expiry;
    
    QString payloadJson = QString::fromUtf8(QJsonDocument(payload).toJson(QJsonDocument::Compact));
    QString payloadB64 = base64UrlEncode(payloadJson.toUtf8());
    
    // Sign: header.payload
    QString message = headerB64 + "." + payloadB64;
    QByteArray signature = ed25519Sign(message.toUtf8(), keyPair.privateKey);
    
    if (signature.isEmpty()) {
        qCritical() << "[WcCrypto] Failed to create JWT signature";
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
        qCritical() << "[WcCrypto] Failed to create relay auth JWT";
        return QString();
    }
    
    QUrlQuery query;
    query.addQueryItem("auth", jwt);
    query.addQueryItem("projectId", projectId);
    query.addQueryItem("ua", "wc-2/cellframe-wallet-1.0/desktop");
    
    return cleanUrl + "?" + query.toString(QUrl::FullyEncoded);
}

} // namespace WcCrypto
} // namespace Web3
