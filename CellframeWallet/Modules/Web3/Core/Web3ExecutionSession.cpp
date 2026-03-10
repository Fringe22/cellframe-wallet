/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "Web3ExecutionSession.h"
#include "handlers/Core/ICommandDescriptor.h"
#include "../Protocol/HTTP/HttpSession.h"

#include <QDebug>

#define LOG_TAG "[Web3ExecutionSession]"

namespace Web3 {

using namespace CommandExecution;

static std::vector<std::string> qStringListToStdVector(const QStringList& list)
{
    std::vector<std::string> result;
    result.reserve(list.size());
    for(const QString& s : list)
        result.push_back(s.toStdString());
    return result;
}

Web3ExecutionSession::Web3ExecutionSession(IWeb3Session* web3Session)
    : ExecutionSessionBase(web3Session->sessionId().toStdString())
    , m_web3Session(web3Session)
{
    Q_ASSERT_X(m_web3Session, "Web3ExecutionSession", "Cannot create session with null web3Session");

    setupFromWeb3Session();

    QObject::connect(m_web3Session, &IWeb3Session::stateChanged,
                     m_web3Session, [this]() { onWeb3StateChanged(); });
}

void Web3ExecutionSession::setupFromWeb3Session()
{
    setDisplayName(m_web3Session->peerName().toStdString());

    if(m_web3Session->isExpired())
    {
        setState(SessionState::Terminated);
    }
    else if(m_web3Session->isActive())
    {
        setState(SessionState::Active);
    }
    else
    {
        setState(SessionState::Suspended);
    }

    setAllowedWallets(qStringListToStdVector(m_web3Session->connectedWallets()));
    setAllowedNetworks(extractNetworksFromChains(m_web3Session->connectedChains()));

    qDebug() << LOG_TAG << "Setup session:" << QString::fromStdString(sessionId())
             << "peer:" << QString::fromStdString(displayName());
}

std::string Web3ExecutionSession::displayName() const
{
    QString name = m_web3Session->peerName();
    return name.isEmpty() ? ExecutionSessionBase::displayName() : name.toStdString();
}

SessionState Web3ExecutionSession::state() const
{
    if(m_web3Session->isExpired())
    {
        return SessionState::Terminated;
    }
    if(!m_web3Session->isActive())
    {
        return SessionState::Suspended;
    }
    return SessionState::Active;
}

DapJsonObject Web3ExecutionSession::peerMetadata() const
{
    DapJsonObject meta;
    meta.insert("name", m_web3Session->peerName().toStdString());
    meta.insert("url", m_web3Session->peerUrl().toStdString());
    meta.insert("icon", m_web3Session->peerIcon().toStdString());
    meta.insert("description", m_web3Session->peerDescription().toStdString());
    return meta;
}

std::vector<std::string> Web3ExecutionSession::allowedNetworks() const
{
    return extractNetworksFromChains(m_web3Session->connectedChains());
}

std::vector<std::string> Web3ExecutionSession::allowedWallets() const
{
    return qStringListToStdVector(m_web3Session->connectedWallets());
}

bool Web3ExecutionSession::canExecuteCommand(const ICommandDescriptor* descriptor) const
{
    return ExecutionSessionBase::canExecuteCommand(descriptor);
}

void Web3ExecutionSession::recordExecution(const ICommandDescriptor* descriptor,
                                            const DapJsonObject& params)
{
    ExecutionSessionBase::recordExecution(descriptor, params);
}

DapJsonObject Web3ExecutionSession::executionContext() const
{
    DapJsonObject ctx = ExecutionSessionBase::executionContext();

    ctx.insert("protocolId", m_web3Session->protocolId().toStdString());
    ctx.insert("peerUrl", m_web3Session->peerUrl().toStdString());
    ctx.insert("peerName", m_web3Session->peerName().toStdString());

    DapJsonArray chainsArr;
    for(const QString& c : m_web3Session->connectedChains())
        chainsArr.append(DapJsonValue(c.toStdString()));
    ctx.insert("connectedChains", DapJsonValue(chainsArr));

    DapJsonArray walletsArr;
    for(const QString& w : m_web3Session->connectedWallets())
        walletsArr.append(DapJsonValue(w.toStdString()));
    ctx.insert("connectedWallets", DapJsonValue(walletsArr));

    if(auto* httpSession = qobject_cast<HttpSession*>(m_web3Session))
    {
        ctx.insert("pKeyHashCert", httpSession->pKeyHashCert().toStdString());

        DapJsonArray methodsArr;
        for(const QString& m : httpSession->allowedMethods())
            methodsArr.append(DapJsonValue(m.toStdString()));
        ctx.insert("allowedMethods", DapJsonValue(methodsArr));
    }

    return ctx;
}

void Web3ExecutionSession::syncFromWeb3Session()
{
    setupFromWeb3Session();
}

void Web3ExecutionSession::onWeb3StateChanged()
{
    syncFromWeb3Session();
    if(m_onStateChanged)
        m_onStateChanged(state());
}

std::vector<std::string> Web3ExecutionSession::extractNetworksFromChains(const QStringList& chains) const
{
    std::vector<std::string> networks;

    // Chains are in CAIP-2 format: "cellframe:NetworkName"
    for(const QString& chain : chains)
    {
        QStringList parts = chain.split(':');
        if(parts.size() >= 2 && !parts[1].isEmpty())
        {
            std::string net = parts[1].toStdString();
            bool found = false;
            for(const auto& existing : networks)
            {
                if(existing == net)
                {
                    found = true;
                    break;
                }
            }
            if(!found)
                networks.push_back(net);
        }
    }

    return networks;
}

} // namespace Web3
