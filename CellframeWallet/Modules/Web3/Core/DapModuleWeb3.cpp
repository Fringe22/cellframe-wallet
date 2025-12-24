/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "DapModuleWeb3.h"
#include "../Protocol/Web3ProtocolFactory.h"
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
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
#include <QPointer>
static QPointer<DapModuleWeb3> s_instance = nullptr;
#endif

DapModuleWeb3::DapModuleWeb3(DapModulesController* parent)
    : DapAbstractModule(parent)
    , m_modulesController(parent)
{
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    s_instance = this;
#endif
    
    // Create dispatcher
    m_dispatcher = new Web3Dispatcher(this);
    connect(m_dispatcher, &Web3Dispatcher::approvalRequired,
            this, &DapModuleWeb3::onApprovalRequired);
    
    // Initialize protocols
    
    qInfo() << LOG_TAG << "Module created";
    
    // Connect notifier signals
    connect(Dap::DapPlatformNotifier::instance(), &Dap::DapPlatformNotifier::approvalNotificationClicked,
            this, [this](const QString& requestId) {
        qInfo() << LOG_TAG << "Approval notification clicked for request:" << requestId;
    });
    
    connect(Dap::DapPlatformNotifier::instance(), &Dap::DapPlatformNotifier::proposalNotificationClicked,
            this, [this](const QString& proposalId) {
        qInfo() << LOG_TAG << "Proposal notification clicked:" << proposalId;
    });
    
    initializeProtocols();
    
    // Start protocols when all modules are ready
    connect(m_modulesController, &DapModulesController::modulesReady, this, [this]() {
        // Subscribe to network and wallet list changes
        if (s_serviceCtrl && s_serviceCtrl->getDataManager()) {
            
            
            connect(s_serviceCtrl->getDataManager(), &DapDataManager::networkListChanged,
                    this, &DapModuleWeb3::onNetworkListChanged);
            
            if (auto* walletManager = s_serviceCtrl->getDataManager()->getWalletManager()) {
                connect(walletManager, &DapWalletsManager::walletListChanged,
                        this, &DapModuleWeb3::onWalletListChanged);
            }

            
            qInfo() << LOG_TAG << "Subscribed to data changes";
        }
        
        // Update wallets and networks for all protocols
        QStringList wallets = getAvailableWallets();
        QStringList networks = getAvailableNetworks();
        for (auto* proto : m_protocolsMap) {
            proto->setAvailableWallets(wallets);
            proto->setAvailableNetworks(networks);
        }
        
#ifdef Q_OS_ANDROID
            notifyAndroidQtReady();
#endif
#ifdef Q_OS_IOS
            initIOSWalletConnectUrlHandler();
#endif
    });
}

DapModuleWeb3::~DapModuleWeb3() {
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    if (s_instance == this) {
        s_instance = nullptr;
        qInfo() << LOG_TAG << "Static instance cleared";
    }
#endif
    
    for (auto* protocol : m_protocolsMap) {
        protocol->stop();
    }
}

// ==================== Protocol Initialization ====================

void DapModuleWeb3::initializeProtocols() {
    // Set DataManager for Web3 methods
    if (s_serviceCtrl && s_serviceCtrl->getDataManager()) {
        Web3Method::setDataManager(s_serviceCtrl->getDataManager());
    }
    
    // Set Web3Module for session management methods
    Web3Method::setWeb3Module(this);
    
    auto& factory = Web3ProtocolFactory::instance();
    
    // Create WalletConnect protocol
    QVariantMap wcConfig;
    wcConfig["projectId"] = QString(WC_PROJECT_ID);
    if (auto* wc = factory.createProtocol("walletconnect", wcConfig, this)) {
        setupProtocol(wc);
    }
    
    // Create HTTP protocol
    QVariantMap httpConfig;
    httpConfig["port"] = 8045;
    if (auto* http = factory.createProtocol("http", httpConfig, this)) {
        setupProtocol(http);
    }
    
    qInfo() << LOG_TAG << "Protocols initialized:" << m_protocolsMap.keys();
}

void DapModuleWeb3::setupProtocol(IWeb3Protocol* protocol) {
    // Configure
    protocol->setAvailableNetworks(getAvailableNetworks());
    protocol->setAddressGetter([this](const QString& wallet, const QString& network) {
        return getWalletAddress(wallet, network);
    });
    
    // Connect signals
    connectProtocolSignals(protocol);
    
    // Register by ID and start
    m_protocolsMap[protocol->protocolId()] = protocol;
    protocol->start();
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
    connect(protocol, &IWeb3Protocol::serverStartError,
            this, &DapModuleWeb3::errorOccurred);
    connect(protocol, &IWeb3Protocol::relayStatusChanged,
            this, &DapModuleWeb3::onRelayStatusChanged);
    connect(protocol, &IWeb3Protocol::statusChanged,
            this, &DapModuleWeb3::protocolsStatusChanged);
}

