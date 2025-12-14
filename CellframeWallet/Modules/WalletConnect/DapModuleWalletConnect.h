/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef DAPMODULEWALLET_CONNECT_H
#define DAPMODULEWALLET_CONNECT_H

#include <QObject>
#include <QQmlEngine>
#include <QHash>
#include <QVariantMap>
#include <QTimer>

#include "../DapAbstractModule.h"
#include "WcTypes.h"
#include "WcRelay.h"
#include "WcRelayWorker.h"
#include "WcAuth.h"

// Transaction system
#include "wallet/TransactionModule/DapTransactionRunner.h"

// Forward declarations
class DapDataManager;
class DapWalletsManager;
class DapModulesController;

/**
 * @brief WalletConnect Module for Cellframe Wallet
 * 
 * Enables connection to dApps via WalletConnect protocol.
 * Supports custom 'cellframe' namespace for Cellframe-specific operations.
 */
class DapModuleWalletConnect : public DapAbstractModule {
    Q_OBJECT
    QML_ELEMENT
    
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY connectionStatusChanged)
    Q_PROPERTY(bool isSessionActive READ isSessionActive NOTIFY sessionStatusChanged)
    Q_PROPERTY(QString currentSessionTopic READ currentSessionTopic NOTIFY sessionStatusChanged)
    Q_PROPERTY(QString peerName READ peerName NOTIFY sessionStatusChanged)
    Q_PROPERTY(QString peerUrl READ peerUrl NOTIFY sessionStatusChanged)
    Q_PROPERTY(QStringList connectedChains READ connectedChains NOTIFY sessionStatusChanged)
    Q_PROPERTY(QString projectId READ projectId WRITE setProjectId NOTIFY projectIdChanged)
    
public:
    /**
     * @brief Constructor for use with DapModulesController
     * @param parent DapModulesController parent
     */
    explicit DapModuleWalletConnect(DapModulesController* parent);
    
    ~DapModuleWalletConnect() override;
    
    /**
     * @brief Initialize the module and connect to relay
     * @param projectId WalletConnect Cloud project ID (optional, uses default if empty)
     */
    Q_INVOKABLE void initialize(const QString& projectId = QString());
    
    /**
     * @brief Check if module is initialized and connected
     */
    Q_INVOKABLE bool isInitialized() const { return m_initialized; }
    
    /**
     * @brief Get/Set WalletConnect project ID
     */
    QString projectId() const { return m_projectId; }
    void setProjectId(const QString& id);
    
    /**
     * @brief Get default project ID (from CMake define)
     */
    Q_INVOKABLE static QString defaultProjectId() { return WalletConnect::DEFAULT_PROJECT_ID; }
    
    // QML Property getters
    bool isConnected() const;
    bool isSessionActive() const;
    QString currentSessionTopic() const;
    QString peerName() const;
    QString peerUrl() const;
    QStringList connectedChains() const;
    
public slots:
    /**
     * @brief Pair with a dApp using WalletConnect URI
     * @param uri WalletConnect URI (wc:topic@version?...)
     * @return true if pairing initiated successfully
     */
    Q_INVOKABLE bool pair(const QString& uri);
    
    /**
     * @brief Approve a pending session proposal
     * @param proposalId Proposal ID to approve
     * @param walletNames List of wallet names to expose
     */
    Q_INVOKABLE void approveSession(qint64 proposalId, const QStringList& walletNames);
    
    /**
     * @brief Reject a pending session proposal
     * @param proposalId Proposal ID to reject
     * @param reason Rejection reason
     */
    Q_INVOKABLE void rejectSession(qint64 proposalId, const QString& reason = "User rejected");
    
    /**
     * @brief Approve a pending request
     * @param requestId Request ID to approve
     */
    Q_INVOKABLE void approveRequest(qint64 requestId);
    
    /**
     * @brief Decode QR code from image file
     * @param imagePath Path to image file (file:// URL or local path)
     * @return Decoded QR content or empty string on failure
     */
    Q_INVOKABLE QString decodeQRFromImage(const QString& imagePath);
    
    /**
     * @brief Request camera permission for QR scanning
     * Emits cameraPermissionResult signal when done
     */
    Q_INVOKABLE void requestCameraPermission();
    
    /**
     * @brief Check if camera permission is granted
     * @return true if permission granted
     */
    Q_INVOKABLE bool hasCameraPermission() const;
    
    /**
     * @brief Check if camera scanning is available on this platform
     * @return true if camera scanning is supported (mobile platforms)
     */
    Q_INVOKABLE bool isCameraScannerAvailable() const;
    
    /**
     * @brief Reject a pending request
     * @param requestId Request ID to reject
     * @param reason Rejection reason
     */
    Q_INVOKABLE void rejectRequest(qint64 requestId, const QString& reason = "User rejected");
    
    /**
     * @brief Disconnect active session
     */
    Q_INVOKABLE void disconnectSession();
    
    /**
     * @brief Get list of pending session proposals
     * @return List of proposal info maps
     */
    Q_INVOKABLE QVariantList getPendingProposals() const;
    
    /**
     * @brief Get list of pending requests
     * @return List of request info maps
     */
    Q_INVOKABLE QVariantList getPendingRequests() const;

    /**
     * @brief Get list of available wallets from DapDataManager
     * @return List of wallet names
     */
    Q_INVOKABLE QStringList getAvailableWallets() const;
    
    /**
     * @brief Get list of available networks
     * @return List of network names
     */
    Q_INVOKABLE QStringList getAvailableNetworks() const;
    
    /**
     * @brief Get current session info
     * @return Map with session details (peerName, peerUrl, peerIcon, expiry, expiresIn, topic)
     */
    Q_INVOKABLE QVariantMap getSessionInfo() const;
    
    /**
     * @brief Check and cleanup expired session
     */
    Q_INVOKABLE void checkSessionExpiry();

