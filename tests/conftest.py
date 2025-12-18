"""
Pytest configuration and fixtures for Cellframe Wallet Web3 API tests.

Authors:
Copyright (c) DeM Labs Inc.
License: GNU General Public License
"""

import os
import re
import pytest
import requests
from typing import Optional, Dict, Any
from dataclasses import dataclass


# ============================================================================
# Configuration
# ============================================================================

BASE_URL = os.getenv("CELLFRAME_API_URL", "http://127.0.0.1:8045")
DEFAULT_TIMEOUT = 30

# Environment variables (from postman2.txt)
ENV_CONFIG = {
    "wallet_name": os.getenv("WALLET_NAME", "main_1"),
    "checked_net": os.getenv("CHECKED_NET", "riemann"),
    "created_cert_type": os.getenv("CERT_TYPE", "sig_dil"),
    "created_cert_category": os.getenv("CERT_CATEGORY", "private"),
    "node_port": os.getenv("NODE_PORT", "8079"),
    "tx_value": os.getenv("TX_VALUE", "0.1e+18"),
    "tx_to_addr": os.getenv("TX_TO_ADDR", "o9z3wUTSTicckJuozzVe8fH57WwsJtgnYuShLhMGCcRBSrUnhz2kCUGrdAM8QLSuRrVJHvyqcTyHJNwo5T7jtcmMqiAQQtGmgN1EWkuS"),
    "time_staking": os.getenv("TIME_STAKING", "261110"),
    "value_stake": os.getenv("VALUE_STAKE", "0.1e+18"),
    "reinvest": os.getenv("REINVEST", "50"),
    "fee": os.getenv("FEE", "0.05e+18"),
    "stake_token_name": os.getenv("STAKE_TOKEN_NAME", "tKEL"),
}


# ============================================================================
# Data Classes
# ============================================================================

@dataclass
class ApiResponse:
    """Wrapper for API response."""
    status_code: int
    data: Any
    error_msg: str
    status: str
    response_time: float
    raw_response: requests.Response

    @property
    def is_ok(self) -> bool:
        return self.status == "ok"

    @property
    def is_bad(self) -> bool:
        return self.status == "bad"


# ============================================================================
# API Client
# ============================================================================

class CellframeApiClient:
    """
    Client for Cellframe Wallet Web3 API.
    
    Usage:
        client = CellframeApiClient()
        response = client.connect()
        networks = client.get_networks(response.data['id'])
    """
    
    def __init__(self, base_url: str = BASE_URL, timeout: int = DEFAULT_TIMEOUT):
        self.base_url = base_url
        self.timeout = timeout
        self.session_id: Optional[str] = None
        self._session = requests.Session()
    
    def _request(self, method: str, **params) -> ApiResponse:
        """
        Make API request.
        
        @param method: API method name
        @param params: Additional query parameters
        @return: ApiResponse object
        """
        params["method"] = method
        
        try:
            response = self._session.get(
                self.base_url,
                params=params,
                timeout=self.timeout
            )
            response_time = response.elapsed.total_seconds() * 1000  # ms
            
            json_data = response.json()
            
            return ApiResponse(
                status_code=response.status_code,
                data=json_data.get("data", ""),
                error_msg=json_data.get("errorMsg", ""),
                status=json_data.get("status", ""),
                response_time=response_time,
                raw_response=response
            )
        except requests.exceptions.RequestException as e:
            raise ConnectionError(f"Failed to connect to API: {e}")
        except ValueError as e:
            raise ValueError(f"Invalid JSON response: {e}")
    
    # ========================================================================
    # Connection Methods
    # ========================================================================
    
    def connect(self) -> ApiResponse:
        """Connect to wallet dashboard."""
        response = self._request("Connect")
        if response.is_ok and isinstance(response.data, dict):
            self.session_id = response.data.get("id")
        return response
    
    # ========================================================================
    # Network Methods
    # ========================================================================
    
    def get_networks(self, session_id: Optional[str] = None) -> ApiResponse:
        """Get list of networks."""
        return self._request("GetNetworks", id=session_id or self.session_id)
    
    # ========================================================================
    # Wallet Methods
    # ========================================================================
    
    def get_wallets(self, session_id: Optional[str] = None) -> ApiResponse:
        """Get list of wallets."""
        return self._request("GetWallets", id=session_id or self.session_id)
    
    def get_data_wallet(self, wallet_name: str, net: str, 
                        session_id: Optional[str] = None) -> ApiResponse:
        """Get wallet data for specific network."""
        return self._request(
            "GetDataWallet",
            id=session_id or self.session_id,
            walletName=wallet_name,
            net=net
        )
    
    # ========================================================================
    # Version/Info Methods
    # ========================================================================
    
    def get_versions(self, session_id: Optional[str] = None) -> ApiResponse:
        """Get version information."""
        return self._request("GetVersions", id=session_id or self.session_id)
    
    def get_fee(self, net: str, session_id: Optional[str] = None) -> ApiResponse:
        """Get network fee."""
        return self._request(
            "GetFee",
            id=session_id or self.session_id,
            net=net
        )
    
    def get_list_keys(self, net: str, session_id: Optional[str] = None) -> ApiResponse:
        """Get list of keys for network."""
        return self._request(
            "GetListKeys",
            id=session_id or self.session_id,
            net=net
        )
    
    # ========================================================================
    # Transaction Methods
    # ========================================================================
    
    def send_transaction(self, net: str, wallet_name: str, to_addr: str,
                         token_name: str, value: str,
                         session_id: Optional[str] = None) -> ApiResponse:
        """Send a transaction."""
        return self._request(
            "SendTransaction",
            id=session_id or self.session_id,
            net=net,
            walletName=wallet_name,
            toAddr=to_addr,
            tokenName=token_name,
            value=value
        )
    
    def get_transactions(self, addr: str, 
                         session_id: Optional[str] = None) -> ApiResponse:
        """Get transactions for address."""
        return self._request(
            "GetTransactions",
            id=session_id or self.session_id,
            addr=addr
        )
    
    def get_queue_hash(self, net: str, wallet_name: str, id_queue: str,
                       session_id: Optional[str] = None) -> ApiResponse:
        """Get queue hash."""
        return self._request(
            "GetQueueHash",
            id=session_id or self.session_id,
            net=net,
            walletName=wallet_name,
            idQueue=id_queue
        )
    
    def remove_item_queue(self, net: str, wallet_name: str, id_queue: str,
                          queue_type: str = "tx",
                          session_id: Optional[str] = None) -> ApiResponse:
        """Remove item from queue."""
        return self._request(
            "RemoveItemQueue",
            id=session_id or self.session_id,
            net=net,
            walletName=wallet_name,
            idQueue=id_queue,
            type=queue_type
        )
    
    # ========================================================================
    # Mempool/Ledger Methods
    # ========================================================================
    
    def get_mempool_list(self, net: str, 
                         session_id: Optional[str] = None) -> ApiResponse:
        """Get mempool list."""
        return self._request(
            "GetMempoolList",
            id=session_id or self.session_id,
            net=net
        )
    
    def get_mempool_tx_hash(self, net: str, hash_tx: str,
                            session_id: Optional[str] = None) -> ApiResponse:
        """Get mempool transaction by hash."""
        return self._request(
            "GetMempoolTxHash",
            id=session_id or self.session_id,
            net=net,
            hashTx=hash_tx
        )
    
    def get_ledger_tx_hash(self, net: str, hash_tx: str,
                           session_id: Optional[str] = None) -> ApiResponse:
        """Get ledger transaction by hash."""
        return self._request(
            "GetLedgerTxHash",
            id=session_id or self.session_id,
            net=net,
            hashTx=hash_tx
        )
    
    # ========================================================================
    # Staking Methods
    # ========================================================================
    
    def stake_lock_hold(self, net: str, wallet_name: str, token_name: str,
                        time_staking: str, value: str, reinvest: str,
                        stake_no_base_flag: bool = False,
                        session_id: Optional[str] = None) -> ApiResponse:
        """Create stake lock hold."""
        params = {
            "id": session_id or self.session_id,
            "net": net,
            "walletName": wallet_name,
            "tokenName": token_name,
            "timeStaking": time_staking,
            "value": value,
            "reinvest": reinvest,
        }
        if stake_no_base_flag:
            params["stakeNoBaseFlag"] = ""
        
        return self._request("StakeLockHold", **params)