void DapModuleWeb3::onRelayStatusChanged() {
    auto* protocol = qobject_cast<IWeb3Protocol*>(sender());
    QString protocolId = protocol ? protocol->protocolId() : "unknown";
    qInfo() << LOG_TAG << "Relay status changed for" << protocolId;
    emit protocolsStatusChanged();
}

// ==================== Protocol Management ====================

QStringList DapModuleWeb3::registeredProtocols() const {
    return m_protocolsMap.keys();
}

QVariantMap DapModuleWeb3::protocolsStatus() const {
    QVariantMap status;
    for (auto it = m_protocolsMap.begin(); it != m_protocolsMap.end(); ++it) {
        status[it.key()] = it.value()->statusInfo();
    }
    return status;
}

bool DapModuleWeb3::isProtocolConnected(const QString& protocolId) const {
    if (auto* proto = m_protocolsMap.value(protocolId)) {
        return proto->isRelayConnected();
    }
    return false;
}

QVariantMap DapModuleWeb3::getProtocolStatus(const QString& protocolId) const {
    if (auto* proto = m_protocolsMap.value(protocolId)) {
        return proto->statusInfo();
    }
    return {};
}

bool DapModuleWeb3::initiatePairing(const QString& protocolId, const QString& data) {
    if (auto* proto = m_protocolsMap.value(protocolId)) {
        if (proto->canInitiatePairing()) {
            return proto->initiatePairing(data);
        }
    }
    return false;
}

void DapModuleWeb3::reconnectProtocol(const QString& protocolId) {
    if (auto* proto = m_protocolsMap.value(protocolId)) {
        qInfo() << LOG_TAG << "Reconnecting protocol:" << protocolId;
        proto->stop();
        proto->start();
    }
}

QVariantList DapModuleWeb3::getProtocolSessions(const QString& protocolId) const {
    QVariantList list;
    if (auto* proto = m_protocolsMap.value(protocolId)) {
        for (auto* session : proto->activeSessions()) {
            list.append(session->toVariantMap());
        }
    }
    return list;
}

// ==================== Session Management ====================

QVariantList DapModuleWeb3::activeSessions() const {
    QVariantList list;
    for (auto* protocol : m_protocolsMap) {
        for (auto* session : protocol->activeSessions()) {
            list.append(session->toVariantMap());
        }
    }
    return list;
}

