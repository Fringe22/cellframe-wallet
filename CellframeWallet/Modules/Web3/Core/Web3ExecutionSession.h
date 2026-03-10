/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WEB3_EXECUTION_SESSION_H
#define WEB3_EXECUTION_SESSION_H

#include "handlers/Core/IExecutionSession.h"
#include "IWeb3Session.h"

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
class Web3ExecutionSession : public CommandExecution::ExecutionSessionBase
{
public:
    /**
     * @brief Create execution session from Web3 session
     * 
     * @param web3Session The underlying Web3 session
     */
    explicit Web3ExecutionSession(IWeb3Session* web3Session);

    // ==================== IExecutionSession overrides ====================

    CommandExecution::SessionSource source() const override { return CommandExecution::SessionSource::Web3; }
    std::string protocolId() const override { return m_web3Session->protocolId().toStdString(); }
    std::string displayName() const override;
    CommandExecution::SessionState state() const override;

    DapJsonObject peerMetadata() const override;

    std::vector<std::string> allowedNetworks() const override;
    std::vector<std::string> allowedWallets() const override;

    bool canExecuteCommand(const CommandExecution::ICommandDescriptor* descriptor) const override;

    void recordExecution(const CommandExecution::ICommandDescriptor* descriptor,
                         const DapJsonObject& params) override;

    DapJsonObject executionContext() const override;

    // ==================== Web3-specific ====================

    IWeb3Session* web3Session() const { return m_web3Session; }
    void syncFromWeb3Session();

private:
    void onWeb3StateChanged();
    void setupFromWeb3Session();
    std::vector<std::string> extractNetworksFromChains(const QStringList& chains) const;

    IWeb3Session* m_web3Session;
};

} // namespace Web3

#endif // WEB3_EXECUTION_SESSION_H
