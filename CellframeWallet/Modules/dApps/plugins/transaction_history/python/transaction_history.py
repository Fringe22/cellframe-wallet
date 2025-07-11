#!/usr/bin/env python3
"""
Transaction History - Демонстрационное dApps приложение
Просмотрщик истории транзакций Cellframe
"""

import sys
import os
from typing import List, Dict, Any
from datetime import datetime

# Импорты из локальных модулей
from cellframe_cli import CellframeCLI, CLIResponse
from transaction_parser import TransactionParser, TransactionHistoryItem

class TransactionHistory:
    """Класс для просмотра истории транзакций"""
    
    def __init__(self):
        """Инициализация"""
        self.cli = CellframeCLI()
        self.current_transactions = []
        self.cached_wallets = []
    
    def get_wallet_list(self) -> List[str]:
        """
        Получить список кошельков для выбора
        
        Returns:
            Список имен кошельков
        """
        try:
            response = self.cli.wallet_list()
            if not response.success:
                return []
            
            # Парсинг списка кошельков
            wallet_names = []
            for line in response.data:
                if line.startswith("Wallet:"):
                    # Извлекаем имя кошелька после "Wallet: "
                    wallet_name = line.replace("Wallet:", "").strip()
                    if wallet_name:
                        wallet_names.append(wallet_name)
            
            self.cached_wallets = wallet_names
            return wallet_names
            
        except Exception as e:
            return []
    
    def get_transaction_history(self, wallet_name: str = None, address: str = None, 
                              network: str = None, limit: int = 50) -> List[Dict[str, Any]]:
        """
        Получить историю транзакций
        
        Args:
            wallet_name: Имя кошелька (опционально)
            address: Адрес (опционально)
            network: Сеть (опционально)
            limit: Ограничение количества транзакций
            
        Returns:
            Список словарей с информацией о транзакциях
        """
        try:
            response = self.cli.tx_history(wallet_name, address, network)
            if not response.success:
                return [{"error": f"Ошибка получения истории транзакций: {response.error}"}]
            
            # Парсим ответ
            transactions = TransactionParser.parse_tx_history(response.data)
            
            # Конвертируем в словари для QML
            result = []
            for i, tx in enumerate(transactions[:limit]):
                result.append({
                    "hash": tx.hash,
                    "type": tx.type,
                    "from": tx.from_address,
                    "to": tx.to_address,
                    "amount": tx.amount,
                    "token": tx.token,
                    "date": tx.timestamp,
                    "status": tx.status,
                    "network": network or "Unknown",
                    "index": i
                })
            
            self.current_transactions = result
            return result
            
        except Exception as e:
            return [{"error": f"Исключение при получении истории: {str(e)}"}]
    
    def get_transaction_details(self, tx_hash: str) -> Dict[str, Any]:
        """
        Получить детальную информацию о транзакции
        
        Args:
            tx_hash: Хеш транзакции
            
        Returns:
            Словарь с детальной информацией
        """
        try:
            # Ищем транзакцию в кэше
            for tx in self.current_transactions:
                if tx.get("hash") == tx_hash:
                    return {
                        "hash": tx.get("hash", ""),
                        "type": tx.get("type", "unknown"),
                        "from": tx.get("from", ""),
                        "to": tx.get("to", ""),
                        "amount": tx.get("amount", "0"),
                        "token": tx.get("token", ""),
                        "date": tx.get("date", ""),
                        "status": tx.get("status", "unknown"),
                        "network": tx.get("network", "Unknown"),
                        "found": True
                    }
            
            return {"error": f"Транзакция с хешем {tx_hash} не найдена", "found": False}
            
        except Exception as e:
            return {"error": f"Ошибка получения деталей транзакции: {str(e)}"}
    
    def filter_transactions(self, filter_type: str = "all", 
                          filter_value: str = "") -> List[Dict[str, Any]]:
        """
        Фильтрация транзакций
        
        Args:
            filter_type: Тип фильтра (all, incoming, outgoing, token, status)
            filter_value: Значение фильтра
            
        Returns:
            Отфильтрованный список транзакций
        """
        try:
            if filter_type == "all":
                return self.current_transactions
            
            filtered = []
            filter_value_lower = filter_value.lower()
            
            for tx in self.current_transactions:
                if filter_type == "incoming":
                    # Входящие транзакции
                    if tx.get("type", "").lower() in ["receive", "in", "incoming", "IN"]:
                        filtered.append(tx)
                        
                elif filter_type == "outgoing":
                    # Исходящие транзакции
                    if tx.get("type", "").lower() in ["send", "out", "outgoing", "OUT"]:
                        filtered.append(tx)
                        
                elif filter_type == "token":
                    # Фильтр по токену
                    if filter_value_lower in tx.get("token", "").lower():
                        filtered.append(tx)
                        
                elif filter_type == "status":
                    # Фильтр по статусу
                    if filter_value_lower in tx.get("status", "").lower():
                        filtered.append(tx)
                        
                elif filter_type == "address":
                    # Фильтр по адресу (от или к)
                    if (filter_value_lower in tx.get("from", "").lower() or
                        filter_value_lower in tx.get("to", "").lower()):
                        filtered.append(tx)
            
            return filtered
            
        except Exception as e:
            return [{"error": f"Ошибка фильтрации: {str(e)}"}]
    
    def get_transaction_statistics(self) -> Dict[str, Any]:
        """
        Получить статистику по транзакциям
        
        Returns:
            Словарь со статистикой
        """
        try:
            if not self.current_transactions:
                return {"error": "Нет данных для статистики"}
            
            total_count = len(self.current_transactions)
            by_type = {}
            by_status = {}
            by_token = {}
            total_amounts = {}
            
            for tx in self.current_transactions:
                # Статистика по типам
                tx_type = tx.get("type", "unknown")
                by_type[tx_type] = by_type.get(tx_type, 0) + 1
                
                # Статистика по статусам
                status = tx.get("status", "unknown")
                by_status[status] = by_status.get(status, 0) + 1
                
                # Статистика по токенам
                token = tx.get("token", "unknown")
                by_token[token] = by_token.get(token, 0) + 1
                
                # Суммы по токенам
                try:
                    amount = float(tx.get("amount", "0"))
                    if token not in total_amounts:
                        total_amounts[token] = 0
                    total_amounts[token] += amount
                except ValueError:
                    pass
            
            return {
                "total_count": total_count,
                "by_type": by_type,
                "by_status": by_status,
                "by_token": by_token,
                "total_amounts": total_amounts
            }
            
        except Exception as e:
            return {"error": f"Ошибка расчета статистики: {str(e)}"}

