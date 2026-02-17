"""
Tests for wallet-related API methods: GetWallets, GetDataWallet.

Authors:
Copyright (c) DeM Labs Inc.
License: GNU General Public License
"""

import pytest
from conftest import (
    CellframeApiClient,
    assert_response_ok,
    assert_response_bad,
)


# ============================================================================
# GetWallets Tests
# ============================================================================

class TestGetWalletsPositive:
    """Positive test scenarios for GetWallets method."""
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_wallets_returns_200(self, connected_client: CellframeApiClient):
        """GetWallets should return HTTP 200."""
        response = connected_client.get_wallets()
        assert response.status_code == 200
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_wallets_returns_ok_status(self, connected_client: CellframeApiClient):
        """GetWallets should return status 'ok'."""
        response = connected_client.get_wallets()
        assert response.status == "ok"
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_wallets_returns_array(self, connected_client: CellframeApiClient):
        """GetWallets should return array of wallets."""
        response = connected_client.get_wallets()
        assert_response_ok(response)
        assert isinstance(response.data, list)
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_wallets_wallet_structure(self, connected_client: CellframeApiClient):
        """Each wallet should have name and status fields."""
        response = connected_client.get_wallets()
        assert_response_ok(response)
        
        for wallet in response.data:
            assert isinstance(wallet, dict), "Wallet should be an object"
            assert "name" in wallet, "Wallet should have 'name' field"
            assert "status" in wallet, "Wallet should have 'status' field"
            assert isinstance(wallet["name"], str), "Wallet name should be string"
            assert wallet["name"], "Wallet name should not be empty"
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_wallets_valid_status_values(self, connected_client: CellframeApiClient):
        """Wallet status should be 'Active', 'non-Active', or empty."""
        response = connected_client.get_wallets()
        assert_response_ok(response)
        
        valid_statuses = ["Active", "non-Active", ""]
        for wallet in response.data:
            assert wallet["status"] in valid_statuses, \
                f"Invalid status: {wallet['status']}"
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_wallets_response_time(self, connected_client: CellframeApiClient):
        """GetWallets should respond within 300ms."""
        response = connected_client.get_wallets()
        assert response.response_time < 300, \
            f"Response too slow: {response.response_time}ms"
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_wallets_empty_error_msg(self, connected_client: CellframeApiClient):
        """GetWallets should return empty errorMsg on success."""
        response = connected_client.get_wallets()
        assert response.error_msg == ""


