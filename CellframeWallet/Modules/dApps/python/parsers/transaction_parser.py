#!/usr/bin/env python3
"""
Transaction Parser для Cellframe CLI
Парсер для команд работы с транзакциями
"""

from typing import List, Dict, Optional
import re
from datetime import datetime
from dataclasses import dataclass

@dataclass
class TransactionInfo:
    """Информация о транзакции"""
    hash: str
    from_address: str
    to_address: str
    amount: str
    token: str
    network: str
    timestamp: str
    status: str
    fee: str

@dataclass
class TransactionHistoryItem:
    """Элемент истории транзакций"""
    hash: str
    type: str
    from_address: str
    to_address: str
    amount: str
    token: str
    timestamp: str
    status: str

class TransactionParser:
    """Парсер для вывода команд транзакций"""
    
    @staticmethod
    def parse_tx_history(output: List[str]) -> List[TransactionHistoryItem]:
        """
        Парсит вывод команды 'tx_history'
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Список объектов TransactionHistoryItem
        """
        transactions = []
        current_tx = {}
        
        for line in output:
            if not line.strip():
                # Пустая строка - завершаем текущую транзакцию
                if current_tx:
                    transactions.append(TransactionHistoryItem(
                        hash=current_tx.get('hash', ''),
                        type=current_tx.get('type', 'unknown'),
                        from_address=current_tx.get('from', ''),
                        to_address=current_tx.get('to', ''),
                        amount=current_tx.get('amount', '0'),
                        token=current_tx.get('token', ''),
                        timestamp=current_tx.get('timestamp', ''),
                        status=current_tx.get('status', 'unknown')
                    ))
                    current_tx = {}
                continue
                
            # Поиск различных полей транзакции
            if 'hash' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    current_tx['hash'] = parts[1].strip()
            
            elif 'type' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    current_tx['type'] = parts[1].strip()
            
            elif 'from' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    current_tx['from'] = parts[1].strip()
            
            elif 'to' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    current_tx['to'] = parts[1].strip()
            
            elif 'amount' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    amount_str = parts[1].strip()
                    # Извлечение числового значения
                    match = re.search(r'([\d.]+)', amount_str)
                    if match:
                        current_tx['amount'] = match.group(1)
                    else:
                        current_tx['amount'] = amount_str
            
            elif 'token' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    current_tx['token'] = parts[1].strip()
            
            elif 'timestamp' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    current_tx['timestamp'] = parts[1].strip()
            
            elif 'status' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    current_tx['status'] = parts[1].strip()
        
        # Обработка последней транзакции
        if current_tx:
            transactions.append(TransactionHistoryItem(
                hash=current_tx.get('hash', ''),
                type=current_tx.get('type', 'unknown'),
                from_address=current_tx.get('from', ''),
                to_address=current_tx.get('to', ''),
                amount=current_tx.get('amount', '0'),
                token=current_tx.get('token', ''),
                timestamp=current_tx.get('timestamp', ''),
                status=current_tx.get('status', 'unknown')
            ))
        
        return transactions
    
    @staticmethod
    def parse_tx_create(output: List[str]) -> Dict[str, str]:
        """
        Парсит вывод команды 'tx_create'
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Словарь с информацией о созданной транзакции
        """
        result = {
            'status': 'unknown',
            'hash': '',
            'from': '',
            'to': '',
            'amount': '',
            'token': '',
            'fee': '',
            'error': ''
        }
        
        for line in output:
            if not line.strip():
                continue
                
            if 'success' in line.lower() or 'created' in line.lower():
                result['status'] = 'success'
                
            elif 'error' in line.lower() or 'failed' in line.lower():
                result['status'] = 'error'
                result['error'] = line.strip()
                
            elif 'hash' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['hash'] = parts[1].strip()
                    
            elif 'from' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['from'] = parts[1].strip()
                    
            elif 'to' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['to'] = parts[1].strip()
                    
            elif 'amount' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['amount'] = parts[1].strip()
                    
            elif 'token' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['token'] = parts[1].strip()
                    
            elif 'fee' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['fee'] = parts[1].strip()
        
        return result
    
    @staticmethod
    def parse_tx_verify(output: List[str]) -> Dict[str, str]:
        """
        Парсит вывод команды 'tx_verify'
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Словарь с результатом верификации
        """
        result = {
            'status': 'unknown',
            'hash': '',
            'is_valid': False,
            'error': ''
        }
        
        for line in output:
            if not line.strip():
                continue
                
            if 'valid' in line.lower():
                result['is_valid'] = True
                result['status'] = 'valid'
                
            elif 'invalid' in line.lower():
                result['is_valid'] = False
                result['status'] = 'invalid'
                
            elif 'error' in line.lower():
                result['status'] = 'error'
                result['error'] = line.strip()
                
            elif 'hash' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['hash'] = parts[1].strip()
        
        return result
    
    @staticmethod
    def parse_mempool_info(output: List[str]) -> Dict[str, any]:
        """
        Парсит вывод команды 'mempool' для информации о мемпуле
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Словарь с информацией о мемпуле
        """
        result = {
            'total_transactions': 0,
            'pending_transactions': 0,
            'transactions': []
        }
        
        for line in output:
            if not line.strip():
                continue
                
            if 'total' in line.lower() and 'transactions' in line.lower():
                # Поиск числа в строке
                match = re.search(r'(\d+)', line)
                if match:
                    result['total_transactions'] = int(match.group(1))
                    
            elif 'pending' in line.lower() and 'transactions' in line.lower():
                match = re.search(r'(\d+)', line)
                if match:
                    result['pending_transactions'] = int(match.group(1))
                    
            elif 'hash' in line.lower() and ':' in line:
                # Это может быть начало информации о конкретной транзакции
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['transactions'].append({
                        'hash': parts[1].strip(),
                        'status': 'pending'
                    })
        
        return result
    
    @staticmethod
    def parse_simple_tx_list(output: List[str]) -> List[Dict[str, str]]:
        """
        Простой парсер для списка транзакций (одна строка = одна транзакция)
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Список словарей с информацией о транзакциях
        """
        transactions = []
        
        for line in output:
            if not line.strip():
                continue
                
            # Простой формат: hash|from|to|amount|token
            if '|' in line:
                parts = [part.strip() for part in line.split('|')]
                if len(parts) >= 3:
                    tx_info = {
                        'hash': parts[0] if len(parts) > 0 else '',
                        'from': parts[1] if len(parts) > 1 else '',
                        'to': parts[2] if len(parts) > 2 else '',
                        'amount': parts[3] if len(parts) > 3 else '0',
                        'token': parts[4] if len(parts) > 4 else '',
                        'timestamp': parts[5] if len(parts) > 5 else '',
                        'status': 'confirmed'
                    }
                    transactions.append(tx_info)
            else:
                # Формат только с хешем
                if len(line) > 10:  # Предполагаем, что хеш длиннее 10 символов
                    transactions.append({
                        'hash': line.strip(),
                        'status': 'unknown'
                    })
        
        return transactions 