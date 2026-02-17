/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "HttpProtocol.h"
#include "DapWebServerController.h"
#include "../Web3ProtocolFactory.h"
#include "ConfigData/ConfigDataManger.h"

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

    REGISTER_WEB3_PROTOCOL(HttpProtocol, "http")

// ==================== Constructors ====================

HttpProtocol::HttpProtocol(const QVariantMap& config, QObject* parent)
    : HttpProtocol(parent)
{
    m_protocolConfig = config;
    
    if (config.contains("port")) {
        m_port = config.value("port").toInt();
    }
    
    if (config.contains("blockList")) {
        setBlockListString(config.value("blockList").toString());
    }
    
    if (config.contains("disabledCommands")) {
        QStringList cmdList = config.value("disabledCommands").toStringList();
        setDisabledCommands(QSet<QString>(cmdList.begin(), cmdList.end()));
    }
    
    qInfo() << LOG_TAG << "Created with config, port:" << m_port;
}

HttpProtocol::HttpProtocol(QObject* parent)
    : IWeb3Protocol(parent)
{
    m_protocolConfig["port"] = m_port;
    
    qInfo() << LOG_TAG << "Created";
}

HttpProtocol::~HttpProtocol() {
    stop();
}

// ==================== IWeb3Protocol Implementation ====================

void HttpProtocol::start() {
    if (m_running) return;
    
    loadSessions();
    
    m_tcpServer = new DapWebServerController();
    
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
    
    for (auto* session : m_sessions) {
        QString id = session->sessionId();
        emit sessionClosed(id, "Server stopped");
        session->deleteLater();
    }
    m_sessions.clear();
    m_validTokens.clear();
    m_pendingProposals.clear();
    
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
    
    if(m_pendingResponses.contains(requestId)) {
        auto pending = m_pendingResponses.take(requestId);
        sendHttpSuccess(pending.socketId, result);
    }
    else
    {
        qWarning() << LOG_TAG << "NO_RESPONSE_ORPHAN sendResponse requestId:" << requestId
                   << "not found in m_pendingResponses (size:" << m_pendingResponses.size() << ")";
    }
}

