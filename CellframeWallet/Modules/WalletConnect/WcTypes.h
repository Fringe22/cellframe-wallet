/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WC_TYPES_H
#define WC_TYPES_H

#include <QString>
#include <QJsonObject>
#include <QJsonArray>
#include <QDateTime>
#include <QHash>

namespace WalletConnect {

/**
 * @brief Default WalletConnect relay URL
 */
constexpr const char* DEFAULT_RELAY_URL = "wss://relay.walletconnect.org";

/**
 * @brief Relay protocol identifier
 */
constexpr const char* RELAY_PROTOCOL = "irn";

/**
 * @brief Cellframe namespace for CAIP-2
 */
constexpr const char* CELLFRAME_NAMESPACE = "cellframe";

/**
 * @brief WalletConnect Cloud Project ID
 * Defined in CMakeLists.txt, can be overridden with -DWC_PROJECT_ID="..."
 */
#ifndef WC_PROJECT_ID
#define WC_PROJECT_ID "e78dd2a157a84183ab788e65b473193c"
#endif
constexpr const char* DEFAULT_PROJECT_ID = WC_PROJECT_ID;

/**
 * @brief Error codes for WalletConnect
 */
namespace ErrorCodes {
    constexpr int USER_REJECTED = 5000;
    constexpr int UNAUTHORIZED = 3000;
    constexpr int UNSUPPORTED_CHAINS = 5100;
    constexpr int UNSUPPORTED_METHODS = 5101;
    constexpr int UNSUPPORTED_EVENTS = 5102;
    constexpr int INVALID_REQUEST = 5103;
    constexpr int INTERNAL_ERROR = 5104;
}

/**
 * @brief Application metadata for WalletConnect
 */
struct AppMetadata {
    QString name;
    QString description;
    QString url;
    QStringList icons;
    QString verifyUrl;
    QString redirect;  // For mobile deep links
    
    QJsonObject toJson() const {
        QJsonObject obj;
        obj["name"] = name;
        obj["description"] = description;
        obj["url"] = url;
        obj["icons"] = QJsonArray::fromStringList(icons);
        if (!verifyUrl.isEmpty()) obj["verifyUrl"] = verifyUrl;
        if (!redirect.isEmpty()) obj["redirect"] = redirect;
        return obj;
    }
    
    static AppMetadata fromJson(const QJsonObject& obj) {
        AppMetadata meta;
        meta.name = obj["name"].toString();
        meta.description = obj["description"].toString();
        meta.url = obj["url"].toString();
        for (const auto& icon : obj["icons"].toArray()) {
            meta.icons.append(icon.toString());
        }
        meta.verifyUrl = obj["verifyUrl"].toString();
        meta.redirect = obj["redirect"].toString();
        return meta;
    }
};

/**
 * @brief Session namespace (chains, methods, events, accounts)
 */
struct SessionNamespace {
    QStringList chains;      // e.g., ["cellframe:Backbone", "cellframe:mileena"]
    QStringList methods;     // e.g., ["cellframe_getWallets", "cellframe_sendTransaction"]
    QStringList events;      // e.g., ["accountsChanged", "chainChanged"]
    QStringList accounts;    // e.g., ["cellframe:Backbone:RpiDC8c..."]
    
    QJsonObject toJson() const {
        QJsonObject obj;
        obj["chains"] = QJsonArray::fromStringList(chains);
        obj["methods"] = QJsonArray::fromStringList(methods);
        obj["events"] = QJsonArray::fromStringList(events);
        obj["accounts"] = QJsonArray::fromStringList(accounts);
        return obj;
    }
    
    static SessionNamespace fromJson(const QJsonObject& obj) {
        SessionNamespace ns;
        for (const auto& c : obj["chains"].toArray()) ns.chains.append(c.toString());
        for (const auto& m : obj["methods"].toArray()) ns.methods.append(m.toString());
        for (const auto& e : obj["events"].toArray()) ns.events.append(e.toString());
        for (const auto& a : obj["accounts"].toArray()) ns.accounts.append(a.toString());
        return ns;
    }
};

/**
 * @brief Session proposal from dApp
 */
struct SessionProposal {
    qint64 id;
    QString pairingTopic;
    QString proposerPublicKey;  // X25519 public key from dApp for DH
    AppMetadata proposerMetadata;
    QHash<QString, SessionNamespace> requiredNamespaces;
    QHash<QString, SessionNamespace> optionalNamespaces;
    QDateTime expiry;
    
