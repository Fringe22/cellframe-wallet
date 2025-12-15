/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef IWEB3_PROTOCOL_H
#define IWEB3_PROTOCOL_H

#include <QObject>
#include <QString>
#include <QJsonObject>
#include <QJsonValue>
#include <QVariantList>
#include <QVariantMap>

namespace Web3 {

class IWeb3Session;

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
    virtual QVariantList pendingProposals() const { return {}; }
    
    /**
     * @brief Approve a session proposal
     * @param proposalId Proposal identifier
     * @param params Protocol-specific approval params
     */
    virtual void approveProposal(const QString& proposalId, const QVariantMap& params) {
        Q_UNUSED(proposalId)
        Q_UNUSED(params)
    }
    
    /**
     * @brief Reject a session proposal
     */
    virtual void rejectProposal(const QString& proposalId, const QString& reason) {
        Q_UNUSED(proposalId)
        Q_UNUSED(reason)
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
     * @brief Protocol status changed (connected/disconnected)
     */
    void statusChanged();
};

} // namespace Web3

#endif // IWEB3_PROTOCOL_H

