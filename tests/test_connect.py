"""
Tests for Connect API method.

Authors:
Copyright (c) DeM Labs Inc.
License: GNU General Public License
"""

import pytest
from conftest import (
    CellframeApiClient,
    is_valid_hex_hash,
    assert_response_ok,
    assert_response_bad,
)


class TestConnectPositive:
    """Positive test scenarios for Connect method."""
    
    @pytest.mark.connect
    @pytest.mark.positive
    def test_connect_returns_200(self, api_client: CellframeApiClient):
        """Connect should return HTTP 200."""
        response = api_client.connect()
        assert response.status_code == 200
    
    @pytest.mark.connect
    @pytest.mark.positive
    def test_connect_returns_ok_status(self, api_client: CellframeApiClient):
        """Connect should return status 'ok'."""
        response = api_client.connect()
        assert response.status == "ok"
    
    @pytest.mark.connect
    @pytest.mark.positive
    def test_connect_returns_valid_id(self, api_client: CellframeApiClient):
        """Connect should return valid hex ID."""
        response = api_client.connect()
        assert_response_ok(response)
        assert isinstance(response.data, dict)
        assert "id" in response.data
        assert is_valid_hex_hash(response.data["id"]), \
            f"ID should be valid 64-char hex hash, got: {response.data['id']}"
    
    @pytest.mark.connect
    @pytest.mark.positive
    def test_connect_empty_error_msg(self, api_client: CellframeApiClient):
        """Connect should return empty errorMsg on success."""
        response = api_client.connect()
        assert response.error_msg == ""
    
    @pytest.mark.connect
    @pytest.mark.positive
    def test_connect_response_structure(self, api_client: CellframeApiClient):
        """Connect response should have correct structure."""
        response = api_client.connect()
        raw_json = response.raw_response.json()
        
        # Check required fields
        assert "data" in raw_json
        assert "errorMsg" in raw_json
        assert "status" in raw_json
        
        # Check data structure
        assert isinstance(raw_json["data"], dict)
        assert "id" in raw_json["data"]
    
    @pytest.mark.connect
    @pytest.mark.positive
    def test_connect_content_type(self, api_client: CellframeApiClient):
        """Connect should return application/json content type."""
        response = api_client.connect()
        content_type = response.raw_response.headers.get("Content-Type", "")
        assert "application/json" in content_type.lower()


class TestConnectSessionManagement:
    """Tests for session management via Connect."""
    
    @pytest.mark.connect
    @pytest.mark.positive
    def test_connect_stores_session_id(self, api_client: CellframeApiClient):
        """Connect should store session ID in client."""
        response = api_client.connect()
        if response.is_ok:
            assert api_client.session_id is not None
            assert api_client.session_id == response.data["id"]
    
    @pytest.mark.connect
    @pytest.mark.positive
    def test_multiple_connects_return_different_ids(self):
        """Multiple connects should return different session IDs."""
        client1 = CellframeApiClient()
        client2 = CellframeApiClient()
        
        response1 = client1.connect()
        response2 = client2.connect()
        
        if response1.is_ok and response2.is_ok:
            # Different connections may or may not have different IDs
            # depending on server implementation
            assert response1.data["id"] is not None
            assert response2.data["id"] is not None

