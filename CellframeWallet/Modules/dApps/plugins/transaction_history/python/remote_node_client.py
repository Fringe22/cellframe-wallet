#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Remote Cellframe node client - main module
Refactored version with clean separation of concerns:
- Base client functionality in remote_node_client_base.py
- API methods in remote_node_api.py  
- QML wrapper functions in remote_node_wrapper.py
"""

# Import base classes
from remote_node_client_base import RemoteNodeClient
from remote_node_api import RemoteNodeAPI

# Import wrapper functions for QML integration
from remote_node_wrapper import (
    get_transaction_history_from_remote_node,
    test_remote_node_connection,
    get_remote_node_networks,
    get_remote_node_wallets,
    get_remote_node_wallet_info
)

# Export main classes and functions for backward compatibility
__all__ = [
    'RemoteNodeClient',
    'RemoteNodeAPI', 
    'get_transaction_history_from_remote_node',
    'test_remote_node_connection',
    'get_remote_node_networks',
    'get_remote_node_wallets',
    'get_remote_node_wallet_info'
] 