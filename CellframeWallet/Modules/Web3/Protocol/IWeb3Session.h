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
 */
class IWeb3Session : public QObject {
    Q_OBJECT
    
public:
    explicit IWeb3Session(QObject* parent = nullptr) : QObject(parent) {}
    virtual ~IWeb3Session() = default;
    
    // ==================== Identification ====================
    
    /**
     * @brief Unique session identifier
     */
    virtual QString sessionId() const = 0;
    
    /**
     * @brief Protocol that owns this session
     * @return "walletconnect", "http", etc.
     */
    virtual QString protocolId() const = 0;
    
    // ==================== Peer Info ====================
    
    /**
     * @brief dApp name
     */
    virtual QString peerName() const = 0;
    
    /**
     * @brief dApp URL
     */
    virtual QString peerUrl() const = 0;
    
    /**
     * @brief dApp icon URL
     */
    virtual QString peerIcon() const = 0;
    
    /**
     * @brief dApp description (optional)
     */
    virtual QString peerDescription() const { return QString(); }
    
    // ==================== State ====================
    
    /**
     * @brief Whether session is active
     */
    virtual bool isActive() const = 0;
    
    /**
     * @brief When session was established
     */
    virtual QDateTime connectedAt() const = 0;
    
    /**
     * @brief Session expiry time (if applicable)
     */
    virtual QDateTime expiresAt() const { return QDateTime(); }
    
    /**
     * @brief Whether session has expired
     */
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
    
    // ==================== Serialization ====================
    
    /**
     * @brief Convert to QVariantMap for QML
     */
    virtual QVariantMap toVariantMap() const {
        QVariantMap map;
        map["sessionId"] = sessionId();
        map["protocolId"] = protocolId();
        map["peerName"] = peerName();
        map["peerUrl"] = peerUrl();
        map["peerIcon"] = peerIcon();
        map["peerDescription"] = peerDescription();
        map["isActive"] = isActive();
        map["connectedAt"] = connectedAt();
        map["expiresAt"] = expiresAt();
        map["expiryTimestamp"] = expiresAt().isValid() ? expiresAt().toSecsSinceEpoch() : 0;
        map["connectedChains"] = connectedChains();
        map["connectedAccounts"] = connectedAccounts();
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

