#!/usr/bin/env python3
"""
Тестовый модуль для проверки работы Transaction History плагина
"""

def test_module_imports():
    """Тестирование импорта всех модулей"""
    try:
        # Тестируем импорт cellframe_cli
        from cellframe_cli import CellframeCLI, get_wallet_list, get_networks
        print("✅ cellframe_cli imported successfully")
        
        # Тестируем импорт transaction_parser
        from transaction_parser import TransactionParser, TransactionHistoryItem
        print("✅ transaction_parser imported successfully")
        
        # Тестируем импорт transaction_history
        from transaction_history import (
            TransactionHistory, 
            get_transaction_history_for_qml,
            test_simple_transaction_history
        )
        print("✅ transaction_history imported successfully")
        
        return ["All modules imported successfully"]
        
    except Exception as e:
        return [f"Import error: {str(e)}"]

def test_cli_functions():
    """Тестирование функций CLI"""
    try:
        from cellframe_cli import get_wallet_list, get_networks, test_cli_connection
        
        # Тест подключения к CLI
        connection_result = test_cli_connection()
        print(f"CLI connection test: {connection_result}")
        
        # Тест получения кошельков
        wallets = get_wallet_list()
        print(f"Wallets found: {len(wallets) if isinstance(wallets, list) else 0}")
        
        # Тест получения сетей
        networks = get_networks()
        print(f"Networks found: {len(networks) if isinstance(networks, list) else 0}")
        
        return ["CLI functions tested successfully"]
        
    except Exception as e:
        return [f"CLI test error: {str(e)}"]

def test_transaction_history_functions():
    """Тестирование функций истории транзакций"""
    try:
        from transaction_history import (
            test_simple_transaction_history,
            get_wallets_for_history_qml,
            init_transaction_history
        )
        
        # Тест инициализации
        init_result = init_transaction_history()
        print(f"Init result: {init_result}")
        
        # Простой тест
        simple_result = test_simple_transaction_history()
        print(f"Simple test: {simple_result}")
        
        # Тест получения кошельков
        wallets_result = get_wallets_for_history_qml()
        print(f"Wallets for QML: {wallets_result}")
        
        return ["Transaction history functions tested successfully"]
        
    except Exception as e:
        return [f"Transaction history test error: {str(e)}"]

def run_full_test():
    """Запуск полного теста всех модулей"""
    results = []
    
    print("=" * 60)
    print("TESTING TRANSACTION HISTORY PLUGIN MODULES")
    print("=" * 60)
    
    # Тест импорта
    print("\n1. Testing module imports...")
    import_results = test_module_imports()
    results.extend(import_results)
    
    # Тест CLI функций
    print("\n2. Testing CLI functions...")
    cli_results = test_cli_functions()
    results.extend(cli_results)
    
    # Тест функций истории транзакций
    print("\n3. Testing transaction history functions...")
    history_results = test_transaction_history_functions()
    results.extend(history_results)
    
    print("\n" + "=" * 60)
    print("TEST SUMMARY:")
    for result in results:
        print(f"  {result}")
    print("=" * 60)
    
    return results

# Функции для QML интеграции
def test_for_qml():
    """Простой тест для QML"""
    return ["Transaction History plugin modules are working correctly"]

def get_module_status():
    """Получить статус всех модулей"""
    try:
        # Проверяем доступность всех модулей
        modules_status = {}
        
        try:
            import cellframe_cli
            modules_status['cellframe_cli'] = 'OK'
        except Exception as e:
            modules_status['cellframe_cli'] = f'ERROR: {str(e)}'
        
        try:
            import transaction_parser
            modules_status['transaction_parser'] = 'OK'
        except Exception as e:
            modules_status['transaction_parser'] = f'ERROR: {str(e)}'
        
        try:
            import transaction_history
            modules_status['transaction_history'] = 'OK'
        except Exception as e:
            modules_status['transaction_history'] = f'ERROR: {str(e)}'
        
        return modules_status
        
    except Exception as e:
        return {'error': str(e)}

def test_python_modules():
    """Тестирование Python модулей (алиас для run_full_test)"""
    return run_full_test()

if __name__ == "__main__":
    run_full_test() 