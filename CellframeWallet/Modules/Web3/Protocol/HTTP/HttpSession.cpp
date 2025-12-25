/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "HttpSession.h"
#include "../../Core/IWeb3Protocol.h"

namespace Web3 {

HttpSession::HttpSession(IWeb3Protocol* owner, const QString& clientId)
    : IWeb3Session(owner)  // owner is also parent
    , m_ownerProtocol(owner)
    , m_clientId(clientId)
{
    m_connectedAt = QDateTime::currentDateTime();
    m_expiresAt = m_connectedAt.addDays(30); // 30 days default for persistence
}

void HttpSession::touch() {
    m_expiresAt = QDateTime::currentDateTime().addDays(30);
}

QJsonObject HttpSession::toJson() const {
    QJsonObject json;
    json["clientId"] = m_clientId;
    json["peerName"] = m_peerName;
    json["peerUrl"] = m_peerUrl;
    json["active"] = m_active;
    json["connectedAt"] = m_connectedAt.toSecsSinceEpoch();
    json["expiresAt"] = m_expiresAt.toSecsSinceEpoch();
    return json;
}

bool HttpSession::fromJson(const QJsonObject& json) {
    if (!json.contains("clientId")) {
        return false;
    }
    
    m_clientId = json["clientId"].toString();
    m_peerName = json["peerName"].toString();
    m_peerUrl = json["peerUrl"].toString();
    m_active = json["active"].toBool(true);
    m_connectedAt = QDateTime::fromSecsSinceEpoch(json["connectedAt"].toVariant().toLongLong());
    m_expiresAt = QDateTime::fromSecsSinceEpoch(json["expiresAt"].toVariant().toLongLong());
    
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

