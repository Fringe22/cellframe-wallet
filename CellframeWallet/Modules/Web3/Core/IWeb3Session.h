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

// Forward declaration
class IWeb3Protocol;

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
    
    /**
     * @brief Get the protocol that owns this session
     * @return Owning protocol (never null for valid sessions)
     */
    virtual IWeb3Protocol* ownerProtocol() const = 0;
    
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
    
    // ==================== Serialization ====================
    
    /**
     * @brief Convert to QVariantMap for QML
     */
    virtual QVariantMap toVariantMap() const {
        QVariantMap map;
        
        // Identification
        map["sessionId"] = sessionId();
        map["protocolId"] = protocolId();
        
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

