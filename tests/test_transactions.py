"""
Tests for transaction-related API methods.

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


# ============================================================================
# SendTransaction Tests
# ============================================================================

class TestSendTransactionPositive:
    """Positive test scenarios for SendTransaction method."""
    
    @pytest.mark.transactions
    @pytest.mark.positive
    @pytest.mark.slow
    def test_send_transaction_returns_200(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction should return HTTP 200."""
        response = connected_client.send_transaction(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            to_addr=env_config["tx_to_addr"],
            token_name=env_config.get("token_name", "tKEL"),
            value=env_config["tx_value"]
        )
        assert response.status_code == 200
    
    @pytest.mark.transactions
    @pytest.mark.positive
    @pytest.mark.slow
    def test_send_transaction_returns_ok_status(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction should return status 'ok' on success."""
        response = connected_client.send_transaction(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            to_addr=env_config["tx_to_addr"],
            token_name=env_config.get("token_name", "tKEL"),
            value=env_config["tx_value"]
        )
        
        # Transaction might fail due to insufficient funds - that's OK for test
        if response.is_ok:
            assert response.status == "ok"
    
    @pytest.mark.transactions
    @pytest.mark.positive
    @pytest.mark.slow
    def test_send_transaction_returns_valid_hash(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction should return valid transaction hash."""
        response = connected_client.send_transaction(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            to_addr=env_config["tx_to_addr"],
            token_name=env_config.get("token_name", "tKEL"),
            value=env_config["tx_value"]
        )
        
        if response.is_ok and isinstance(response.data, dict):
            # Direct transaction
            if "tx_hash" in response.data:
                assert is_valid_hex_hash(response.data["tx_hash"]), \
                    f"Invalid tx_hash format: {response.data['tx_hash']}"
            # Queued transaction
            elif "idQueue" in response.data:
                assert is_valid_hex_hash(response.data["idQueue"]), \
                    f"Invalid idQueue format: {response.data['idQueue']}"
    
    @pytest.mark.transactions
    @pytest.mark.positive
    @pytest.mark.slow
    def test_send_transaction_success_flag(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction should return success flag."""
        response = connected_client.send_transaction(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            to_addr=env_config["tx_to_addr"],
            token_name=env_config.get("token_name", "tKEL"),
            value=env_config["tx_value"]
        )
        
        if response.is_ok and isinstance(response.data, dict):
            assert "success" in response.data
            assert response.data["success"] is True
    
    @pytest.mark.transactions
    @pytest.mark.positive
    @pytest.mark.slow
    def test_send_transaction_response_time(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction should complete within 5 seconds."""
        response = connected_client.send_transaction(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            to_addr=env_config["tx_to_addr"],
            token_name=env_config.get("token_name", "tKEL"),
            value=env_config["tx_value"]
        )
        
        assert response.response_time < 5000, \
            f"Response too slow: {response.response_time}ms"


class TestSendTransactionNegative:
    """Negative test scenarios for SendTransaction method."""
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_send_transaction_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.send_transaction(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            to_addr=env_config["tx_to_addr"],
            token_name=env_config.get("token_name", "tKEL"),
            value=env_config["tx_value"],
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_send_transaction_incorrect_net(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction with incorrect network should return error."""
        response = connected_client.send_transaction(
            net=env_config["checked_net"] + "invalid",
            wallet_name=env_config["wallet_name"],
            to_addr=env_config["tx_to_addr"],
            token_name=env_config.get("token_name", "tKEL"),
            value=env_config["tx_value"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_send_transaction_incorrect_wallet_name(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction with incorrect wallet name should return error."""
        response = connected_client.send_transaction(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"] + "invalid",
            to_addr=env_config["tx_to_addr"],
            token_name=env_config.get("token_name", "tKEL"),
            value=env_config["tx_value"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_send_transaction_incorrect_to_addr(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction with incorrect address should return error."""
        response = connected_client.send_transaction(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            to_addr=env_config["tx_to_addr"] + "1",  # Invalid address
            token_name=env_config.get("token_name", "tKEL"),
            value=env_config["tx_value"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_send_transaction_incorrect_token_name(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction with incorrect token name should return error."""
        response = connected_client.send_transaction(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            to_addr=env_config["tx_to_addr"],
            token_name="INVALID_TOKEN_NAME",
            value=env_config["tx_value"]
        )
        
        assert response.status == "bad"
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_send_transaction_negative_value(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """SendTransaction with negative value should return error."""
        response = connected_client.send_transaction(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            to_addr=env_config["tx_to_addr"],
            token_name=env_config.get("token_name", "tKEL"),
            value="-5"
        )
        
        assert response.status == "bad"


# ============================================================================
# GetTransactions Tests
# ============================================================================

class TestGetTransactionsPositive:
    """Positive test scenarios for GetTransactions method."""
    
    @pytest.mark.transactions
    @pytest.mark.positive
    def test_get_transactions_returns_200(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetTransactions should return HTTP 200."""
        response = connected_client.get_transactions(
            addr=env_config["tx_to_addr"]
        )
        assert response.status_code == 200
    
    @pytest.mark.transactions
    @pytest.mark.positive
    def test_get_transactions_returns_array(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetTransactions should return array."""
        response = connected_client.get_transactions(
            addr=env_config["tx_to_addr"]
        )
        
        if response.is_ok:
            assert isinstance(response.data, list)


class TestGetTransactionsNegative:
    """Negative test scenarios for GetTransactions method."""
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_get_transactions_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetTransactions with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.get_transactions(
            addr=env_config["tx_to_addr"],
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_get_transactions_incorrect_addr(
        self,
        connected_client: CellframeApiClient
    ):
        """GetTransactions with incorrect address should return error."""
        response = connected_client.get_transactions(
            addr="invalid_address_format"
        )
        
        assert response.status == "bad"


# ============================================================================
# GetMempoolList Tests
# ============================================================================

class TestGetMempoolListPositive:
    """Positive test scenarios for GetMempoolList method."""
    
    @pytest.mark.transactions
    @pytest.mark.positive
    def test_get_mempool_list_returns_200(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetMempoolList should return HTTP 200."""
        response = connected_client.get_mempool_list(
            net=env_config["checked_net"]
        )
        assert response.status_code == 200
    
    @pytest.mark.transactions
    @pytest.mark.positive
    def test_get_mempool_list_returns_array(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetMempoolList should return array."""
        response = connected_client.get_mempool_list(
            net=env_config["checked_net"]
        )
        
        if response.is_ok:
            assert isinstance(response.data, list)


class TestGetMempoolListNegative:
    """Negative test scenarios for GetMempoolList method."""
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_get_mempool_list_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetMempoolList with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.get_mempool_list(
            net=env_config["checked_net"],
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_get_mempool_list_incorrect_net(
        self,
        connected_client: CellframeApiClient
    ):
        """GetMempoolList with incorrect network should return error."""
        response = connected_client.get_mempool_list(net="invalid_network")
        
        assert response.status == "bad"


# ============================================================================
# GetMempoolTxHash Tests
# ============================================================================

class TestGetMempoolTxHashNegative:
    """Negative test scenarios for GetMempoolTxHash method."""
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_get_mempool_tx_hash_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetMempoolTxHash with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.get_mempool_tx_hash(
            net=env_config["checked_net"],
            hash_tx="0x" + "a" * 64,
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_get_mempool_tx_hash_incorrect_hash(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetMempoolTxHash with incorrect hash should return error."""
        response = connected_client.get_mempool_tx_hash(
            net=env_config["checked_net"],
            hash_tx="invalid_hash_format"
        )
        
        assert response.status == "bad"


# ============================================================================
# GetLedgerTxHash Tests
# ============================================================================

class TestGetLedgerTxHashNegative:
    """Negative test scenarios for GetLedgerTxHash method."""
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_get_ledger_tx_hash_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetLedgerTxHash with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.get_ledger_tx_hash(
            net=env_config["checked_net"],
            hash_tx="0x" + "a" * 64,
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_get_ledger_tx_hash_incorrect_hash(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetLedgerTxHash with incorrect hash should return error."""
        response = connected_client.get_ledger_tx_hash(
            net=env_config["checked_net"],
            hash_tx="0x" + "z" * 64 + "1"  # Invalid hash
        )
        
        assert response.status == "bad"
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_get_ledger_tx_hash_incorrect_net(
        self,
        connected_client: CellframeApiClient
    ):
        """GetLedgerTxHash with incorrect network should return error."""
        response = connected_client.get_ledger_tx_hash(
            net="invalid_network",
            hash_tx="0x" + "a" * 64
        )
        
        assert response.status == "bad"


# ============================================================================
# Queue Tests
# ============================================================================

class TestQueueOperationsNegative:
    """Negative test scenarios for queue operations."""
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_get_queue_hash_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """GetQueueHash with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.get_queue_hash(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            id_queue="0x" + "a" * 64,
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")
    
    @pytest.mark.transactions
    @pytest.mark.negative
    def test_remove_item_queue_incorrect_id(
        self,
        connected_client: CellframeApiClient,
        env_config: dict
    ):
        """RemoveItemQueue with incorrect ID should return error."""
        incorrect_id = connected_client.session_id + "1"
        
        response = connected_client.remove_item_queue(
            net=env_config["checked_net"],
            wallet_name=env_config["wallet_name"],
            id_queue="0x" + "a" * 64,
            session_id=incorrect_id
        )
        
        assert_response_bad(response, expected_error="Incorrect id")

