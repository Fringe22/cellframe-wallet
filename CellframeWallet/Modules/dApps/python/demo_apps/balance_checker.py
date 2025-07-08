#!/usr/bin/env python3
"""
Balance Checker - Демонстрационное dApps приложение
Простое приложение для проверки балансов кошельков
"""

import sys
import os
from typing import List, Dict, Any

# Добавляем родительскую директорию в path для импорта модулей
current_dir = os.path.dirname(os.path.abspath(__file__))
parent_dir = os.path.dirname(current_dir)
sys.path.insert(0, parent_dir)

from cellframe_cli import CellframeCLI, CLIResponse
from parsers.wallet_parser import WalletParser, WalletListItem, WalletInfo
from parsers.token_parser import TokenParser

class BalanceChecker:
    """Класс для проверки балансов кошельков"""
    
    def __init__(self):
        """Инициализация"""
        self.cli = CellframeCLI()
        self.current_wallets = []
        self.current_balances = {}
    
    def get_wallet_list(self) -> List[Dict[str, Any]]:
        """
        Получить список всех кошельков
        
        Returns:
            Список словарей с информацией о кошельках
        """
        try:
            response = self.cli.wallet_list()
            if not response.success:
                return [{"error": f"Ошибка получения списка кошельков: {response.error}"}]
            
            # Парсим ответ
            wallets = WalletParser.parse_wallet_list(response.data)
            self.current_wallets = wallets
            
            # Конвертируем в словари для QML
            result = []
            for wallet in wallets:
                result.append({
                    "name": wallet.name,
                    "path": wallet.path,
                    "enabled": wallet.is_enabled,
                    "type": "wallet"
                })
            
            return result
            
        except Exception as e:
            return [{"error": f"Исключение при получении кошельков: {str(e)}"}]
    
    def get_wallet_info(self, wallet_name: str) -> Dict[str, Any]:
        """
        Получить детальную информацию о кошельке
        
        Args:
            wallet_name: Имя кошелька
            
        Returns:
            Словарь с информацией о кошельке
        """
        try:
            response = self.cli.wallet_info(wallet_name)
            if not response.success:
                return {"error": f"Ошибка получения информации о кошельке: {response.error}"}
            
            # Парсим ответ
            wallet_info = WalletParser.parse_wallet_info(response.data)
            if not wallet_info:
                return {"error": "Не удалось распарсить информацию о кошельке"}
            
            return {
                "name": wallet_info.name,
                "network": wallet_info.network,
                "address": wallet_info.address,
                "balance": wallet_info.balance,
                "token": wallet_info.token,
                "status": "success"
            }
            
        except Exception as e:
            return {"error": f"Исключение при получении информации: {str(e)}"}
    
    def get_wallet_balances(self, wallet_name: str, networks: List[str] = None) -> List[Dict[str, Any]]:
        """
        Получить балансы кошелька по всем токенам
        
        Args:
            wallet_name: Имя кошелька
            networks: Список сетей для проверки (опционально)
            
        Returns:
            Список словарей с балансами токенов
        """
        balances = []
        networks = networks or ["mainnet", "testnet"]  # По умолчанию проверяем основные сети
        
        try:
            for network in networks:
                # Получаем список токенов для сети
                token_response = self.cli.token_list(network)
                if token_response.success:
                    tokens = TokenParser.parse_token_list(token_response.data)
                    
                    for token in tokens:
                        # Пытаемся получить баланс для каждого токена
                        try:
                            # Команда для получения баланса может отличаться в зависимости от CLI
                            balance_response = self.cli.wallet_info(wallet_name)
                            if balance_response.success:
                                parsed_balances = WalletParser.parse_wallet_balance(balance_response.data)
                                
                                for balance in parsed_balances:
                                    if balance['token'].upper() == token.ticker.upper():
                                        balances.append({
                                            "wallet": wallet_name,
                                            "token": token.ticker,
                                            "token_name": token.name,
                                            "network": network,
                                            "balance": balance['amount'],
                                            "formatted": balance['formatted'],
                                            "status": "success"
                                        })
                        except Exception as token_error:
                            balances.append({
                                "wallet": wallet_name,
                                "token": token.ticker,
                                "network": network,
                                "balance": "0",
                                "error": str(token_error),
                                "status": "error"
                            })
            
            # Если балансы не найдены, добавляем хотя бы базовую информацию
            if not balances:
                wallet_info = self.get_wallet_info(wallet_name)
                if "error" not in wallet_info:
                    balances.append({
                        "wallet": wallet_name,
                        "token": wallet_info.get("token", "UNKNOWN"),
                        "network": wallet_info.get("network", "unknown"),
                        "balance": wallet_info.get("balance", "0"),
                        "formatted": f"{wallet_info.get('balance', '0')} {wallet_info.get('token', '')}",
                        "status": "success"
                    })
            
            return balances
            
        except Exception as e:
            return [{"error": f"Ошибка получения балансов: {str(e)}", "status": "error"}]
    
    def refresh_all_balances(self) -> Dict[str, Any]:
        """
        Обновить балансы всех кошельков
        
        Returns:
            Словарь с результатами обновления
        """
        try:
            # Получаем список кошельков
            wallets_data = self.get_wallet_list()
            if not wallets_data or "error" in wallets_data[0]:
                return {"error": "Не удалось получить список кошельков"}
            
            all_balances = {}
            total_wallets = 0
            successful_wallets = 0
            
            for wallet_data in wallets_data:
                if "error" in wallet_data:
                    continue
                    
                wallet_name = wallet_data["name"]
                total_wallets += 1
                
                try:
                    balances = self.get_wallet_balances(wallet_name)
                    if balances and not any("error" in balance for balance in balances):
                        all_balances[wallet_name] = balances
                        successful_wallets += 1
                    else:
                        all_balances[wallet_name] = [{"error": "Не удалось получить балансы"}]
                except Exception as e:
                    all_balances[wallet_name] = [{"error": str(e)}]
            
            return {
                "balances": all_balances,
                "total_wallets": total_wallets,
                "successful_wallets": successful_wallets,
                "status": "success"
            }
            
        except Exception as e:
            return {"error": f"Ошибка обновления балансов: {str(e)}", "status": "error"}

