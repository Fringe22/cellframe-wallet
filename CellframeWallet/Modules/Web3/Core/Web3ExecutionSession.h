/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WEB3_EXECUTION_SESSION_H
#define WEB3_EXECUTION_SESSION_H

#include "handlers/Core/IExecutionSession.h"
#include "IWeb3Session.h"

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
 * - Converts Web3 capabilities to session restrictions (networks, wallets, methods)
 * - Enforces rate limits via canExecuteCommand()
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
    
    CommandExecution::SessionSource source() const override { return CommandExecution::SessionSource::Web3; }
    QString protocolId() const override { return m_web3Session->protocolId(); }
    QString displayName() const override;
    CommandExecution::SessionState state() const override;
    
    QJsonObject peerMetadata() const override;
    
    QStringList allowedNetworks() const override;
    QStringList allowedWallets() const override;
    
    bool canExecuteCommand(const CommandExecution::ICommandDescriptor* descriptor) const override;
    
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
    
signals:
    void web3SessionChanged();
    
private slots:
    void onWeb3StateChanged();
    
private:
    void setupFromWeb3Session();
    QStringList extractNetworksFromChains(const QStringList& chains) const;
    
    IWeb3Session* m_web3Session;
};

} // namespace Web3

#endif // WEB3_EXECUTION_SESSION_H

