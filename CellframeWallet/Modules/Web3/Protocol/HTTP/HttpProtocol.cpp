/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "HttpProtocol.h"
#include "DapWebServerController.h"
#include "../Web3ProtocolFactory.h"

#include <QUuid>
#include <QDebug>
#include <QUrl>
#include <QUrlQuery>
#include <QRegularExpression>
#include <QJsonDocument>
#include <QJsonArray>
#include <QAbstractSocket>
#include <QRandomGenerator>
#include <QStandardPaths>
#include <QDir>
#include <QFile>
#include <dap_hash.h>

static const char* LOG_TAG = "[HttpProtocol]";

namespace Web3 {

// Register protocol in factory
REGISTER_WEB3_PROTOCOL(HttpProtocol, "http")

// ==================== Constructors ====================

HttpProtocol::HttpProtocol(const QVariantMap& config, QObject* parent)
    : HttpProtocol(parent)
{
    // Store config for later access
    m_protocolConfig = config;
    
    // Apply port from config
    if (config.contains("port")) {
        m_port = config.value("port").toInt();
    }
    
    // Apply blocklist if present
    if (config.contains("blockList")) {
        setBlockListString(config.value("blockList").toString());
    }
    
    // Apply disabled commands if present
    if (config.contains("disabledCommands")) {
        QStringList cmdList = config.value("disabledCommands").toStringList();
        setDisabledCommands(QSet<QString>(cmdList.begin(), cmdList.end()));
    }
    
    qInfo() << LOG_TAG << "Created with config, port:" << m_port;
}

HttpProtocol::HttpProtocol(QObject* parent)
    : IWeb3Protocol(parent)
{
    // Store default config
    m_protocolConfig["port"] = m_port;
    
    qInfo() << LOG_TAG << "Created";
}

HttpProtocol::~HttpProtocol() {
    stop();
}

// ==================== IWeb3Protocol Implementation ====================

void HttpProtocol::start() {
    if (m_running) return;
    
    // Load persisted sessions first
    loadSessions();
    
    // Create TCP server
    m_tcpServer = new DapWebServerController();
    
    // Connect signals
    connect(m_tcpServer, &DapWebServerController::rcvClientRequest,
            this, &HttpProtocol::onTcpClientRequest);
    connect(m_tcpServer, &DapWebServerController::web3ServerStartError,
            this, &HttpProtocol::onTcpServerError);
    
    m_running = m_tcpServer->serverStatus;
    
    if (m_running) {
        emit statusChanged();
        qInfo() << LOG_TAG << "Started on port" << m_port;
        
        // Initialize iOS WebView bridge
        initIOSBridge();
    }
}

void HttpProtocol::stop() {
    if (!m_running) return;
    
    // Disconnect all sessions
    for (auto* session : m_sessions) {
        QString id = session->sessionId();
        emit sessionClosed(id, "Server stopped");
        session->deleteLater();
    }
    m_sessions.clear();
    m_validTokens.clear();
    m_pendingProposals.clear();
    
    // Stop TCP server
    if (m_tcpServer) {
        m_tcpServer->deleteLater();
        m_tcpServer = nullptr;
    }
    
    m_running = false;
    emit statusChanged();
    
    qInfo() << LOG_TAG << "Stopped";
}

void HttpProtocol::sendResponse(const QString& sessionId, const QString& requestId, 
                                 const QJsonValue& result) {
    Q_UNUSED(sessionId)
    
    if (m_pendingResponses.contains(requestId)) {
        auto pending = m_pendingResponses.take(requestId);
        sendHttpSuccess(pending.socketId, result);
    }
}

void HttpProtocol::sendError(const QString& sessionId, const QString& requestId, 
                              int code, const QString& message) {
    Q_UNUSED(sessionId)
    Q_UNUSED(code)
    
    if (m_pendingResponses.contains(requestId)) {
        auto pending = m_pendingResponses.take(requestId);
        sendHttpError(pending.socketId, message);
    }
}

QList<IWeb3Session*> HttpProtocol::activeSessions() const {
    QList<IWeb3Session*> list;
    for (auto* session : m_sessions) {
        if (session->isActive()) {
            list.append(session);
        }
    }
    return list;
}

IWeb3Session* HttpProtocol::findSession(const QString& sessionId) const {
    return m_sessions.value(sessionId, nullptr);
}

void HttpProtocol::disconnectSession(const QString& sessionId) {
    if (m_sessions.contains(sessionId)) {
        HttpSession* session = m_sessions.take(sessionId);
        m_validTokens.remove(sessionId);
        
        // Save sessions after removal
        saveSessions();
        
        emit sessionClosed(sessionId, "Disconnected");
        session->deleteLater();
    }
}

IWeb3Session* HttpProtocol::anonymousSession() {
    if (!m_anonymousSession) {
        m_anonymousSession = new HttpSession(this, "anonymous");
        m_anonymousSession->setPeerName("Anonymous HTTP Client");
    }
    return m_anonymousSession;
}

QVariantList HttpProtocol::pendingProposals() const {
    QVariantList list;
    for (const auto& proposal : m_pendingProposals) {
        QVariantMap info;
        info["id"] = proposal.proposalId;
        info["proposalId"] = proposal.proposalId;
        info["peerName"] = proposal.dappName;
        info["peerUrl"] = proposal.dappUrl;
        info["peerDescription"] = proposal.dappDescription;
        info["peerIcon"] = proposal.dappIcons.isEmpty() ? QString() : proposal.dappIcons.first();
        info["peerIcons"] = proposal.dappIcons;
        info["site"] = proposal.site;
        info["protocol"] = "http";
        info["timestamp"] = proposal.timestamp.toString(Qt::ISODate);
        list.append(info);
    }
    return list;
}

void HttpProtocol::approveProposal(const QString& proposalId, const QVariantMap& params) {
    if (!m_pendingProposals.contains(proposalId)) {
        qWarning() << LOG_TAG << "Unknown proposal:" << proposalId;
        return;
    }
    
    ConnectionProposal proposal = m_pendingProposals.take(proposalId);
    
    // Check if session already exists for this site (double-check after handleConnectCommand)
    HttpSession* existingSession = findSessionBySite(proposal.site);
    if (existingSession) {
        QString existingToken = existingSession->sessionId();
        
        // Refresh session
        existingSession->touch();
        
        // Update wallets if provided
        QStringList wallets = params.value("wallets").toStringList();
        if (!wallets.isEmpty()) {
            existingSession->setConnectedWallets(wallets);
        }
        
        saveSessions();
        
        // Return existing token
        QJsonObject responseData;
        responseData["id"] = existingToken;
        sendHttpSuccess(proposal.socketId, responseData);
        
        qInfo() << LOG_TAG << "Reused existing session for" << proposal.site;
        return;
    }
    
    // Generate session token
    QString token = generateSessionToken();
    m_validTokens.insert(token);
    
    // Create session
    HttpSession* session = new HttpSession(this, token);
    session->setPeerName(proposal.dappName.isEmpty() ? proposal.site : proposal.dappName);
    session->setPeerUrl(proposal.site);
    
    // Store connected wallets (unified with WalletConnect)
    QStringList wallets = params.value("wallets").toStringList();
    session->setConnectedWallets(wallets);
    
    m_sessions[token] = session;
    
    // Send success response with token
    QJsonObject responseData;
    responseData["id"] = token;
    sendHttpSuccess(proposal.socketId, responseData);
    
    // Save sessions to persist across restarts
    saveSessions();
    
    emit sessionEstablished(session);
    
    qInfo() << LOG_TAG << "Connection approved for" << proposal.site 
            << "with" << wallets.size() << "wallets";
}

void HttpProtocol::rejectProposal(const QString& proposalId, const QString& reason) {
    if (!m_pendingProposals.contains(proposalId)) {
        qWarning() << LOG_TAG << "Unknown proposal:" << proposalId;
        return;
    }
    
    ConnectionProposal proposal = m_pendingProposals.take(proposalId);
    sendHttpError(proposal.socketId, reason.isEmpty() ? "Connection denied" : reason);
    
    qInfo() << LOG_TAG << "Connection rejected for" << proposal.site;
}

// ==================== TCP Server Slots ====================

void HttpProtocol::onTcpClientRequest(const QString& request, int socketId) {
    handleHttpRequest(request, socketId);
}

void HttpProtocol::onTcpServerError(const QString& errorMessage) {
    qWarning() << LOG_TAG << "Server error:" << errorMessage;
    emit serverStartError(errorMessage);
    emit error(errorMessage);
}

// ==================== Legacy Request Handling ====================

void HttpProtocol::handleHttpRequest(const QString& rawRequest, int socketId) {
    HttpRequest req = parseHttpRequest(rawRequest, socketId);
    
    // Check blocklist first
    if (isBlocked(req.origin)) {
        qDebug() << LOG_TAG << "Request from" << req.origin << "was blocked";
        if (m_tcpServer) {
            m_tcpServer->ignoreIt(socketId);
        }
        return;
    }
    
    // Empty request - just respond OK
    if (req.method.isEmpty()) {
        QStringList lines = rawRequest.split("\n", Qt::SkipEmptyParts);
        QString firstLine = lines.isEmpty() ? "" : lines.first();
        
        // Check if this is an empty query
        if (rawRequest.contains("/?") && rawRequest.split("/?").length() > 1) {
            QString urlPart = rawRequest.split("/?")[1].split(" HTTP")[0];
            QUrlQuery query(urlPart);
            if (query.isEmpty()) {
                sendHttpSuccess(socketId, "Empty request. That is all right. I am here.");
                return;
            }
        }
        
        qWarning() << LOG_TAG << "Method not specified:" << firstLine;
        sendHttpError(socketId, "You must specify the method");
        return;
    }
    
    // Log request
    qDebug() << LOG_TAG << "Request:" << req.method << "from" << req.origin;
    
    // Handle Connect command (creates session)
    if (req.method == "Connect") {
        handleConnectCommand(req);
        return;
    }
    
    // Check if command is disabled
    if (isCommandDisabled(req.method)) {
        QString message = QString("Command '%1' is not supported").arg(req.method);
        sendHttpError(socketId, message);
        return;
    }
    
    // Validate session token (except for commands that don't need it)
    if (!m_commandsWithoutId.contains(req.method)) {
        if (!isValidSessionToken(req.sessionToken)) {
            qWarning() << LOG_TAG << "Invalid session token";
            sendHttpError(socketId, "Incorrect id");
            return;
        }
    }
    
    // Route to Web3 dispatcher
    handleMethodCommand(req);
}

HttpRequest HttpProtocol::parseHttpRequest(const QString& rawRequest, int socketId) {
    HttpRequest req;
    req.socketId = socketId;
    
    // Split by CRLF to get request line (first line) separate from headers
    // This is the proper way to parse HTTP - headers come after \r\n
    int lineEnd = rawRequest.indexOf("\r\n");
    QString requestLine = (lineEnd > 0) ? rawRequest.left(lineEnd) : rawRequest;
    
    // Check HTTP method - only GET supported
    // Request line format: "GET /path?query HTTP/1.1"
    if (!requestLine.startsWith("GET ")) {
        qWarning() << LOG_TAG << "Unsupported HTTP method";
        return req;
    }
    
    // Find the path+query portion between "GET " and " HTTP"
    int pathStart = 4;  // Length of "GET "
    int pathEnd = requestLine.lastIndexOf(" HTTP");
    if (pathEnd < pathStart) {
        qWarning() << LOG_TAG << "Can't parse request line:" << requestLine.left(100);
        return req;
    }
    
    QString pathWithQuery = requestLine.mid(pathStart, pathEnd - pathStart);
    
    // Check for query string
    int queryStart = pathWithQuery.indexOf('?');
    if (queryStart < 0) {
        qWarning() << LOG_TAG << "No query string in request";
        return req;
    }
    
    // Parse using QUrl for proper URL decoding
    // Prepend scheme+host so QUrl parses it correctly
    QUrl url("http://localhost" + pathWithQuery);
    QUrlQuery query(url);
    
    req.method = query.queryItemValue("method", QUrl::FullyDecoded);
    req.sessionToken = query.queryItemValue("id", QUrl::FullyDecoded);
    req.origin = extractOrigin(rawRequest);
    
    // Convert remaining params to JSON with proper URL decoding
    for (const auto& item : query.queryItems(QUrl::FullyDecoded)) {
        if (item.first != "method" && item.first != "id") {
            req.params[item.first] = item.second;
        }
    }
    
    return req;
}

QString HttpProtocol::extractOrigin(const QString& rawRequest) {
    QRegularExpression regex(R"(Origin: ([a-zA-Z\:\/\-\.0-9]+))");
    QRegularExpressionMatch match = regex.match(rawRequest);
    
    if (match.hasMatch()) {
        return match.captured(1);
    }
    
    // Check if localhost
    if (m_tcpServer && m_tcpServer->isContainsId(0)) {
        // Can't determine, assume localhost for local requests
        return "localhost";
    }
    
    return "undefined";
}

// ==================== Command Handlers ====================

void HttpProtocol::handleConnectCommand(const HttpRequest& req) {
    qDebug() << LOG_TAG << "handleConnectCommand from" << req.origin 
             << "sessions count:" << m_sessions.size()
             << "pending proposals:" << m_pendingProposals.size();
    
    // Check if session already exists for this site
    // If so, just return existing token (auto-reconnect)
    HttpSession* existingSession = findSessionBySite(req.origin);
    if (existingSession) {
        QString existingToken = existingSession->sessionId();
        
        qInfo() << LOG_TAG << "Found existing session for" << req.origin 
                << "token:" << existingToken.left(16) << "..."
                << "isActive:" << existingSession->isActive()
                << "isExpired:" << existingSession->isExpired();
        
        // Refresh session expiry (touch)
        existingSession->touch();
        saveSessions();
        
        // Return existing token
        QJsonObject responseData;
        responseData["id"] = existingToken;
        sendHttpSuccess(req.socketId, responseData);
        
        qInfo() << LOG_TAG << "Reconnected to existing session for" << req.origin;
        return;
    }
    
    // Also check if there's already a pending proposal for this site
    for (auto it = m_pendingProposals.begin(); it != m_pendingProposals.end(); ++it) {
        if (it->site == req.origin) {
            // Update existing proposal with new socketId (new connection attempt)
            it->socketId = req.socketId;
            it->timestamp = QDateTime::currentDateTime();
            
            qInfo() << LOG_TAG << "Updated pending proposal for" << req.origin;
            return;  // Don't emit proposalReceived again - UI already has it
        }
    }
    
    qDebug() << LOG_TAG << "No existing session or proposal found, creating new proposal";
    
    // Create new proposal
    QString proposalId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    
    // Extract dApp metadata from request params
    // Support both "name" (ConnectMethod standard) and "dappName" (legacy)
    QString dappName = req.params.value("name").toString();
    if (dappName.isEmpty()) {
        dappName = req.params.value("dappName").toString();
    }
    if (dappName.isEmpty()) {
        // Fallback: try to extract domain from origin
        QUrl url(req.origin);
        dappName = url.host().isEmpty() ? req.origin : url.host();
    }
    
    // Extract URL from params or use origin
    QString dappUrl = req.params.value("url").toString();
    if (dappUrl.isEmpty()) {
        dappUrl = req.origin;
    }
    
    // Extract description
    QString dappDescription = req.params.value("description").toString();
    
    // Extract icons array
    QStringList iconsList;
    QString iconsParam = req.params.value("icons").toString();
    if (!iconsParam.isEmpty()) {
        // Icons can be JSON array or comma-separated string
        if (iconsParam.startsWith("[")) {
            QJsonDocument iconsDoc = QJsonDocument::fromJson(iconsParam.toUtf8());
            if (iconsDoc.isArray()) {
                for (const auto& icon : iconsDoc.array()) {
                    iconsList.append(icon.toString());
                }
            }
        } else {
            iconsList = iconsParam.split(",", Qt::SkipEmptyParts);
        }
    }
    
    ConnectionProposal proposal;
    proposal.proposalId = proposalId;
    proposal.site = req.origin;
    proposal.dappName = dappName;
    proposal.dappUrl = dappUrl;
    proposal.dappDescription = dappDescription;
    proposal.dappIcons = iconsList;
    proposal.socketId = req.socketId;
    proposal.timestamp = QDateTime::currentDateTime();
    
    m_pendingProposals[proposalId] = proposal;
    
    // Notify UI - use same format as WalletConnect for unified handling
    QVariantMap proposalInfo;
    proposalInfo["id"] = proposalId;           // Use "id" like WC for unified handling
    proposalInfo["proposalId"] = proposalId;   // Keep for backward compat
    proposalInfo["peerName"] = dappName;
    proposalInfo["peerUrl"] = dappUrl;
    proposalInfo["peerDescription"] = dappDescription;
    proposalInfo["peerIcon"] = iconsList.isEmpty() ? QString() : iconsList.first();
    proposalInfo["peerIcons"] = iconsList;
    proposalInfo["site"] = req.origin;
    proposalInfo["protocol"] = "http";
    
    emit proposalReceived(proposalInfo);
    
    qInfo() << LOG_TAG << "Connect request from" << req.origin << "name:" << dappName << "url:" << dappUrl;
}


void HttpProtocol::handleMethodCommand(const HttpRequest& req) {
    // Find or create session for this token
    HttpSession* session = m_sessions.value(req.sessionToken, nullptr);
    if (!session) {
        if (m_commandsWithoutId.contains(req.method)) {
            // For commands without session, use anonymous session
            session = qobject_cast<HttpSession*>(anonymousSession());
        } else {
            // Create temporary session for commands that require ID
            session = getOrCreateSession(req.sessionToken);
        }
    }
    
    // Generate request ID
    QString requestId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    
    // Store pending response info
    m_pendingResponses[requestId] = {req.socketId, req.sessionToken};
    
    // Add node configuration to params
    QJsonObject params = req.params;
    params["nodeMode"] = m_nodeMode;
    
    // Emit request for processing by dispatcher
    emit requestReceived(session, requestId, req.method, params);
}

// ==================== Response Helpers ====================

void HttpProtocol::sendHttpResponse(int socketId, const QString& status, 
                                       const QJsonValue& data, const QString& errorMsg) {
    // Check if this is an iOS bridge request
    if (isBridgeRequest(socketId)) {
        qDebug() << LOG_TAG << "Routing response through iOS bridge, socketId:" << socketId;
        sendBridgeResponse(socketId, data, status, errorMsg);
        return;
    }
    
    if (!m_tcpServer) return;
    
    QJsonObject response;
    response["status"] = status;
    
    if (!errorMsg.isEmpty()) {
        response["errorMsg"] = errorMsg;
    }
    
    if (data.isString()) {
        response["data"] = data.toString();
    } else if (data.isArray()) {
        response["data"] = data.toArray();
    } else if (data.isObject()) {
        response["data"] = data.toObject();
    } else if (!data.isNull()) {
        response["data"] = data;
    }
    
    QJsonDocument doc(response);
    m_tcpServer->sendResponce(doc.toJson(), socketId);
}

void HttpProtocol::sendHttpError(int socketId, const QString& message) {
    sendHttpResponse(socketId, "bad", QJsonValue(), message);
}

void HttpProtocol::sendHttpSuccess(int socketId, const QJsonValue& data) {
    sendHttpResponse(socketId, "ok", data);
}

// ==================== Session Management ====================

HttpSession* HttpProtocol::getOrCreateSession(const QString& clientId) {
    if (!m_sessions.contains(clientId)) {
        HttpSession* session = new HttpSession(this, clientId);
        m_sessions[clientId] = session;
    }
    return m_sessions[clientId];
}

QString HttpProtocol::generateSessionToken() {
    // Generate token using hash (same algorithm as old code)
    QString randomStr;
    const QString chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789";
    
    for (int i = 0; i < 8; ++i) {
        int index = QRandomGenerator::global()->bounded(0, chars.length());
        randomStr.append(chars.at(index));
    }
    
    dap_chain_hash_fast_t hash;
    dap_hash_fast(randomStr.constData(), randomStr.size(), &hash);
    char* hashStr = dap_chain_hash_fast_to_str_new(&hash);
    QString result = QString::fromLatin1(hashStr);
    DAP_DEL_Z(hashStr);
    
    return result;
}

bool HttpProtocol::isValidSessionToken(const QString& token) const {
    return m_validTokens.contains(token) || m_commandsWithoutId.contains(token);
}

HttpSession* HttpProtocol::findSessionBySite(const QString& site) const {
    for (auto* session : m_sessions) {
        // Match by peerUrl (site/origin)
        if (session->peerUrl() == site && session->isActive()) {
            return session;
        }
    }
    return nullptr;
}

void HttpProtocol::cleanupExpiredSessions() {
    QStringList toRemove;
    for (auto it = m_sessions.begin(); it != m_sessions.end(); ++it) {
        if (it.value()->isExpired()) {
            toRemove.append(it.key());
        }
    }
    
    if (!toRemove.isEmpty()) {
        for (const QString& id : toRemove) {
            if (m_sessions.contains(id)) {
                HttpSession* session = m_sessions.take(id);
                m_validTokens.remove(id);
                emit sessionClosed(id, "Session expired");
                session->deleteLater();
            }
        }
        
        // Save after cleanup
        saveSessions();
        
        qInfo() << LOG_TAG << "Cleaned up" << toRemove.size() << "expired sessions";
    }
}

// ==================== Blocklist ====================

void HttpProtocol::setBlockList(const QStringList& sites) {
    QMutexLocker locker(&m_blockListMutex);
    m_blockList = sites;
}

void HttpProtocol::setBlockListString(const QString& blockList) {
    QMutexLocker locker(&m_blockListMutex);
    m_blockList = blockList.split(";", Qt::SkipEmptyParts);
}

bool HttpProtocol::isBlocked(const QString& site) const {
    QMutexLocker locker(&m_blockListMutex);
    return m_blockList.contains(site);
}

// ==================== Command Filter ====================

void HttpProtocol::setDisabledCommands(const QSet<QString>& commands) {
    m_disabledCommands = commands;
}

bool HttpProtocol::isCommandDisabled(const QString& command) const {
    return m_disabledCommands.contains(command);
}

// ==================== Public Slots ====================

void HttpProtocol::respondToConnect(bool accept, int socketId) {
    // Find proposal by socketId
    QString proposalId;
    for (auto it = m_pendingProposals.begin(); it != m_pendingProposals.end(); ++it) {
        if (it->socketId == socketId) {
            proposalId = it.key();
            break;
        }
    }
    
    if (proposalId.isEmpty()) {
        qWarning() << LOG_TAG << "No pending proposal for socket" << socketId;
        return;
    }
    
    if (accept) {
        approveProposal(proposalId, {});
    } else {
        rejectProposal(proposalId, "Connection denied");
    }
}


// ==================== New Format Handler ====================

void HttpProtocol::handleRequest(const QString& clientId, const QString& method, 
                                  const QJsonObject& params,
                                  std::function<void(const QJsonValue&)> onResponse,
                                  std::function<void(int, const QString&)> onError) {
    bool isNewSession = !m_sessions.contains(clientId);
    HttpSession* session = getOrCreateSession(clientId);
    
    // Notify about new session
    if (isNewSession) {
        qInfo() << LOG_TAG << "New HTTP session:" << clientId.left(16);
        emit sessionEstablished(session);
    }
    
    QString requestId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    
    // For new format, we need to store callbacks differently
    // This is a simplified version - full implementation would need 
    // separate callback storage
    
    // Emit request for processing
    emit requestReceived(session, requestId, method, params);
}

// ==================== Session Persistence ====================

QString HttpProtocol::sessionsFilePath() const {
    QString path = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(path);
    return path + "/http_sessions.json";
}

void HttpProtocol::saveSessions() {
    QJsonArray sessionsArray;
    
    for (auto* session : m_sessions) {
        if (!session->isExpired()) {
            sessionsArray.append(session->toJson());
        }
    }
    
    // Also save valid tokens
    QJsonArray tokensArray;
    for (const QString& token : m_validTokens) {
        tokensArray.append(token);
    }
    
    QJsonObject root;
    root["sessions"] = sessionsArray;
    root["validTokens"] = tokensArray;
    root["savedAt"] = QDateTime::currentDateTime().toSecsSinceEpoch();
    
    QFile file(sessionsFilePath());
    if (file.open(QIODevice::WriteOnly)) {
        file.write(QJsonDocument(root).toJson());
        file.close();
        qDebug() << LOG_TAG << "Saved" << sessionsArray.size() << "sessions";
    } else {
        qWarning() << LOG_TAG << "Failed to save sessions:" << file.errorString();
    }
}

void HttpProtocol::loadSessions() {
    QFile file(sessionsFilePath());
    if (!file.exists()) {
        qDebug() << LOG_TAG << "No saved sessions file";
        return;
    }
    
    if (!file.open(QIODevice::ReadOnly)) {
        qWarning() << LOG_TAG << "Failed to open sessions file:" << file.errorString();
        return;
    }
    
    QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    file.close();
    
    if (!doc.isObject()) {
        qWarning() << LOG_TAG << "Invalid sessions file format";
        return;
    }
    
    QJsonObject root = doc.object();
    
    // Load valid tokens
    QJsonArray tokensArray = root["validTokens"].toArray();
    for (const auto& tokenVal : tokensArray) {
        m_validTokens.insert(tokenVal.toString());
    }
    
    // Load sessions
    QJsonArray sessionsArray = root["sessions"].toArray();
    int loadedCount = 0;
    int expiredCount = 0;
    
    for (const auto& sessionVal : sessionsArray) {
        HttpSession* session = HttpSession::createFromJson(this, sessionVal.toObject());
        if (session) {
            if (session->isExpired()) {
                m_validTokens.remove(session->sessionId());
                delete session;
                expiredCount++;
            } else {
                m_sessions[session->sessionId()] = session;
                loadedCount++;
                
                // Notify about restored session
                emit sessionEstablished(session);
            }
        }
    }
    
    qInfo() << LOG_TAG << "Loaded" << loadedCount << "sessions," << expiredCount << "expired";
    
    // Save to remove expired sessions from file
    if (expiredCount > 0) {
        saveSessions();
    }
}

} // namespace Web3
