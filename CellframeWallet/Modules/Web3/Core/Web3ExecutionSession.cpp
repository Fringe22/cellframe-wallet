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
    : ExecutionSessionBase(web3Session->sessionId(), parent)
    , m_web3Session(web3Session)
{
    Q_ASSERT_X(m_web3Session, "Web3ExecutionSession", "Cannot create session with null web3Session");
    
    setupFromWeb3Session();
    
    connect(m_web3Session, &IWeb3Session::stateChanged,
            this, &Web3ExecutionSession::onWeb3StateChanged);
}

void Web3ExecutionSession::setupFromWeb3Session() {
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
    
    qDebug() << LOG_TAG << "Setup session:" << sessionId()
             << "peer:" << displayName()
             << "networks:" << allowedNetworks()
             << "wallets:" << allowedWallets();
}

QString Web3ExecutionSession::displayName() const {
    QString name = m_web3Session->peerName();
    return name.isEmpty() ? ExecutionSessionBase::displayName() : name;
}

SessionState Web3ExecutionSession::state() const {
    if (m_web3Session->isExpired()) {
        return SessionState::Terminated;
    }
    if (!m_web3Session->isActive()) {
        return SessionState::Suspended;
    }
    return SessionState::Active;
}

QJsonObject Web3ExecutionSession::peerMetadata() const {
    return QJsonObject{
        {"name", m_web3Session->peerName()},
        {"url", m_web3Session->peerUrl()},
        {"icon", m_web3Session->peerIcon()},
        {"description", m_web3Session->peerDescription()}
    };
}

QStringList Web3ExecutionSession::allowedNetworks() const {
    return extractNetworksFromChains(m_web3Session->connectedChains());
}

QStringList Web3ExecutionSession::allowedWallets() const {
    return m_web3Session->connectedWallets();
}

bool Web3ExecutionSession::canExecuteCommand(const ICommandDescriptor* descriptor) const {
    // Use base class implementation
    // TODO: When AllowedMethodsQuota is implemented, method restrictions 
    // will be handled through checkQuotas() with Deny result
    return ExecutionSessionBase::canExecuteCommand(descriptor);
}

void Web3ExecutionSession::recordExecution(const ICommandDescriptor* descriptor,
                                            const QVariantMap& params) {
    ExecutionSessionBase::recordExecution(descriptor, params);
}

QVariantMap Web3ExecutionSession::executionContext() const {
    QVariantMap ctx = ExecutionSessionBase::executionContext();
    
    ctx["protocolId"] = m_web3Session->protocolId();
    ctx["peerUrl"] = m_web3Session->peerUrl();
    ctx["peerName"] = m_web3Session->peerName();
    ctx["connectedChains"] = m_web3Session->connectedChains();
    ctx["connectedWallets"] = m_web3Session->connectedWallets();
    
    return ctx;
}

void Web3ExecutionSession::syncFromWeb3Session() {
    setupFromWeb3Session();
    emit web3SessionChanged();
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
        QStringList parts = chain.split(':');
        if (parts.size() >= 2 && !parts[1].isEmpty()) {
            if (!networks.contains(parts[1])) {
                networks.append(parts[1]);
            }
        }
    }
    
    return networks;
}

} // namespace Web3

