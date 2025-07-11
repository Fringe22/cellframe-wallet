#!/usr/bin/env python3
"""
Тестовый скрипт для проверки работы transaction_history функций
"""

import sys
import os

# Добавляем текущую папку в путь
current_dir = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, current_dir)

try:
    from demo_apps.transaction_history import (
        test_simple_transaction_history,
        test_transaction_history_with_args,
        get_transaction_history_for_qml,
        init_transaction_history
    )
    
    print("=== Тестирование transaction_history ===")
    
    # Тест 1: Простая функция без аргументов
    print("\n1. Тест простой функции:")
    result1 = test_simple_transaction_history()
    print(result1)
    
    # Тест 2: Функция с аргументами
    print("\n2. Тест функции с аргументами:")
    result2 = test_transaction_history_with_args("test_wallet", "test_network")
    print(result2)
    
    # Тест 3: Функция с null аргументами
    print("\n3. Тест функции с null аргументами:")
    result3 = test_transaction_history_with_args(None, None)
    print(result3)
    
    # Тест 4: Инициализация
    print("\n4. Тест инициализации:")
    result4 = init_transaction_history()
    print(result4)
    
    # Тест 5: Основная функция
    print("\n5. Тест основной функции:")
    result5 = get_transaction_history_for_qml("test_wallet", "test_network")
    print(result5[:3])  # Показываем первые 3 результата
    
    print("\n=== Тестирование завершено ===")
    
except Exception as e:
    print(f"Ошибка импорта или выполнения: {e}")
    import traceback
    traceback.print_exc() 