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
    }
};

Q_DECLARE_METATYPE(DapExtendedNetworkInfo) 
