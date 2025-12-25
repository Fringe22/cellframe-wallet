/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef IWEB3_PROTOCOL_H
#define IWEB3_PROTOCOL_H

#include <QObject>
#include <QString>
#include <QStringList>
#include <QJsonObject>
#include <QJsonValue>
#include <QVariantList>
#include <QVariantMap>
#include <QSet>
#include <functional>

#include "IWeb3Session.h"

namespace Web3 {

// Type alias for wallet address getter function
using AddressGetter = std::function<QString(const QString& wallet, const QString& network)>;

/**
 * @brief Interface for Web3 protocols (WalletConnect, HTTP, etc.)
 * 
 * Each protocol implementation handles:
 * - Connection/transport management
 * - Protocol-specific handshake/pairing
 * - Message encryption/encoding
 * - Session lifecycle
 * 
 * DapModuleWeb3 uses this interface uniformly for all protocols.
 */
class IWeb3Protocol : public QObject {
    Q_OBJECT
    
public:
    explicit IWeb3Protocol(QObject* parent = nullptr) : QObject(parent) {}
    virtual ~IWeb3Protocol() = default;
    
    /**
     * @brief Unique protocol identifier
     * @return "walletconnect", "http", etc.
     */
    virtual QString protocolId() const = 0;
    
    /**
     * @brief Human-readable protocol name for UI
     */
    virtual QString protocolName() const = 0;
    
    // ==================== Lifecycle ====================
    
    /**
     * @brief Start the protocol (connect to relay, start server, etc.)
     */
    virtual void start() = 0;
    
    /**
     * @brief Stop the protocol
     */
    virtual void stop() = 0;
    
    /**
     * @brief Check if protocol is running
     */
    virtual bool isRunning() const = 0;
    
    // ==================== Capabilities ====================
    
    /**
     * @brief Whether this protocol uses a relay/server connection
     * @return true for WalletConnect (relay), false for HTTP (local server)
     */
    virtual bool hasRelayConnection() const { return false; }
    
    /**
     * @brief Check if relay/server is connected (if applicable)
     * @return true if connected, false otherwise
     */
    virtual bool isRelayConnected() const { return isRunning(); }
    
    /**
     * @brief Get protocol capabilities as variant map (for QML)
     * @return Map with capability flags
     */
    virtual QVariantMap capabilities() const {
        return {
            {"canInitiatePairing", canInitiatePairing()},
            {"hasRelayConnection", hasRelayConnection()},
            {"supportsMultipleSessions", supportsMultipleSessions()}
        };
    }
    
    /**
     * @brief Whether protocol supports multiple concurrent sessions
     */
    virtual bool supportsMultipleSessions() const { return true; }
    
    // ==================== Protocol Configuration ====================
    
    /**
     * @brief Set protocol-specific configuration
     * @param config Configuration map (protocol interprets keys)
     * 
     * Common keys:
     * - "projectId" (WalletConnect)
     * - "port" (HTTP)
     * - "wallets" (available wallets)
     */
    virtual void setProtocolConfig(const QVariantMap& config) {
        m_protocolConfig = config;
    }
    
    /**
     * @brief Get current protocol configuration
     */
    virtual QVariantMap protocolConfig() const {
        return m_protocolConfig;
    }
    
    // ==================== Network Configuration ====================
    
    /**
     * @brief Set available networks for this protocol
     * @param networks List of network names (e.g., ["Backbone", "KelVPN"])
     */
    virtual void setAvailableNetworks(const QStringList& networks) {
        m_availableNetworks = networks;
    }
    
    /**
     * @brief Get available networks
     */
    virtual QStringList availableNetworks() const {
        return m_availableNetworks;
    }
    
    /**
     * @brief Set available wallets for session creation
     */
    virtual void setAvailableWallets(const QStringList& wallets) {
        m_availableWallets = wallets;
    }
    
    /**
     * @brief Get available wallets
     */
    virtual QStringList availableWallets() const {
        return m_availableWallets;
    }
    
    /**
     * @brief Set address getter function
     * @param getter Function that returns wallet address for (wallet, network) pair
     */
    virtual void setAddressGetter(AddressGetter getter) {
        m_addressGetter = std::move(getter);
    }
    
