/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WEB3_PROTOCOL_FACTORY_H
#define WEB3_PROTOCOL_FACTORY_H

#include <QObject>
#include <QString>
#include <QMap>
#include <QVariantMap>
#include <functional>

namespace Web3 {

class IWeb3Protocol;

/**
 * @brief Factory for creating Web3 protocol instances
 * 
 * Allows registering protocol creators and creating instances by protocol ID.
 * This enables adding new protocols without modifying DapModuleWeb3.
 * 
 * Usage:
 * 1. Register protocol at startup:
 *    Web3ProtocolFactory::instance().registerProtocol("myprotocol", 
 *        [](const QVariantMap& cfg, QObject* p) { return new MyProtocol(cfg, p); });
 * 
 * 2. Create protocol instance:
 *    auto* proto = Web3ProtocolFactory::instance().createProtocol("myprotocol", config, parent);
 */
class Web3ProtocolFactory {
public:
    /**
     * @brief Protocol creator function type
     * @param config Protocol-specific configuration
     * @param parent QObject parent for the protocol
     * @return New protocol instance (caller takes ownership)
     */
    using CreateFunc = std::function<IWeb3Protocol*(const QVariantMap& config, QObject* parent)>;
    
    /**
     * @brief Get singleton instance
     */
    static Web3ProtocolFactory& instance();
    
    /**
     * @brief Register a protocol creator
     * @param protocolId Unique protocol identifier (e.g., "walletconnect", "http")
     * @param creator Function that creates protocol instances
     */
    void registerProtocol(const QString& protocolId, CreateFunc creator);
    
    /**
     * @brief Unregister a protocol
     * @param protocolId Protocol to unregister
     */
    void unregisterProtocol(const QString& protocolId);
    
    /**
     * @brief Check if protocol is registered
     */
    bool hasProtocol(const QString& protocolId) const;
    
    /**
     * @brief Create a protocol instance
     * @param protocolId Protocol identifier
     * @param config Protocol-specific configuration
     * @param parent QObject parent
     * @return New protocol instance or nullptr if not found
     */
    IWeb3Protocol* createProtocol(const QString& protocolId, 
                                   const QVariantMap& config = {},
                                   QObject* parent = nullptr) const;
    
    /**
     * @brief Get list of registered protocol IDs
     */
    QStringList availableProtocols() const;
    
    /**
     * @brief Get default configuration for a protocol
     * @param protocolId Protocol identifier
     * @return Default config map (empty if not set)
     */
    QVariantMap defaultConfig(const QString& protocolId) const;
    
    /**
     * @brief Set default configuration for a protocol
     * @param protocolId Protocol identifier
     * @param config Default configuration
     */
    void setDefaultConfig(const QString& protocolId, const QVariantMap& config);

private:
    Web3ProtocolFactory() = default;
    ~Web3ProtocolFactory() = default;
    
    // Non-copyable
    Web3ProtocolFactory(const Web3ProtocolFactory&) = delete;
    Web3ProtocolFactory& operator=(const Web3ProtocolFactory&) = delete;
    
    QMap<QString, CreateFunc> m_creators;
    QMap<QString, QVariantMap> m_defaultConfigs;
};

/**
 * @brief Helper macro to register a protocol at static init time
 * 
 * Usage in protocol .cpp file:
 * REGISTER_WEB3_PROTOCOL(WcProtocol, "walletconnect")
 */
#define REGISTER_WEB3_PROTOCOL(ClassName, ProtocolId) \
    static bool _web3_register_##ClassName = []() { \
        Web3::Web3ProtocolFactory::instance().registerProtocol(ProtocolId, \
            [](const QVariantMap& config, QObject* parent) -> Web3::IWeb3Protocol* { \
                return new Web3::ClassName(config, parent); \
            }); \
        return true; \
    }();

} // namespace Web3

#endif // WEB3_PROTOCOL_FACTORY_H

