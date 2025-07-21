#pragma once

#include <QString>

struct MasterNode
{
static const QString STAKE_HASH_KEY;
static const QString STAKE_INVALIDATE_HASH_KEY;
static const QString QUEUE_HASH_KEY;
static const QString QUEUE_INVALIDATE_HASH_KEY;
static const QString IS_UPLOAD_CERT_KEY;
static const QString CERT_NAME_KEY;
static const QString CERT_SIGN_KEY;
static const QString CERT_HASH_KEY;
static const QString CERT_PATH_KEY;
static const QString NODE_ADDR_KEY;
static const QString WALLET_NAME_KEY;
static const QString WALLET_ADDR_KEY;
static const QString NETWORK_KEY;
static const QString FEE_KEY;
static const QString FEE_TOKEN_KEY;
static const QString NODE_IP_KEY;
static const QString AVAILABILITY_ORDER_KEY;
static const QString ACTIVE_KEY;
static const QString PORT_KEY;
static const QString STAKE_VALUE_KEY;
static const QString STAKE_TOKEN_KEY;
static const QString STAKE_FEE_KEY;
static const QString CERT_LOGIC_KEY;
static const QString MASTER_NODE_KEY;
static const QString MASTER_NODE_TO_CENCEL_KEY;
static const QString ORDER_HASH_KEY;
static const QString NODE_ADDED_KEY;
static const QString STAKE_EFFECTIVE_VALUE_KEY;
static const QString STAKE_RELATED_WEIGHT_KEY;

// Additional keys for dataNodeUpdate
static const QString IS_ACTIVE_KEY;
static const QString PKEY_HASH_KEY;
static const QString SOVEREIGN_ADDR_KEY;
static const QString SOVEREIGN_TAX_KEY;
static const QString TX_HASH_KEY;
static const QString REWARD_WALLET_ADDRESS_KEY;
static const QString NODE_ROLE_KEY;
static const QString TX_SENDER_ADDR_KEY;
static const QString TX_PUBLIC_KEY_HASH_KEY;
static const QString TX_COINS_KEY;
static const QString SRV_STAKE_ORDER_KEY;
static const QString BLOCKS_COUNT_KEY;
static const QString TOTAL_BLOCKS_KEY;
static const QString REWARDS_COINS_TOTAL_KEY;
static const QString TX_TOKEN_TICKER_KEY;
static const QString REWARD_WALLET_NAME_KEY;
static const QString STAKE_WALLET_NAME_KEY;
static const QString STAKE_WALLET_ADDRESS_KEY;
static const QString NATIVE_TOKEN_KEY;
static const QString NODE_NOT_FOUND_KEY;
};