signals:
    /**
     * @brief Emitted when relay connection status changes
     */
    void connectionStatusChanged();
    
    /**
     * @brief Emitted when camera permission request completes
     * @param granted true if permission was granted
     */
    void cameraPermissionResult(bool granted);
    
    /**
     * @brief Emitted when session status changes
     */
    void sessionStatusChanged();
    
    /**
     * @brief Emitted when project ID changes
     */
    void projectIdChanged();
    
    /**
     * @brief Emitted when a new session proposal is received
     * @param proposalInfo Proposal information
     */
    void sessionProposalReceived(const QVariantMap& proposalInfo);
    
    /**
     * @brief Emitted when a session is established
     * @param sessionInfo Session information
     */
    void sessionEstablished(const QVariantMap& sessionInfo);
    
    /**
     * @brief Emitted when a session is disconnected
     * @param reason Disconnection reason
     */
    void sessionDisconnected(const QString& reason);
    
    /**
     * @brief Emitted when a request is received from dApp
     * @param requestInfo Request information (id, method, params, etc.)
     */
    void requestReceived(const QVariantMap& requestInfo);
    
    /**
     * @brief Emitted when a request is completed
     * @param requestId Request ID
     * @param success Whether request succeeded
     * @param result Result or error message
     */
    void requestCompleted(qint64 requestId, bool success, const QVariant& result);
    
    /**
     * @brief Emitted on error
     * @param error Error message
     */
    void errorOccurred(const QString& error);
    
    /**
     * @brief Emitted when deep link URI is received (Android/iOS)
     * @param uri WalletConnect URI
     */
    void deepLinkReceived(const QString& uri);

public slots:
    /**
     * @brief Handle deep link URI received from mobile OS
     * @param wcUri WalletConnect URI
     */
    Q_INVOKABLE void handleDeepLinkUri(const QString& wcUri);

private slots:
    void onRelayConnected();
    void onRelayDisconnected();
    void onRelayError(const QString& error);
    void onRelayMessage(const QString& topic, const QString& message);
    void onTopicSubscribed(const QString& topic);
    
    // Worker thread message handling
    void onWorkerSessionProposal(const QJsonObject& payload);
    void onWorkerSessionRequest(const QString& method, const QJsonObject& params, qint64 requestId);

private:
    // Thread-safe method execution (can be called from worker thread)
    QJsonValue executeMethodThreadSafe(const QString& method, const QJsonObject& params);
    void processSessionProposal(const QJsonObject& payload);
    void processSessionSettle(const QJsonObject& payload);
    void processSessionRequest(const QJsonObject& payload);
    void processSessionDelete(const QJsonObject& payload);
    
    QJsonValue executeMethod(const QString& method, const QJsonValue& params);
    void executeTransaction(const QString& command, const QVariantMap& params, const QString& topic, qint64 requestId);
    void onTransactionResult(const QVariant& result, const QString& topic, qint64 requestId);
    void sendResponse(const QString& topic, qint64 id, const QJsonValue& result);
    void sendError(const QString& topic, qint64 id, int code, const QString& message);
    void sendEncrypted(const QString& topic, const QJsonObject& payload, int tag = 0);
    
    QByteArray getSymKeyForTopic(const QString& topic) const;
    QString buildCaip10Account(const QString& network, const QString& address) const;
    
    // Session persistence
    void saveSession();
    void loadSession();
    void clearSavedSession();
    QString getSessionFilePath() const;
    
    // Helper methods for DapDataManager integration
    DapDataManager* getDataManager() const;
    DapWalletsManager* getWalletsManager() const;
    QString getWalletAddress(const QString& walletName, const QString& network) const;
    QJsonObject getWalletData(const QString& walletName) const;
    QJsonArray getTransactionHistory(const QString& address, const QString& network) const;
    
#ifdef Q_OS_ANDROID
    // Android-specific: notify that Qt is ready to receive deep links
    void notifyAndroidQtReady();
    // Android-specific: background service management
    void startBackgroundService();
    void stopBackgroundService();
    // Keep event loop active in background
    void handleApplicationStateChange(Qt::ApplicationState state);
    QTimer* m_backgroundKeepAliveTimer = nullptr;
#endif
    
    WalletConnect::WcRelayWorker* m_relay = nullptr;
    WalletConnect::X25519KeyPair m_sessionKeyPair;
    DapModulesController* m_modulesController = nullptr;
    QString m_projectId;
    bool m_initialized = false;
    
    // Pairings: topic -> symKey
    QHash<QString, QByteArray> m_pairings;
    
    // Active session
    WalletConnect::Session m_activeSession;
    QByteArray m_sessionSymKey;
    
    // Pending proposals: id -> proposal
    QHash<qint64, WalletConnect::SessionProposal> m_pendingProposals;
    
    // Pending requests: id -> request
    QHash<qint64, WalletConnect::SessionRequest> m_pendingRequests;
    
    static constexpr int TAG_SESSION_PROPOSE = 1100;
    static constexpr int TAG_SESSION_SETTLE = 1101;
    static constexpr int TAG_SESSION_REQUEST = 1108;
    static constexpr int TAG_SESSION_EVENT = 1110;
    static constexpr int TAG_SESSION_DELETE = 1112;
};

#endif // DAPMODULEWALLET_CONNECT_H

