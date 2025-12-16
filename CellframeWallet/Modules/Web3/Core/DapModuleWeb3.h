/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef DAP_MODULE_WEB3_H
#define DAP_MODULE_WEB3_H

#include "../../DapAbstractModule.h"
#include "Web3Dispatcher.h"
#include "../Protocol/IWeb3Protocol.h"
#include "../Protocol/IWeb3Session.h"
#include "DapBarcodeReader.h"

#include <QMap>
#include <QTimer>

class DapModulesController;

namespace Web3 {

class WcProtocol;
class HttpProtocol;

/**
 * @brief Main Web3 module - QML facade
 * 
 * This module is a PURE FACADE that:
 * - Provides unified QML API for all protocols
 * - Manages protocol lifecycle
 * - Routes requests to Web3Dispatcher
 * - Forwards events to QML
 * 
 * It does NOT contain any protocol-specific logic.
 * All WalletConnect/HTTP logic is in their respective Protocol classes.
 */
class DapModuleWeb3 : public DapAbstractModule {
    Q_OBJECT
    
    // ==================== Unified Properties ====================
    Q_PROPERTY(QVariantList activeSessions READ activeSessions NOTIFY sessionsChanged)
    Q_PROPERTY(int activeSessionCount READ activeSessionCount NOTIFY sessionsChanged)
    Q_PROPERTY(QStringList availableMethods READ availableMethods CONSTANT)
    
    // ==================== WalletConnect Properties (delegated) ====================
    Q_PROPERTY(bool wcRelayConnected READ wcRelayConnected NOTIFY wcStatusChanged)
    Q_PROPERTY(bool wcSessionActive READ wcSessionActive NOTIFY wcSessionChanged)
    Q_PROPERTY(QString wcPeerName READ wcPeerName NOTIFY wcSessionChanged)
    Q_PROPERTY(QString wcPeerUrl READ wcPeerUrl NOTIFY wcSessionChanged)
    Q_PROPERTY(QString wcPeerIcon READ wcPeerIcon NOTIFY wcSessionChanged)
    Q_PROPERTY(QStringList wcConnectedChains READ wcConnectedChains NOTIFY wcSessionChanged)
    Q_PROPERTY(QString wcProjectId READ wcProjectId WRITE setWcProjectId NOTIFY wcProjectIdChanged)

public:
    explicit DapModuleWeb3(DapModulesController* parent = nullptr);
    ~DapModuleWeb3() override;
    
    // ==================== Unified API ====================
    
    QVariantList activeSessions() const;
    int activeSessionCount() const;
    QStringList availableMethods() const;
    
    Q_INVOKABLE QVariantMap getMethodInfo(const QString& method) const;
    Q_INVOKABLE void disconnectSession(const QString& sessionId);
    
    // ==================== Request Approval ====================
    
    Q_INVOKABLE void approveRequest(const QString& requestId);
    Q_INVOKABLE void rejectRequest(const QString& requestId, const QString& reason = "User rejected");
    
    // ==================== Unified Proposal API ====================
    
    /**
     * @brief Approve connection proposal (works for both HTTP and WalletConnect)
     */
    Q_INVOKABLE void approveProposal(const QString& proposalId);
    
    /**
     * @brief Reject connection proposal (works for both HTTP and WalletConnect)
     */
    Q_INVOKABLE void rejectProposal(const QString& proposalId, const QString& reason = "User rejected");
    
    /**
     * @brief Get all pending proposals (HTTP + WalletConnect)
     */
    Q_INVOKABLE QVariantList pendingProposals() const;
    
    // ==================== WalletConnect API (delegates to WcProtocol) ====================
    
    bool wcRelayConnected() const;
    bool wcSessionActive() const;
    QString wcPeerName() const;
    QString wcPeerUrl() const;
    QString wcPeerIcon() const;
    QStringList wcConnectedChains() const;
    
    QString wcProjectId() const { return m_wcProjectId; }
    void setWcProjectId(const QString& id);
    
    Q_INVOKABLE void wcInitialize(const QString& projectId = QString());
    Q_INVOKABLE bool wcPair(const QString& uri);
    Q_INVOKABLE void wcApproveProposal(qint64 proposalId, const QStringList& walletNames);
    Q_INVOKABLE void wcRejectProposal(qint64 proposalId, const QString& reason = "User rejected");
    Q_INVOKABLE void wcDisconnect();
    
    Q_INVOKABLE QVariantList wcPendingProposals() const;
    Q_INVOKABLE QVariantMap wcSessionInfo() const;
    Q_INVOKABLE void wcCheckExpiry();
    
    // ==================== Deep Link ====================
    
    Q_INVOKABLE void handleDeepLinkUri(const QString& uri);
    
    // ==================== QR / Camera ====================
    
