#!/usr/bin/env python3
"""
Transaction History - Демонстрационное dApps приложение
Просмотрщик истории транзакций Cellframe
"""

import sys
import os
from typing import List, Dict, Any
from datetime import datetime

# Добавляем родительскую директорию в path для импорта модулей
current_dir = os.path.dirname(os.path.abspath(__file__))
parent_dir = os.path.dirname(current_dir)
sys.path.insert(0, parent_dir)

from cellframe_cli import CellframeCLI, CLIResponse
from parsers.transaction_parser import TransactionParser, TransactionHistoryItem
from parsers.wallet_parser import WalletParser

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
            
            wallets = WalletParser.parse_wallet_list(response.data)
            wallet_names = [wallet.name for wallet in wallets if wallet.is_enabled]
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
                    "from_address": tx.from_address,
                    "to_address": tx.to_address,
                    "amount": tx.amount,
                    "token": tx.token,
                    "timestamp": tx.timestamp,
                    "status": tx.status,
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
                        "from_address": tx.get("from_address", ""),
                        "to_address": tx.get("to_address", ""),
                        "amount": tx.get("amount", "0"),
                        "token": tx.get("token", ""),
                        "timestamp": tx.get("timestamp", ""),
                        "status": tx.get("status", "unknown"),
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
                    # Входящие транзакции (нужно знать адреса кошелька)
                    if tx.get("type", "").lower() in ["receive", "in", "incoming"]:
                        filtered.append(tx)
                        
                elif filter_type == "outgoing":
                    # Исходящие транзакции
                    if tx.get("type", "").lower() in ["send", "out", "outgoing"]:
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
                    if (filter_value_lower in tx.get("from_address", "").lower() or
                        filter_value_lower in tx.get("to_address", "").lower()):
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
                except:
                    pass
            
            return {
                "total_transactions": total_count,
                "by_type": by_type,
                "by_status": by_status,
                "by_token": by_token,
                "total_amounts": total_amounts,
                "status": "success"
            }
            
        except Exception as e:
            return {"error": f"Ошибка получения статистики: {str(e)}"}

# Функции для интеграции с QML через PyOtherSide
_transaction_history = None

def init_transaction_history() -> List[str]:
    """Инициализация модуля истории транзакций"""
    global _transaction_history
    try:
        _transaction_history = TransactionHistory()
        return ["Transaction History инициализирован успешно"]
    except Exception as e:
        return [f"Ошибка инициализации Transaction History: {str(e)}"]