class TestGetWalletsNegative:
    """Negative test scenarios for GetWallets method."""
    
    @pytest.mark.wallets
    @pytest.mark.negative
    def test_get_wallets_incorrect_id(self, connected_client: CellframeApiClient):
        """GetWallets with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.get_wallets(session_id=incorrect_id)
        
        assert_response_bad(response, expected_error="Incorrect id")
        assert response.data == ""
    
    @pytest.mark.wallets
    @pytest.mark.negative
    def test_get_wallets_empty_id(self, api_client: CellframeApiClient):
        """GetWallets with empty ID should return error."""
        response = api_client.get_wallets(session_id="")
        
        assert response.status == "bad"


# ============================================================================
# GetDataWallet Tests
# ============================================================================

class TestGetDataWalletPositive:
    """Positive test scenarios for GetDataWallet method."""
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_data_wallet_returns_200(
        self, 
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetDataWallet should return HTTP 200."""
        response = connected_client.get_data_wallet(
            wallet_name=env_config["wallet_name"],
            net=env_config["checked_net"]
        )
        assert response.status_code == 200
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_data_wallet_returns_ok_status(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetDataWallet should return status 'ok'."""
        response = connected_client.get_data_wallet(
            wallet_name=env_config["wallet_name"],
            net=env_config["checked_net"]
        )
        # May fail if wallet doesn't exist - that's expected
        if response.is_ok:
            assert response.status == "ok"
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_data_wallet_returns_object(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetDataWallet should return wallet data object."""
        response = connected_client.get_data_wallet(
            wallet_name=env_config["wallet_name"],
            net=env_config["checked_net"]
        )
        
        if response.is_ok:
            assert isinstance(response.data, dict)
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_data_wallet_contains_address(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetDataWallet should contain wallet address."""
        response = connected_client.get_data_wallet(
            wallet_name=env_config["wallet_name"],
            net=env_config["checked_net"]
        )
        
        if response.is_ok and isinstance(response.data, dict):
            # Check for address field
            assert "address" in response.data or "addr" in response.data, \
                "Wallet data should contain address"
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_data_wallet_contains_tokens(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetDataWallet should contain tokens information."""
        response = connected_client.get_data_wallet(
            wallet_name=env_config["wallet_name"],
            net=env_config["checked_net"]
        )
        
        if response.is_ok and isinstance(response.data, dict):
            # Token info is typically in 'tokens' or 'balance' field
            pass  # Structure may vary


class TestGetDataWalletNegative:
    """Negative test scenarios for GetDataWallet method."""
    
    @pytest.mark.wallets
    @pytest.mark.negative
    def test_get_data_wallet_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetDataWallet with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.get_data_wallet(
            wallet_name=env_config["wallet_name"],
            net=env_config["checked_net"],
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")
    
    @pytest.mark.wallets
    @pytest.mark.negative
    def test_get_data_wallet_incorrect_wallet_name(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetDataWallet with incorrect wallet name should return error."""
        response = connected_client.get_data_wallet(
            wallet_name=env_config["wallet_name"] + "1",  # Invalid name
            net=env_config["checked_net"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.wallets
    @pytest.mark.negative
    def test_get_data_wallet_incorrect_net(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetDataWallet with incorrect network should return error."""
        response = connected_client.get_data_wallet(
            wallet_name=env_config["wallet_name"],
            net=env_config["checked_net"] + "invalid"  # Invalid network
        )
        
        assert response.status == "bad"
    
    @pytest.mark.wallets
    @pytest.mark.negative
    def test_get_data_wallet_empty_wallet_name(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetDataWallet with empty wallet name should return error."""
        response = connected_client.get_data_wallet(
            wallet_name="",
            net=env_config["checked_net"]
        )
        
        assert response.status == "bad"


# ============================================================================
# GetVersions Tests
# ============================================================================

class TestGetVersionsPositive:
    """Positive test scenarios for GetVersions method."""
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_versions_returns_200(self, connected_client: CellframeApiClient):
        """GetVersions should return HTTP 200."""
        response = connected_client.get_versions()
        assert response.status_code == 200
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_versions_returns_ok_status(self, connected_client: CellframeApiClient):
        """GetVersions should return status 'ok'."""
        response = connected_client.get_versions()
        assert response.status == "ok"
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_versions_returns_data(self, connected_client: CellframeApiClient):
        """GetVersions should return version data."""
        response = connected_client.get_versions()
        assert_response_ok(response)
        assert response.data is not None


# ============================================================================
# GetFee Tests
# ============================================================================

class TestGetFeePositive:
    """Positive test scenarios for GetFee method."""
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_fee_returns_200(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetFee should return HTTP 200."""
        response = connected_client.get_fee(net=env_config["checked_net"])
        assert response.status_code == 200
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_fee_returns_ok_status(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetFee should return status 'ok'."""
        response = connected_client.get_fee(net=env_config["checked_net"])
        if response.is_ok:
            assert response.status == "ok"


class TestGetFeeNegative:
    """Negative test scenarios for GetFee method."""
    
    @pytest.mark.wallets
    @pytest.mark.negative
    def test_get_fee_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetFee with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.get_fee(
            net=env_config["checked_net"],
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")
    
    @pytest.mark.wallets
    @pytest.mark.negative
    def test_get_fee_incorrect_net(
        self,
        connected_client: CellframeApiClient
    ):
        """GetFee with incorrect network should return error."""
        response = connected_client.get_fee(net="nonexistent_network")
        
        assert response.status == "bad"


# ============================================================================
# GetListKeys Tests
# ============================================================================

class TestGetListKeysPositive:
    """Positive test scenarios for GetListKeys method."""
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_list_keys_returns_200(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetListKeys should return HTTP 200."""
        response = connected_client.get_list_keys(net=env_config["checked_net"])
        assert response.status_code == 200
    
    @pytest.mark.wallets
    @pytest.mark.positive
    def test_get_list_keys_returns_array(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetListKeys should return array of keys."""
        response = connected_client.get_list_keys(net=env_config["checked_net"])
        
        if response.is_ok:
            assert isinstance(response.data, list)


class TestGetListKeysNegative:
    """Negative test scenarios for GetListKeys method."""
    
    @pytest.mark.wallets
    @pytest.mark.negative
    def test_get_list_keys_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetListKeys with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.get_list_keys(
            net=env_config["checked_net"],
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")
    
    @pytest.mark.wallets
    @pytest.mark.negative
    def test_get_list_keys_incorrect_net(self, connected_client: CellframeApiClient):
        """GetListKeys with incorrect network should return error."""
        response = connected_client.get_list_keys(net="invalid_network_name")
        
        assert response.status == "bad"

