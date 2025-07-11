#!/usr/bin/env python3
"""
Тестовый скрипт для проверки всех исправлений в Transaction History плагине
"""

import sys
import os

def test_imports():
    """Тестирование импорта всех модулей"""
    print("=" * 60)
    print("TESTING MODULE IMPORTS")
    print("=" * 60)
    
    try:
        # Тест основных модулей
        print("1. Testing cellframe_cli import...")
        from cellframe_cli import CellframeCLI, get_wallet_list, get_networks
        print("✅ cellframe_cli imported successfully")
        
        print("2. Testing transaction_parser import...")
        from transaction_parser import TransactionParser, TransactionHistoryItem
        print("✅ transaction_parser imported successfully")
        
        print("3. Testing transaction_history import...")
        from transaction_history import (
            TransactionHistory, 
            get_transaction_history_for_qml,
            test_simple_transaction_history
        )
        print("✅ transaction_history imported successfully")
        
        print("4. Testing test_module import...")
        from test_module import test_for_qml, get_module_status
        print("✅ test_module imported successfully")
        
        print("\n✅ ALL IMPORTS SUCCESSFUL!")
        return True
        
    except Exception as e:
        print(f"❌ IMPORT ERROR: {str(e)}")
        return False

def test_qml_functions():
    """Тестирование функций, используемых в QML"""
    print("\n" + "=" * 60)
    print("TESTING QML FUNCTIONS")
    print("=" * 60)
    
    try:
        # Импорт всех функций
        from transaction_history import (
            test_simple_transaction_history,
            get_wallets_for_history_qml,
            get_transaction_history_for_qml,
            init_transaction_history
        )
        from cellframe_cli import get_wallet_list, get_networks, test_cli_connection
        from test_module import test_for_qml, get_module_status
        
        print("1. Testing test_simple_transaction_history...")
        result = test_simple_transaction_history()
        print(f"   Result: {result}")
        
        print("2. Testing test_for_qml...")
        result = test_for_qml()
        print(f"   Result: {result}")
        
        print("3. Testing get_module_status...")
        result = get_module_status()
        print(f"   Result: {result}")
        
        print("4. Testing test_cli_connection...")
        result = test_cli_connection()
        print(f"   Result: {result}")
        
        print("5. Testing get_wallet_list...")
        result = get_wallet_list()
        print(f"   Result: {result[:3] if len(result) > 3 else result}...")
        
        print("6. Testing get_networks...")
        result = get_networks()
        print(f"   Result: {result}")
        
        print("7. Testing init_transaction_history...")
        result = init_transaction_history()
        print(f"   Result: {result}")
        
        print("8. Testing get_wallets_for_history_qml...")
        result = get_wallets_for_history_qml()
        print(f"   Result: {result[:3] if len(result) > 3 else result}...")
        
        print("9. Testing get_transaction_history_for_qml with empty params...")
        result = get_transaction_history_for_qml("", "")
        print(f"   Result: {result[:2] if len(result) > 2 else result}...")
        
        print("\n✅ ALL QML FUNCTIONS WORKING!")
        return True
        
    except Exception as e:
        print(f"❌ QML FUNCTION ERROR: {str(e)}")
        import traceback
        traceback.print_exc()
        return False

def main():
    """Основная функция тестирования"""
    print("Transaction History Plugin - Test Suite")
    print("Testing all fixes for PyOtherSide integration")
    
    # Тест импорта
    imports_ok = test_imports()
    
    # Тест QML функций
    qml_ok = test_qml_functions()
    
    # Общий результат
    print("\n" + "=" * 60)
    print("FINAL RESULTS:")
    print("=" * 60)
    print(f"Imports: {'✅ PASS' if imports_ok else '❌ FAIL'}")
    print(f"QML Functions: {'✅ PASS' if qml_ok else '❌ FAIL'}")
    
    if imports_ok and qml_ok:
        print("\n🎉 ALL TESTS PASSED! Plugin ready for QML integration.")
    else:
        print("\n❌ Some tests failed. Check the output above.")
    
    return imports_ok and qml_ok

if __name__ == "__main__":
    success = main()
    sys.exit(0 if success else 1) 