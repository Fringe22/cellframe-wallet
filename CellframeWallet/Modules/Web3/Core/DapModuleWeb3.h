/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef DAP_MODULE_WEB3_H
#define DAP_MODULE_WEB3_H

#include "../../DapAbstractModule.h"
#include "Web3Dispatcher.h"
#include "IWeb3Protocol.h"
#include "IWeb3Session.h"

#include <QMap>
#include <QTimer>

class DapModulesController;

namespace Web3 {

class DapPlatformNotifier;

/**
 * @brief Main Web3 module - QML facade
 * 
 * This module is a PURE FACADE that:
 * - Provides unified QML API for all protocols
 * - Manages protocol lifecycle via Web3ProtocolFactory
 * - Routes requests to Web3Dispatcher
 * - Forwards events to QML
 * 
 * Key design principle:
 * - DapModuleWeb3 works ONLY with IWeb3Protocol and IWeb3Session interfaces
 * - No knowledge of concrete protocol implementations
 * - New protocols can be added without modifying this class
 */
class DapModuleWeb3 : public DapAbstractModule {
    Q_OBJECT
    
    // ==================== Properties ====================
    Q_PROPERTY(QVariantList activeSessions READ activeSessions NOTIFY sessionsChanged)
    Q_PROPERTY(int activeSessionCount READ activeSessionCount NOTIFY sessionsChanged)
    Q_PROPERTY(QStringList availableMethods READ availableMethods CONSTANT)
    Q_PROPERTY(QStringList registeredProtocols READ registeredProtocols CONSTANT)
    Q_PROPERTY(QVariantMap protocolsStatus READ protocolsStatus NOTIFY protocolsStatusChanged)

public:
    explicit DapModuleWeb3(DapModulesController* parent = nullptr);
    ~DapModuleWeb3() override;
    
    // ==================== Protocol Management ====================
    
    /**
     * @brief Get list of registered protocol IDs
     */
    QStringList registeredProtocols() const;
    
    /**
     * @brief Get status of all protocols (for QML binding)
     * @return Map: protocolId -> statusInfo
     */
    QVariantMap protocolsStatus() const;
    
    /**
     * @brief Check if specific protocol is connected/running
     */
    Q_INVOKABLE bool isProtocolConnected(const QString& protocolId) const;
    
    /**
     * @brief Get protocol status info
     */
    Q_INVOKABLE QVariantMap getProtocolStatus(const QString& protocolId) const;
    
    /**
     * @brief Initiate pairing with protocol
     * @param protocolId Protocol to use ("walletconnect", "http", etc.)
     * @param data Protocol-specific pairing data (e.g., WC URI)
     * @return true if pairing started
     */
    Q_INVOKABLE bool initiatePairing(const QString& protocolId, const QString& data);
    
    /**
     * @brief Reconnect/restart a protocol
     * @param protocolId Protocol to reconnect
     */
    Q_INVOKABLE void reconnectProtocol(const QString& protocolId);
    
    /**
     * @brief Get sessions for specific protocol
     */
    Q_INVOKABLE QVariantList getProtocolSessions(const QString& protocolId) const;
    
    /**
     * @brief Get protocol by ID (interface only)
     */
    IWeb3Protocol* protocol(const QString& id) const { return m_protocolsMap.value(id, nullptr); }
    
    // ==================== Session Management ====================
    
    QVariantList activeSessions() const;
    int activeSessionCount() const;
    QStringList availableMethods() const;
    
    Q_INVOKABLE void disconnectSession(const QString& sessionId);
    
    // ==================== Proposal Management ====================
    
    /**
     * @brief Approve connection proposal with optional user parameters
     * @param proposalId Proposal ID to approve
     * @param userParams User-specified parameters (e.g., allowedMethods, quotas)
     */
    Q_INVOKABLE void approveProposal(const QString& proposalId, 
                                      const QVariantMap& userParams = QVariantMap());
    