def get_wallets_for_history_qml() -> List[str]:
    """Получить список кошельков для QML"""
    global _transaction_history
    if not _transaction_history:
        init_transaction_history()
    
    try:
        wallets = _transaction_history.get_wallet_list()
        result = ["Все кошельки"]  # Опция для всех кошельков
        
        for wallet in wallets:
            result.append(f"📂 {wallet}")
        
        return result if len(result) > 1 else ["Кошельки не найдены"]
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def get_transaction_history_for_qml(*args, **kwargs) -> List[str]:
    """Получить историю транзакций для QML"""
    global _transaction_history
    if not _transaction_history:
        init_transaction_history()
    
    try:
        # Отладочная информация
        print(f"[DEBUG] get_transaction_history_for_qml called with args={args}, kwargs={kwargs}")
        
        # Обработка аргументов
        wallet_name = args[0] if len(args) > 0 else kwargs.get('wallet_name', None)
        network = args[1] if len(args) > 1 else kwargs.get('network', None)
        
        print(f"[DEBUG] Processed: wallet_name={wallet_name}, network={network}")
        
        # Если выбраны "Все кошельки", передаем None
        if wallet_name == "Все кошельки":
            wallet_name = None
        
        try:
            transactions = _transaction_history.get_transaction_history(wallet_name=wallet_name, network=network)
            result = []
            
            for tx in transactions:
                if "error" in tx:
                    result.append(f"Ошибка: {tx['error']}")
                else:
                    # Формат: "🔄 TYPE: AMOUNT TOKEN (FROM -> TO) [STATUS]"
                    from_addr = tx.get("from_address", "N/A")[:8] + "..." if len(tx.get("from_address", "")) > 8 else tx.get("from_address", "N/A")
                    to_addr = tx.get("to_address", "N/A")[:8] + "..." if len(tx.get("to_address", "")) > 8 else tx.get("to_address", "N/A")
                    
                    type_icon = "📤" if tx.get("type") in ["send", "out", "outgoing"] else "📥"
                    status_icon = "✅" if tx.get("status") == "confirmed" else "⏳" if tx.get("status") == "pending" else "❓"
                    
                    result.append(f"{type_icon} {tx.get('type', 'unknown')}: {tx.get('amount', '0')} {tx.get('token', 'N/A')} ({from_addr} → {to_addr}) {status_icon}")
            
            return result if result else ["История транзакций пуста"]
        except Exception as cli_error:
            print(f"[DEBUG] CLI Error: {cli_error}")
            return [f"Ошибка CLI: {str(cli_error)}", "Проверьте доступность cellframe-node-cli"]
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def get_transaction_details_for_qml(tx_index: int) -> List[str]:
    """Получить детали транзакции для QML"""
    global _transaction_history
    if not _transaction_history:
        init_transaction_history()
    
    try:
        if tx_index < 0 or tx_index >= len(_transaction_history.current_transactions):
            return ["Ошибка: Неверный индекс транзакции"]
        
        tx = _transaction_history.current_transactions[tx_index]
        result = []
        
        result.append(f"🔗 Хеш: {tx.get('hash', 'N/A')}")
        result.append(f"📋 Тип: {tx.get('type', 'N/A')}")
        result.append(f"📤 От: {tx.get('from_address', 'N/A')}")
        result.append(f"📥 К: {tx.get('to_address', 'N/A')}")
        result.append(f"💰 Сумма: {tx.get('amount', '0')} {tx.get('token', 'N/A')}")
        result.append(f"⏰ Время: {tx.get('timestamp', 'N/A')}")
        result.append(f"📊 Статус: {tx.get('status', 'N/A')}")
        
        return result
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def filter_transactions_for_qml(filter_type: str, filter_value: str = "") -> List[str]:
    """Фильтрация транзакций для QML"""
    global _transaction_history
    if not _transaction_history:
        init_transaction_history()
    
    try:
        filtered = _transaction_history.filter_transactions(filter_type, filter_value)
        result = []
        
        for tx in filtered:
            if "error" in tx:
                result.append(f"Ошибка: {tx['error']}")
            else:
                from_addr = tx.get("from_address", "N/A")[:8] + "..." if len(tx.get("from_address", "")) > 8 else tx.get("from_address", "N/A")
                to_addr = tx.get("to_address", "N/A")[:8] + "..." if len(tx.get("to_address", "")) > 8 else tx.get("to_address", "N/A")
                
                type_icon = "📤" if tx.get("type") in ["send", "out", "outgoing"] else "📥"
                status_icon = "✅" if tx.get("status") == "confirmed" else "⏳" if tx.get("status") == "pending" else "❓"
                
                result.append(f"{type_icon} {tx.get('type', 'unknown')}: {tx.get('amount', '0')} {tx.get('token', 'N/A')} ({from_addr} → {to_addr}) {status_icon}")
        
        return result if result else [f"Нет транзакций с фильтром '{filter_type}: {filter_value}'"]
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def get_transaction_statistics_for_qml() -> List[str]:
    """Получить статистику транзакций для QML"""
    global _transaction_history
    if not _transaction_history:
        init_transaction_history()
    
    try:
        stats = _transaction_history.get_transaction_statistics()
        
        if "error" in stats:
            return [f"Ошибка: {stats['error']}"]
        
        result = []
        result.append("📊 Статистика транзакций:")
        result.append(f"🔢 Всего транзакций: {stats.get('total_transactions', 0)}")
        
        # Статистика по типам
        by_type = stats.get('by_type', {})
        if by_type:
            result.append("📋 По типам:")
            for tx_type, count in by_type.items():
                result.append(f"  • {tx_type}: {count}")
        
        # Статистика по статусам
        by_status = stats.get('by_status', {})
        if by_status:
            result.append("📊 По статусам:")
            for status, count in by_status.items():
                icon = "✅" if status == "confirmed" else "⏳" if status == "pending" else "❓"
                result.append(f"  • {icon} {status}: {count}")
        
        # Суммы по токенам
        total_amounts = stats.get('total_amounts', {})
        if total_amounts:
            result.append("💰 Суммы по токенам:")
            for token, amount in total_amounts.items():
                result.append(f"  • {token}: {amount:.6f}")
        
        return result
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

# Функция для тестирования
def test_transaction_history() -> List[str]:
    """Тестовая функция для проверки работы Transaction History"""
    try:
        result = []
        result.append("=== Тест Transaction History ===")
        
        # Инициализация
        init_result = init_transaction_history()
        result.extend(init_result)
        
        # Получение кошельков
        wallets = get_wallets_for_history_qml()
        result.append("Найденные кошельки:")
        result.extend(wallets[:3])  # Показываем первые 3
        
        return result
        
    except Exception as e:
        return [f"Ошибка тестирования: {str(e)}"] 

def test_simple_transaction_history() -> List[str]:
    """Простая тестовая функция без аргументов"""
    return ["Тест transaction_history: функция работает корректно"]

def test_transaction_history_with_args(wallet_name: str = None, network: str = None) -> List[str]:
    """Тестовая функция с аргументами"""
    return [f"Тест с аргументами: wallet={wallet_name}, network={network}"] 