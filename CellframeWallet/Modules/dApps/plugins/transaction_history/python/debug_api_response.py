#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Отладочный скрипт для анализа структуры ответа от API
"""

import json
from remote_node_client import RemoteNodeClient

def debug_api_response():
    """Детальный анализ ответа от API"""
    print("=== Анализ структуры ответа от API ===")
    
    client = RemoteNodeClient()
    
    # Тестовый адрес
    test_address = "Rj7J7MiX2bWy8sNyXpxCHa7WTTmUvzBfXiDXJrrwYd47g5VT9jLezcqd3n6ucTKf9pxUDhXPApXMXUz4RKn3x6qj1b69gkCrXfsWTDx5"
    
    try:
        response = client.get_transaction_history(test_address, "Backbone", 5, 0)
        
        print(f"Тип ответа: {type(response)}")
        print(f"Ключи в ответе: {list(response.keys())}")
        
        if "result" in response:
            result = response["result"]
            print(f"\nТип result: {type(result)}")
            print(f"Длина result: {len(result) if isinstance(result, list) else 'N/A'}")
            
            if isinstance(result, list):
                for i, item in enumerate(result):
                    print(f"\nЭлемент {i}:")
                    print(f"  Тип: {type(item)}")
                    
                    if isinstance(item, dict):
                        print(f"  Ключи: {list(item.keys())}")
                        # Показываем первые несколько ключей
                        for key in list(item.keys())[:3]:
                            print(f"    {key}: {type(item[key])}")
                    elif isinstance(item, list):
                        print(f"  Длина списка: {len(item)}")
                        if len(item) > 0:
                            print(f"  Первый элемент: {type(item[0])}")
                            if isinstance(item[0], dict):
                                print(f"    Ключи: {list(item[0].keys())}")
                    else:
                        print(f"  Значение: {item}")
                        
            # Детальный анализ для поиска транзакций
            print(f"\n=== Поиск транзакций ===")
            
            def find_transactions(data, path=""):
                """Рекурсивно ищет транзакции в структуре данных"""
                if isinstance(data, dict):
                    if "hash" in data:
                        print(f"Найдена транзакция по пути: {path}")
                        print(f"  Ключи: {list(data.keys())}")
                        print(f"  Hash: {data.get('hash', 'N/A')}")
                        print(f"  Status: {data.get('status', 'N/A')}")
                        return [data]
                    
                    found = []
                    for key, value in data.items():
                        found.extend(find_transactions(value, f"{path}.{key}"))
                    return found
                    
                elif isinstance(data, list):
                    found = []
                    for i, item in enumerate(data):
                        found.extend(find_transactions(item, f"{path}[{i}]"))
                    return found
                    
                return []
            
            transactions = find_transactions(result, "result")
            print(f"\nВсего найдено транзакций: {len(transactions)}")
            
                         # Выводим JSON для первых нескольких элементов
            print(f"\n=== Полная структура (первые 2 элемента) ===")
            if isinstance(result, list) and len(result) >= 1:
                for i in range(min(2, len(result))):
                    print(f"\nЭлемент {i}:")
                    print(json.dumps(result[i], indent=2, ensure_ascii=False))
                    
                    # Если есть ошибки, покажем их
                    if isinstance(result[i], dict) and "errors" in result[i]:
                        print(f"\n!!! ОШИБКИ в элементе {i}:")
                        for error in result[i]["errors"]:
                            print(f"  - {error}")
                            
            # Попробуем разные варианты адресов для тестирования
            print(f"\n=== Тестирование с разными адресами ===")
            
            # Попробуем более простой тестовый адрес
            test_addresses = [
                "test_address",
                "Rj7J7MiX2bWy8sNyXpxCHa7WTTmUvzBfXiDXJrrwYd47g5VT9jLezcqd3n6ucTKf9pxUDhXPApXMXUz4RKn3x6qj1b69gkCrXfsWTDx5",
                ""
            ]
            
            for addr in test_addresses:
                if addr != test_address:  # Не повторяем тот же адрес
                    print(f"\nТестируем адрес: '{addr}'")
                    try:
                        test_response = client.get_transaction_history(addr, "Backbone", 2, 0)
                        if "result" in test_response and isinstance(test_response["result"], list):
                            if len(test_response["result"]) > 0:
                                first_item = test_response["result"][0]
                                if isinstance(first_item, dict) and "errors" in first_item:
                                    print(f"  Ошибки: {first_item['errors']}")
                                else:
                                    print(f"  Успешный ответ: {type(first_item)}")
                    except Exception as e:
                        print(f"  Ошибка запроса: {e}")
                    
        else:
            print("Ключ 'result' не найден в ответе")
            
    except Exception as e:
        print(f"Ошибка при анализе: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    debug_api_response() 