void HttpProtocol::sendError(const QString& sessionId, const QString& requestId, 
                              int code, const QString& message) {
    Q_UNUSED(sessionId)
    Q_UNUSED(code)
    
    if(m_pendingResponses.contains(requestId)) {
        auto pending = m_pendingResponses.take(requestId);
        sendHttpError(pending.socketId, message);
    }
    else
    {
        qWarning() << LOG_TAG << "NO_RESPONSE_ORPHAN sendError requestId:" << requestId
                   << "code:" << code << "msg:" << message
                   << "not found in m_pendingResponses (size:" << m_pendingResponses.size() << ")";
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

void HttpProtocol::approveProposal(const QString& proposalId, const QVariantMap& params)
{
    if(!m_pendingProposals.contains(proposalId))
    {
        qWarning() << LOG_TAG << "Unknown proposal:" << proposalId;
        return;
    }
    
    ConnectionProposal proposal = m_pendingProposals.take(proposalId);
    
    QString token = generateSessionToken();
    m_validTokens.insert(token);
    
    HttpSession* session = new HttpSession(this, token);
    session->setPeerName(proposal.dappName.isEmpty() ? proposal.site : proposal.dappName);
    session->setPeerUrl(proposal.site);
    
    QStringList wallets = params.value("wallets").toStringList();
    session->setConnectedWallets(wallets);
    
    if(!proposal.pKeyHashCert.isEmpty())
    {
        session->setPKeyHashCert(proposal.pKeyHashCert);
    }
    
    if(!proposal.allowedMethods.isEmpty())
    {
        session->setAllowedMethods(proposal.allowedMethods);
    }
    
    session->setLifetimeDays(proposal.lifetimeDays);
    
    m_sessions[token] = session;
    
    QJsonObject responseData;
    responseData["id"] = token;
    responseData["persistent"] = session->isPersistent();
    if(proposal.lifetimeDays > 0)
    {
        responseData["expiresAt"] = session->expiresAt().toSecsSinceEpoch();
        responseData["lifetimeDays"] = proposal.lifetimeDays;
    }
    sendHttpSuccess(proposal.socketId, responseData);
    
    saveSessions();
    
    emit sessionEstablished(session);
    
    QString sessionType = session->isPersistent() ? "persistent" : "memory-only";
    QString lifetimeStr = proposal.lifetimeDays > 0
        ? QString("%1 days, expires: %2").arg(proposal.lifetimeDays).arg(session->expiresAt().toString(Qt::ISODate))
        : "app lifetime";
    qInfo() << LOG_TAG << "Connection approved for" << proposal.site
            << "type:" << sessionType
            << "wallets:" << wallets.size()
            << "methods:" << proposal.allowedMethods.size()
            << "lifetime:" << lifetimeStr;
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

void HttpProtocol::handleHttpRequest(const QString& rawRequest, int socketId)
{
    HttpRequest req = parseHttpRequest(rawRequest, socketId);
    
    if(req.httpMethod == HttpMethod::Unknown)
    {
        sendHttpError(socketId, "Unsupported HTTP method. Use GET or POST.");
        return;
    }
    
    if(isBlocked(req.origin)) {
        qWarning() << LOG_TAG << "NO_RESPONSE_BLOCKED origin:" << req.origin
                   << "socketId:" << socketId
                   << "(connection aborted without HTTP reply)";
        if(m_tcpServer) {
            m_tcpServer->ignoreIt(socketId);
        }
        return;
    }
    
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
    
    QString httpMethodStr = (req.httpMethod == HttpMethod::GET) ? "GET" : 
                            (req.httpMethod == HttpMethod::POST) ? "POST" : "UNKNOWN";
    qDebug() << LOG_TAG << httpMethodStr << "Request:" << req.method << "from" << req.origin;
    
    if (req.method == "Connect") {
        handleConnectCommand(req);
        return;
    }
    
    if (isCommandDisabled(req.method)) {
        QString message = QString("Command '%1' is not supported").arg(req.method);
        sendHttpError(socketId, message);
        return;
    }
    
    if (!m_commandsWithoutId.contains(req.method)) {
        if (!isValidSessionToken(req.sessionToken)) {
            qWarning() << LOG_TAG << "Invalid session token";
            sendHttpError(socketId, "Incorrect id");
            return;
        }
    }
    
    handleMethodCommand(req);
}

HttpRequest HttpProtocol::parseHttpRequest(const QString& rawRequest, int socketId)
{
    HttpRequest req;
    req.socketId = socketId;
    
    int lineEnd = rawRequest.indexOf("\r\n");
    QString requestLine = (lineEnd > 0) ? rawRequest.left(lineEnd) : rawRequest;
    
    int pathStart = 0;
    if(requestLine.startsWith("GET "))
    {
        req.httpMethod = HttpMethod::GET;
        pathStart = 4;
    }
    else if(requestLine.startsWith("POST "))
    {
        req.httpMethod = HttpMethod::POST;
        pathStart = 5;
    }
    else
    {
        qWarning() << LOG_TAG << "Unsupported HTTP method:" << requestLine.left(10);
        return req;
    }
    
    int pathEnd = requestLine.lastIndexOf(" HTTP");
    if(pathEnd < pathStart)
    {
        qWarning() << LOG_TAG << "Can't parse request line:" << requestLine.left(100);
        return req;
    }
    
    QString pathWithQuery = requestLine.mid(pathStart, pathEnd - pathStart);
    req.origin = extractOrigin(rawRequest);
    
    if(req.httpMethod == HttpMethod::GET)
    {
        int queryStart = pathWithQuery.indexOf('?');
        if(queryStart < 0)
        {
            qWarning() << LOG_TAG << "No query string in GET request";
            return req;
        }
        
        QUrl url("http://localhost" + pathWithQuery);
        QUrlQuery query(url);
        
        req.method       = query.queryItemValue("method", QUrl::FullyDecoded);
        req.sessionToken = query.queryItemValue("id", QUrl::FullyDecoded);
        req.signature    = query.queryItemValue("sign", QUrl::FullyDecoded);
        
        // Build signedData: original query string without "sign" parameter
        QUrlQuery signQuery(query);
        signQuery.removeAllQueryItems("sign");
        req.signedData = signQuery.toString(QUrl::FullyEncoded);
        
        for(const auto& item : query.queryItems(QUrl::FullyDecoded))
        {
            if(item.first != "method" && item.first != "id" && item.first != "sign")
            {
                req.params[item.first] = item.second;
            }
        }
    }
    else if(req.httpMethod == HttpMethod::POST)
    {
        int bodyStart = rawRequest.indexOf("\r\n\r\n");
        if(bodyStart < 0)
        {
            qWarning() << LOG_TAG << "No body in POST request";
            return req;
        }
        bodyStart += 4;
        
        QString body = rawRequest.mid(bodyStart).trimmed();
        if(body.isEmpty())
        {
            qWarning() << LOG_TAG << "Empty body in POST request";
            return req;
        }
        
        QJsonParseError parseError;
        QJsonDocument doc = QJsonDocument::fromJson(body.toUtf8(), &parseError);
        if(parseError.error != QJsonParseError::NoError)
        {
            qWarning() << LOG_TAG << "Invalid JSON in POST body:" << parseError.errorString();
            return req;
        }
        
        if(!doc.isObject())
        {
            qWarning() << LOG_TAG << "POST body must be a JSON object";
            return req;
        }
        
        QJsonObject jsonBody = doc.object();
        
        req.method       = jsonBody.value("method").toString();
        req.sessionToken = jsonBody.value("id").toString();
        req.signature    = jsonBody.value("sign").toString();
        
        // Build signedData: reconstruct query string from JSON body
        // Format: method=X&id=Y&param1=V1&param2=V2... (sorted by key via QMap)
        QMap<QString, QString> sortedParams;
        for(auto it = jsonBody.begin(); it != jsonBody.end(); ++it)
        {
            if(it.key() != "method" && it.key() != "id" && it.key() != "sign")
            {
                sortedParams[it.key()] = it.value().toVariant().toString();
            }
        }
        QUrlQuery signQuery;
        signQuery.addQueryItem("method", req.method);
        signQuery.addQueryItem("id", req.sessionToken);
        for(auto it = sortedParams.begin(); it != sortedParams.end(); ++it)
        {
            signQuery.addQueryItem(it.key(), it.value());
        }
        req.signedData = signQuery.toString(QUrl::FullyEncoded);
        
        for(auto it = jsonBody.begin(); it != jsonBody.end(); ++it)
        {
            if(it.key() != "method" && it.key() != "id" && it.key() != "sign")
            {
                req.params[it.key()] = it.value();
            }
        }
        
        // Fallback: check URL query for method/id (hybrid requests)
        if(req.method.isEmpty() || req.sessionToken.isEmpty())
        {
            int queryStart = pathWithQuery.indexOf('?');
            if(queryStart >= 0)
            {
                QUrl url("http://localhost" + pathWithQuery);
                QUrlQuery query(url);
                
                if(req.method.isEmpty())
                {
                    req.method = query.queryItemValue("method", QUrl::FullyDecoded);
                }
                if(req.sessionToken.isEmpty())
                {
                    req.sessionToken = query.queryItemValue("id", QUrl::FullyDecoded);
                }
            }
        }
    }
    
    // Fallback: if signature not found in body/query, check X-Signature header
    if(req.signature.isEmpty())
    {
        req.signature = extractSignature(rawRequest);
    }
    
    return req;
}

QString HttpProtocol::extractOrigin(const QString& rawRequest)
{
    QRegularExpression regex(R"(Origin: ([a-zA-Z\:\/\-\.0-9]+))");
    QRegularExpressionMatch match = regex.match(rawRequest);
    
    if(match.hasMatch())
    {
        return match.captured(1);
    }
    
    if(m_tcpServer && m_tcpServer->isContainsId(0))
    {
        return "localhost";
    }
    
    return "undefined";
}

QString HttpProtocol::extractSignature(const QString& rawRequest)
{
    QRegularExpression regex(R"(X-Signature:\s*([^\r\n]+))");
    QRegularExpressionMatch match = regex.match(rawRequest);
    return match.hasMatch() ? match.captured(1).trimmed() : QString();
}

// ==================== Command Handlers ====================

void HttpProtocol::handleConnectCommand(const HttpRequest& req)
{
    qDebug() << LOG_TAG << "handleConnectCommand from" << req.origin 
             << "sessions count:" << m_sessions.size()
             << "pending proposals:" << m_pendingProposals.size();
    
    QString proposalId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    
    // Support both "name" (ConnectMethod) and "dappName" (legacy)
    QString dappName = req.params.value("name").toString();
    if (dappName.isEmpty()) {
        dappName = req.params.value("dappName").toString();
    }
    if (dappName.isEmpty()) {
        // Fallback: try to extract domain from origin
        QUrl url(req.origin);
        dappName = url.host().isEmpty() ? req.origin : url.host();
    }
    
    QString dappUrl = req.params.value("url").toString();
    if (dappUrl.isEmpty()) {
        dappUrl = req.origin;
    }
    
    QString dappDescription = req.params.value("description").toString();
    
    QStringList iconsList;
    QString iconsParam = req.params.value("icons").toString();
    if(!iconsParam.isEmpty())
    {
        // Icons can be JSON array or comma-separated string
        if(iconsParam.startsWith("["))
        {
            QJsonDocument iconsDoc = QJsonDocument::fromJson(iconsParam.toUtf8());
            if(iconsDoc.isArray())
            {
                for(const auto& icon : iconsDoc.array())
                {
                    iconsList.append(icon.toString());
                }
            }
        }
        else
        {
            iconsList = iconsParam.split(",", Qt::SkipEmptyParts);
        }
    }
    
    QString pKeyHashCert = req.params.value("pKeyHashCert").toString();
    
    // If pKeyHashCert is provided, check for existing session with this certificate
    if(!pKeyHashCert.isEmpty())
    {
        for(auto it = m_sessions.begin(); it != m_sessions.end(); ++it)
        {
            HttpSession* session = it.value();
            if(session->pKeyHashCert() == pKeyHashCert)
            {
                if(session->isExpired())
                {
                    qInfo() << LOG_TAG << "Found expired session for pKeyHashCert"
                            << pKeyHashCert.left(16) << "... - removing";
                    m_validTokens.remove(it.key());
                    session->deleteLater();
                    m_sessions.erase(it);
                    break;
                }
                
                session->touch();
                
                QJsonObject responseData;
                responseData["id"] = session->sessionId();
                responseData["persistent"] = session->isPersistent();
                if(session->lifetimeDays() > 0)
                {
                    responseData["expiresAt"] = session->expiresAt().toSecsSinceEpoch();
                    responseData["lifetimeDays"] = session->lifetimeDays();
                }
                sendHttpSuccess(req.socketId, responseData);
                
                qInfo() << LOG_TAG << "Reusing existing session for pKeyHashCert"
                        << pKeyHashCert.left(16) << "..."
                        << "token:" << session->sessionId().left(16) << "...";
                return;
            }
        }
    }
    
    QStringList allowedMethods;
    QJsonValue methodsValue = req.params.value("methods");
    if(methodsValue.isArray())
    {
        for(const auto& method : methodsValue.toArray())
        {
            allowedMethods.append(method.toString());
        }
    }
    else if(methodsValue.isString())
    {
        QString methodsParam = methodsValue.toString();
        if(!methodsParam.isEmpty())
        {
            if(methodsParam.startsWith("["))
            {
                QJsonDocument methodsDoc = QJsonDocument::fromJson(methodsParam.toUtf8());
                if(methodsDoc.isArray())
                {
                    for(const auto& method : methodsDoc.array())
                    {
                        allowedMethods.append(method.toString());
                    }
                }
            }
            else
            {
                allowedMethods = methodsParam.split(",", Qt::SkipEmptyParts);
            }
        }
    }
    
    // lifetimeDays: 0 = app lifetime (default), >0 = specific days
    // If pKeyHashCert is empty, force app lifetime regardless of requested value
    int lifetimeDays = 0;
    QJsonValue lifetimeValue = req.params.value("lifetimeDays");
    if(!pKeyHashCert.isEmpty())
    {
        if(lifetimeValue.isDouble())
        {
            int val = lifetimeValue.toInt(0);
            if(val > 0)
            {
                lifetimeDays = val;
            }
        }
        else if(lifetimeValue.isString())
        {
            bool ok = false;
            int parsedDays = lifetimeValue.toString().toInt(&ok);
            if(ok && parsedDays > 0)
            {
                lifetimeDays = parsedDays;
            }
        }
    }
    
    ConnectionProposal proposal;
    proposal.proposalId = proposalId;
    proposal.site = req.origin;
    proposal.dappName = dappName;
    proposal.dappUrl = dappUrl;
    proposal.dappDescription = dappDescription;
    proposal.dappIcons = iconsList;
    proposal.pKeyHashCert = pKeyHashCert;
    proposal.allowedMethods = allowedMethods;
    proposal.lifetimeDays = lifetimeDays;
    proposal.socketId = req.socketId;
    proposal.timestamp = QDateTime::currentDateTime();
    
    m_pendingProposals[proposalId] = proposal;
    
    QVariantMap proposalInfo;
    proposalInfo["id"] = proposalId;
    proposalInfo["proposalId"] = proposalId;
    proposalInfo["peerName"] = dappName;
    proposalInfo["peerUrl"] = dappUrl;
    proposalInfo["peerDescription"] = dappDescription;
    proposalInfo["peerIcon"] = iconsList.isEmpty() ? QString() : iconsList.first();
    proposalInfo["peerIcons"] = iconsList;
    proposalInfo["site"] = req.origin;
    proposalInfo["protocol"] = "http";
    proposalInfo["pKeyHashCert"] = pKeyHashCert;
    proposalInfo["allowedMethods"] = allowedMethods;
    if(lifetimeDays > 0)
    {
        proposalInfo["lifetimeDays"] = lifetimeDays;
    }
    
    emit proposalReceived(proposalInfo);
    
    qInfo() << LOG_TAG << "PENDING_APPROVAL Connect from" << req.origin 
            << "name:" << dappName 
            << "pKeyHashCert:" << (pKeyHashCert.isEmpty() ? "none" : pKeyHashCert.left(16) + "...")
            << "methods:" << allowedMethods.size()
            << "lifetime:" << (lifetimeDays > 0 ? QString("%1 days").arg(lifetimeDays) : "app lifetime")
            << "socketId:" << req.socketId
            << "pendingProposals:" << m_pendingProposals.size()
            << "(NO response until user approves/rejects)";
}

void HttpProtocol::handleMethodCommand(const HttpRequest& req)
{
    HttpSession* session = m_sessions.value(req.sessionToken, nullptr);
    if(!session)
    {
        if(m_commandsWithoutId.contains(req.method))
        {
            session = qobject_cast<HttpSession*>(anonymousSession());
        }
        else
        {
            session = getOrCreateSession(req.sessionToken);
        }
    }
    
    if(session && session->isExpired())
    {
        qWarning() << LOG_TAG << "Session expired for token" << req.sessionToken.left(16) << "...";
        m_sessions.remove(req.sessionToken);
        m_validTokens.remove(req.sessionToken);
        session->deleteLater();
        
        sendHttpError(req.socketId, "Session expired. Please reconnect.");
        return;
    }
    
    QString requestId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    m_pendingResponses[requestId] = {req.socketId, req.sessionToken};
    
    QJsonObject params = req.params;
    params["nodeMode"] = m_nodeMode;
    
    if(!req.signature.isEmpty())
    {
        params["_signature"]  = req.signature;
        params["_signedData"] = req.signedData;
    }
    
    emit requestReceived(session, requestId, req.method, params);
}

// ==================== Response Helpers ====================

void HttpProtocol::sendHttpResponse(int socketId, const QString& status, 
                                       const QJsonValue& data, const QString& errorMsg) {
    if (isBridgeRequest(socketId)) {
        qDebug() << LOG_TAG << "Routing response through iOS bridge, socketId:" << socketId;
        sendBridgeResponse(socketId, data, status, errorMsg);
        return;
    }
    
    if(!m_tcpServer) {
        qWarning() << LOG_TAG << "NO_RESPONSE_NO_SERVER socketId:" << socketId
                   << "status:" << status
                   << "(m_tcpServer is null, likely shutdown)";
        return;
    }
    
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
    Q_UNUSED(onResponse)
    Q_UNUSED(onError)

    bool isNewSession = !m_sessions.contains(clientId);
    HttpSession* session = getOrCreateSession(clientId);
    
    if(isNewSession) {
        qInfo() << LOG_TAG << "New HTTP session:" << clientId.left(16);
        emit sessionEstablished(session);
    }
    
    QString requestId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    
    // BUG: requestId is NOT added to m_pendingResponses, so sendResponse/sendError will
    // silently drop the response. Also onResponse/onError callbacks are ignored.
    qWarning() << LOG_TAG << "NO_RESPONSE_BUG handleRequest called for method:" << method
               << "requestId:" << requestId
               << "(requestId not registered in m_pendingResponses - response will be lost)";
    
    emit requestReceived(session, requestId, method, params);
}

// ==================== Session Persistence ====================

void HttpProtocol::saveSessions()
{
    QJsonArray sessionsArray;
    QJsonArray tokensArray;
    int memoryOnlyCount = 0;
    
    for(auto* session : m_sessions)
    {
        if(session->isExpired())
        {
            continue;
        }
        
        if(session->isPersistent())
        {
            sessionsArray.append(session->toJson());
            tokensArray.append(session->sessionId());
        }
        else
        {
            memoryOnlyCount++;
        }
    }
    
    ConfigDataManger configMgr;
    auto* settings = configMgr.getSettings();
    settings->setValue("web3/http_sessions", QJsonDocument(sessionsArray).toJson(QJsonDocument::Compact));
    settings->setValue("web3/http_tokens", QJsonDocument(tokensArray).toJson(QJsonDocument::Compact));
    
    qDebug() << LOG_TAG << "Saved" << sessionsArray.size() << "persistent sessions," 
             << memoryOnlyCount << "memory-only sessions (not saved)";
}

void HttpProtocol::loadSessions()
{
    ConfigDataManger configMgr;
    auto* settings = configMgr.getSettings();
    
    QByteArray tokensData = settings->value("web3/http_tokens").toByteArray();
    if(!tokensData.isEmpty())
    {
        QJsonArray tokensArray = QJsonDocument::fromJson(tokensData).array();
        for(const auto& tokenVal : tokensArray)
        {
            m_validTokens.insert(tokenVal.toString());
        }
    }
    
    QByteArray sessionsData = settings->value("web3/http_sessions").toByteArray();
    if(sessionsData.isEmpty())
    {
        qDebug() << LOG_TAG << "No saved sessions";
        return;
    }
    
    QJsonArray sessionsArray = QJsonDocument::fromJson(sessionsData).array();
    int loadedCount = 0;
    int expiredCount = 0;
    
    for(const auto& sessionVal : sessionsArray)
    {
        HttpSession* session = HttpSession::createFromJson(this, sessionVal.toObject());
        if(session)
        {
            if(session->isExpired())
            {
                m_validTokens.remove(session->sessionId());
                delete session;
                expiredCount++;
            }
            else
            {
                m_sessions[session->sessionId()] = session;
                loadedCount++;
                
                emit sessionEstablished(session);
            }
        }
    }
    
    qInfo() << LOG_TAG << "Loaded" << loadedCount << "persistent sessions," << expiredCount << "expired";
    
    if(expiredCount > 0)
    {
        saveSessions();
    }
}

} // namespace Web3