    /**
     * @brief Reject connection proposal (works for all protocols)
     */
    Q_INVOKABLE void rejectProposal(const QString& proposalId, const QString& reason = "User rejected");
    
    /**
     * @brief Get all pending proposals (all protocols)
     */
    Q_INVOKABLE QVariantList pendingProposals() const;
    
    // ==================== Direct Method Approval ====================
    
    /**
     * @brief Approve a pending direct method request
     * @param requestId Request ID to approve
     */
    Q_INVOKABLE void approveDirectMethod(const QString& requestId);
    
    /**
     * @brief Reject a pending direct method request
     * @param requestId Request ID to reject
     * @param reason Optional rejection reason
     */
    Q_INVOKABLE void rejectDirectMethod(const QString& requestId, 
                                         const QString& reason = "User rejected");
    
    /**
     * @brief Get pending direct method approval IDs
     */
    Q_INVOKABLE QStringList pendingDirectApprovalIds() const;
    
    /**
     * @brief Get info for a specific pending approval
     * @param requestId Request ID
     * @return Approval info (requestId, method, params, sessionId, sessionName, etc.)
     */
    Q_INVOKABLE QVariantMap getDirectApprovalInfo(const QString& requestId) const;
    
    // ==================== Deep Link ====================
    
    Q_INVOKABLE void handleDeepLinkUri(const QString& uri);
    
    // ==================== Platform Notifier ====================
    
    Q_INVOKABLE QObject* platformNotifier() const;
    
    // ==================== Data Providers ====================
    
    Q_INVOKABLE QStringList getAvailableWallets() const;
    Q_INVOKABLE QStringList getAvailableNetworks() const;

signals:
    // ==================== Session Signals ====================
    void sessionsChanged();
    void protocolsStatusChanged();
    
    // ==================== Request Signals ====================
    void requestCompleted(const QString& requestId, bool success, const QVariant& result);
    
    // ==================== Proposal Signals ====================
    void proposalReceived(const QVariantMap& proposalInfo);
    void sessionEstablished(const QVariantMap& sessionInfo);
    void sessionDisconnected(const QString& sessionId, const QString& reason);
    
    // ==================== Direct Method Approval Signals ====================
    /**
     * @brief Emitted when a direct Web3 method requires user approval
     * @param requestId Use getDirectApprovalInfo(requestId) to get details
     */
    void directMethodApprovalRequired(const QString& requestId);
    
    // ==================== Other Signals ====================
    void errorOccurred(const QString& error);
    void deepLinkReceived(const QString& uri);
    void availableNetworksChanged();
    void availableWalletsChanged();

private slots:
    void onNetworkListChanged();
    void onWalletListChanged();
    void onSessionEstablished(IWeb3Session* session);
    void onSessionClosed(const QString& sessionId, const QString& reason);
    void onRequestReceived(IWeb3Session* session, const QString& requestId,
                           const QString& method, const QJsonObject& params);
    void onRelayStatusChanged();
    void onProposalReceived(const QVariantMap& info);
    void onProtocolError(const QString& error);
    
private:
    void initializeProtocols();
    void setupProtocol(IWeb3Protocol* protocol);
    void connectProtocolSignals(IWeb3Protocol* protocol);
    QString getWalletAddress(const QString& wallet, const QString& network) const;
    
    DapModulesController* m_modulesController = nullptr;
    Web3Dispatcher* m_dispatcher = nullptr;
    
    // Protocols - unified storage
    QMap<QString, IWeb3Protocol*> m_protocolsMap;
    
    // Pending proposals storage (proposalId -> proposalInfo)
    QMap<QString, QVariantMap> m_pendingProposals;
    
    // Request context for routing responses
    struct RequestContext {
        IWeb3Protocol* protocol;
        QString sessionId;
    };
    QMap<QString, RequestContext> m_requestContexts;
    
#ifdef Q_OS_ANDROID
    void notifyAndroidQtReady();
#endif
};

} // namespace Web3

#endif // DAP_MODULE_WEB3_H
