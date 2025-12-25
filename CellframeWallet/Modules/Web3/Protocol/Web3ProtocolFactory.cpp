/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "Web3ProtocolFactory.h"
#include "../Core/IWeb3Protocol.h"

#include <QDebug>

static const char* LOG_TAG = "[Web3Factory]";

namespace Web3 {

Web3ProtocolFactory& Web3ProtocolFactory::instance() {
    static Web3ProtocolFactory factory;
    return factory;
}

void Web3ProtocolFactory::registerProtocol(const QString& protocolId, CreateFunc creator) {
    if (m_creators.contains(protocolId)) {
        qWarning() << LOG_TAG << "Overwriting protocol:" << protocolId;
    }
    m_creators[protocolId] = std::move(creator);
    qInfo() << LOG_TAG << "Registered protocol:" << protocolId;
}

void Web3ProtocolFactory::unregisterProtocol(const QString& protocolId) {
    if (m_creators.remove(protocolId)) {
        qInfo() << LOG_TAG << "Unregistered protocol:" << protocolId;
    }
}

bool Web3ProtocolFactory::hasProtocol(const QString& protocolId) const {
    return m_creators.contains(protocolId);
}

IWeb3Protocol* Web3ProtocolFactory::createProtocol(const QString& protocolId,
                                                     const QVariantMap& config,
                                                     QObject* parent) const {
    auto it = m_creators.find(protocolId);
    if (it == m_creators.end()) {
        qWarning() << LOG_TAG << "Unknown protocol:" << protocolId;
        return nullptr;
    }
    
    // Merge default config with provided config
    QVariantMap mergedConfig = m_defaultConfigs.value(protocolId);
    for (auto it = config.begin(); it != config.end(); ++it) {
        mergedConfig[it.key()] = it.value();
    }
    
    IWeb3Protocol* protocol = it.value()(mergedConfig, parent);
    if (protocol) {
        qInfo() << LOG_TAG << "Created protocol:" << protocolId;
    } else {
        qWarning() << LOG_TAG << "Failed to create protocol:" << protocolId;
    }
    
    return protocol;
}

QStringList Web3ProtocolFactory::availableProtocols() const {
    return m_creators.keys();
}

QVariantMap Web3ProtocolFactory::defaultConfig(const QString& protocolId) const {
    return m_defaultConfigs.value(protocolId);
}

void Web3ProtocolFactory::setDefaultConfig(const QString& protocolId, const QVariantMap& config) {
    m_defaultConfigs[protocolId] = config;
}

} // namespace Web3