    // ==================== Response ====================
    
    /**
     * @brief Send successful response to a request
     * @param sessionId Session that originated the request
     * @param requestId Request identifier
     * @param result Response data
     */
    virtual void sendResponse(const QString& sessionId, const QString& requestId, 
                              const QJsonValue& result) = 0;
    
    /**
     * @brief Send error response to a request
     * @param sessionId Session that originated the request
     * @param requestId Request identifier
     * @param code Error code
     * @param message Error message
     */
    virtual void sendError(const QString& sessionId, const QString& requestId, 
                           int code, const QString& message) = 0;
    
    // ==================== Session Management ====================
    
    /**
     * @brief Get all active sessions for this protocol
     */
    virtual QList<IWeb3Session*> activeSessions() const = 0;
    
    /**
     * @brief Find session by ID
     */
    virtual IWeb3Session* findSession(const QString& sessionId) const = 0;
    
    /**
     * @brief Disconnect a session
     */
    virtual void disconnectSession(const QString& sessionId) = 0;
    
    /**
     * @brief Get anonymous/ephemeral session for requests without pairing
     * 
     * Used for info methods (ping, getVersions) that don't require
     * an established session. The session is lazy-created and reused.
     * 
     * @return Anonymous session for this protocol (never null)
     */
    virtual IWeb3Session* anonymousSession() = 0;
    
    // ==================== Pairing ====================
    
    /**
     * @brief Whether this protocol supports user-initiated pairing
     * WalletConnect: true (QR scan)
     * HTTP: false (client initiates)
     */
    virtual bool canInitiatePairing() const { return false; }
    
    /**
     * @brief Initiate pairing with provided data
     * @param data Protocol-specific pairing data (e.g., WC URI)
     * @return true if pairing started successfully
     */
    virtual bool initiatePairing(const QString& data) { 
        Q_UNUSED(data)
        return false; 
    }
    
    // ==================== Proposals (session approval) ====================
    
    /**
     * @brief Get pending session proposals awaiting user approval
     */
    virtual QVariantList pendingProposals() const = 0;
    
    /**
     * @brief Approve a session proposal
     * @param proposalId Proposal identifier
     * @param params Protocol-specific approval params
     */
    virtual void approveProposal(const QString& proposalId, const QVariantMap& params) = 0;
    
    /**
     * @brief Reject a session proposal
     */
    virtual void rejectProposal(const QString& proposalId, const QString& reason) = 0;
    
    // ==================== Status for QML ====================
    
    /**
     * @brief Get protocol status as variant map (for QML binding)
     * @return Map with status information
     */
    virtual QVariantMap statusInfo() const {
        QVariantMap info;
        info["protocolId"] = protocolId();
        info["protocolName"] = protocolName();
        info["running"] = isRunning();
        info["connected"] = isRelayConnected();
        info["sessionCount"] = activeSessions().size();
        info["hasActiveSession"] = !activeSessions().isEmpty();
        return info;
    }
    
signals:
    /**
     * @brief New session established
     */
    void sessionEstablished(Web3::IWeb3Session* session);
    
    /**
     * @brief Session closed
     */
    void sessionClosed(const QString& sessionId, const QString& reason);
    
    /**
     * @brief Request received from dApp
     * DapModuleWeb3 handles this and routes to dispatcher
     */
    void requestReceived(Web3::IWeb3Session* session, const QString& requestId,
                         const QString& method, const QJsonObject& params);
    
    /**
     * @brief Session proposal received, needs user approval
     */
    void proposalReceived(const QVariantMap& proposalInfo);
    
    /**
     * @brief Protocol error occurred
     */
    void error(const QString& errorMessage);
    
    /**
     * @brief Server/transport failed to start
     */
    void serverStartError(const QString& errorMessage);
    
    /**
     * @brief Protocol status changed (connected/disconnected)
     */
    void statusChanged();
    
    /**
     * @brief Relay connection status changed (for protocols using relay servers)
     */
    void relayStatusChanged();
    
protected:
    QStringList m_availableNetworks;
    QStringList m_availableWallets;
    QVariantMap m_protocolConfig;
    AddressGetter m_addressGetter;
};

} // namespace Web3

#endif // IWEB3_PROTOCOL_H

