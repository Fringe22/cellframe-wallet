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
        if (stakeData.contains(Dap::JsonKeys::EFFECTIVE_VALUE))
        {
            effectiveValue = stakeData[Dap::JsonKeys::EFFECTIVE_VALUE].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::PKEY_HASH))
        {
            pKeyHash = stakeData[Dap::JsonKeys::PKEY_HASH].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::RELATED_WEIGHT))
        {
            relatedWeight = stakeData[Dap::JsonKeys::RELATED_WEIGHT].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::SOVEREIGN_ADDR))
        {
            sovereignAddr = stakeData[Dap::JsonKeys::SOVEREIGN_ADDR].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::SOVEREIGN_TAX))
        {
            sovereignTax = stakeData[Dap::JsonKeys::SOVEREIGN_TAX].toString();
        }

        if (stakeData.contains(Dap::JsonKeys::ACTIVE))
        {
            active = stakeData[Dap::JsonKeys::ACTIVE].toString();
        }

        if (stakeData.contains(Dap::JsonKeys::STAKE_VALUE))
        {
            stakeValue = stakeData[Dap::JsonKeys::STAKE_VALUE].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::TX_HASH))
        {
            txHash = stakeData[Dap::JsonKeys::TX_HASH].toString();
        }
        
        if (stakeData.contains("rewardWalletAddress"))
        {
            rewardWalletAddress = stakeData["rewardWalletAddress"].toString();
        }
        
        if (stakeData.contains("certName"))
        {
            certName = stakeData["certName"].toString();
        }
        
        if (stakeData.contains("nodeRole"))
        {
            nodeRole = stakeData["nodeRole"].toString();
        }
        
        // Transaction history data
        if (stakeData.contains("tx_created"))
        {
            txCreated = stakeData["tx_created"].toString();
        }
        
        if (stakeData.contains("token_ticker"))
        {
            txTokenTicker = stakeData["token_ticker"].toString();
        }
        
        if (stakeData.contains("first_transaction"))
        {
            txFirstTransaction = stakeData["first_transaction"].toString();
        }
        
        if (stakeData.contains("ret_code_str"))
        {
            txRetCodeStr = stakeData["ret_code_str"].toString();
        }
        
        if (stakeData.contains("ret_code"))
        {
            txRetCode = stakeData["ret_code"].toString();
        }
        
        if (stakeData.contains("action"))
        {
            txAction = stakeData["action"].toString();
        }
        
        if (stakeData.contains("coins"))
        {
            txCoins = stakeData["coins"].toString();
        }
        
        if (stakeData.contains("signer_node_addr"))
        {
            txSignerNodeAddr = stakeData["signer_node_addr"].toString();
        }
        
        if (stakeData.contains("signing_addr"))
        {
            txSigningAddr = stakeData["signing_addr"].toString();
        }
        
        if (stakeData.contains("public_key_hash"))
        {
            txPublicKeyHash = stakeData["public_key_hash"].toString();
        }
        
        if (stakeData.contains("sender_addr"))
        {
            txSenderAddr = stakeData["sender_addr"].toString();
        }
        
        if (stakeData.contains("sign_type"))
        {
            txSignType = stakeData["sign_type"].toString();
        }
        
        // SrvStake check data
        if (stakeData.contains(Dap::JsonKeys::SRV_STAKE_AUTO_ONLINE))
        {
            srvStakeAutoOnline = stakeData[Dap::JsonKeys::SRV_STAKE_AUTO_ONLINE].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::SRV_STAKE_AUTO_PROC))
        {
            srvStakeAutoProc = stakeData[Dap::JsonKeys::SRV_STAKE_AUTO_PROC].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::SRV_STAKE_AUTO_UPDATE))
        {
            srvStakeAutoUpdate = stakeData[Dap::JsonKeys::SRV_STAKE_AUTO_UPDATE].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::SRV_STAKE_DATA_SIGNED))
        {
            srvStakeDataSigned = stakeData[Dap::JsonKeys::SRV_STAKE_DATA_SIGNED].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::SRV_STAKE_FOUND_CERT))
        {
            srvStakeFoundCert = stakeData[Dap::JsonKeys::SRV_STAKE_FOUND_CERT].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::SRV_STAKE_ORDER))
        {
            srvStakeOrder = stakeData[Dap::JsonKeys::SRV_STAKE_ORDER].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::SRV_STAKE_SIGN_CORRECT))
        {
            srvStakeSignCorrect = stakeData[Dap::JsonKeys::SRV_STAKE_SIGN_CORRECT].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::SRV_STAKE_SUMMARY))
        {
            srvStakeSummary = stakeData[Dap::JsonKeys::SRV_STAKE_SUMMARY].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::SRV_STAKE_VERSION))
        {
            srvStakeVersion = stakeData[Dap::JsonKeys::SRV_STAKE_VERSION].toString();
        }

        if (stakeData.contains(Dap::JsonKeys::NODE_IP))
        {
            nodeIp = stakeData[Dap::JsonKeys::NODE_IP].toString();
        }
        
        if (stakeData.contains(Dap::JsonKeys::BLOCKS_COUNT))
        {
            blocksCount = QString::number(stakeData[Dap::JsonKeys::BLOCKS_COUNT].toInt());
        }
    }
};

Q_DECLARE_METATYPE(DapExtendedNetworkInfo) 
