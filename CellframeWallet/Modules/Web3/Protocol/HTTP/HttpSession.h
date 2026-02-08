/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef HTTP_SESSION_H
#define HTTP_SESSION_H

#include "../../Core/IWeb3Session.h"
#include <QJsonObject>

namespace Web3 {

/**
 * @brief Simple HTTP session
 * 
 * HTTP sessions are simpler than WalletConnect:
 * - Identified by client ID (IP or token)
 * - No encryption
 * - Can be persisted across app restarts
 */
class HttpSession : public IWeb3Session {
    Q_OBJECT
    
public:
    explicit HttpSession(IWeb3Protocol* owner, const QString& clientId);
    ~HttpSession() override = default;
    
    // ==================== IWeb3Session ====================
    
    QString sessionId() const override { return m_clientId; }
    QString protocolId() const override { return "http"; }
    IWeb3Protocol* ownerProtocol() const override { return m_ownerProtocol; }
    QString peerName() const override { return m_peerName.isEmpty() ? "HTTP Client" : m_peerName; }
    QString peerUrl() const override { return m_peerUrl; }
    QString peerIcon() const override { return QString(); }
    bool isActive() const override { return m_active; }
    QDateTime connectedAt() const override { return m_connectedAt; }
    QDateTime expiresAt() const override { return m_expiresAt; }
    
    // ==================== HTTP-specific ====================
    
    void setPeerName(const QString& name) { m_peerName = name; }
    void setPeerUrl(const QString& url) { m_peerUrl = url; }
    void setActive(bool active) { m_active = active; emit stateChanged(); }
    void setExpiry(const QDateTime& expiry) { m_expiresAt = expiry; }
    void setConnectedAt(const QDateTime& time) { m_connectedAt = time; }
    
    /**
     * @brief Set connected wallets (for parity with WalletConnect)
     */
    void setConnectedWallets(const QStringList& wallets) { m_connectedWallets = wallets; }
    QStringList connectedWallets() const override { return m_connectedWallets; }
    
    /**
     * @brief Set public key hash of certificate for session authentication
     */
    void setPKeyHashCert(const QString& pKeyHash) { m_pKeyHashCert = pKeyHash; }
    QString pKeyHashCert() const { return m_pKeyHashCert; }
    
    /**
     * @brief Set allowed methods for this session
     */
    void setAllowedMethods(const QStringList& methods) { m_allowedMethods = methods; }
    QStringList allowedMethods() const { return m_allowedMethods; }
    
    /**
     * @brief Check if method is allowed for this session
     * @param method Method name to check
     * @return true if method is allowed (or no restrictions set)
     */
    bool isMethodAllowed(const QString& method) const;
    
    /**
     * @brief Set session lifetime in days (calculates expiresAt from now)
     */
    void setLifetimeDays(int days);
    int lifetimeDays() const { return m_lifetimeDays; }
    
    /**
     * @brief Touch session to extend expiry
     */
    void touch();
    
    /**
     * @brief Check if session has expired
     */
    bool isExpired() const override { return m_expiresAt.isValid() && QDateTime::currentDateTime() > m_expiresAt; }
    
    /**
     * @brief Check if session should be persisted to disk
     * 
     * Only sessions with pKeyHashCert are persistent.
     * Sessions without certificate are memory-only and forgotten on app restart.
     */
    bool isPersistent() const { return !m_pKeyHashCert.isEmpty(); }
    
    // ==================== Serialization ====================
    
    /**
     * @brief Serialize session to JSON for persistence
     */
    QJsonObject toJson() const;
    
    /**
     * @brief Restore session from JSON
     * @return true if successfully restored
     */
    bool fromJson(const QJsonObject& json);
    
    /**
     * @brief Create session from JSON
     * @return New HttpSession or nullptr if invalid
     */
    static HttpSession* createFromJson(IWeb3Protocol* owner, const QJsonObject& json);
    
private:
    IWeb3Protocol* m_ownerProtocol = nullptr;
    QString m_clientId;
    QString m_peerName;
    QString m_peerUrl;
    QStringList m_connectedWallets;
    QString m_pKeyHashCert;           // Public key hash of certificate
    QStringList m_allowedMethods;     // Allowed methods for this session (empty = all allowed)
    int m_lifetimeDays = 0;           // Session lifetime in days (0 = app lifetime)
    bool m_active = true;
    QDateTime m_connectedAt;
    QDateTime m_expiresAt;
};

} // namespace Web3

#endif // HTTP_SESSION_H