# Функции для интеграции с QML через PyOtherSide
_balance_checker = None

def init_balance_checker() -> List[str]:
    """Инициализация модуля проверки балансов"""
    global _balance_checker
    try:
        _balance_checker = BalanceChecker()
        return ["Balance Checker инициализирован успешно"]
    except Exception as e:
        return [f"Ошибка инициализации Balance Checker: {str(e)}"]

def get_wallets_for_qml() -> List[str]:
    """Получить список кошельков для QML"""
    global _balance_checker
    if not _balance_checker:
        init_balance_checker()
    
    try:
        wallets = _balance_checker.get_wallet_list()
        result = []
        
        for wallet in wallets:
            if "error" in wallet:
                result.append(f"Ошибка: {wallet['error']}")
            else:
                status = "✓" if wallet.get("enabled", False) else "✗"
                result.append(f"{status} {wallet['name']} ({wallet.get('path', 'unknown')})")
        
        return result if result else ["Кошельки не найдены"]
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def get_wallet_balances_for_qml(wallet_name: str) -> List[str]:
    """Получить балансы кошелька для QML"""
    global _balance_checker
    if not _balance_checker:
        init_balance_checker()
    
    try:
        balances = _balance_checker.get_wallet_balances(wallet_name)
        result = []
        
        for balance in balances:
            if "error" in balance:
                result.append(f"Ошибка: {balance['error']}")
            else:
                result.append(f"{balance['token']}: {balance['formatted']} ({balance['network']})")
        
        return result if result else [f"Балансы для кошелька {wallet_name} не найдены"]
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def refresh_balances_for_qml() -> List[str]:
    """Обновить все балансы для QML"""
    global _balance_checker
    if not _balance_checker:
        init_balance_checker()
    
    try:
        result_data = _balance_checker.refresh_all_balances()
        
        if "error" in result_data:
            return [f"Ошибка: {result_data['error']}"]
        
        result = []
        result.append(f"Обновлено {result_data['successful_wallets']} из {result_data['total_wallets']} кошельков")
        
        for wallet_name, balances in result_data['balances'].items():
            result.append(f"📝 {wallet_name}:")
            for balance in balances:
                if "error" in balance:
                    result.append(f"  ❌ Ошибка: {balance['error']}")
                else:
                    result.append(f"  💰 {balance['token']}: {balance['formatted']}")
        
        return result
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

# Функция для тестирования
def test_balance_checker() -> List[str]:
    """Тестовая функция для проверки работы Balance Checker"""
    try:
        result = []
        result.append("=== Тест Balance Checker ===")
        
        # Инициализация
        init_result = init_balance_checker()
        result.extend(init_result)
        
        # Получение кошельков
        wallets = get_wallets_for_qml()
        result.append("Найденные кошельки:")
        result.extend(wallets[:5])  # Показываем первые 5
        
        return result
        
    except Exception as e:
        return [f"Ошибка тестирования: {str(e)}"] 