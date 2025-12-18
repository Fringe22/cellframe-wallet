/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "DapModuleWeb3.h"
#include "../Protocol/WalletConnect/WcProtocol.h"
#include "../Protocol/HTTP/HttpProtocol.h"
#include "../Methods/Web3Method.h"
#include "../../Notifications/DapPlatformNotifier.h"
#include "../../DapModulesController.h"
#include "DataManager/DapDataManager.h"
#include "DataManager/WalletsManager/DapWalletsManager.h"

#include <QJsonDocument>
#include <QGuiApplication>
#include <QUrl>

#if defined(Q_OS_ANDROID) || defined(__ANDROID__)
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

// Static instance for platform callbacks (Android/iOS deep link handling)
// Uses QPointer for safety - automatically becomes null when object is destroyed
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
#include <QPointer>
static QPointer<DapModuleWeb3> s_instance = nullptr;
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
    
    // Initialize protocols
    initializeProtocols();
    
    // Subscribe to network list changes
    if (s_serviceCtrl && s_serviceCtrl->getDataManager()) {
        connect(s_serviceCtrl->getDataManager(), &DapDataManager::networkListChanged,
                this, &DapModuleWeb3::onNetworkListChanged);
        qInfo() << LOG_TAG << "Subscribed to network list changes";
    }
    
    qInfo() << LOG_TAG << "Module created";
    
    // Connect notifier signals to bring app to foreground and handle approval
    // Note: Notifier is initialized in DapModulesController as a shared module
    connect(Dap::DapPlatformNotifier::instance(), &Dap::DapPlatformNotifier::approvalNotificationClicked,
            this, [this](const QString& requestId) {
        qInfo() << LOG_TAG << "Approval notification clicked for request:" << requestId;
        // The UI will handle showing the approval dialog
    });
    
    connect(Dap::DapPlatformNotifier::instance(), &Dap::DapPlatformNotifier::proposalNotificationClicked,
            this, [this](const QString& proposalId) {
        qInfo() << LOG_TAG << "Proposal notification clicked:" << proposalId;
        // The UI will handle showing the proposal dialog
    });
    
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
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    // Clear static instance on destruction (QPointer does this automatically,
    // but explicit clear is cleaner for debugging)
    if (s_instance == this) {
        s_instance = nullptr;
        qInfo() << LOG_TAG << "Static instance cleared";
    }
#endif
    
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
    
    // Set Web3Module for session management methods (e.g., disconnect)
    Web3Method::setWeb3Module(this);
    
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
    QString dAppName = wcPeerName().isEmpty() ? "dApp" : wcPeerName();
    
    qInfo() << LOG_TAG << "Method approval required:" << method;
    
    // Show platform notification to alert user
    QVariantMap notificationParams;
    if (params.contains("network")) {
        notificationParams["network"] = params["network"].toString();
    }
    if (params.contains("amount")) {
        notificationParams["amount"] = params["amount"].toString();
    }
    
    Dap::DapPlatformNotifier::instance()->showApprovalRequired(dAppName, method, requestId, notificationParams);
    
    // Emit signal for QML to show popup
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
    QString peerName = info.value("peerName").toString();
    QString peerUrl = info.value("peerUrl").toString();
    
    qInfo() << LOG_TAG << "Proposal received:" << peerName
            << "protocol:" << info.value("protocol").toString()
            << "id:" << proposalId;
    
    // Store proposal for later approval/rejection
    if (!proposalId.isEmpty()) {
        m_pendingProposals[proposalId] = info;
    }
    
    // Show platform notification to alert user
    Dap::DapPlatformNotifier::instance()->showSessionProposal(
        peerName.isEmpty() ? "dApp" : peerName,
        peerUrl,
        proposalId
    );
    
    // Emit signal for QML to show popup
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
    
    // Get available wallets for both protocols (unified approach)
    QStringList wallets = getAvailableWallets();
    
    if (protocol == "http") {
        // HTTP protocol: pass wallets for session info
        QVariantMap params;
        params["wallets"] = wallets;
        m_httpProtocol->approveProposal(proposalId, params);
    } else {
        // WalletConnect
        bool ok;
        qint64 id = proposalId.toLongLong(&ok);
        if (ok) {
            wcApproveProposal(id, wallets);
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

// ==================== Platform Notifier ====================

QObject* DapModuleWeb3::platformNotifier() const {
    return Dap::DapPlatformNotifier::instance();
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

// ==================== Network Update Handler ====================

void DapModuleWeb3::onNetworkListChanged() {
    QStringList networks = getAvailableNetworks();
    qInfo() << LOG_TAG << "Network list updated:" << networks;
    
    // Update WcProtocol with new networks
    if (m_wcProtocol) {
        m_wcProtocol->setAvailableNetworks(networks);
        qInfo() << LOG_TAG << "WcProtocol networks updated";
    }
    
    emit availableNetworksChanged();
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
    if (s_instance.isNull()) {
        qWarning() << "[Web3] JNI callback: s_instance is null";
        return;
    }
    const char* str = env->GetStringUTFChars(uri, nullptr);
    QString qUri = QString::fromUtf8(str);
    env->ReleaseStringUTFChars(uri, str);
    QMetaObject::invokeMethod(s_instance.data(), "handleDeepLinkUri", Qt::QueuedConnection, Q_ARG(QString, qUri));
}

#endif // Q_OS_ANDROID

#ifdef Q_OS_IOS

extern "C" void handleIOSWalletConnectUri(const char* uri) {
    if (s_instance.isNull()) {
        qWarning() << "[Web3] iOS callback: s_instance is null";
        return;
    }
    QMetaObject::invokeMethod(s_instance.data(), "handleDeepLinkUri", Qt::QueuedConnection, 
                              Q_ARG(QString, QString::fromUtf8(uri)));
}

#endif // Q_OS_IOS

} // namespace Web3
