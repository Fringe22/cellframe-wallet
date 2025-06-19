#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Mempool Monitor Script

This script monitors the mempool by making periodic POST requests to a local server
and waits for a specific search value to appear in the response.
"""

import requests
import json
import time
import sys
import os
from datetime import datetime

# Configuration variables
NET = "Backbone"
SEARCH_VALUE = "Rj7J7MiX2bWy8sNyX8qX2YdooGuf5ojk9uBz8PVQb6v7CKdrhDbSX6H7wpjYFxWb8PiPtcMBFDLWA2nBD6Wcx62EyQYUXibPxKt1yUHf"
SERVER_URL = "http://127.0.0.1:12345"
REQUEST_INTERVAL = 5  # seconds between requests
OUTPUT_FILE = "mempool_result.json"


def make_mempool_request():
    """
    Make a POST request to the mempool endpoint
    
    Returns:
        dict: Response data as dictionary, or None if request failed
    """
    payload = {
        "method": "mempool",
        "params": [f"mempool;list;-net;{NET}"],
        "id": "1"
    }
    
    headers = {
        'Content-Type': 'application/json'
    }
    
    try:
        response = requests.post(
            SERVER_URL,
            data=json.dumps(payload),
            headers=headers,
            timeout=10
        )
        
        if response.status_code == 200:
            return response.json()
        else:
            print(f"Request failed with status code: {response.status_code}")
            return None
            
    except requests.exceptions.RequestException as e:
        print(f"Request error: {e}")
        return None


def search_in_response(response_data, search_value):
    """
    Search for a specific value in the response data
    
    Args:
        response_data (dict): The response data to search in
        search_value (str): The value to search for
        
    Returns:
        bool: True if the search value is found, False otherwise
    """
    if not response_data:
        return False
    
    # Convert response to string for searching
    response_str = json.dumps(response_data, ensure_ascii=False)
    return search_value in response_str


def save_result(data, filename):
    """
    Save the response data to a JSON file with formatting
    
    Args:
        data (dict): Data to save
        filename (str): Output filename
    """
    try:
        with open(filename, 'w', encoding='utf-8') as f:
            json.dump(
                data,
                f,
                ensure_ascii=False,
                indent=2,
                separators=(',', ': ')
            )
        print(f"Result saved to {filename}")
    except Exception as e:
        print(f"Error saving file: {e}")


def main():
    """
    Main function that runs the monitoring loop
    """
    print(f"Starting mempool monitoring...")
    print(f"Network: {NET}")
    print(f"Searching for: {SEARCH_VALUE[:50]}...")
    print(f"Server: {SERVER_URL}")
    print(f"Request interval: {REQUEST_INTERVAL} seconds")
    print("-" * 60)
    
    request_count = 0
    
    while True:
        request_count += 1
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        
        print(f"[{timestamp}] Making request #{request_count}...")
        
        # Make the request
        response_data = make_mempool_request()
        
        if response_data:
            # Check if our search value is in the response
            if search_in_response(response_data, SEARCH_VALUE):
                print(f"✓ Found search value in response!")
                
                # Add metadata to the response
                result_data = {
                    "timestamp": timestamp,
                    "search_value": SEARCH_VALUE,
                    "network": NET,
                    "request_count": request_count,
                    "response": response_data
                }
                
                # Save to file
                save_result(result_data, OUTPUT_FILE)
                
                print(f"Monitoring completed successfully after {request_count} requests.")
                sys.exit(0)
            else:
                print("Search value not found, continuing monitoring...")
        else:
            print("Failed to get response, retrying...")
        
        # Wait before next request
        time.sleep(REQUEST_INTERVAL)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\nMonitoring stopped by user (Ctrl+C)")
        sys.exit(0)
    except Exception as e:
        print(f"Unexpected error: {e}")
        sys.exit(1) 