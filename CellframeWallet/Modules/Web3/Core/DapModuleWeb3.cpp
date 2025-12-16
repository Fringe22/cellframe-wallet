/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "DapModuleWeb3.h"
#include "../Protocol/WalletConnect/WcProtocol.h"
#include "../Protocol/HTTP/HttpProtocol.h"
#include "../Methods/Web3Method.h"
#include "../../DapModulesController.h"
#include "DataManager/DapDataManager.h"
#include "DataManager/WalletsManager/DapWalletsManager.h"
#include "DapQrDecoder.h"
#include "DapNativeQrScanner.h"

#include <QJsonDocument>
#include <QGuiApplication>
#include <QUrl>
#include <QImage>

#ifdef CAMERA_SCANNER_ENABLED
#include <QPermissions>
#endif

#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QCoreApplication>
#endif

#ifdef Q_OS_IOS
extern "C" void initIOSWalletConnectUrlHandler();
#endif

static const char* LOG_TAG = "[Web3]";

#ifndef WC_PROJECT_ID
#define WC_PROJECT_ID "e78dd2a157a84183ab788e65b473193c"
#endif

namespace Web3 {

// Static instance for platform callbacks
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
static DapModuleWeb3* s_instance = nullptr;
#endif

DapModuleWeb3::DapModuleWeb3(DapModulesController* parent)
    : DapAbstractModule(parent)
    , m_modulesController(parent)
    , m_wcProjectId(WC_PROJECT_ID)
{
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    s_instance = this;
#endif
    
    // Create dispatcher
    m_dispatcher = new Web3Dispatcher(this);
    connect(m_dispatcher, &Web3Dispatcher::approvalRequired,
            this, &DapModuleWeb3::onApprovalRequired);
    
    // Create QR camera scanner for real-time QR detection (mobile only)
    m_qrScanner = new DapQrCameraScanner(this);
    
    // Initialize protocols
    initializeProtocols();
    
    qInfo() << LOG_TAG << "Module created";
    
    // Auto-initialize WalletConnect
    QTimer::singleShot(1000, this, [this]() {
        if (!m_wcInitialized) {
            wcInitialize();
#ifdef Q_OS_ANDROID
            notifyAndroidQtReady();
#endif
#ifdef Q_OS_IOS
            initIOSWalletConnectUrlHandler();
#endif
        }
    });
    
#ifdef Q_OS_ANDROID
    connect(qApp, &QGuiApplication::applicationStateChanged,
            this, &DapModuleWeb3::handleApplicationStateChange);
    
    m_backgroundKeepAliveTimer = new QTimer(this);
    m_backgroundKeepAliveTimer->setInterval(100);
    connect(m_backgroundKeepAliveTimer, &QTimer::timeout, []() {
        QCoreApplication::processEvents(QEventLoop::AllEvents, 10);
    });
#endif
}

DapModuleWeb3::~DapModuleWeb3() {
    for (auto* protocol : m_protocols) {
        protocol->stop();
    }
}

// ==================== Protocol Initialization ====================

void DapModuleWeb3::initializeProtocols() {
    // Set DataManager for Web3 methods
    if (s_serviceCtrl && s_serviceCtrl->getDataManager()) {
        Web3Method::setDataManager(s_serviceCtrl->getDataManager());
    }
    
    // Create WalletConnect protocol
    m_wcProtocol = new WcProtocol(m_wcProjectId, this);
    m_wcProtocol->setAvailableNetworks(getAvailableNetworks());
    m_wcProtocol->setAddressGetter([this](const QString& wallet, const QString& network) {
        return getWalletAddress(wallet, network);
    });
    connectProtocolSignals(m_wcProtocol);
    m_protocols.append(m_wcProtocol);
    
    // Connect WC-specific signals
    connect(m_wcProtocol, &WcProtocol::relayStatusChanged, this, &DapModuleWeb3::wcStatusChanged);
    
    // Create HTTP protocol
    m_httpProtocol = new HttpProtocol(this);
    connectProtocolSignals(m_httpProtocol);
    m_protocols.append(m_httpProtocol);
    
    // Connect HTTP-specific signals
    connect(m_httpProtocol, &HttpProtocol::connectRequestReceived,
            this, [this](const QString& site, int socketId) {
        qInfo() << LOG_TAG << "HTTP Connect request from" << site;
        // Forward to legacy signal for backward compatibility with GUI
        emit httpConnectRequest(site, socketId);
    });
    
    connect(m_httpProtocol, &HttpProtocol::serverStartError,
            this, &DapModuleWeb3::errorOccurred);
    
    // Start HTTP protocol immediately (legacy API always runs)
    m_httpProtocol->start();
    
    qInfo() << LOG_TAG << "Protocols initialized:" << m_protocols.size();
}

void DapModuleWeb3::connectProtocolSignals(IWeb3Protocol* protocol) {
    connect(protocol, &IWeb3Protocol::sessionEstablished,
            this, &DapModuleWeb3::onSessionEstablished);
    connect(protocol, &IWeb3Protocol::sessionClosed,
            this, &DapModuleWeb3::onSessionClosed);
    connect(protocol, &IWeb3Protocol::requestReceived,
            this, &DapModuleWeb3::onRequestReceived);
    connect(protocol, &IWeb3Protocol::proposalReceived,
            this, &DapModuleWeb3::onProposalReceived);
    connect(protocol, &IWeb3Protocol::error,
            this, &DapModuleWeb3::onProtocolError);
}

// ==================== Unified API ====================

QVariantList DapModuleWeb3::activeSessions() const {
    QVariantList list;
    for (auto* protocol : m_protocols) {
        for (auto* session : protocol->activeSessions()) {
            list.append(session->toVariantMap());
        }
    }
    return list;
}

int DapModuleWeb3::activeSessionCount() const {
    int count = 0;
    for (auto* protocol : m_protocols) {
        count += protocol->activeSessions().size();
    }
    return count;
}

QStringList DapModuleWeb3::availableMethods() const {
    return m_dispatcher->availableMethods();
}

QVariantMap DapModuleWeb3::getMethodInfo(const QString& method) const {
    return m_dispatcher->getMethodInfo(method).toVariantMap();
}

void DapModuleWeb3::disconnectSession(const QString& sessionId) {
    for (auto* protocol : m_protocols) {
        if (protocol->findSession(sessionId)) {
            protocol->disconnectSession(sessionId);
            return;
        }
    }
}

// ==================== Request Approval ====================

void DapModuleWeb3::approveRequest(const QString& requestId) {
    m_dispatcher->approveRequest(requestId);
}

void DapModuleWeb3::rejectRequest(const QString& requestId, const QString& reason) {
    m_dispatcher->rejectRequest(requestId, reason);
}

void DapModuleWeb3::onApprovalRequired(const QString& requestId, const QString& method,
                                        const QJsonObject& params, const QString& sessionInfo) {
    emit approvalRequired(requestId, method, params, sessionInfo);
}

// ==================== Protocol Event Handlers ====================

void DapModuleWeb3::onSessionEstablished(IWeb3Session* session) {
    qInfo() << LOG_TAG << "Session established:" << session->peerName() 
            << "protocol:" << session->protocolId();
    
    emit sessionsChanged();
    
    if (session->protocolId() == "walletconnect") {
        emit wcSessionChanged();
        emit wcSessionEstablished(session->toVariantMap());
        
#ifdef Q_OS_ANDROID
        startBackgroundService();
#endif
    }
}

void DapModuleWeb3::onSessionClosed(const QString& sessionId, const QString& reason) {
    qInfo() << LOG_TAG << "Session closed:" << sessionId.left(16) << reason;
    
    // Remove request contexts for this session
    QStringList toRemove;
    for (auto it = m_requestContexts.begin(); it != m_requestContexts.end(); ++it) {
        if (it->sessionId == sessionId) {
            toRemove.append(it.key());
        }
    }
    for (const QString& key : toRemove) {
        m_requestContexts.remove(key);
    }
    
    emit sessionsChanged();
    
    // Check if it was WC session
    if (m_wcProtocol && m_wcProtocol->findSession(sessionId) == nullptr) {
        // Session was from WC and is now gone
        emit wcSessionChanged();
        emit wcSessionDisconnected(reason);
        
#ifdef Q_OS_ANDROID
        stopBackgroundService();
#endif
    }
}

void DapModuleWeb3::onRequestReceived(IWeb3Session* session, const QString& requestId,
                                       const QString& method, const QJsonObject& params) {
    if (!session) {
        qWarning() << LOG_TAG << "Request without session rejected:" << method;
        return;
    }
    
    QString sessionId = session->sessionId();
    qDebug() << LOG_TAG << "Request:" << method << "from" << session->peerName();
    
    // Find which protocol owns this session
    IWeb3Protocol* owningProtocol = nullptr;
    for (auto* protocol : m_protocols) {
        if (protocol->findSession(sessionId)) {
            owningProtocol = protocol;
            break;
        }
    }
    
    if (!owningProtocol) {
        qWarning() << LOG_TAG << "No protocol found for session:" << sessionId;
        return;
    }
    
    // Store context for routing response
    m_requestContexts[requestId] = {owningProtocol, sessionId};
    
    // Create dispatch context
    Web3Dispatcher::RequestContext ctx;
    ctx.requestId = requestId;
    ctx.method = method;
    ctx.params = params;
    ctx.session = session;
    
    ctx.onResponse = [this, owningProtocol, requestId, sessionId]
                     (const QJsonValue& result) {
        owningProtocol->sendResponse(sessionId, requestId, result);
        m_requestContexts.remove(requestId);
        emit requestCompleted(requestId, true, result.toVariant());
    };
    
    ctx.onError = [this, owningProtocol, requestId, sessionId]
                  (int code, const QString& message) {
        owningProtocol->sendError(sessionId, requestId, code, message);
        m_requestContexts.remove(requestId);
        emit requestCompleted(requestId, false, message);
    };
    
    m_dispatcher->dispatch(ctx);
}

void DapModuleWeb3::onProposalReceived(const QVariantMap& info) {
    QString proposalId = info.value("id").toString();
    qInfo() << LOG_TAG << "Proposal received:" << info.value("peerName").toString()
            << "protocol:" << info.value("protocol").toString()
            << "id:" << proposalId;
    
    // Store proposal for later approval/rejection
    if (!proposalId.isEmpty()) {
        m_pendingProposals[proposalId] = info;
    }
    
    emit wcProposalReceived(info);
}

void DapModuleWeb3::onProtocolError(const QString& error) {
    qWarning() << LOG_TAG << "Protocol error:" << error;
    emit errorOccurred(error);
}

// ==================== WalletConnect API (delegates) ====================

bool DapModuleWeb3::wcRelayConnected() const {
    return m_wcProtocol && m_wcProtocol->isRelayConnected();
}

bool DapModuleWeb3::wcSessionActive() const {
    return m_wcProtocol && !m_wcProtocol->activeSessions().isEmpty();
}

QString DapModuleWeb3::wcPeerName() const {
    if (m_wcProtocol && m_wcProtocol->currentSession()) {
        return m_wcProtocol->currentSession()->peerName();
    }
    return QString();
}

QString DapModuleWeb3::wcPeerUrl() const {
    if (m_wcProtocol && m_wcProtocol->currentSession()) {
        return m_wcProtocol->currentSession()->peerUrl();
    }
    return QString();
}

QString DapModuleWeb3::wcPeerIcon() const {
    if (m_wcProtocol && m_wcProtocol->currentSession()) {
        return m_wcProtocol->currentSession()->peerIcon();
    }
    return QString();
}

QStringList DapModuleWeb3::wcConnectedChains() const {
    if (m_wcProtocol && m_wcProtocol->currentSession()) {
        return m_wcProtocol->currentSession()->connectedChains();
    }
    return QStringList();
}

void DapModuleWeb3::setWcProjectId(const QString& id) {
    if (m_wcProjectId != id) {
        m_wcProjectId = id;
        emit wcProjectIdChanged();
    }
}

void DapModuleWeb3::wcInitialize(const QString& projectId) {
    if (!projectId.isEmpty()) {
        m_wcProjectId = projectId;
    }
    
    if (m_wcProjectId.isEmpty()) {
        qWarning() << LOG_TAG << "Cannot initialize WC: projectId empty";
        emit errorOccurred("WalletConnect project ID not configured");
        return;
    }
    
    if (!m_wcInitialized && m_wcProtocol) {
        m_wcProtocol->setAvailableWallets(getAvailableWallets());
        m_wcProtocol->setAvailableNetworks(getAvailableNetworks());
        m_wcProtocol->start();
        m_wcInitialized = true;
        qInfo() << LOG_TAG << "WalletConnect initialized";
    }
}

bool DapModuleWeb3::wcPair(const QString& uri) {
    if (!m_wcProtocol) return false;
    return m_wcProtocol->initiatePairing(uri);
}

void DapModuleWeb3::wcApproveProposal(qint64 proposalId, const QStringList& walletNames) {
    if (!m_wcProtocol) return;
    
    QVariantMap params;
    params["wallets"] = walletNames;
    m_wcProtocol->approveProposal(QString::number(proposalId), params);
}

void DapModuleWeb3::wcRejectProposal(qint64 proposalId, const QString& reason) {
    if (!m_wcProtocol) return;
    m_wcProtocol->rejectProposal(QString::number(proposalId), reason);
}

void DapModuleWeb3::wcDisconnect() {
    if (!m_wcProtocol) return;
    
    auto sessions = m_wcProtocol->activeSessions();
    for (auto* session : sessions) {
        m_wcProtocol->disconnectSession(session->sessionId());
    }
}

QVariantList DapModuleWeb3::wcPendingProposals() const {
    return m_wcProtocol ? m_wcProtocol->pendingProposals() : QVariantList();
}

QVariantMap DapModuleWeb3::wcSessionInfo() const {
    if (m_wcProtocol && m_wcProtocol->currentSession()) {
        return m_wcProtocol->currentSession()->toVariantMap();
    }
    return QVariantMap{{"active", false}};
}

void DapModuleWeb3::wcCheckExpiry() {
    // WcProtocol handles this internally via timer
}

// ==================== Unified Proposal API ====================

void DapModuleWeb3::approveProposal(const QString& proposalId) {
    if (!m_pendingProposals.contains(proposalId)) {
        qWarning() << LOG_TAG << "Proposal not found:" << proposalId;
        return;
    }
    
    QVariantMap proposal = m_pendingProposals.take(proposalId);
    QString protocol = proposal.value("protocol").toString();
    
    if (protocol == "http") {
        httpApproveProposal(proposalId);
    } else {
        // WalletConnect
        bool ok;
        qint64 id = proposalId.toLongLong(&ok);
        if (ok) {
            wcApproveProposal(id, getAvailableWallets());
        }
    }
}

void DapModuleWeb3::rejectProposal(const QString& proposalId, const QString& reason) {
    if (!m_pendingProposals.contains(proposalId)) {
        qWarning() << LOG_TAG << "Proposal not found:" << proposalId;
        return;
    }
    
    QVariantMap proposal = m_pendingProposals.take(proposalId);
    QString protocol = proposal.value("protocol").toString();
    
    if (protocol == "http") {
        httpRejectProposal(proposalId);
    } else {
        // WalletConnect
        bool ok;
        qint64 id = proposalId.toLongLong(&ok);
        if (ok) {
            wcRejectProposal(id, reason);
        }
    }
}

QVariantList DapModuleWeb3::pendingProposals() const {
    QVariantList result;
    for (const auto& proposal : m_pendingProposals) {
        result.append(proposal);
    }
    return result;
}

// ==================== Deep Link ====================

void DapModuleWeb3::handleDeepLinkUri(const QString& uri) {
    qInfo() << LOG_TAG << "Deep link:" << uri.left(50);
    
    if (!m_wcInitialized) wcInitialize();
    
    if (wcPair(uri)) {
        emit deepLinkReceived(uri);
    } else {
        emit errorOccurred("Invalid WalletConnect link");
    }
}

// ==================== QR / Camera ====================

QString DapModuleWeb3::decodeQRFromImage(const QString& imagePath) {
    return DapQrDecoder::instance().decodeFromFile(imagePath);
}

QString DapModuleWeb3::decodeQRFromImageFast(const QString& imagePath) {
    // Log every call for debugging
    static int callCount = 0;
    callCount++;
    
    // Fast decode for real-time scanning
    QString localPath = imagePath;
    if (imagePath.startsWith("file://")) {
        QUrl url(imagePath);
        localPath = url.toLocalFile();
    }
    
    // Log first call and path
    if (callCount == 1) {
        qWarning() << "[Web3-QR] decodeQRFromImageFast called, path:" << localPath;
    }
    
    QImage image(localPath);
    if (image.isNull()) {
        if (callCount <= 3) {
            qWarning() << "[Web3-QR] Failed to load image from:" << localPath;
        }
        return QString();
    }
    
    // Log first successful frame
    if (callCount == 1 || (callCount % 50 == 0)) {
        qWarning() << "[Web3-QR] Frame" << callCount << ":" << image.width() << "x" << image.height();
    }
    
    QString result = DapQrDecoder::instance().decodeFromImageFast(image);
    if (!result.isEmpty()) {
        qWarning() << "[Web3-QR] QR FOUND:" << result.left(50);
    }
    return result;
}

void DapModuleWeb3::requestCameraPermission() {
#ifdef CAMERA_SCANNER_ENABLED
    QCameraPermission perm;
    qApp->requestPermission(perm, this, [this](const QPermission& p) {
        emit cameraPermissionResult(p.status() == Qt::PermissionStatus::Granted);
    });
#else
    emit cameraPermissionResult(false);
#endif
}

bool DapModuleWeb3::hasCameraPermission() const {
#ifdef CAMERA_SCANNER_ENABLED
    return qApp->checkPermission(QCameraPermission()) == Qt::PermissionStatus::Granted;
#else
    return false;
#endif
}

bool DapModuleWeb3::isCameraScannerAvailable() const {
#ifdef CAMERA_SCANNER_ENABLED
    return true;
#else
    return false;
#endif
}

// ==================== Native QR Scanner ====================

bool DapModuleWeb3::isNativeQrScannerAvailable() const {
#ifdef NATIVE_QR_SCANNER_ENABLED
    return DapNativeQrScanner::instance().isAvailable();
#else
    return false;
#endif
}

void DapModuleWeb3::startNativeQrScanning() {
#ifdef NATIVE_QR_SCANNER_ENABLED
    qInfo() << LOG_TAG << "Starting native QR scanning";
    
    auto& scanner = DapNativeQrScanner::instance();
    
    // Connect signals if not already connected
    static bool connected = false;
    if (!connected) {
        connect(&scanner, &DapNativeQrScanner::qrCodeDetected,
                this, &DapModuleWeb3::nativeQrDetected);
        connect(&scanner, &DapNativeQrScanner::errorOccurred,
                this, &DapModuleWeb3::nativeQrError);
        connect(&scanner, &DapNativeQrScanner::scanningChanged,
                this, [this]() {
            emit nativeQrScanningChanged(DapNativeQrScanner::instance().isScanning());
        });
        connected = true;
    }
    
    scanner.startScanning();
#else
    qWarning() << LOG_TAG << "Native QR scanner not available on this platform";
    emit nativeQrError("Native QR scanner not available");
#endif
}

void DapModuleWeb3::stopNativeQrScanning() {
#ifdef NATIVE_QR_SCANNER_ENABLED
    qInfo() << LOG_TAG << "Stopping native QR scanning";
    DapNativeQrScanner::instance().stopScanning();
#endif
}

bool DapModuleWeb3::isNativeQrScanning() const {
#ifdef NATIVE_QR_SCANNER_ENABLED
    return DapNativeQrScanner::instance().isScanning();
#else
    return false;
#endif
}

void DapModuleWeb3::processNativeQrFrame(const QString& imagePath) {
#ifdef NATIVE_QR_SCANNER_ENABLED
    // Load image and pass to native scanner
    QString localPath = imagePath;
    if (imagePath.startsWith("file://")) {
        QUrl url(imagePath);
        localPath = url.toLocalFile();
    }
    
    QImage image(localPath);
    if (!image.isNull()) {
        DapNativeQrScanner::instance().processFrame(image);
    }
#else
    Q_UNUSED(imagePath)
#endif
}

// ==================== Data Providers ====================

QStringList DapModuleWeb3::getAvailableWallets() const {
    if (m_modulesController && s_serviceCtrl) {
        auto* dm = s_serviceCtrl->getDataManager();
        if (dm) {
            auto* wm = dm->getWalletManager();
            if (wm) return wm->getWalletsInfo().keys();
        }
    }
    return {};
}

QStringList DapModuleWeb3::getAvailableNetworks() const {
    if (m_modulesController && s_serviceCtrl) {
        auto* dm = s_serviceCtrl->getDataManager();
        if (dm && dm->getNetworkManager()) {
            return dm->getNetworkManager()->getNetworkList();
        }
    }
    return {"Backbone", "KelVPN"};
}

QString DapModuleWeb3::getWalletAddress(const QString& walletName, const QString& network) const {
    if (m_modulesController && s_serviceCtrl) {
        auto* dm = s_serviceCtrl->getDataManager();
        if (dm) {
            auto* wm = dm->getWalletManager();
            if (wm) {
                const auto& info = wm->getWalletsInfo();
                if (info.contains(walletName) && info[walletName].walletInfo.contains(network)) {
                    return info[walletName].walletInfo[network].address;
                }
            }
        }
    }
    return {};
}

// ==================== HTTP API ====================

void DapModuleWeb3::httpRespondToConnect(bool accept, int socketId) {
    if (m_httpProtocol) {
        m_httpProtocol->respondToConnect(accept, socketId);
    }
}

void DapModuleWeb3::httpSetBlockList(const QString& blockList) {
    if (m_httpProtocol) {
        m_httpProtocol->setBlockList(blockList);
    }
}

void DapModuleWeb3::httpSetDisabledCommands(const QStringList& commands) {
    if (m_httpProtocol) {
        QSet<QString> commandSet(commands.begin(), commands.end());
        m_httpProtocol->setDisabledCommands(commandSet);
    }
}

void DapModuleWeb3::httpSetFrontendConnected(bool connected) {
    if (m_httpProtocol) {
        m_httpProtocol->setFrontendConnected(connected);
    }
}

QVariantList DapModuleWeb3::httpPendingProposals() const {
    if (m_httpProtocol) {
        return m_httpProtocol->pendingProposals();
    }
    return {};
}

void DapModuleWeb3::httpApproveProposal(const QString& proposalId) {
    if (m_httpProtocol) {
        m_httpProtocol->approveProposal(proposalId, {});
    }
}

void DapModuleWeb3::httpRejectProposal(const QString& proposalId, const QString& reason) {
    if (m_httpProtocol) {
        m_httpProtocol->rejectProposal(proposalId, reason);
    }
}

// ==================== Android ====================

#ifdef Q_OS_ANDROID

void DapModuleWeb3::notifyAndroidQtReady() {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative", "activity", "()Landroid/app/Activity;");
    if (activity.isValid()) {
        QJniObject::callStaticMethod<void>("com/cellframe/wallet/WalletExportActivity", "setQtReady", "()V");
    }
}

void DapModuleWeb3::startBackgroundService() {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative", "activity", "()Landroid/app/Activity;");
    if (activity.isValid()) {
        QJniObject name = QJniObject::fromString(wcPeerName());
        QJniObject::callStaticMethod<void>("com/cellframe/wallet/WalletConnectService", "startService",
            "(Landroid/content/Context;Ljava/lang/String;)V",
            activity.object<jobject>(), name.object<jstring>());
    }
}

void DapModuleWeb3::stopBackgroundService() {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative", "activity", "()Landroid/app/Activity;");
    if (activity.isValid()) {
        QJniObject::callStaticMethod<void>("com/cellframe/wallet/WalletConnectService", "stopService",
            "(Landroid/content/Context;)V", activity.object<jobject>());
    }
}

void DapModuleWeb3::handleApplicationStateChange(Qt::ApplicationState state) {
    if (wcSessionActive()) {
        if (state == Qt::ApplicationSuspended || state == Qt::ApplicationHidden) {
            if (m_backgroundKeepAliveTimer && !m_backgroundKeepAliveTimer->isActive())
                m_backgroundKeepAliveTimer->start();
        } else if (state == Qt::ApplicationActive) {
            if (m_backgroundKeepAliveTimer && m_backgroundKeepAliveTimer->isActive())
                m_backgroundKeepAliveTimer->stop();
        }
    }
}

extern "C" JNIEXPORT void JNICALL
Java_com_cellframe_wallet_WalletExportActivity_handleWalletConnectUri(JNIEnv *env, jclass, jstring uri) {
    if (!s_instance) return;
    const char* str = env->GetStringUTFChars(uri, nullptr);
    QString qUri = QString::fromUtf8(str);
    env->ReleaseStringUTFChars(uri, str);
    QMetaObject::invokeMethod(s_instance, "handleDeepLinkUri", Qt::QueuedConnection, Q_ARG(QString, qUri));
}

#endif // Q_OS_ANDROID

#ifdef Q_OS_IOS

extern "C" void handleIOSWalletConnectUri(const char* uri) {
    if (!s_instance) return;
    QMetaObject::invokeMethod(s_instance, "handleDeepLinkUri", Qt::QueuedConnection, 
                              Q_ARG(QString, QString::fromUtf8(uri)));
}

#endif // Q_OS_IOS

} // namespace Web3