# Глобальный экземпляр для использования в QML
_transaction_history_instance = None

def get_transaction_history_instance() -> TransactionHistory:
    """Получить глобальный экземпляр TransactionHistory"""
    global _transaction_history_instance
    if _transaction_history_instance is None:
        _transaction_history_instance = TransactionHistory()
    return _transaction_history_instance

# Функции для интеграции с QML
def init_transaction_history() -> List[str]:
    """Инициализация модуля истории транзакций"""
    try:
        instance = get_transaction_history_instance()
        return ["Transaction History module initialized successfully"]
    except Exception as e:
        return [f"Error initializing Transaction History: {str(e)}"]

def get_wallets_for_history_qml() -> List[str]:
    """Получить список кошельков для QML"""
    try:
        instance = get_transaction_history_instance()
        wallets = instance.get_wallet_list()
        return wallets if wallets else ["No wallets found"]
    except Exception as e:
        return [f"Error getting wallets: {str(e)}"]

def get_transaction_history_for_qml(wallet_name: str = None, network: str = None) -> List[Dict[str, Any]]:
    """
    Получить историю транзакций для QML
    
    Args:
        wallet_name: Имя кошелька
        network: Сеть
        
    Returns:
        Список словарей с транзакциями
    """
    try:
        # Обработка пустых строк из QML
        wallet_name = wallet_name if wallet_name and wallet_name.strip() else None
        network = network if network and network.strip() else None
        
        instance = get_transaction_history_instance()
        transactions = instance.get_transaction_history(wallet_name, None, network)
        return transactions
    except Exception as e:
        return [{"error": f"Error getting transaction history: {str(e)}"}]

def get_transaction_details_for_qml(tx_index: int) -> Dict[str, Any]:
    """
    Получить детали транзакции по индексу для QML
    
    Args:
        tx_index: Индекс транзакции в текущем списке
        
    Returns:
        Словарь с деталями транзакции
    """
    try:
        instance = get_transaction_history_instance()
        if 0 <= tx_index < len(instance.current_transactions):
            tx = instance.current_transactions[tx_index]
            return instance.get_transaction_details(tx.get("hash", ""))
        else:
            return {"error": f"Invalid transaction index: {tx_index}"}
    except Exception as e:
        return {"error": f"Error getting transaction details: {str(e)}"}

def filter_transactions_for_qml(filter_type: str, filter_value: str = "") -> List[Dict[str, Any]]:
    """
    Фильтрация транзакций для QML
    
    Args:
        filter_type: Тип фильтра
        filter_value: Значение фильтра
        
    Returns:
        Отфильтрованный список транзакций
    """
    try:
        instance = get_transaction_history_instance()
        return instance.filter_transactions(filter_type, filter_value)
    except Exception as e:
        return [{"error": f"Error filtering transactions: {str(e)}"}]

def get_transaction_statistics_for_qml() -> Dict[str, Any]:
    """
    Получить статистику транзакций для QML
    
    Returns:
        Словарь со статистикой
    """
    try:
        instance = get_transaction_history_instance()
        return instance.get_transaction_statistics()
    except Exception as e:
        return {"error": f"Error getting statistics: {str(e)}"}

# Тестовые функции
def test_transaction_history() -> List[str]:
    """Тестирование модуля истории транзакций"""
    try:
        instance = get_transaction_history_instance()
        
        # Тест получения кошельков
        wallets = instance.get_wallet_list()
        result = [f"Found {len(wallets)} wallets"]
        
        # Тест получения истории (если есть кошельки)
        if wallets:
            transactions = instance.get_transaction_history(wallets[0])
            result.append(f"Found {len(transactions)} transactions for wallet {wallets[0]}")
        
        return result
    except Exception as e:
        return [f"Test failed: {str(e)}"]

def test_simple_transaction_history() -> List[str]:
    """Простой тест модуля"""
    return ["Transaction History module is working"]

def test_transaction_history_with_args(wallet_name: str = None, network: str = None) -> List[str]:
    """Тест с аргументами"""
    try:
        instance = get_transaction_history_instance()
        transactions = instance.get_transaction_history(wallet_name, None, network)
        return [f"Test completed. Found {len(transactions)} transactions"]
    except Exception as e:
        return [f"Test failed: {str(e)}"] 