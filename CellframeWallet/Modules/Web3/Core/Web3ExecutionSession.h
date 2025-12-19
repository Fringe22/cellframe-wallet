/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WEB3_EXECUTION_SESSION_H
#define WEB3_EXECUTION_SESSION_H

#include "handlers/Core/IExecutionSession.h"
#include "handlers/Core/ISessionQuota.h"
#include "../Protocol/IWeb3Session.h"

#include <QJsonObject>

namespace Web3 {

/**
 * @brief Adapter that wraps IWeb3Session as IExecutionSession
 * 
 * This adapter allows Web3 sessions to be used with the unified
 * command dispatcher while maintaining backward compatibility
 * with existing Web3 protocol implementations.
 * 
 * The adapter:
 * - Maps IWeb3Session properties to IExecutionSession interface
 * - Converts Web3 capabilities to session restrictions
 * - Integrates Web3 rate limits with ISessionQuota system
 * - Provides peer metadata from Web3 session
 */
class Web3ExecutionSession : public CommandExecution::ExecutionSessionBase {
    Q_OBJECT
    
public:
    /**
     * @brief Create execution session from Web3 session
     * 
     * @param web3Session The underlying Web3 session
     * @param parent Parent QObject
     */
    explicit Web3ExecutionSession(IWeb3Session* web3Session, QObject* parent = nullptr);
    
    // ==================== IExecutionSession overrides ====================
    
    QString sessionId() const override;
    CommandExecution::SessionSource source() const override;
    QString displayName() const override;
    CommandExecution::SessionState state() const override;
    
    QJsonObject peerMetadata() const override;
    
    QStringList allowedNetworks() const override;
    QStringList allowedWallets() const override;
    
    bool canExecuteCommand(const CommandExecution::ICommandDescriptor* descriptor) const override;
    bool needsApproval(const CommandExecution::ICommandDescriptor* descriptor,
                       const QVariantMap& params) const override;
    
    void recordExecution(const CommandExecution::ICommandDescriptor* descriptor,
                         const QVariantMap& params) override;
    
    QVariantMap executionContext() const override;
    
    // ==================== Web3-specific ====================
    
    /**
     * @brief Get underlying Web3 session
     */
    IWeb3Session* web3Session() const { return m_web3Session; }
    
    /**
     * @brief Update from Web3 session changes
     */
    void syncFromWeb3Session();
    
    /**
     * @brief Apply Web3 quotas to this session
     */
    void applyWeb3Quotas();
    
signals:
    void web3SessionChanged();
    
private slots:
    void onWeb3StateChanged();
    
private:
    void setupFromWeb3Session();
    QStringList extractNetworksFromChains(const QStringList& chains) const;
    
    IWeb3Session* m_web3Session;
};

/**
 * @brief Quota that wraps Web3 session rate limiting
 */
class Web3SessionQuota : public CommandExecution::ISessionQuota {
public:
    explicit Web3SessionQuota(IWeb3Session* session);
    
    QString quotaType() const override { return "Web3Session"; }
    QString description() const override;
    
    CommandExecution::QuotaCheckResult check(
        const CommandExecution::ICommandDescriptor* descriptor,
        const QVariantMap& params) const override;
    
    void recordExecution(const CommandExecution::ICommandDescriptor* descriptor,
                         const QVariantMap& params) override;
    
    QJsonObject usageInfo() const override;
    
private:
    IWeb3Session* m_session;
};

} // namespace Web3

#endif // WEB3_EXECUTION_SESSION_H

