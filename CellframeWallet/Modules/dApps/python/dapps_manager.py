#!/usr/bin/env python3
"""
dApps Manager - Главный управляющий модуль для dApps приложений
Централизованное управление всеми демонстрационными приложениями
"""

import sys
import os
from typing import List, Dict, Any

# Добавляем путь к модулям
current_dir = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, current_dir)

from demo_apps.balance_checker import BalanceChecker
from demo_apps.token_viewer import TokenViewer
from demo_apps.transaction_history import TransactionHistory

class DAppsManager:
    """Главный класс для управления всеми dApps приложениями"""
    
    def __init__(self):
        """Инициализация"""
        self.balance_checker = None
        self.token_viewer = None
        self.transaction_history = None
        self.available_apps = {
            "balance_checker": {
                "name": "Balance Checker",
                "description": "Проверка балансов кошельков",
                "icon": "💰",
                "class": BalanceChecker
            },
            "token_viewer": {
                "name": "Token Info Viewer",
                "description": "Просмотр информации о токенах",
                "icon": "🪙",
                "class": TokenViewer
            },
            "transaction_history": {
                "name": "Transaction History",
                "description": "История транзакций",
                "icon": "📊",
                "class": TransactionHistory
            }
        }
    
    def get_available_apps(self) -> List[Dict[str, Any]]:
        """
        Получить список доступных приложений
        
        Returns:
            Список словарей с информацией о приложениях
        """
        apps = []
        for app_id, app_info in self.available_apps.items():
            apps.append({
                "id": app_id,
                "name": app_info["name"],
                "description": app_info["description"],
                "icon": app_info["icon"],
                "status": "available"
            })
        return apps
    
    def init_app(self, app_id: str) -> Dict[str, Any]:
        """
        Инициализировать приложение
        
        Args:
            app_id: Идентификатор приложения
            
        Returns:
            Результат инициализации
        """
        try:
            if app_id not in self.available_apps:
                return {"error": f"Приложение {app_id} не найдено"}
            
            app_class = self.available_apps[app_id]["class"]
            
            if app_id == "balance_checker":
                self.balance_checker = app_class()
                return {"status": "success", "message": "Balance Checker инициализирован"}
            
            elif app_id == "token_viewer":
                self.token_viewer = app_class()
                return {"status": "success", "message": "Token Viewer инициализирован"}
            
            elif app_id == "transaction_history":
                self.transaction_history = app_class()
                return {"status": "success", "message": "Transaction History инициализирован"}
            
            return {"error": f"Неизвестное приложение: {app_id}"}
            
        except Exception as e:
            return {"error": f"Ошибка инициализации {app_id}: {str(e)}"}
    
    def get_app_status(self) -> Dict[str, Any]:
        """
        Получить статус всех приложений
        
        Returns:
            Словарь со статусами приложений
        """
        return {
            "balance_checker": "initialized" if self.balance_checker else "not_initialized",
            "token_viewer": "initialized" if self.token_viewer else "not_initialized", 
            "transaction_history": "initialized" if self.transaction_history else "not_initialized"
        }
    
    def get_system_info(self) -> Dict[str, Any]:
        """
        Получить информацию о системе
        
        Returns:
            Словарь с системной информацией
        """
        try:
            return {
                "python_version": sys.version,
                "system_platform": sys.platform,
                "current_directory": os.getcwd(),
                "available_apps": len(self.available_apps),
                "initialized_apps": sum(1 for status in self.get_app_status().values() if status == "initialized"),
                "status": "success"
            }
        except Exception as e:
            return {"error": f"Ошибка получения системной информации: {str(e)}"}

# Глобальный экземпляр менеджера
_dapps_manager = None

def init_dapps_manager() -> List[str]:
    """Инициализация менеджера dApps"""
    global _dapps_manager
    try:
        _dapps_manager = DAppsManager()
        return ["dApps Manager инициализирован успешно"]
    except Exception as e:
        return [f"Ошибка инициализации dApps Manager: {str(e)}"]

