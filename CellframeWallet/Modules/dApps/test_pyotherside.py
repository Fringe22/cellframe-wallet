#!/usr/bin/env python3
"""
Скрипт для тестирования PyOtherSide в Windows
Использование: python test_pyotherside.py
"""

import os
import sys
import subprocess
import platform

def print_header(title):
    print(f"\n{'='*60}")
    print(f"  {title}")
    print(f"{'='*60}")

def check_python_env():
    """Проверяем Python окружение"""
    print_header("ПРОВЕРКА PYTHON ОКРУЖЕНИЯ")
    
    print(f"Python версия: {sys.version}")
    print(f"Исполняемый файл: {sys.executable}")
    print(f"Платформа: {platform.platform()}")
    print(f"Архитектура: {platform.architecture()}")
    
    # Проверяем переменные окружения
    env_vars = ['PYTHONHOME', 'PYTHONPATH', 'PYTHONEXECUTABLE', 'QTDIR']
    print("\nПеременные окружения:")
    for var in env_vars:
        value = os.environ.get(var, 'не установлено')
        print(f"  {var}: {value}")

def find_pyotherside_paths():
    """Ищем возможные пути к PyOtherSide"""
    print_header("ПОИСК PYOTHERSIDE")
    
    possible_paths = [
        # MSYS2 paths
        "C:/msys64/mingw64/share/qt6/qml/io/thp/pyotherside",
        "C:/msys64/mingw32/share/qt6/qml/io/thp/pyotherside",
        # Qt paths
        "C:/Qt/6.6.0/mingw_64/qml/io/thp/pyotherside",
        "C:/Qt/6.5.0/mingw_64/qml/io/thp/pyotherside",
        "C:/Qt/Tools/mingw1120_64/qml/io/thp/pyotherside",
        # Потенциальные пути в разных системах
        "C:/Qt/6.6.0/msvc2019_64/qml/io/thp/pyotherside",
        "C:/Python312/Lib/site-packages/pyotherside",
        "C:/ProgramData/Anaconda3/Library/qml/io/thp/pyotherside",
    ]
    
    found_paths = []
    
    for path in possible_paths:
        if os.path.exists(path):
            found_paths.append(path)
            print(f"✅ Найден: {path}")
            
            # Проверяем содержимое
            files = os.listdir(path)
            print(f"   Файлы: {files}")
            
            # Проверяем обязательные файлы
            required_files = ['qmldir', 'plugins.qmltypes']
            for file in required_files:
                if file in files:
                    print(f"   ✅ {file} - найден")
                else:
                    print(f"   ❌ {file} - отсутствует")
                    
            # Проверяем библиотеку
            if 'libpyothersideplugin.dll' in files:
                print(f"   ✅ libpyothersideplugin.dll - найден")
            elif 'pyothersideplugin.dll' in files:
                print(f"   ✅ pyothersideplugin.dll - найден")
            else:
                print(f"   ❌ Библиотека плагина не найдена")
        else:
            print(f"❌ Не найден: {path}")
    
    return found_paths

def check_python_packages():
    """Проверяем Python пакеты"""
    print_header("ПРОВЕРКА PYTHON ПАКЕТОВ")
    
    packages = ['PyQt6', 'PyQt5', 'PySide6', 'PySide2']
    
    for package in packages:
        try:
            __import__(package)
            print(f"✅ {package} - установлен")
        except ImportError:
            print(f"❌ {package} - не установлен")
    
    # Проверяем pip packages
    print("\nПроверка через pip:")
    try:
        result = subprocess.run([sys.executable, '-m', 'pip', 'list'], 
                              capture_output=True, text=True)
        output = result.stdout
        
        for package in ['PyQt6', 'PyQt5', 'PySide6', 'PySide2', 'pyotherside']:
            if package.lower() in output.lower():
                print(f"✅ {package} найден в pip")
            else:
                print(f"❌ {package} не найден в pip")
                
    except Exception as e:
        print(f"Ошибка при проверке pip: {e}")

