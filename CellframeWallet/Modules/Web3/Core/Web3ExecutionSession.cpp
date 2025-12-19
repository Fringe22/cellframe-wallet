/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "Web3ExecutionSession.h"
#include "handlers/Core/ICommandDescriptor.h"

#include <QDebug>
#include <QRegularExpression>

#define LOG_TAG "[Web3ExecutionSession]"

namespace Web3 {

using namespace CommandExecution;

// ==================== Web3ExecutionSession ====================

Web3ExecutionSession::Web3ExecutionSession(IWeb3Session* web3Session, QObject* parent)
    : ExecutionSessionBase(
        web3Session ? web3Session->sessionId() : QString(),
        web3Session && web3Session->protocolId() == "walletconnect" 
            ? SessionSource::Web3WC 
            : SessionSource::Web3Http,
        parent)
    , m_web3Session(web3Session)
{
    setupFromWeb3Session();
    
    if (m_web3Session) {
        connect(m_web3Session, &IWeb3Session::stateChanged,
                this, &Web3ExecutionSession::onWeb3StateChanged);
    }
}

void Web3ExecutionSession::setupFromWeb3Session() {
    if (!m_web3Session) {
        setState(SessionState::Terminated);
        return;
    }
    
    // Set display name from peer
    setDisplayName(m_web3Session->peerName());
    
    // Set state
    if (m_web3Session->isExpired()) {
        setState(SessionState::Terminated);
    } else if (m_web3Session->isActive()) {
        setState(SessionState::Active);
    } else {
        setState(SessionState::Suspended);
    }
    
    // Set allowed wallets from connected wallets
    setAllowedWallets(m_web3Session->connectedWallets());
    
    // Extract networks from connected chains
    setAllowedNetworks(extractNetworksFromChains(m_web3Session->connectedChains()));
    
    // Apply Web3 quotas
    applyWeb3Quotas();
    
    qDebug() << LOG_TAG << "Setup session:" << sessionId()
             << "peer:" << displayName()
             << "networks:" << allowedNetworks()
             << "wallets:" << allowedWallets();
}

QString Web3ExecutionSession::sessionId() const {
    return m_web3Session ? m_web3Session->sessionId() : ExecutionSessionBase::sessionId();
}

SessionSource Web3ExecutionSession::source() const {
    if (m_web3Session) {
        return m_web3Session->protocolId() == "walletconnect" 
            ? SessionSource::Web3WC 
            : SessionSource::Web3Http;
    }
    return ExecutionSessionBase::source();
}

QString Web3ExecutionSession::displayName() const {
    if (m_web3Session && !m_web3Session->peerName().isEmpty()) {
        return m_web3Session->peerName();
    }
    return ExecutionSessionBase::displayName();
}

SessionState Web3ExecutionSession::state() const {
    if (!m_web3Session) {
        return SessionState::Terminated;
    }
    if (m_web3Session->isExpired()) {
        return SessionState::Terminated;
    }
    if (!m_web3Session->isActive()) {
        return SessionState::Suspended;
    }
    return SessionState::Active;
}

QJsonObject Web3ExecutionSession::peerMetadata() const {
    if (!m_web3Session) {
        return QJsonObject();
    }
    
    return QJsonObject{
        {"name", m_web3Session->peerName()},
        {"url", m_web3Session->peerUrl()},
        {"icon", m_web3Session->peerIcon()},
        {"description", m_web3Session->peerDescription()}
    };
}

QStringList Web3ExecutionSession::allowedNetworks() const {
    // Use connected chains from Web3 session
    if (m_web3Session) {
        return extractNetworksFromChains(m_web3Session->connectedChains());
    }
    return ExecutionSessionBase::allowedNetworks();
}

QStringList Web3ExecutionSession::allowedWallets() const {
    if (m_web3Session) {
        return m_web3Session->connectedWallets();
    }
    return ExecutionSessionBase::allowedWallets();
}

bool Web3ExecutionSession::canExecuteCommand(const ICommandDescriptor* descriptor) const {
    // First check base restrictions
    if (!ExecutionSessionBase::canExecuteCommand(descriptor)) {
        return false;
    }
    
    // Check Web3 session method restrictions
    if (m_web3Session) {
        // If session has allowed methods list, check it
        QStringList allowed = m_web3Session->allowedMethods();
        if (!allowed.isEmpty()) {
            // Check command name and aliases
            if (!allowed.contains(descriptor->commandName())) {
                bool aliasFound = false;
                for (const QString& alias : descriptor->aliases()) {
                    if (allowed.contains(alias)) {
                        aliasFound = true;
                        break;
                    }
                }
                if (!aliasFound) {
                    qDebug() << LOG_TAG << "Method not allowed:" << descriptor->commandName();
                    return false;
                }
            }
        }
        
        // Check Web3 rate limiting
        if (!m_web3Session->canExecuteMethod(descriptor->commandName())) {
            qDebug() << LOG_TAG << "Rate limit exceeded for:" << descriptor->commandName();
            return false;
        }
    }
    
    return true;
}

bool Web3ExecutionSession::needsApproval(const ICommandDescriptor* descriptor,
                                          const QVariantMap& params) const {
    // Web3 sessions should generally require approval for write operations
    // unless quotas allow auto-approve
    
    if (!descriptor) {
        return true;
    }
    
    // Required approvals cannot be bypassed
    if (descriptor->approvalRequirement() == ApprovalRequirement::Required) {
        return true;
    }
    
    // Read operations don't need approval
    if (descriptor->approvalRequirement() == ApprovalRequirement::None) {
        return false;
    }
    
    // Check quotas for auto-approve
    return ExecutionSessionBase::needsApproval(descriptor, params);
}

void Web3ExecutionSession::recordExecution(const ICommandDescriptor* descriptor,
                                            const QVariantMap& params) {
    // Record in base class quotas
    ExecutionSessionBase::recordExecution(descriptor, params);
    
    // Record in Web3 session
    if (m_web3Session) {
        m_web3Session->recordMethodExecution(descriptor->commandName());
    }
}

QVariantMap Web3ExecutionSession::executionContext() const {
    QVariantMap ctx = ExecutionSessionBase::executionContext();
    
    // Add Web3-specific context
    if (m_web3Session) {
        ctx["protocolId"] = m_web3Session->protocolId();
        ctx["peerUrl"] = m_web3Session->peerUrl();
        ctx["peerName"] = m_web3Session->peerName();
        ctx["connectedChains"] = m_web3Session->connectedChains();
        ctx["connectedWallets"] = m_web3Session->connectedWallets();
    }
    
    return ctx;
}

void Web3ExecutionSession::syncFromWeb3Session() {
    setupFromWeb3Session();
    emit web3SessionChanged();
}

void Web3ExecutionSession::applyWeb3Quotas() {
    // Clear existing Web3 quota
    removeQuota("Web3Session");
    
    // Add Web3 session quota if session has quotas
    if (m_web3Session && m_web3Session->hasQuotas()) {
        addQuota(std::make_shared<Web3SessionQuota>(m_web3Session));
    }
    
    // For Web3 sessions, always add auto-approve for read operations
    removeQuota("ReadOnlyAutoApprove");
    addQuota(std::make_shared<ReadOnlyAutoApproveQuota>());
}

void Web3ExecutionSession::onWeb3StateChanged() {
    syncFromWeb3Session();
    emit stateChanged(state());
}

QStringList Web3ExecutionSession::extractNetworksFromChains(const QStringList& chains) const {
    QStringList networks;
    
    // Chains are in CAIP-2 format: "cellframe:NetworkName"
    // e.g., "cellframe:Backbone", "cellframe:KelVPN"
    for (const QString& chain : chains) {
        int colonPos = chain.indexOf(':');
        if (colonPos > 0) {
            QString network = chain.mid(colonPos + 1);
            if (!network.isEmpty() && !networks.contains(network)) {
                networks.append(network);
            }
        }
    }
    
    return networks;
}

// ==================== Web3SessionQuota ====================

Web3SessionQuota::Web3SessionQuota(IWeb3Session* session)
    : m_session(session)
{
}

QString Web3SessionQuota::description() const {
    if (!m_session) {
        return "Web3 session quota (invalid)";
    }
    return QString("Web3 quota for %1").arg(m_session->peerName());
}

QuotaCheckResult Web3SessionQuota::check(const ICommandDescriptor* descriptor,
                                          const QVariantMap& params) const {
    Q_UNUSED(params)
    
    if (!m_session) {
        return QuotaCheckResult::deny("Invalid Web3 session");
    }
    
    if (!m_session->isActive()) {
        return QuotaCheckResult::deny("Web3 session is not active");
    }
    
    if (m_session->isExpired()) {
        return QuotaCheckResult::deny("Web3 session has expired");
    }
    
    // Check method is allowed
    if (!m_session->isMethodAllowed(descriptor->commandName())) {
        return QuotaCheckResult::deny(
            QString("Method %1 not allowed for this session").arg(descriptor->commandName()));
    }
    
    // Check rate limits
    if (!m_session->canExecuteMethod(descriptor->commandName())) {
        return QuotaCheckResult::deny("Rate limit exceeded");
    }
    
    return QuotaCheckResult::allow(false); // Allow but don't auto-approve
}

void Web3SessionQuota::recordExecution(const ICommandDescriptor* descriptor,
                                        const QVariantMap& params) {
    Q_UNUSED(params)
    if (m_session) {
        m_session->recordMethodExecution(descriptor->commandName());
    }
}

QJsonObject Web3SessionQuota::usageInfo() const {
    if (!m_session) {
        return QJsonObject();
    }
    
    return QJsonObject{
        {"limits", QJsonObject::fromVariantMap(m_session->quotaLimits())},
        {"usage", QJsonObject::fromVariantMap(m_session->quotaUsage())}
    };
}

} // namespace Web3

