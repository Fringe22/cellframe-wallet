/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef HTTP_PROTOCOL_H
#define HTTP_PROTOCOL_H

#include "../IWeb3Protocol.h"
#include "HttpSession.h"

#include <QMap>
#include <QSet>
#include <QMutex>
#include <QTimer>
#include <functional>

class DapWebServerController;

namespace Web3 {

/**
 * @brief Legacy request structure for parsing old HTTP API format
 * 
 * Old format: GET /?method=GetWallets&id=abc123&param1=value1
 */
struct LegacyRequest {
    QString method;           // Method name (e.g., "GetWallets")
    QString sessionToken;     // Session ID from "id" parameter
    QString origin;           // Origin header (e.g., "http://localhost:3000")
    int socketId = -1;        // TCP socket descriptor
    QJsonObject params;       // All other parameters as JSON
};

/**
 * @brief Connection proposal awaiting user approval
 */
struct ConnectionProposal {
    QString proposalId;
    QString site;
    QString dappName;  // Human-readable dApp name from Connect request
    int socketId;
    QDateTime timestamp;
};

/**
 * @brief HTTP protocol implementation (legacy web3 API)
 * 
 * This protocol provides backward compatibility with the old web3 HTTP API:
 * - Client calls method=Connect to establish session (token-based)
 * - All requests use URL query parameters format
 * - Response format: {"status":"ok/bad","data":...}
 * 
 * Features:
 * - Site blocklist
 * - Command filtering
 * - Connect/approval flow
 * - Sessions displayed in Active Sessions UI
 */
class HttpProtocol : public IWeb3Protocol {
    Q_OBJECT
    
public:
    /**
     * @brief Constructor with config map (for factory)
     * @param config Configuration map:
     *   - "port": Server port (default: 8045)
     * @param parent QObject parent
     */
    explicit HttpProtocol(const QVariantMap& config, QObject* parent = nullptr);
    
    /**
     * @brief Legacy constructor (backward compatibility)
     * @param parent QObject parent
     */
    explicit HttpProtocol(QObject* parent = nullptr);
    
    ~HttpProtocol() override;
    
    // ==================== IWeb3Protocol ====================
    
    QString protocolId() const override { return "http"; }
    QString protocolName() const override { return "HTTP API"; }
    
    void start() override;
    void stop() override;
    bool isRunning() const override { return m_running; }
    
    // HTTP uses local server, not relay
    bool hasRelayConnection() const override { return false; }
    bool supportsMultipleSessions() const override { return true; }
    
    void sendResponse(const QString& sessionId, const QString& requestId, 
                      const QJsonValue& result) override;
    void sendError(const QString& sessionId, const QString& requestId, 
                   int code, const QString& message) override;
    
    QList<IWeb3Session*> activeSessions() const override;
    IWeb3Session* findSession(const QString& sessionId) const override;
    void disconnectSession(const QString& sessionId) override;
    
    // Pending connection proposals
    QVariantList pendingProposals() const override;
    void approveProposal(const QString& proposalId, const QVariantMap& params) override;
    void rejectProposal(const QString& proposalId, const QString& reason) override;
    
    // HTTP doesn't support user-initiated pairing (connections come from clients)
    bool canInitiatePairing() const override { return false; }
    
    // ==================== HTTP-specific ====================
    
    // Security & Filtering (HTTP-specific)
    void setBlockList(const QStringList& sites);
    bool isBlocked(const QString& site) const;
    void setDisabledCommands(const QSet<QString>& commands);
    bool isCommandDisabled(const QString& command) const;
    
    /**
     * @brief Get server port
     */
    int port() const { return m_port; }
    
    /**
     * @brief Set server port (before start)
     */
    void setPort(int port) { m_port = port; }
    
    /**
     * @brief Handle legacy HTTP request from TCP server
     * 
     * This is the main entry point for all HTTP requests.
     * Parses the raw HTTP request and routes to appropriate handler.
     * 
     * @param rawRequest Raw HTTP request string
     * @param socketId TCP socket identifier for sending response
     */
    void handleLegacyRequest(const QString& rawRequest, int socketId);
    
    /**
     * @brief Handle incoming HTTP request (new format)
     */
    void handleRequest(const QString& clientId, const QString& method, 
                       const QJsonObject& params, 
                       std::function<void(const QJsonValue&)> onResponse,
                       std::function<void(int, const QString&)> onError);
    
    // ==================== Blocklist (legacy string format) ====================
    
