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
            'valid': False,
            'status': 'unknown',
            'error': ''
        }
        
        for line in output:
            if not line.strip():
                continue
                
            if 'valid' in line.lower() and 'true' in line.lower():
                result['valid'] = True
                result['status'] = 'valid'
                
            elif 'invalid' in line.lower() or 'false' in line.lower():
                result['valid'] = False
                result['status'] = 'invalid'
                
            elif 'error' in line.lower():
                result['error'] = line.strip()
        
        return result
    
    @staticmethod
    def parse_mempool_info(output: List[str]) -> Dict[str, any]:
        """
        Парсит информацию о мемпуле
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Словарь с информацией о мемпуле
        """
        result = {
            'pending_count': 0,
            'confirmed_count': 0,
            'transactions': []
        }
        
        current_tx = {}
        
        for line in output:
            if not line.strip():
                if current_tx:
                    result['transactions'].append(current_tx.copy())
                    current_tx = {}
                continue
                
            if 'pending' in line.lower() and 'count' in line.lower():
                match = re.search(r'(\d+)', line)
                if match:
                    result['pending_count'] = int(match.group(1))
                    
            elif 'confirmed' in line.lower() and 'count' in line.lower():
                match = re.search(r'(\d+)', line)
                if match:
                    result['confirmed_count'] = int(match.group(1))
                    
            elif 'hash' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    current_tx['hash'] = parts[1].strip()
                    
            elif 'status' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    current_tx['status'] = parts[1].strip()
        
        # Добавляем последнюю транзакцию
        if current_tx:
            result['transactions'].append(current_tx)
        
        return result
    
    @staticmethod
    def parse_simple_tx_list(output: List[str]) -> List[Dict[str, str]]:
        """
        Парсит простой список транзакций
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Список словарей с информацией о транзакциях
        """
        transactions = []
        
        for line in output:
            if not line.strip():
                continue
                
            # Простой парсинг строки транзакции
            # Формат: hash | type | amount | token | timestamp
            parts = line.split('|')
            if len(parts) >= 5:
                tx = {
                    'hash': parts[0].strip(),
                    'type': parts[1].strip(),
                    'amount': parts[2].strip(),
                    'token': parts[3].strip(),
                    'timestamp': parts[4].strip()
                }
                transactions.append(tx)
        
        return transactions 