def get_available_apps_for_qml() -> List[str]:
    """Получить список доступных приложений для QML"""
    global _dapps_manager
    if not _dapps_manager:
        init_dapps_manager()
    
    try:
        apps = _dapps_manager.get_available_apps()
        result = []
        
        for app in apps:
            result.append(f"{app['icon']} {app['name']}: {app['description']}")
        
        return result
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def launch_app_for_qml(app_id: str) -> List[str]:
    """Запустить приложение для QML"""
    global _dapps_manager
    if not _dapps_manager:
        init_dapps_manager()
    
    try:
        result = _dapps_manager.init_app(app_id)
        
        if "error" in result:
            return [f"Ошибка запуска: {result['error']}"]
        
        return [f"✅ {result['message']}"]
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def get_system_status_for_qml() -> List[str]:
    """Получить статус системы для QML"""
    global _dapps_manager
    if not _dapps_manager:
        init_dapps_manager()
    
    try:
        system_info = _dapps_manager.get_system_info()
        app_status = _dapps_manager.get_app_status()
        
        result = []
        result.append("🖥️ Система:")
        result.append(f"  • Python: {system_info.get('python_version', 'N/A').split()[0]}")
        result.append(f"  • Платформа: {system_info.get('system_platform', 'N/A')}")
        result.append(f"  • Доступно приложений: {system_info.get('available_apps', 0)}")
        result.append(f"  • Инициализировано: {system_info.get('initialized_apps', 0)}")
        
        result.append("")
        result.append("📱 Статус приложений:")
        for app_id, status in app_status.items():
            icon = "✅" if status == "initialized" else "⏳"
            app_name = _dapps_manager.available_apps[app_id]["name"]
            result.append(f"  • {icon} {app_name}: {status}")
        
        return result
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def get_quick_test_for_qml() -> List[str]:
    """Быстрый тест всех модулей для QML"""
    global _dapps_manager
    if not _dapps_manager:
        init_dapps_manager()
    
    try:
        result = []
        result.append("🧪 Быстрый тест модулей:")
        
        # Тест Balance Checker
        try:
            from demo_apps.balance_checker import test_balance_checker
            bc_result = test_balance_checker()
            result.append("✅ Balance Checker: OK")
            result.extend(bc_result[:2])  # Показываем первые 2 строки
        except Exception as e:
            result.append(f"❌ Balance Checker: {str(e)}")
        
        # Тест Token Viewer
        try:
            from demo_apps.token_viewer import test_token_viewer
            tv_result = test_token_viewer()
            result.append("✅ Token Viewer: OK")
            result.extend(tv_result[:2])  # Показываем первые 2 строки
        except Exception as e:
            result.append(f"❌ Token Viewer: {str(e)}")
        
        # Тест Transaction History
        try:
            from demo_apps.transaction_history import test_transaction_history
            th_result = test_transaction_history()
            result.append("✅ Transaction History: OK")
            result.extend(th_result[:2])  # Показываем первые 2 строки
        except Exception as e:
            result.append(f"❌ Transaction History: {str(e)}")
        
        return result
        
    except Exception as e:
        return [f"Ошибка тестирования: {str(e)}"]

# Функция для тестирования
def test_dapps_manager() -> List[str]:
    """Тестовая функция для проверки работы dApps Manager"""
    try:
        result = []
        result.append("=== Тест dApps Manager ===")
        
        # Инициализация
        init_result = init_dapps_manager()
        result.extend(init_result)
        
        # Получение списка приложений
        apps = get_available_apps_for_qml()
        result.append("Доступные приложения:")
        result.extend(apps)
        
        # Статус системы
        status = get_system_status_for_qml()
        result.append("Статус системы:")
        result.extend(status[:5])  # Показываем первые 5 строк
        
        return result
        
    except Exception as e:
        return [f"Ошибка тестирования: {str(e)}"] 