    /**
     * @brief Update blocked sites list (legacy: semicolon-separated string)
     * @param blockList Semicolon-separated list of blocked sites
     */
    void setBlockListString(const QString& blockList);
    
    // ==================== Node Status ====================
    
    /**
     * @brief Set current node status for GetNodeStatus command
     */
    void setNodeStatus(const QString& status) { m_nodeStatus = status; }
    QString nodeStatus() const { return m_nodeStatus; }
    
    /**
     * @brief Set node mode
     */
    void setNodeMode(const QString& mode) { m_nodeMode = mode; }
    QString nodeMode() const { return m_nodeMode; }
    
public slots:
    /**
     * @brief Accept or reject pending Connect request (legacy API)
     */
    void respondToConnect(bool accept, int socketId);
    
    /**
     * @brief Update node status from service
     */
    void updateNodeStatus(const QVariant& status);
    
    // ==================== iOS Bridge Methods (public for callback access) ====================
    
    /**
     * @brief Initialize iOS WebView bridge
     */
    void initIOSBridge();
    
    /**
     * @brief Handle request from iOS bridge (called from C callback)
     */
    void handleBridgeRequest(const QString& fakeRequest, int bridgeSocketId, int bridgeRequestId);

private slots:
    void onTcpClientRequest(const QString& request, int socketId);
    void onTcpServerError(const QString& errorMessage);
    
private:
    // ==================== Request Parsing ====================
    
    LegacyRequest parseLegacyRequest(const QString& rawRequest, int socketId);
    QJsonObject parseQueryParams(const QString& queryString);
    QString extractOrigin(const QString& rawRequest);
    
    // ==================== Session Management ====================
    
    HttpSession* getOrCreateSession(const QString& clientId);
    void cleanupExpiredSessions();
    QString generateSessionToken();
    bool isValidSessionToken(const QString& token) const;
    
    /**
     * @brief Find existing session by site (peerUrl)
     * @param site Origin/URL of the dApp
     * @return Session pointer or nullptr if not found
     */
    HttpSession* findSessionBySite(const QString& site) const;
    
    // ==================== Session Persistence ====================
    
    QString sessionsFilePath() const;
    void saveSessions();
    void loadSessions();
    
    // ==================== iOS Bridge Internal Methods ====================
    
    /**
     * @brief Send response back through iOS bridge
     */
    void sendBridgeResponse(int bridgeSocketId, const QJsonValue& data, 
                            const QString& status, const QString& errorMsg = QString());
    
    /**
     * @brief Check if socket ID represents a bridge request
     */
    bool isBridgeRequest(int socketId) const;
    
    // ==================== Response Helpers ====================
    
    void sendLegacyResponse(int socketId, const QString& status, 
                            const QJsonValue& data, const QString& errorMsg = QString());
    void sendLegacyError(int socketId, const QString& message);
    void sendLegacySuccess(int socketId, const QJsonValue& data);
    
    // ==================== Command Handlers ====================
    
    void handleConnectCommand(const LegacyRequest& req);
    void handleGetNodeStatusCommand(const LegacyRequest& req);
    void handleMethodCommand(const LegacyRequest& req);
    
    // ==================== Members ====================
    
    DapWebServerController* m_tcpServer = nullptr;
    int m_port = 8045;  // Legacy port for backward compatibility
    bool m_running = false;
    QString m_nodeStatus = "Service Initialization";
    QString m_nodeMode;
    
    // Sessions
    QMap<QString, HttpSession*> m_sessions;  // sessionToken -> session
    QSet<QString> m_validTokens;             // Valid session tokens (like s_id in old code)
    
    // Pending connection proposals
    QMap<QString, ConnectionProposal> m_pendingProposals;
    
    // Blocklist
    QStringList m_blockList;
    mutable QMutex m_blockListMutex;
    
    // Disabled commands
    QSet<QString> m_disabledCommands;
    
    // Pending responses (requestId -> socketId for routing response)
    struct PendingLegacyResponse {
        int socketId;
        QString sessionToken;
    };
    QMap<QString, PendingLegacyResponse> m_pendingResponses;
    
    // Commands that don't require session token
    // All commands require session (except Connect which creates session)
    QStringList m_commandsWithoutId = {};
    
    // iOS Bridge request mapping (bridgeSocketId -> bridgeRequestId)
    QMap<int, int> m_bridgeRequestMap;
};

} // namespace Web3

#endif // HTTP_PROTOCOL_H
