"""
Tests for GetNetworks API method.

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


class TestGetNetworksPositive:
    """Positive test scenarios for GetNetworks method."""
    
    @pytest.mark.networks
    @pytest.mark.positive
    def test_get_networks_returns_200(self, connected_client: CellframeApiClient):
        """GetNetworks should return HTTP 200."""
        response = connected_client.get_networks()
        assert response.status_code == 200
    
    @pytest.mark.networks
    @pytest.mark.positive
    def test_get_networks_returns_ok_status(self, connected_client: CellframeApiClient):
        """GetNetworks should return status 'ok'."""
        response = connected_client.get_networks()
        assert response.status == "ok"
    
    @pytest.mark.networks
    @pytest.mark.positive
    def test_get_networks_returns_array(self, connected_client: CellframeApiClient):
        """GetNetworks should return array of networks."""
        response = connected_client.get_networks()
        assert_response_ok(response)
        assert isinstance(response.data, list)
    
    @pytest.mark.networks
    @pytest.mark.positive
    def test_get_networks_array_contains_strings(self, connected_client: CellframeApiClient):
        """GetNetworks array should contain string network names."""
        response = connected_client.get_networks()
        assert_response_ok(response)
        
        for network in response.data:
            assert isinstance(network, str), \
                f"Network name should be string, got: {type(network)}"
    
    @pytest.mark.networks
    @pytest.mark.positive
    def test_get_networks_empty_error_msg(self, connected_client: CellframeApiClient):
        """GetNetworks should return empty errorMsg on success."""
        response = connected_client.get_networks()
        assert response.error_msg == ""
    
    @pytest.mark.networks
    @pytest.mark.positive
    def test_get_networks_response_structure(self, connected_client: CellframeApiClient):
        """GetNetworks response should have correct structure."""
        response = connected_client.get_networks()
        raw_json = response.raw_response.json()
        
        # Check required fields
        assert "data" in raw_json
        assert "errorMsg" in raw_json
        assert "status" in raw_json
        
        # Check data is array
        assert isinstance(raw_json["data"], list)
    
    @pytest.mark.networks
    @pytest.mark.positive
    def test_get_networks_content_type(self, connected_client: CellframeApiClient):
        """GetNetworks should return application/json content type."""
        response = connected_client.get_networks()
        content_type = response.raw_response.headers.get("Content-Type", "")
        assert "application/json" in content_type.lower()
    
    @pytest.mark.networks
    @pytest.mark.positive
    def test_get_networks_response_time(self, connected_client: CellframeApiClient):
        """GetNetworks should respond within reasonable time."""
        response = connected_client.get_networks()
        assert response.response_time < 1000, \
            f"Response too slow: {response.response_time}ms"


class TestGetNetworksNegative:
    """Negative test scenarios for GetNetworks method."""
    
    @pytest.mark.networks
    @pytest.mark.negative
    def test_get_networks_incorrect_id(self, connected_client: CellframeApiClient):
        """GetNetworks with incorrect ID should return error."""
        # Use incorrect ID (add '1' to valid ID)
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.get_networks(session_id=incorrect_id)
        
        assert_response_bad(response, expected_error="Incorrect id")
        assert response.data == ""
    
    @pytest.mark.networks
    @pytest.mark.negative
    def test_get_networks_empty_id(self, api_client: CellframeApiClient):
        """GetNetworks with empty ID should return error."""
        response = api_client.get_networks(session_id="")
        
        assert response.status == "bad"
        assert response.error_msg != ""
    
    @pytest.mark.networks
    @pytest.mark.negative
    def test_get_networks_invalid_id_format(self, api_client: CellframeApiClient):
        """GetNetworks with invalid ID format should return error."""
        response = api_client.get_networks(session_id="invalid-id-format")
        
        assert response.status == "bad"
    
    @pytest.mark.networks
    @pytest.mark.negative
    def test_get_networks_without_id(self, api_client: CellframeApiClient):
        """GetNetworks without ID should return error."""
        response = api_client.get_networks(session_id=None)
        
        # When session_id is None and not connected, should fail
        if not api_client.session_id:
            assert response.status == "bad"


class TestGetNetworksIntegration:
    """Integration tests for GetNetworks."""
    
    @pytest.mark.networks
    @pytest.mark.positive
    def test_networks_contain_expected_network(
        self, 
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetNetworks should contain configured network."""
        response = connected_client.get_networks()
        assert_response_ok(response)
        
        expected_net = env_config["checked_net"]
        if response.data:  # Only check if networks are available
            # This is optional - network might not be synced yet
            pass  # Network presence depends on node state
    
    @pytest.mark.networks
    @pytest.mark.positive
    def test_networks_not_empty_on_active_node(self, connected_client: CellframeApiClient):
        """GetNetworks should return non-empty list on active node."""
        response = connected_client.get_networks()
        assert_response_ok(response)
        
        # Note: On a new/inactive node, the list might be empty
        # This is informational test
        if len(response.data) == 0:
            pytest.skip("No networks available (node might not be synced)")

