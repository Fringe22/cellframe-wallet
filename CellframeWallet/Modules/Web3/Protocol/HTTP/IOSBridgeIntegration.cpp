/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * iOS WebView Bridge Integration
 * Connects the iOS WKWebView bridge to HttpProtocol
 */

#include "HttpProtocol.h"
#include <QDebug>
#include <QJsonDocument>
#include <QJsonObject>
#include <QUrlQuery>
#include <QCoreApplication>
#include <QThread>

#ifdef Q_OS_IOS
#include "../../../Browser/os/ios/IOSWebViewBridge.h"
#endif

static const char* LOG_TAG = "[IOSBridgeIntegration]";

namespace Web3 {

// Static reference to HttpProtocol for callback
static HttpProtocol* s_httpProtocol = nullptr;

#ifdef Q_OS_IOS

// Pending bridge requests (request ID -> context)
struct BridgeRequestContext {
    int bridgeRequestId;
    QString method;
    QString query;
};
static QMap<int, BridgeRequestContext> s_pendingBridgeRequests;
static QMutex s_bridgeMutex;

// Convert bridge JSON request to legacy URL format
static QString bridgeRequestToLegacyFormat(const QJsonObject& request) {
    QString path = request["path"].toString();
    QString query = request["query"].toString();
    QString method = request["method"].toString();
    
    // Get real page URL from the bridge request
    QString pageOrigin = request["pageOrigin"].toString();
    QString pageUrl = request["pageUrl"].toString();
    
    // Use real origin if available, otherwise fallback
    QString origin = pageOrigin.isEmpty() ? pageUrl : pageOrigin;
    if (origin.isEmpty()) {
        origin = "ios-bridge://unknown";
    }
    
    // Remove leading '?' from query if present
    if (query.startsWith("?")) {
        query = query.mid(1);
    }
    
    // Build fake HTTP request that handleLegacyRequest can parse
    QString fakeHttpRequest = QString("GET /?%1 HTTP/1.1\r\n").arg(query);
    fakeHttpRequest += "Host: localhost:8045\r\n";
    fakeHttpRequest += QString("Origin: %1\r\n").arg(origin);
    fakeHttpRequest += "\r\n";
    
    qDebug() << LOG_TAG << "Bridge request from origin:" << origin;
    
    return fakeHttpRequest;
}

// Bridge callback handler - called from Objective-C
static void bridgeCallbackHandler(const char* requestJson, int requestId) {
    qDebug() << LOG_TAG << "Bridge request received, id:" << requestId;
    
    if (!s_httpProtocol) {
        qWarning() << LOG_TAG << "HttpProtocol not set!";
        // Send error response
        QJsonObject errorResponse;
        errorResponse["id"] = requestId;
        errorResponse["error"] = "HttpProtocol not initialized";
        QByteArray responseJson = QJsonDocument(errorResponse).toJson(QJsonDocument::Compact);
        ios_sendBridgeResponse(requestId, responseJson.constData());
        return;
    }
    
    // Parse JSON request
    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(QByteArray(requestJson), &parseError);
    
    if (parseError.error != QJsonParseError::NoError) {
        qWarning() << LOG_TAG << "JSON parse error:" << parseError.errorString();
        QJsonObject errorResponse;
        errorResponse["id"] = requestId;
        errorResponse["error"] = "Invalid JSON";
        QByteArray responseJson = QJsonDocument(errorResponse).toJson(QJsonDocument::Compact);
        ios_sendBridgeResponse(requestId, responseJson.constData());
        return;
    }
    
    QJsonObject request = doc.object();
    QString query = request["query"].toString();
    
    // Store context for response
    {
        QMutexLocker locker(&s_bridgeMutex);
        BridgeRequestContext ctx;
        ctx.bridgeRequestId = requestId;
        ctx.method = request["method"].toString();
        ctx.query = query;
        s_pendingBridgeRequests[requestId] = ctx;
    }
    
    // Convert to legacy format and process on main thread
    QString fakeRequest = bridgeRequestToLegacyFormat(request);
    
    // Use negative socket ID to identify bridge requests
    // The negative ID will be: -(requestId + 1000000) to avoid collision
    int bridgeSocketId = -(requestId + 1000000);
    
    // Process on main thread since HttpProtocol might not be thread-safe
    QMetaObject::invokeMethod(s_httpProtocol, [=]() {
        qDebug() << LOG_TAG << "Processing bridge request on main thread, id:" << requestId;
        s_httpProtocol->handleBridgeRequest(fakeRequest, bridgeSocketId, requestId);
    }, Qt::QueuedConnection);
}

#endif // Q_OS_IOS

// ==================== HttpProtocol Bridge Methods ====================

void HttpProtocol::initIOSBridge() {
#ifdef Q_OS_IOS
    qInfo() << LOG_TAG << "Initializing iOS WebView bridge...";
    
    s_httpProtocol = this;
    
    // Initialize the bridge
    ios_initWebViewBridge();
    
    // Set callback handler
    ios_setWebViewBridgeCallback(bridgeCallbackHandler);
    
    qInfo() << LOG_TAG << "iOS WebView bridge initialized";
#else
    qDebug() << LOG_TAG << "iOS bridge not available on this platform";
#endif
}

void HttpProtocol::handleBridgeRequest(const QString& fakeRequest, int bridgeSocketId, int bridgeRequestId) {
#ifdef Q_OS_IOS
    qDebug() << LOG_TAG << "Handling bridge request, bridgeId:" << bridgeRequestId;
    
    // Store mapping from socket ID to bridge request ID
    m_bridgeRequestMap[bridgeSocketId] = bridgeRequestId;
    
    // Process as normal legacy request
    // The response will be routed back through sendBridgeResponse
    handleLegacyRequest(fakeRequest, bridgeSocketId);
#else
    Q_UNUSED(fakeRequest)
    Q_UNUSED(bridgeSocketId)
    Q_UNUSED(bridgeRequestId)
#endif
}

void HttpProtocol::sendBridgeResponse(int bridgeSocketId, const QJsonValue& data, 
                                       const QString& status, const QString& errorMsg) {
#ifdef Q_OS_IOS
    // Get bridge request ID from socket ID
    int bridgeRequestId = m_bridgeRequestMap.take(bridgeSocketId);
    
    if (bridgeRequestId == 0) {
        qWarning() << LOG_TAG << "No bridge request found for socket:" << bridgeSocketId;
        return;
    }
    
    qDebug() << LOG_TAG << "Sending bridge response for request:" << bridgeRequestId;
    
    // Build response JSON
    QJsonObject response;
    response["id"] = bridgeRequestId;
    response["status"] = 200;
    response["statusText"] = "OK";
    
    // Build response body in legacy format
    QJsonObject body;
    body["status"] = status;
    if (status == "ok") {
        body["data"] = data;
    } else {
        body["errorMsg"] = errorMsg;
    }
    
    // Headers
    QJsonObject headers;
    headers["Content-Type"] = "application/json; charset=UTF-8";
    headers["Access-Control-Allow-Origin"] = "*";
    response["headers"] = headers;
    
    // Body as JSON string
    response["body"] = QString::fromUtf8(QJsonDocument(body).toJson(QJsonDocument::Compact));
    
    QByteArray responseJson = QJsonDocument(response).toJson(QJsonDocument::Compact);
    ios_sendBridgeResponse(bridgeRequestId, responseJson.constData());
    
    // Clean up pending request
    {
        QMutexLocker locker(&s_bridgeMutex);
        s_pendingBridgeRequests.remove(bridgeRequestId);
    }
#else
    Q_UNUSED(bridgeSocketId)
    Q_UNUSED(data)
    Q_UNUSED(status)
    Q_UNUSED(errorMsg)
#endif
}

bool HttpProtocol::isBridgeRequest(int socketId) const {
    return socketId < -999999; // Bridge socket IDs are < -1000000
}

} // namespace Web3

