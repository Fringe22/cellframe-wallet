/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WC_PROTOCOL_H
#define WC_PROTOCOL_H

#include "../../Core/IWeb3Protocol.h"
#include "WcSession.h"
#include "WcTransport.h"

#include <QMap>
#include <QTimer>

namespace Web3 {

// WalletConnect message tags
constexpr int TAG_SESSION_PROPOSE = 1100;
constexpr int TAG_SESSION_SETTLE = 1101;
constexpr int TAG_SESSION_REQUEST = 1108;
constexpr int TAG_SESSION_DELETE = 1112;

/**
 * @brief WalletConnect protocol implementation
 * 
 * Handles ALL WalletConnect-specific logic:
 * - WebSocket connection to relay
 * - Protocol messages (propose, settle, request, delete)
 * - Key exchange (X25519 DH)
 * - Encryption (ChaCha20-Poly1305)
 * - Session persistence
 */
class WcProtocol : public IWeb3Protocol {
    Q_OBJECT
    
public:
    /**
     * @brief Constructor with config map (for factory)
     * @param config Configuration map:
     *   - "projectId": WalletConnect project ID (required)
     * @param parent QObject parent
     */
    explicit WcProtocol(const QVariantMap& config, QObject* parent = nullptr);
    
    /**
     * @brief Legacy constructor (backward compatibility)
     * @param projectId WalletConnect project ID
     * @param parent QObject parent
     */
    explicit WcProtocol(const QString& projectId, QObject* parent = nullptr);
    
    ~WcProtocol() override;
    
    // ==================== IWeb3Protocol ====================
    
    QString protocolId() const override { return "walletconnect"; }
    QString protocolName() const override { return "WalletConnect"; }
    
    void start() override;
    void stop() override;
    bool isRunning() const override;
    
    // Capabilities
    bool hasRelayConnection() const override { return true; }
    bool isRelayConnected() const override;
    bool supportsMultipleSessions() const override { return false; }
    
    void sendResponse(const QString& sessionId, const QString& requestId, 
                      const QJsonValue& result) override;
    void sendError(const QString& sessionId, const QString& requestId, 
                   int code, const QString& message) override;
    
    QList<IWeb3Session*> activeSessions() const override;
    IWeb3Session* findSession(const QString& sessionId) const override;
    void disconnectSession(const QString& sessionId) override;
    IWeb3Session* anonymousSession() override;
    
    bool canInitiatePairing() const override { return true; }
    bool initiatePairing(const QString& uri) override;
    
    QVariantList pendingProposals() const override;
    void approveProposal(const QString& proposalId, const QVariantMap& params) override;
    void rejectProposal(const QString& proposalId, const QString& reason) override;
    
    // ==================== WC-specific ====================
    
    /**
     * @brief Get WcSession (typed version of currentSession)
     */
    WcSession* wcSession() const { return m_session; }
    
    /**
     * @brief Set available wallets for session approval
     */
    void setAvailableWallets(const QStringList& wallets) override;
    
    /**
     * @brief Override: Set available networks
     */
    void setAvailableNetworks(const QStringList& networks) override;
    
private slots:
    void onTransportConnected();
    void onTransportDisconnected();
    void onTransportError(const QString& error);
    void onTransportTopicSubscribed(const QString& topic);
    void onTransportMessage(const QString& topic, const QByteArray& encryptedData);
    void onSessionExpiryCheck();
    void onPairingTimeout();
    
private:
    // ==================== Protocol Message Handlers ====================
    
    void processMessage(const QString& topic, const QJsonObject& payload);
    void handleSessionPropose(const QString& topic, qint64 id, const QJsonObject& params);
    void handleSessionRequest(qint64 id, const QJsonObject& params);
    void handleSessionDelete(const QJsonObject& params);
    void handleSessionSettleAck(qint64 id);
    
    // ==================== Session Building ====================
    
    void buildSessionNamespaces(const QStringList& walletNames);
    void sendProposeResponse(qint64 proposalId, const QString& pairingTopic);
    void sendSessionSettle(const QString& sessionTopic);
    
    // ==================== Persistence ====================
    
    QString sessionFilePath() const;
    void saveSession();
    void loadSession();
    void clearSession();
    
    // ==================== Helpers ====================
    
    QString buildCaip10Account(const QString& network, const QString& address) const;
    
private:
    QString m_projectId;
    WcTransport* m_transport = nullptr;
    WcSession* m_session = nullptr;
    WcSession* m_anonymousSession = nullptr;
    
    // Pending proposals (awaiting user approval)
    struct Proposal {
        qint64 id;
        QString pairingTopic;
        QString proposerPublicKey;
        WcSession::PeerMetadata peerMetadata;
    };
    QMap<qint64, Proposal> m_pendingProposals;
    
    // Context for building sessions
    QStringList m_availableWallets;
    
    QTimer* m_expiryTimer = nullptr;
    QTimer* m_pairingTimer = nullptr;
    QString m_pendingPairingTopic;
    
    static constexpr const char* CELLFRAME_NAMESPACE = "cellframe";
    static constexpr const char* RELAY_PROTOCOL = "irn";
    static constexpr int PAIRING_TIMEOUT_MS = 10000; // 10 seconds
};

} // namespace Web3

#endif // WC_PROTOCOL_H