    /**
     * @brief Decode QR code from image file
     * @param imagePath Path to image (file:// URL or local path)
     * @return Decoded QR code text or empty string
     */
    Q_INVOKABLE QString decodeQRFromImage(const QString& imagePath);
    
    /**
     * @brief Decode QR code from image (fast mode for real-time scanning)
     * @param imagePath Path to image
     * @return Decoded QR code text or empty string
     */
    Q_INVOKABLE QString decodeQRFromImageFast(const QString& imagePath);
    
    /**
     * @brief Request camera permission
     */
    Q_INVOKABLE void requestCameraPermission();
    
    /**
     * @brief Check if camera permission is granted
     */
    Q_INVOKABLE bool hasCameraPermission() const;
    
    /**
     * @brief Check if camera scanning is available on this platform
     */
    Q_INVOKABLE bool isCameraScannerAvailable() const;
    
    /**
     * @brief Get barcode reader for QML binding
     * Use with VideoOutput.videoSink for real-time camera scanning
     * @return DapBarcodeReader instance
     */
    Q_INVOKABLE QObject* barcodeReader() const { return m_barcodeReader; }
    
    // ==================== Data Providers ====================
    
    Q_INVOKABLE QStringList getAvailableWallets() const;
    Q_INVOKABLE QStringList getAvailableNetworks() const;

    // ==================== HTTP API (legacy compatibility) ====================
    
    /**
     * @brief Approve or reject HTTP connection request
     */
    Q_INVOKABLE void httpRespondToConnect(bool accept, int socketId);
    
    /**
     * @brief Set HTTP blocklist
     */
    Q_INVOKABLE void httpSetBlockList(const QString& blockList);
    
    /**
     * @brief Set disabled HTTP commands
     */
    Q_INVOKABLE void httpSetDisabledCommands(const QStringList& commands);
    
    /**
     * @brief Update frontend connection status
     */
    Q_INVOKABLE void httpSetFrontendConnected(bool connected);
    
    /**
     * @brief Get pending HTTP proposals
     */
    Q_INVOKABLE QVariantList httpPendingProposals() const;
    
    /**
     * @brief Approve HTTP connection proposal
     */
    Q_INVOKABLE void httpApproveProposal(const QString& proposalId);
    
    /**
     * @brief Reject HTTP connection proposal
     */
    Q_INVOKABLE void httpRejectProposal(const QString& proposalId, const QString& reason = "User rejected");

signals:
    // ==================== Unified Signals ====================
    void sessionsChanged();
    void approvalRequired(const QString& requestId, const QString& method,
                          const QJsonObject& params, const QString& sessionInfo);
    void requestCompleted(const QString& requestId, bool success, const QVariant& result);
    void errorOccurred(const QString& error);
    
    // ==================== WalletConnect Signals ====================
    void wcStatusChanged();
    void wcSessionChanged();
    void wcProjectIdChanged();
    void wcProposalReceived(const QVariantMap& proposalInfo);
    void wcSessionEstablished(const QVariantMap& sessionInfo);
    void wcSessionDisconnected(const QString& reason);
    void deepLinkReceived(const QString& uri);
    void cameraPermissionResult(bool granted);
    
    // ==================== Barcode Scanner Signals ====================
    void barcodeDetected(const QString& text);
    void barcodeError(const QString& error);
    
    // ==================== HTTP Signals ====================
    void httpConnectRequest(const QString& site, int socketId);

private slots:
    // ==================== Protocol Event Handlers ====================
    void onSessionEstablished(IWeb3Session* session);
    void onSessionClosed(const QString& sessionId, const QString& reason);
    void onRequestReceived(IWeb3Session* session, const QString& requestId,
                           const QString& method, const QJsonObject& params);
    void onProposalReceived(const QVariantMap& info);
    void onProtocolError(const QString& error);
    
    // ==================== Dispatcher Event Handlers ====================
    void onApprovalRequired(const QString& requestId, const QString& method,
                            const QJsonObject& params, const QString& sessionInfo);
    
private:
    void initializeProtocols();
    void connectProtocolSignals(IWeb3Protocol* protocol);
    
    QString getWalletAddress(const QString& wallet, const QString& network) const;
    
    DapModulesController* m_modulesController = nullptr;
    Web3Dispatcher* m_dispatcher = nullptr;
    DapQrScanner::DapBarcodeReader* m_barcodeReader = nullptr;
    
    // Protocols
    WcProtocol* m_wcProtocol = nullptr;
    HttpProtocol* m_httpProtocol = nullptr;
    QList<IWeb3Protocol*> m_protocols;
    
    QString m_wcProjectId;
    bool m_wcInitialized = false;
    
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
    void startBackgroundService();
    void stopBackgroundService();
    void handleApplicationStateChange(Qt::ApplicationState state);
    QTimer* m_backgroundKeepAliveTimer = nullptr;
#endif
};

} // namespace Web3

#endif // DAP_MODULE_WEB3_H
