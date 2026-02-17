/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "HttpSession.h"
#include "../../Core/IWeb3Protocol.h"
#include "../../Core/Web3Method.h"

#include <QJsonArray>

namespace Web3 {

HttpSession::HttpSession(IWeb3Protocol* owner, const QString& clientId)
    : IWeb3Session(owner)  // owner is also parent
    , m_ownerProtocol(owner)
    , m_clientId(clientId)
    , m_peerName()
    , m_peerUrl()
    , m_connectedWallets()
    , m_pKeyHashCert()
    , m_allowedMethods()
    , m_lifetimeDays(0)
    , m_active(true)
{
    m_connectedAt = QDateTime::currentDateTime();
    // lifetimeDays == 0 means session lives until app closes (no expiry)
    m_expiresAt = QDateTime();
}

void HttpSession::touch()
{
    if(m_lifetimeDays > 0)
    {
        m_expiresAt = QDateTime::currentDateTime().addDays(m_lifetimeDays);
    }
}

void HttpSession::setLifetimeDays(int days)
{
    m_lifetimeDays = qMax(days, 0);
    if(m_lifetimeDays > 0)
    {
        m_expiresAt = m_connectedAt.addDays(m_lifetimeDays);
    }
    else
    {
        // Session lives until app closes
        m_expiresAt = QDateTime();
    }
}

bool HttpSession::isMethodAllowed(const QString& method) const
{
    // If no restrictions set, all methods are allowed
    if(m_allowedMethods.isEmpty())
    {
        return true;
    }
    
    // Direct match (method name or alias is in the allowed list)
    if(m_allowedMethods.contains(method))
    {
        return true;
    }
    
    // Resolve method via registry and check all its names (methodName + aliases)
    Web3Method* web3Method = Web3MethodRegistry::instance()->findMethod(method);
    if(web3Method)
    {
        if(m_allowedMethods.contains(web3Method->methodName()))
        {
            return true;
        }
        for(const QString& alias : web3Method->methodAliases())
        {
            if(m_allowedMethods.contains(alias))
            {
                return true;
            }
        }
    }
    
    return false;
}

QJsonObject HttpSession::toJson() const
{
    QJsonObject json;
    json["clientId"] = m_clientId;
    json["peerName"] = m_peerName;
    json["peerUrl"] = m_peerUrl;
    json["active"] = m_active;
    json["connectedAt"] = m_connectedAt.toSecsSinceEpoch();
    json["lifetimeDays"] = m_lifetimeDays;
    if(m_expiresAt.isValid())
    {
        json["expiresAt"] = m_expiresAt.toSecsSinceEpoch();
    }
    
    // Save connected wallets
    if(!m_connectedWallets.isEmpty())
    {
        json["connectedWallets"] = QJsonArray::fromStringList(m_connectedWallets);
    }
    
    // Save pKeyHashCert if set
    if(!m_pKeyHashCert.isEmpty())
    {
        json["pKeyHashCert"] = m_pKeyHashCert;
    }
    
    // Save allowed methods if set
    if(!m_allowedMethods.isEmpty())
    {
        json["allowedMethods"] = QJsonArray::fromStringList(m_allowedMethods);
    }
    
    return json;
}

bool HttpSession::fromJson(const QJsonObject& json)
{
    if(!json.contains("clientId"))
    {
        return false;
    }
    
    m_clientId = json["clientId"].toString();
    m_peerName = json["peerName"].toString();
    m_peerUrl = json["peerUrl"].toString();
    m_active = json["active"].toBool(true);
    m_connectedAt = QDateTime::fromSecsSinceEpoch(json["connectedAt"].toVariant().toLongLong());
    m_lifetimeDays = json["lifetimeDays"].toInt(0);
    if(json.contains("expiresAt"))
    {
        m_expiresAt = QDateTime::fromSecsSinceEpoch(json["expiresAt"].toVariant().toLongLong());
    }
    else if(m_lifetimeDays > 0)
    {
        m_expiresAt = m_connectedAt.addDays(m_lifetimeDays);
    }
    else
    {
        m_expiresAt = QDateTime();
    }
    
    // Restore connected wallets
    if(json.contains("connectedWallets"))
    {
        m_connectedWallets.clear();
        for(const auto& wallet : json["connectedWallets"].toArray())
        {
            m_connectedWallets.append(wallet.toString());
        }
    }
    
    // Restore pKeyHashCert
    m_pKeyHashCert = json["pKeyHashCert"].toString();
    
    // Restore allowed methods
    if(json.contains("allowedMethods"))
    {
        m_allowedMethods.clear();
        for(const auto& method : json["allowedMethods"].toArray())
        {
            m_allowedMethods.append(method.toString());
        }
    }
    
    return !m_clientId.isEmpty();
}

HttpSession* HttpSession::createFromJson(IWeb3Protocol* owner, const QJsonObject& json) {
    QString clientId = json["clientId"].toString();
    if (clientId.isEmpty()) {
        return nullptr;
    }
    
    HttpSession* session = new HttpSession(owner, clientId);
    if (!session->fromJson(json)) {
        delete session;
        return nullptr;
    }
    
    return session;
}

} // namespace Web3