int DapModuleWeb3::activeSessionCount() const {
    int count = 0;
    for (auto* protocol : m_protocolsMap) {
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
    for (auto* protocol : m_protocolsMap) {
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
                                        const QJsonObject& params, IWeb3Session* session) {
    QString dAppName = session ? session->peerName() : "Unknown dApp";
    qInfo() << LOG_TAG << "Method approval required:" << method << "from" << dAppName;
    
    Dap::DapPlatformNotifier::instance()->showApprovalRequired(dAppName, method, requestId);
    
    emit approvalRequired(requestId, method, params, session);
}

// ==================== Protocol Event Handlers ====================

void DapModuleWeb3::onSessionEstablished(IWeb3Session* session) {
    qInfo() << LOG_TAG << "Session established:" << session->peerName() 
            << "protocol:" << session->protocolId();
    
    // Register session in SessionRegistry so queue can find it on restore
    // This creates Web3ExecutionSession adapter and registers it
    m_dispatcher->registerSessionInRegistry(session);
    
    emit sessionsChanged();
    emit protocolsStatusChanged();
    emit sessionEstablished(session->toVariantMap());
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
    emit protocolsStatusChanged();
    emit sessionDisconnected(sessionId, reason);
}

void DapModuleWeb3::onRequestReceived(IWeb3Session* session, const QString& requestId,
                                       const QString& method, const QJsonObject& params) {
    // For commands without session (info methods like GetVersions), use UI session
    CommandExecution::IExecutionSession* execSession = nullptr;
    QString sessionId;
    
    if (session) {
        sessionId = session->sessionId();
        execSession = CommandExecution::SessionRegistry::instance()->findSession(sessionId);
    } else {
        // Use UI session for anonymous info requests
        execSession = CommandExecution::SessionRegistry::instance()->uiSession();
        sessionId = execSession ? execSession->sessionId() : "anonymous";
    }
    
    qDebug() << LOG_TAG << "Request:" << method << "from" << (session ? session->peerName() : "anonymous");
    
    // Find which protocol owns this session
    IWeb3Protocol* owningProtocol = nullptr;
    if (session) {
        for (auto* protocol : m_protocolsMap) {
            if (protocol->findSession(sessionId)) {
                owningProtocol = protocol;
                break;
            }
        }
        
        if (!owningProtocol) {
            qWarning() << LOG_TAG << "No protocol found for session:" << sessionId;
            return;
        }
    } else {
        // For anonymous requests, use HTTP protocol as default
        owningProtocol = m_protocolsMap.value("http", nullptr);
        if (!owningProtocol && !m_protocolsMap.isEmpty()) {
            owningProtocol = m_protocolsMap.first();
        }
    }
    
    if (!owningProtocol) {
        qWarning() << LOG_TAG << "No protocol available";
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
    
    // Show platform notification
    Dap::DapPlatformNotifier::instance()->showSessionProposal(
        peerName.isEmpty() ? "dApp" : peerName,
        peerUrl,
        proposalId
    );
    
    emit proposalReceived(info);
}

void DapModuleWeb3::onProtocolError(const QString& error) {
    qWarning() << LOG_TAG << "Protocol error:" << error;
    emit errorOccurred(error);
}

// ==================== Proposal Management ====================

void DapModuleWeb3::approveProposal(const QString& proposalId, const QVariantMap& userParams) {
    if (!m_pendingProposals.contains(proposalId)) {
        qWarning() << LOG_TAG << "Proposal not found:" << proposalId;
        return;
    }
    
    QVariantMap proposal = m_pendingProposals.take(proposalId);
    QString protocolId = proposal.value("protocol").toString();
    
    // Build approval params - merge user params with system data
    QVariantMap params = userParams;
    
    // Add available wallets if not specified by user
    if (!params.contains("wallets")) {
        params["wallets"] = getAvailableWallets();
    }
    
    qInfo() << LOG_TAG << "Approving proposal:" << proposalId 
            << "protocol:" << protocolId
            << "allowedMethods:" << params.value("allowedMethods").toStringList();
    
    // Route to protocol - it will create/update session with these params
    if (auto* proto = m_protocolsMap.value(protocolId)) {
        proto->approveProposal(proposalId, params);
    }
}

void DapModuleWeb3::rejectProposal(const QString& proposalId, const QString& reason) {
    if (!m_pendingProposals.contains(proposalId)) {
        qWarning() << LOG_TAG << "Proposal not found:" << proposalId;
        return;
    }
    
    QVariantMap proposal = m_pendingProposals.take(proposalId);
    QString protocolId = proposal.value("protocol").toString();
    
    // Route to appropriate protocol
    if (auto* proto = m_protocolsMap.value(protocolId)) {
        proto->rejectProposal(proposalId, reason);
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
    
    // WalletConnect URI
    if (uri.startsWith("wc:")) {
        if (initiatePairing("walletconnect", uri)) {
        emit deepLinkReceived(uri);
    } else {
        emit errorOccurred("Invalid WalletConnect link");
    }
    }
    // Could add other deep link handlers here
}

// ==================== Platform Notifier ====================

QObject* DapModuleWeb3::platformNotifier() const {
    return Dap::DapPlatformNotifier::instance();
}

// ==================== Network Update Handler ====================

void DapModuleWeb3::onNetworkListChanged() {
    QStringList networks = getAvailableNetworks();
    qInfo() << LOG_TAG << "Network list updated:" << networks;
    
    for (auto* proto : m_protocolsMap) {
        proto->setAvailableNetworks(networks);
    }
    
    emit availableNetworksChanged();
}

void DapModuleWeb3::onWalletListChanged() {
    QStringList wallets = getAvailableWallets();
    qInfo() << LOG_TAG << "Wallet list updated:" << wallets;
    
    for (auto* proto : m_protocolsMap) {
        proto->setAvailableWallets(wallets);
    }
    
    emit availableWalletsChanged();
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

// ==================== Android ====================

#ifdef Q_OS_ANDROID

void DapModuleWeb3::notifyAndroidQtReady() {
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative", "activity", "()Landroid/app/Activity;");
    if (activity.isValid()) {
        QJniObject::callStaticMethod<void>("com/cellframe/wallet/WalletExportActivity", "setQtReady", "()V");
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