def test_qml_import():
    """Тестируем импорт QML"""
    print_header("ТЕСТИРОВАНИЕ QML ИМПОРТА")
    
    try:
        from PyQt6.QtQml import QQmlApplicationEngine
        from PyQt6.QtCore import QUrl
        from PyQt6.QtWidgets import QApplication
        
        print("✅ PyQt6 импортирован успешно")
        
        # Создаем тестовое приложение
        app = QApplication(sys.argv)
        engine = QQmlApplicationEngine()
        
        # Проверяем пути импорта
        print(f"Пути импорта QML: {engine.importPathList()}")
        
        # Создаем тестовый QML код
        test_qml = '''
        import QtQuick 2.15
        import io.thp.pyotherside 1.5
        
        Item {
            Component.onCompleted: {
                console.log("PyOtherSide loaded successfully!")
            }
        }
        '''
        
        # Попробуем загрузить
        try:
            engine.loadData(test_qml.encode())
            print("✅ Тестовый QML код загружен успешно")
        except Exception as e:
            print(f"❌ Ошибка загрузки QML: {e}")
        
        # Закрываем приложение
        app.quit()
        
    except ImportError as e:
        print(f"❌ Ошибка импорта Qt: {e}")
    except Exception as e:
        print(f"❌ Общая ошибка: {e}")

def generate_fix_script():
    """Генерируем скрипт для исправления"""
    print_header("ГЕНЕРАЦИЯ СКРИПТА ИСПРАВЛЕНИЯ")
    
    fix_script = """@echo off
echo Установка PyOtherSide для Cellframe Wallet
echo.

echo Проверка MSYS2...
if exist "C:\\msys64\\mingw64\\bin\\python.exe" (
    echo Найден MSYS2 Python
    set "PYTHONHOME=C:\\msys64\\mingw64"
    set "PYTHONPATH=C:\\msys64\\mingw64\\lib\\python3.12"
    set "PYTHONEXECUTABLE=C:\\msys2\\mingw64\\bin\\python.exe"
    
    echo Проверка PyOtherSide в MSYS2...
    if exist "C:\\msys64\\mingw64\\share\\qt6\\qml\\io\\thp\\pyotherside" (
        echo ✅ PyOtherSide найден в MSYS2
    ) else (
        echo ❌ PyOtherSide не найден в MSYS2
        echo Установите командой: pacman -S mingw-w64-x86_64-pyotherside
    )
) else (
    echo ❌ MSYS2 не найден
)

echo.
echo Для применения изменений перезапустите Cellframe Wallet
pause
"""
    
    with open('fix_pyotherside.bat', 'w', encoding='utf-8') as f:
        f.write(fix_script)
    
    print("✅ Скрипт исправления создан: fix_pyotherside.bat")

def main():
    print("🔍 Диагностика PyOtherSide для Cellframe Wallet")
    print("=" * 60)
    
    check_python_env()
    found_paths = find_pyotherside_paths()
    check_python_packages()
    
    if found_paths:
        print_header("РЕЗУЛЬТАТ")
        print("✅ PyOtherSide найден в следующих местах:")
        for path in found_paths:
            print(f"  - {path}")
        print("\n✅ Cellframe Wallet должен работать с плагинами dApps")
        
        # Тестируем QML импорт только если что-то найдено
        test_qml_import()
    else:
        print_header("РЕЗУЛЬТАТ")
        print("❌ PyOtherSide не найден!")
        print("Возможные решения:")
        print("1. Установите MSYS2 и PyOtherSide:")
        print("   - Скачайте MSYS2 с https://www.msys2.org/")
        print("   - Установите: pacman -S mingw-w64-x86_64-pyotherside")
        print("2. Используйте официальную Qt с PyOtherSide")
        print("3. Прочитайте документацию: PYOTHERSIDE_SETUP.md")
        
        generate_fix_script()

if __name__ == "__main__":
    main() 