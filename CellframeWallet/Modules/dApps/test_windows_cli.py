#!/usr/bin/env python3
"""
Тест для проверки работы cellframe-node-cli на Windows
"""

import os
import sys
import subprocess

def test_windows_cli():
    """Тест CLI для Windows"""
    print("=== Тест cellframe-node-cli для Windows ===")
    
    # Путь к CLI на Windows
    cli_path = r"C:\Program Files\cellframe-node\cellframe-node-cli.exe"
    
    print(f"Проверка пути: {cli_path}")
    
    # Проверить существование файла
    if os.path.exists(cli_path):
        print("✅ CLI найден!")
    else:
        print("❌ CLI не найден!")
        return False
    
    # Проверить доступность команды
    try:
        result = subprocess.run([cli_path, "help"], 
                              capture_output=True, 
                              text=True, 
                              timeout=10)
        
        if result.returncode == 0:
            print("✅ CLI команда help выполнена успешно!")
            print(f"Вывод (первые 200 символов): {result.stdout[:200]}...")
            return True
        else:
            print(f"❌ Ошибка выполнения CLI: {result.stderr}")
            return False
            
    except subprocess.TimeoutExpired:
        print("❌ Таймаут выполнения команды")
        return False
    except Exception as e:
        print(f"❌ Исключение: {e}")
        return False

def test_cellframe_cli_module():
    """Тест нашего модуля с Windows путем"""
    print("\n=== Тест модуля cellframe_cli ===")
    
    try:
        # Добавить путь к нашему модулю
        current_dir = os.path.dirname(os.path.abspath(__file__))
        python_dir = os.path.join(current_dir, "python")
        sys.path.insert(0, python_dir)
        
        from cellframe_cli import CellframeCLI
        
        # Создать экземпляр CLI
        cli = CellframeCLI()
        print(f"✅ Модуль загружен, путь CLI: {cli.cli_path}")
        
        # Проверить версию
        version_result = cli.get_version()
        if version_result.success:
            print(f"✅ Версия CLI: {version_result.data}")
        else:
            print(f"❌ Не удалось получить версию: {version_result.error}")
            
        # Проверить помощь
        help_result = cli.get_help()
        if help_result.success:
            print("✅ Команда help выполнена успешно!")
            print(f"Строк в выводе: {len(help_result.data)}")
        else:
            print(f"❌ Ошибка получения помощи: {help_result.error}")
            
        return True
        
    except Exception as e:
        print(f"❌ Ошибка модуля: {e}")
        return False

if __name__ == "__main__":
    print("Проверка работы cellframe-node-cli на Windows")
    print("=" * 50)
    
    # Проверить, что мы на Windows
    if sys.platform != 'win32':
        print("⚠️  Этот тест предназначен для Windows")
        print(f"Текущая платформа: {sys.platform}")
    
    # Запустить тесты
    cli_test = test_windows_cli()
    module_test = test_cellframe_cli_module()
    
    print("\n=== Результаты ===")
    print(f"CLI тест: {'✅ ПРОШЕЛ' if cli_test else '❌ ПРОВАЛИЛСЯ'}")
    print(f"Модуль тест: {'✅ ПРОШЕЛ' if module_test else '❌ ПРОВАЛИЛСЯ'}")
    
    if cli_test and module_test:
        print("\n🎉 Все тесты прошли успешно!")
    else:
        print("\n⚠️  Некоторые тесты провалились") 