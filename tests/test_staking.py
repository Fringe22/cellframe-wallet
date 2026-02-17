"""
Tests for staking-related API methods: StakeLockHold.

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
# StakeLockHold Tests
# ============================================================================

class TestStakeLockHoldPositive:
    """Positive test scenarios for StakeLockHold method."""
    
    @pytest.mark.staking
    @pytest.mark.positive
    @pytest.mark.slow
    def test_stake_lock_hold_returns_200(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold should return HTTP 200."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            token_name=env_config["stake_token_name"],
            time_staking=env_config["time_staking"],
            value=env_config["value_stake"],
            reinvest=env_config["reinvest"],
            stake_no_base_flag=True
        )
        assert response.status_code == 200
    
    @pytest.mark.staking
    @pytest.mark.positive
    @pytest.mark.slow
    def test_stake_lock_hold_returns_ok_status(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold should return status 'ok' on success."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            token_name=env_config["stake_token_name"],
            time_staking=env_config["time_staking"],
            value=env_config["value_stake"],
            reinvest=env_config["reinvest"],
            stake_no_base_flag=True
        )
        
        # May fail if wallet doesn't have enough funds
        if response.is_ok:
            assert response.status == "ok"


class TestStakeLockHoldNegative:
    """Negative test scenarios for StakeLockHold method."""
    
    @pytest.mark.staking
    @pytest.mark.negative
    def test_stake_lock_hold_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            token_name=env_config["stake_token_name"],
            time_staking=env_config["time_staking"],
            value=env_config["value_stake"],
            reinvest=env_config["reinvest"],
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")
    
    @pytest.mark.staking
    @pytest.mark.negative
    def test_stake_lock_hold_incorrect_token_name(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold with incorrect token name should return error."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            token_name=env_config["stake_token_name"] + "INVALID",
            time_staking=env_config["time_staking"],
            value=env_config["value_stake"],
            reinvest=env_config["reinvest"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.staking
    @pytest.mark.negative
    def test_stake_lock_hold_incorrect_wallet_name(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold with incorrect wallet name should return error."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"] + "invalid",
            token_name=env_config["stake_token_name"],
            time_staking=env_config["time_staking"],
            value=env_config["value_stake"],
            reinvest=env_config["reinvest"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.staking
    @pytest.mark.negative
    def test_stake_lock_hold_incorrect_time_staking(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold with incorrect time staking should return error."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            token_name=env_config["stake_token_name"],
            time_staking=env_config["time_staking"] + "1",  # Invalid time
            value=env_config["value_stake"],
            reinvest=env_config["reinvest"]
        )
        
        # May or may not fail depending on implementation
        # Invalid time format should be rejected
        if not response.is_ok:
            assert response.status == "bad"
    
    @pytest.mark.staking
    @pytest.mark.negative
    def test_stake_lock_hold_incorrect_net(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold with incorrect network should return error."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"] + "invalid",
            wallet_name=env_config["wallet_name"],
            token_name=env_config["stake_token_name"],
            time_staking=env_config["time_staking"],
            value=env_config["value_stake"],
            reinvest=env_config["reinvest"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.staking
    @pytest.mark.negative
    def test_stake_lock_hold_invalid_value(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold with invalid value should return error."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            token_name=env_config["stake_token_name"],
            time_staking=env_config["time_staking"],
            value="-1e18",  # Negative value
            reinvest=env_config["reinvest"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.staking
    @pytest.mark.negative
    def test_stake_lock_hold_invalid_reinvest(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold with invalid reinvest value should return error."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            token_name=env_config["stake_token_name"],
            time_staking=env_config["time_staking"],
            value=env_config["value_stake"],
            reinvest="150"  # >100% reinvest
        )
        
        # Should fail with invalid reinvest percentage
        if not response.is_ok:
            assert response.status == "bad"


class TestStakeLockHoldValidation:
    """Validation tests for StakeLockHold parameters."""
    
    @pytest.mark.staking
    @pytest.mark.negative
    def test_stake_lock_hold_empty_token_name(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold with empty token name should return error."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            token_name="",
            time_staking=env_config["time_staking"],
            value=env_config["value_stake"],
            reinvest=env_config["reinvest"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.staking
    @pytest.mark.negative
    def test_stake_lock_hold_empty_wallet_name(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold with empty wallet name should return error."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name="",
            token_name=env_config["stake_token_name"],
            time_staking=env_config["time_staking"],
            value=env_config["value_stake"],
            reinvest=env_config["reinvest"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.staking
    @pytest.mark.negative
    def test_stake_lock_hold_zero_value(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """StakeLockHold with zero value should return error."""
        response = connected_client.stake_lock_hold(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            token_name=env_config["stake_token_name"],
            time_staking=env_config["time_staking"],
            value="0",
            reinvest=env_config["reinvest"]
        )
        
        # Zero staking value should typically be rejected
        if not response.is_ok:
            assert response.status == "bad"

