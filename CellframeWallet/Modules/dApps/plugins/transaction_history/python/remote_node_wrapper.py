#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Wrapper functions for QML integration with remote Cellframe node
Creates API client instances and returns raw JSON responses
"""

import logging
from remote_node_api import RemoteNodeAPI

# Configure logging
logger = logging.getLogger(__name__)

def get_transaction_history_from_remote_node(wallet_name_or_address: str, network: str = "", 
                                           limit: int = 50, offset: int = 0, 
                                           base_url: str = "http://rpc.cellframe.net") -> str:
    """
    Get transaction history from remote node for QML
    
    Args:
        wallet_name_or_address: Wallet name or wallet address
        network: Network name (empty string for Backbone)
        limit: Transaction limit
        offset: Offset
        base_url: Remote node URL
        
    Returns:
        Raw JSON response as string
    """
    if not wallet_name_or_address:
        error_response = {"error": "Empty wallet name or address"}
        return str(error_response)
        
    network = network or "Backbone"
    
    try:
        api = RemoteNodeAPI(base_url)
        
        # Determine if wallet name or address was passed
        # Wallet address is usually long string (50+ characters)
        # Wallet name is usually short (up to 20 characters)
        address = wallet_name_or_address
        
        if len(wallet_name_or_address) < 50:
            # Probably wallet name - get address first
            logger.info(f"Getting address for wallet name: {wallet_name_or_address}")
            wallet_info_response = api.get_wallet_info(wallet_name_or_address, network)
            
            # Return the wallet info response as is - parsing will be done on QML side
            # If it contains an address, QML can extract it and make another call
            # For now, let's try to get transaction history with the name directly
            pass
        
        # Get transaction history by address
        response = api.get_transaction_history(address, network, limit, offset)
        return response
        
    except Exception as e:
        logger.error(f"Error getting transaction history from remote node: {e}")
        error_response = {"error": f"Error getting transaction history: {str(e)}"}
        return str(error_response)

def test_remote_node_connection(base_url: str = "http://rpc.cellframe.net") -> str:
    """
    Test connection to remote node for QML
    
    Args:
        base_url: Remote node URL
    
    Returns:
        Raw JSON response as string
    """
    try:
        api = RemoteNodeAPI(base_url)
        response = api.test_connection()
        return response
    except Exception as e:
        error_response = {"error": f"Test failed: {str(e)}", "url": base_url}
        return str(error_response)

def get_remote_node_networks(base_url: str = "http://rpc.cellframe.net") -> str:
    """
    Get networks list from remote node for QML
    
    Args:
        base_url: Remote node URL
    
    Returns:
        Raw JSON response as string
    """
    try:
        api = RemoteNodeAPI(base_url)
        response = api.get_networks_list()
        return response
    except Exception as e:
        logger.error(f"Error getting networks: {e}")
        error_response = {"error": f"Error getting networks: {str(e)}"}
        return str(error_response)

def get_remote_node_wallets(base_url: str = "http://rpc.cellframe.net") -> str:
    """
    Get wallets list from remote node for QML
    
    Args:
        base_url: Remote node URL
    
    Returns:
        Raw JSON response as string
    """
    try:
        api = RemoteNodeAPI(base_url)
        response = api.get_wallet_list()
        return response
    except Exception as e:
        logger.error(f"Error getting wallets from remote node: {e}")
        error_response = {"error": f"Error getting wallets: {str(e)}"}
        return str(error_response)

def get_remote_node_wallet_info(wallet_name: str, network: str = "Backbone", 
                               base_url: str = "http://rpc.cellframe.net") -> str:
    """
    Get wallet information from remote node for QML
    
    Args:
        wallet_name: Wallet name
        network: Network name
        base_url: Remote node URL
    
    Returns:
        Raw JSON response as string
    """
    try:
        api = RemoteNodeAPI(base_url)
        response = api.get_wallet_info(wallet_name, network)
        return response
    except Exception as e:
        logger.error(f"Error getting wallet info: {e}")
        error_response = {"error": f"Error getting wallet info: {str(e)}"}
        return str(error_response) 