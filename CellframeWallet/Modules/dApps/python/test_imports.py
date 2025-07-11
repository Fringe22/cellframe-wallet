#!/usr/bin/env python3
"""
Тестовый скрипт для проверки импортов всех модулей
"""

import sys
import os

# Добавляем текущую папку в путь
current_dir = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, current_dir)

print("=== Тестирование импортов ===")
print(f"Python path: {sys.path}")
print(f"Current directory: {current_dir}")

# Тест 1: Основные модули
print("\n1. Тестирование основных модулей:")
try:
    import cellframe_cli
    print("✅ cellframe_cli импортирован успешно")
except Exception as e:
    print(f"❌ cellframe_cli: {e}")

try:
    from parsers import transaction_parser
    print("✅ parsers.transaction_parser импортирован успешно")
except Exception as e:
    print(f"❌ parsers.transaction_parser: {e}")

try:
    from parsers import wallet_parser
    print("✅ parsers.wallet_parser импортирован успешно")
except Exception as e:
    print(f"❌ parsers.wallet_parser: {e}")

# Тест 2: Demo apps
print("\n2. Тестирование demo apps:")
try:
    from demo_apps import transaction_history
    print("✅ demo_apps.transaction_history импортирован успешно")
except Exception as e:
    print(f"❌ demo_apps.transaction_history: {e}")

try:
    from demo_apps import balance_checker
    print("✅ demo_apps.balance_checker импортирован успешно")
except Exception as e:
    print(f"❌ demo_apps.balance_checker: {e}")

# Тест 3: Функции
print("\n3. Тестирование функций:")
try:
    from demo_apps.transaction_history import test_simple_transaction_history
    result = test_simple_transaction_history()
    print(f"✅ test_simple_transaction_history: {result}")
except Exception as e:
    print(f"❌ test_simple_transaction_history: {e}")

try:
    from demo_apps.transaction_history import get_transaction_history_for_qml
    result = get_transaction_history_for_qml("test", "test")
    print(f"✅ get_transaction_history_for_qml: {result[:2]}")
except Exception as e:
    print(f"❌ get_transaction_history_for_qml: {e}")

print("\n=== Тестирование завершено ===") 