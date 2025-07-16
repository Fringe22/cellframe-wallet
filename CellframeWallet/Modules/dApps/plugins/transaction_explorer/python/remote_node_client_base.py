#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Base module for working with remote Cellframe node via HTTP API
Contains only the basic client functionality for making requests
"""

import json
import urllib.request
import urllib.parse
import urllib.error
from typing import Dict, Any, List
import logging

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class RemoteNodeClient:
    """Base client for working with remote Cellframe node"""
    
    def __init__(self, base_url: str = "http://rpc.cellframe.net"):
        """
        Initialize the client
        
        Args:
            base_url: Base URL of the remote node
        """
        self.base_url = base_url.rstrip('/')
        self.timeout = 30  # Request timeout in seconds
        
    def _make_request(self, method: str, params: List[str], request_id: str = "1") -> str:
        """
        Perform HTTP request to the remote node
        
        Args:
            method: API method
            params: Request parameters
            request_id: Request ID
            
        Returns:
            Raw JSON response from API as string
        """
        try:
            # Prepare request data
            request_data = {
                "method": method,
                "params": params,
                "id": request_id
            }
            
            # Convert to JSON
            json_data = json.dumps(request_data).encode('utf-8')
            
            # Create HTTP request
            request = urllib.request.Request(
                self.base_url,
                data=json_data,
                headers={
                    'Content-Type': 'application/json',
                    'Accept': 'application/json'
                }
            )
            
            # Execute request
            logger.info(f"Making request to {self.base_url} with method {method}")
            
            with urllib.request.urlopen(request, timeout=self.timeout) as response:
                response_data = response.read().decode('utf-8')
                return response_data
                
        except urllib.error.HTTPError as e:
            logger.error(f"HTTP Error: {e.code} - {e.reason}")
            error_response = {"error": f"HTTP Error: {e.code} - {e.reason}"}
            return json.dumps(error_response)
        except urllib.error.URLError as e:
            logger.error(f"URL Error: {e.reason}")
            error_response = {"error": f"Connection error: {e.reason}"}
            return json.dumps(error_response)
        except json.JSONDecodeError as e:
            logger.error(f"JSON Decode Error: {e}")
            error_response = {"error": f"Invalid JSON in request: {e}"}
            return json.dumps(error_response)
        except Exception as e:
            logger.error(f"Unexpected error: {e}")
            error_response = {"error": f"Unexpected error: {e}"}
            return json.dumps(error_response) 