# ============================================================================
# Pytest Fixtures
# ============================================================================

@pytest.fixture(scope="session")
def api_client() -> CellframeApiClient:
    """Create API client instance."""
    return CellframeApiClient()


@pytest.fixture(scope="session")
def connected_client(api_client: CellframeApiClient) -> CellframeApiClient:
    """
    Create connected API client.
    
    NOTE: This requires manual confirmation in the wallet dashboard!
    """
    response = api_client.connect()
    if not response.is_ok:
        pytest.skip("Failed to connect to wallet. Is the wallet running?")
    return api_client


@pytest.fixture(scope="session")
def session_id(connected_client: CellframeApiClient) -> str:
    """Get session ID from connected client."""
    return connected_client.session_id


@pytest.fixture(scope="session")
def env_config() -> Dict[str, str]:
    """Get environment configuration."""
    return ENV_CONFIG


@pytest.fixture(scope="session")
def networks(connected_client: CellframeApiClient) -> list:
    """Get list of available networks."""
    response = connected_client.get_networks()
    if not response.is_ok:
        pytest.skip("Failed to get networks")
    return response.data


@pytest.fixture(scope="session")
def wallets(connected_client: CellframeApiClient) -> list:
    """Get list of available wallets."""
    response = connected_client.get_wallets()
    if not response.is_ok:
        pytest.skip("Failed to get wallets")
    return response.data


# ============================================================================
# Helper Functions
# ============================================================================

def is_valid_hex_hash(value: str, length: int = 64) -> bool:
    """Check if value is valid hex hash."""
    pattern = f"^0x[a-fA-F0-9]{{{length}}}$"
    return bool(re.match(pattern, value))


def assert_response_ok(response: ApiResponse) -> None:
    """Assert that response is OK."""
    assert response.status_code == 200, f"Expected 200, got {response.status_code}"
    assert response.status == "ok", f"Expected 'ok', got '{response.status}'"
    assert response.error_msg == "", f"Expected empty error, got '{response.error_msg}'"


def assert_response_bad(response: ApiResponse, expected_error: Optional[str] = None) -> None:
    """Assert that response is BAD (negative scenario)."""
    assert response.status_code == 200, f"Expected 200, got {response.status_code}"
    assert response.status == "bad", f"Expected 'bad', got '{response.status}'"
    if expected_error:
        assert response.error_msg == expected_error, \
            f"Expected '{expected_error}', got '{response.error_msg}'"

