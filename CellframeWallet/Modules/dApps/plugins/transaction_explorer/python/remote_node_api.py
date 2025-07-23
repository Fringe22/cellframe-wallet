#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
API methods module for remote Cellframe node
Contains all API method implementations that return raw JSON responses
"""

from typing import List
from remote_node_client_base import RemoteNodeClient

class RemoteNodeAPI(RemoteNodeClient):
    """API methods for remote Cellframe node operations"""
    
    def get_transaction_history_by_address(self, address: str, 
                              limit: int = 50, offset: int = 0, head: bool = False) -> str:
        """
        Get transaction history for specified address
        
        Args:
            address: Wallet address
            limit: Transaction limit (default 50)
            offset: Offset (default 0)
            
        Returns:
            Raw JSON response from API as string
        """
        # Prepare request parameters in correct format
        # API expects parameters as single string with ";" separators
        head_flag = ";-head" if head else ""
        params = [
            f"tx_history;-addr;{address};-limit;{limit};-offset;{offset}{head_flag}"
        ]
        
        return self._make_request("tx_history", params)

    def get_transaction_history_by_wallet_name(self, wallet_name: str, network: str = "Backbone",
                              limit: int = 50, offset: int = 0, head: bool = False) -> str:
        """
        Get transaction history for specified wallet name
        
        Args:
            wallet_name: Wallet name
            network: Network name (default "Backbone")
            limit: Transaction limit (default 50)
            offset: Offset (default 0)
            
        Returns:
            Raw JSON response from API as string
        """
        # Prepare request parameters in correct format  
        # API expects parameters as single string with ";" separators
        head_flag = ";-head" if head else ""
        params = [
            f"tx_history;-w;{wallet_name};-net;{network};-limit;{limit};-offset;{offset}{head_flag}"
        ]
        
        return self._make_request("tx_history", params)

    def get_wallet_list(self) -> str:
        """
        Get wallet list from remote node
        
        Returns:
            Raw JSON response from API as string
        """
        params = ["wallet;list;"]
        return self._make_request("wallet", params)
        
    def get_wallet_info(self, wallet_name: str, network: str = "Backbone") -> str:
        """
        Get wallet information from remote node
        
        Args:
            wallet_name: Wallet name
            network: Network name
            
        Returns:
            Raw JSON response from API as string
        """
        params = [f"wallet;info;-w;{wallet_name};-net;{network};"]
        return self._make_request("wallet", params)
    
    def get_networks_list(self) -> str:
        """
        Get list of available networks from remote node
        
        Returns:
            Raw JSON response from API as string
        """
        params = ["-net;list"]
        return self._make_request("net", params)
    
    def test_connection(self) -> str:
        """
        Test connection to remote node
        
        Returns:
            Raw JSON response from API as string
        """
        # Simple test - try to get empty transaction history
        test_params = [
            "tx_history;-net;Backbone;-addr;test_address;-limit;1;-offset;0"
        ]
        
        return self._make_request("tx_history", test_params, "test")
    
    def get_all_transaction_history(self, network: str = "Backbone", 
                                  limit: int = 20, offset: int = 0, head: bool = False) -> str:
        """
        Get all transaction history using tx_history -all flag
        
        Args:
            network: Network name (default "Backbone")
            limit: Transaction limit (default 20)
            offset: Offset for pagination (default 0)
            
        Returns:
            Raw JSON response from API as string
        """
        # Prepare request parameters for tx_history -all
        head_flag = ";-head" if head else ""
        params = [
            f"tx_history;-all;-net;{network};-limit;{limit};-offset;{offset}{head_flag}"
        ]
        
        return self._make_request("tx_history", params)
    
    def get_transaction_count(self, network: str = "Backbone") -> str:
        """
        Get total transaction count using tx_history -count flag
        
        Args:
            network: Network name (default "Backbone")
            
        Returns:
            Raw JSON response from API as string
        """
        # Prepare request parameters for tx_history -count
        params = [
            f"tx_history;-count;-net;{network}"
        ]
        
        return self._make_request("tx_history", params) 