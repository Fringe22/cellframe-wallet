#pragma once

#include <QString>
#include <QVariantMap>
#include "NetworkManager/DapNetworksTypes.h"
#include "Helpers/CommandKeys.h"

struct DapExtendedNetworkInfo
{
    bool isActive = false;
    QString networkName = "";
    QString networkState = "";
    QString targetState = "";
    QString address = "";
    QString nodeIp = "";
    QString nodePort = "";
    QString activeLinksCount = "";
    QString linksCount = "";
    QString syncPercent = "";
    QString displayNetworkState = "";
    QString displayTargetState = "";

    QString rewardWalletName = "";
    QString stakeWalletName = "";
    
    // Additional stake-related fields
    QString effectiveValue = "";
    QString pKeyHash = "";
    QString relatedWeight = "";
    QString sovereignAddr = "";
    QString sovereignTax = "";
    QString stakeValue = "";
    QString txHash = "";
    QString rewardWalletAddress = "";
    QString certName = "";
    QString nodeRole = "";
    QString active = "";
    
    // Transaction history fields
    QString txCreated = "";
    QString txTokenTicker = "";
    QString txFirstTransaction = "";
    QString txRetCodeStr = "";
    QString txRetCode = "";
    QString txAction = "";
    QString txCoins = "";
    QString txSignerNodeAddr = "";
    QString txSigningAddr = "";
    QString txPublicKeyHash = "";
    QString txSenderAddr = "";
    QString txSignType = "";
    
    // SrvStake check fields
    QString srvStakeAutoOnline = "";
    QString srvStakeAutoProc = "";
    QString srvStakeAutoUpdate = "";
    QString srvStakeDataSigned = "";
    QString srvStakeFoundCert = "";
    QString srvStakeOrder = "";
    QString srvStakeSignCorrect = "";
    QString srvStakeSummary = "";
    QString srvStakeVersion = "";
    
    // Block count fields
    QString blocksCount = "";
    
    // Block list signed fields
    QString totalBlocks = "";
    
    // Rewards fields
    QString rewardsCoinsTotal = "";
    
    DapExtendedNetworkInfo(const NetworkInfo& networkInfo)
    {
        networkName = networkInfo.networkName;
        networkState = networkInfo.networkState;
        targetState = networkInfo.targetState;
        address = networkInfo.address;
        activeLinksCount = networkInfo.activeLinksCount;
        linksCount = networkInfo.linksCount;
        syncPercent = networkInfo.syncPercent;
        displayNetworkState = networkInfo.displayNetworkState;
        displayTargetState = networkInfo.displayTargetState;
    }
    
    DapExtendedNetworkInfo() = default;
    
    void addStakeData(const QVariantMap& stakeData)
    {
        // Helper lambda to reduce code duplication
        auto setValue = [&](const QString& key, QString& field) {
            if (stakeData.contains(key)) {
                field = stakeData[key].toString();
            }
        };
        
        // Basic stake fields
        setValue(Dap::JsonKeys::EFFECTIVE_VALUE, effectiveValue);
        setValue(Dap::JsonKeys::PKEY_HASH, pKeyHash);
        setValue(Dap::JsonKeys::RELATED_WEIGHT, relatedWeight);
        setValue(Dap::JsonKeys::SOVEREIGN_ADDR, sovereignAddr);
        setValue(Dap::JsonKeys::SOVEREIGN_TAX, sovereignTax);
        setValue(Dap::JsonKeys::ACTIVE, active);
        setValue(Dap::JsonKeys::STAKE_VALUE, stakeValue);
        setValue(Dap::JsonKeys::TX_HASH, txHash);
        setValue(Dap::JsonKeys::NODE_IP, nodeIp);
        setValue(Dap::JsonKeys::NODE_PORT, nodePort);

        // Block count field with special handling
        if (stakeData.contains(Dap::JsonKeys::BLOCKS_COUNT))
        {
            blocksCount = QString::number(stakeData[Dap::JsonKeys::BLOCKS_COUNT].toInt());
        }
        
        // Block list signed field
        setValue(Dap::JsonKeys::TOTAL_BLOCKS, totalBlocks);
         
        // Rewards field
        setValue(Dap::JsonKeys::REWARDS_COINS_TOTAL, rewardsCoinsTotal);
        
        // Wallet and certificate fields
        setValue("rewardWalletAddress", rewardWalletAddress);
        setValue("certName", certName);
        setValue("nodeRole", nodeRole);
        
        // Transaction history fields
        setValue("tx_created", txCreated);
        setValue("token_ticker", txTokenTicker);
        setValue("first_transaction", txFirstTransaction);
        setValue("ret_code_str", txRetCodeStr);
        setValue("ret_code", txRetCode);
        setValue("action", txAction);
        setValue("coins", txCoins);
        setValue("signer_node_addr", txSignerNodeAddr);
        setValue("signing_addr", txSigningAddr);
        setValue("public_key_hash", txPublicKeyHash);
        setValue("sender_addr", txSenderAddr);
        setValue("sign_type", txSignType);

        // SrvStake check fields (remove duplicate processing)
        setValue(Dap::JsonKeys::SRV_STAKE_AUTO_ONLINE, srvStakeAutoOnline);
        setValue(Dap::JsonKeys::SRV_STAKE_AUTO_PROC, srvStakeAutoProc);
        setValue(Dap::JsonKeys::SRV_STAKE_AUTO_UPDATE, srvStakeAutoUpdate);
        setValue(Dap::JsonKeys::SRV_STAKE_DATA_SIGNED, srvStakeDataSigned);
        setValue(Dap::JsonKeys::SRV_STAKE_FOUND_CERT, srvStakeFoundCert);
        setValue(Dap::JsonKeys::SRV_STAKE_ORDER, srvStakeOrder);
        setValue(Dap::JsonKeys::SRV_STAKE_SIGN_CORRECT, srvStakeSignCorrect);
        setValue(Dap::JsonKeys::SRV_STAKE_SUMMARY, srvStakeSummary);
        setValue(Dap::JsonKeys::SRV_STAKE_VERSION, srvStakeVersion);
    }
};

Q_DECLARE_METATYPE(DapExtendedNetworkInfo) 
