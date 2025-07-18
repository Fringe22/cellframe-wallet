#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Wrapper functions for QML integration with remote Cellframe node
Creates API client instances and returns raw JSON responses
"""

import logging
import json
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
            
            try:
                # Parse wallet info response to extract address
                wallet_info = json.loads(wallet_info_response)
                
                # Check if response has the expected structure
                if (wallet_info.get("type") == 2 and 
                    wallet_info.get("result") and 
                    len(wallet_info["result"]) > 0 and 
                    len(wallet_info["result"][0]) > 0):
                    
                    wallet_data = wallet_info["result"][0][0]
                    if "addr" in wallet_data:
                        address = wallet_data["addr"]
                        logger.info(f"Extracted address: {address}")
                    else:
                        logger.error("No address found in wallet info response")
                        error_response = {"error": "No address found in wallet info response"}
                        return str(error_response)
                else:
                    logger.error("Invalid wallet info response structure")
                    error_response = {"error": "Invalid wallet info response structure"}
                    return str(error_response)
                    
            except json.JSONDecodeError as e:
                logger.error(f"Failed to parse wallet info response: {e}")
                error_response = {"error": f"Failed to parse wallet info response: {str(e)}"}
                return str(error_response)
        
        # Get transaction history by address
        logger.info(f"Sending transaction history request for address: {address} in network: {network}")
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


def get_all_transaction_history_from_remote_node(network: str = "", 
                                                limit: int = 20, offset: int = 0, 
                                                base_url: str = "http://rpc.cellframe.net") -> str:
    """
    Get all transaction history from remote node using tx_history -all flag
    
    Args:
        network: Network name (empty string for Backbone)
        limit: Transaction limit (default 20 for pagination)
        offset: Offset for pagination
        base_url: Remote node URL
        
    Returns:
        Raw JSON response as string
    """
    network = network or "Backbone"
    
    try:
        api = RemoteNodeAPI(base_url)
        
        # Use tx_history -all -net network -limit limit -offset offset
        logger.info(f"Getting all transactions for network: {network}, limit: {limit}, offset: {offset}")
        response = api.get_all_transaction_history(network, limit, offset)
        
        #logger.info(f"All transaction history response: {response}")
        return response
        
    except Exception as e:
        logger.error(f"Error getting all transaction history: {e}")
        error_response = {"error": f"Error getting all transaction history: {str(e)}"}
        return str(error_response)


def get_transaction_count_from_remote_node(network: str = "", 
                                         base_url: str = "http://rpc.cellframe.net") -> str:
    """
    Get total transaction count from remote node using tx_history -count flag
    
    Args:
        network: Network name (empty string for Backbone)
        base_url: Remote node URL
        
    Returns:
        Raw JSON response as string
    """
    network = network or "Backbone"
    
    try:
        api = RemoteNodeAPI(base_url)
        
        logger.info(f"Getting transaction count for network: {network}")
        response = api.get_transaction_count(network)
        
        logger.info(f"Transaction count response: {response}")
        return response
        
    except Exception as e:
        logger.error(f"Error getting transaction count: {e}")
        error_response = {"error": f"Error getting transaction count: {str(e)}"}
        return str(error_response) 