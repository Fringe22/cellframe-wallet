#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Тестовый скрипт для проверки работы с удаленной нодой
"""

import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from remote_node_client import (
    RemoteNodeClient,
    RemoteNodeTransactionParser,
    get_transaction_history_from_remote_node,
    test_remote_node_connection,
    get_remote_node_networks,
    get_remote_node_wallets,
    test_remote_node_parsing,
    test_remote_node_wallets_and_networks
)

def test_basic_functionality():
    """Тестирует базовую функциональность модуля"""
    print("=== Тестирование базовой функциональности ===")
    
    # Тест парсинга
    print("\n1. Тест парсинга ответа от удаленной ноды:")
    parsed_transactions = test_remote_node_parsing()
    print(f"Парсинг завершен, получено {len(parsed_transactions)} транзакций")
    
    # Тест соединения
    print("\n2. Тест соединения с удаленной нодой:")
    connection_result = test_remote_node_connection()
    print(f"Результат соединения: {connection_result}")
    
    # Тест получения сетей
    print("\n3. Тест получения списка сетей:")
    networks = get_remote_node_networks()
    print(f"Доступные сети: {networks}")
    
    # Тест получения кошельков
    print("\n4. Тест получения списка кошельков:")
    wallets = get_remote_node_wallets()
    print(f"Доступные кошельки: {wallets}")
    
    # Тест встроенной функции для кошельков и сетей
    print("\n5. Тест встроенной функции для кошельков и сетей:")
    test_remote_node_wallets_and_networks()

def test_transaction_history():
    """Тестирует получение истории транзакций"""
    print("\n=== Тестирование истории транзакций ===")
    
    # Тестовый адрес из примера
    test_address = "Rj7J7MiX2bWy8sNyXpxCHa7WTTmUvzBfXiDXJrrwYd47g5VT9jLezcqd3n6ucTKf9pxUDhXPApXMXUz4RKn3x6qj1b69gkCrXfsWTDx5"
    
    print(f"Получение истории для адреса: {test_address[:50]}...")
    
    transactions = get_transaction_history_from_remote_node(test_address, "Backbone", 10, 0)
    
    if transactions:
        print(f"Получено {len(transactions)} транзакций:")
        for i, tx in enumerate(transactions[:5]):  # Показываем первые 5
            print(f"  {i+1}. {tx.get('type', 'N/A')} - {tx.get('amount', '0')} {tx.get('token', 'N/A')}")
            print(f"      Хеш: {tx.get('hash', 'N/A')[:20]}...")
            print(f"      Дата: {tx.get('date', 'N/A')}")
            print(f"      Статус: {tx.get('status', 'N/A')}")
    else:
        print("Транзакции не получены")

def test_error_handling():
    """Тестирует обработку ошибок"""
    print("\n=== Тестирование обработки ошибок ===")
    
    # Тест с неправильным адресом
    print("1. Тест с неправильным адресом:")
    transactions = get_transaction_history_from_remote_node("invalid_address", "Backbone", 10, 0)
    print(f"Результат с неправильным адресом: {len(transactions)} транзакций")
    
    # Тест с пустым адресом
    print("2. Тест с пустым адресом:")
    transactions = get_transaction_history_from_remote_node("", "Backbone", 10, 0)
    print(f"Результат с пустым адресом: {len(transactions)} транзакций")

def test_client_directly():
    """Тестирует клиент напрямую"""
    print("\n=== Тестирование клиента напрямую ===")
    
    client = RemoteNodeClient()
    
    # Тест соединения
    print("1. Тест соединения:")
    connection_result = client.test_connection()
    print(f"Результат: {connection_result}")
    
    # Тест получения истории
    print("2. Тест получения истории:")
    test_address = "Rj7J7MiX2bWy8sNyXpxCHa7WTTmUvzBfXiDXJrrwYd47g5VT9jLezcqd3n6ucTKf9pxUDhXPApXMXUz4RKn3x6qj1b69gkCrXfsWTDx5"
    
    raw_response = client.get_transaction_history(test_address, "Backbone", 5, 0)
    print(f"Тип ответа: {type(raw_response)}")
    print(f"Ключи в ответе: {list(raw_response.keys()) if isinstance(raw_response, dict) else 'Не словарь'}")
    
    if "error" in raw_response:
        print(f"Ошибка в ответе: {raw_response['error']}")
    elif "result" in raw_response:
        print(f"Результат получен, тип: {type(raw_response['result'])}")
    
    # Тест получения кошельков
    print("3. Тест получения кошельков:")
    wallets_response = client.get_wallet_list()
    print(f"Тип ответа кошельков: {type(wallets_response)}")
    if "result" in wallets_response:
        print(f"Результат получен, тип: {type(wallets_response['result'])}")
    
    # Тест получения сетей
    print("4. Тест получения сетей:")
    networks_response = client.get_networks_list()
    print(f"Тип ответа сетей: {type(networks_response)}")
    if "result" in networks_response:
        print(f"Результат получен, тип: {type(networks_response['result'])}")
        print(f"Содержимое: {networks_response['result']}")

def main():
    """Основная функция тестирования"""
    print("🚀 Запуск тестов модуля remote_node_client")
    print("=" * 50)
    
    try:
        test_basic_functionality()
        test_transaction_history()
        test_error_handling()
        test_client_directly()
        
        print("\n✅ Все тесты завершены!")
        
    except Exception as e:
        print(f"\n❌ Ошибка во время тестирования: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    main() 