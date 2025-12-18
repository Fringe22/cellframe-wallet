/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef IWEB3_SESSION_H
#define IWEB3_SESSION_H

#include <QObject>
#include <QString>
#include <QDateTime>
#include <QVariantMap>
#include <QStringList>

namespace Web3 {

/**
 * @brief Interface for Web3 sessions (unified for all protocols)
 * 
 * A session represents an established connection with a dApp.
 * Protocol-specific details are handled by the protocol implementation.
 * 
 * QML access is through toVariantMap() via DapModuleWeb3 facade.
 */
class IWeb3Session : public QObject {
    Q_OBJECT
    
public:
    explicit IWeb3Session(QObject* parent = nullptr) : QObject(parent) {}
    virtual ~IWeb3Session() = default;
    
    // ==================== Identification ====================
    
    virtual QString sessionId() const = 0;
    virtual QString protocolId() const = 0;
    
    // ==================== Peer Info ====================
    
    virtual QString peerName() const = 0;
    virtual QString peerUrl() const = 0;
    virtual QString peerIcon() const = 0;
    virtual QString peerDescription() const { return QString(); }
    
    // ==================== State ====================
    
    virtual bool isActive() const = 0;
    virtual QDateTime connectedAt() const = 0;
    virtual QDateTime expiresAt() const { return QDateTime(); }
    
    virtual bool isExpired() const {
        QDateTime exp = expiresAt();
        return exp.isValid() && QDateTime::currentDateTime() > exp;
    }
    
    // ==================== Session Type ====================
    
    virtual QString sessionType() const { return "standard"; }
    
    /**
     * @brief Whether this session has quota/rate limits
     */
    virtual bool hasQuotas() const { return false; }
    
    // ==================== Capabilities ====================
    
    /**
     * @brief Connected chains/networks (e.g., "cellframe:Backbone")
     */
    virtual QStringList connectedChains() const { return {}; }
    
    /**
     * @brief Connected accounts (CAIP-10 format)
     */
    virtual QStringList connectedAccounts() const { return {}; }
    
    /**
     * @brief Connected wallets (wallet names)
     */
    virtual QStringList connectedWallets() const { return {}; }
    
    // ==================== Method Access Control ====================
    
    /**
     * @brief List of allowed methods for this session
     * @return Empty list means all methods allowed
     */
    virtual QStringList allowedMethods() const { return {}; }
    
    /**
     * @brief Check if method is allowed for this session
     * @param method Method name to check
     * @return true if allowed (default: all allowed)
     */
    virtual bool isMethodAllowed(const QString& method) const {
        QStringList allowed = allowedMethods();
        return allowed.isEmpty() || allowed.contains(method);
    }
    
    // ==================== Quotas & Rate Limiting ====================
    
    /**
     * @brief Get quota limits for this session
     * @return Map of limit names to values
     * 
     * Example:
     * {
     *   "maxTransactionsPerDay": 10,
     *   "maxAmountPerTx": "1000.0",
     *   "maxRequestsPerMinute": 60
     * }
     */
    virtual QVariantMap quotaLimits() const { return {}; }
    
    /**
     * @brief Get current quota usage
     * @return Map of usage counters
     */
    virtual QVariantMap quotaUsage() const { return {}; }
    
    /**
     * @brief Check if method can be executed (rate limit check)
     * @param method Method name
     * @return true if method can be executed
     */
    virtual bool canExecuteMethod(const QString& method) const {
        Q_UNUSED(method)
        return true;
    }
    
    /**
     * @brief Record method execution for rate limiting
     * @param method Method that was executed
     */
    virtual void recordMethodExecution(const QString& method) {
        Q_UNUSED(method)
    }
    
    // ==================== Serialization ====================
    
    /**
     * @brief Convert to QVariantMap for QML
     */
    virtual QVariantMap toVariantMap() const {
        QVariantMap map;
        
        // Identification
        map["sessionId"] = sessionId();
        map["protocolId"] = protocolId();
        map["sessionType"] = sessionType();
        
        // Peer info
        map["peerName"] = peerName();
        map["peerUrl"] = peerUrl();
        map["peerIcon"] = peerIcon();
        map["peerDescription"] = peerDescription();
        
        // State
        map["isActive"] = isActive();
        map["connectedAt"] = connectedAt();
        map["expiresAt"] = expiresAt();
        map["expiryTimestamp"] = expiresAt().isValid() ? expiresAt().toSecsSinceEpoch() : 0;
        
        // Capabilities
        map["connectedChains"] = connectedChains();
        map["connectedAccounts"] = connectedAccounts();
        map["connectedWallets"] = connectedWallets();
        
        // Method access
        map["methods"] = allowedMethods();
        map["allowedMethods"] = allowedMethods();
        
        // Quotas
        map["hasQuotas"] = hasQuotas();
        if (hasQuotas()) {
            map["quotaLimits"] = quotaLimits();
            map["quotaUsage"] = quotaUsage();
        }
        
        return map;
    }
    
signals:
    /**
     * @brief Session state changed
     */
    void stateChanged();
};

} // namespace Web3

#endif // IWEB3_SESSION_H