    static SessionProposal fromJson(const QJsonObject& obj) {
        SessionProposal proposal;
        proposal.id = obj["id"].toVariant().toLongLong();
        
        QJsonObject proposer = obj["proposer"].toObject();
        proposal.proposerPublicKey = proposer["publicKey"].toString();
        proposal.proposerMetadata = AppMetadata::fromJson(proposer["metadata"].toObject());
        
        QJsonObject required = obj["requiredNamespaces"].toObject();
        for (auto it = required.begin(); it != required.end(); ++it) {
            proposal.requiredNamespaces[it.key()] = SessionNamespace::fromJson(it.value().toObject());
        }
        
        QJsonObject optional = obj["optionalNamespaces"].toObject();
        for (auto it = optional.begin(); it != optional.end(); ++it) {
            proposal.optionalNamespaces[it.key()] = SessionNamespace::fromJson(it.value().toObject());
        }
        
        return proposal;
    }
};

/**
 * @brief Active session
 */
struct Session {
    QString topic;
    QString pairingTopic;
    AppMetadata selfMetadata;
    AppMetadata peerMetadata;
    QHash<QString, SessionNamespace> namespaces;
    QDateTime expiry;
    QString controller;  // Public key of controller
    
    bool isExpired() const {
        return QDateTime::currentDateTime() > expiry;
    }
};

/**
 * @brief Pairing state
 */
struct Pairing {
    QString topic;
    QString symKey;
    QDateTime expiry;
    bool active;
    AppMetadata peerMetadata;
    
    bool isExpired() const {
        return QDateTime::currentDateTime() > expiry;
    }
};

/**
 * @brief Session request from dApp
 */
struct SessionRequest {
    qint64 id;
    QString topic;
    QString method;
    QJsonValue params;
    QString chainId;
};

/**
 * @brief Supported Cellframe networks
 */
const QStringList CELLFRAME_NETWORKS = {
    "Backbone",
    "mileena", 
    "riemann",
    "kelvin-testnet"
};

/**
 * @brief Supported Cellframe methods
 */
const QStringList CELLFRAME_METHODS = {
    // Read methods
    "cellframe_getNetworks",
    "cellframe_getWallets", 
    "cellframe_getWalletData",
    "cellframe_getWalletsWithData",  // Batch: all wallets with data in one request
    "cellframe_getTransactions",
    "cellframe_getNodeStatus",
    "cellframe_getVersions",
    "cellframe_getCertificates",
    "cellframe_getFee",
    "cellframe_getNetId",
    "cellframe_getListKeys",
    "cellframe_getMempoolList",
    "cellframe_getMempoolTxHash",
    "cellframe_getLedgerTxHash",
    "cellframe_getNodeNetState",
    "cellframe_getOrdersList",
    "cellframe_getNodeIP",
    "cellframe_nodeDump",
    "cellframe_nodeList",
    "cellframe_getQueueHash",
    // DEX methods
    "cellframe_getDexOrderList",
    "cellframe_getDexPairs",
    "cellframe_getDexPairRate",
    "cellframe_dexOrderPurchase",
    // Write methods
    "cellframe_sendTransaction",
    "cellframe_txCreateJson",
    "cellframe_createCertificate",
    // Staking methods
    "cellframe_stakeLockHold",
    "cellframe_stakeLockTake",
    "cellframe_srvStakeDelegate",
    "cellframe_srvStakeInvalidate",
    "cellframe_createOrderStaker",
    "cellframe_createOrderValidator",
    // Voting methods  
    "cellframe_votingCreate",
    "cellframe_votingVote",
    "cellframe_votingList",
    "cellframe_votingDump",
    // Node methods
    "cellframe_nodeAdd",
    "cellframe_createOrder",
    "cellframe_condTxCreate",
    // Shared funds
    "cellframe_txSharedHold",
    "cellframe_txSharedTake",
    "cellframe_txSharedRefill",
    // Queue management
    "cellframe_removeItemQueue",
    "cellframe_getWalletOutputs"
};

/**
 * @brief Supported events
 */
const QStringList CELLFRAME_EVENTS = {
    "accountsChanged",
    "chainChanged"
};

} // namespace WalletConnect

#endif // WC_TYPES_H

