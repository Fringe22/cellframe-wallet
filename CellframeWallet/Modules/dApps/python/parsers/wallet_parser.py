#!/usr/bin/env python3
"""
Wallet Parser для Cellframe CLI
Парсер для команд работы с кошельками
"""

from typing import List, Dict, Optional, NamedTuple
import re
from dataclasses import dataclass

@dataclass
class WalletInfo:
    """Информация о кошельке"""
    name: str
    network: str
    address: str
    balance: str
    token: str

@dataclass
class WalletListItem:
    """Элемент списка кошельков"""
    name: str
    path: str
    is_enabled: bool

class WalletParser:
    """Парсер для вывода команд wallet"""
    
    @staticmethod
    def parse_wallet_list(output: List[str]) -> List[WalletListItem]:
        """
        Парсит вывод команды 'wallet list'
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Список объектов WalletListItem
        """
        wallets = []
        
        for line in output:
            if not line.strip():
                continue
                
            # Попытка найти имя кошелька
            if 'wallet' in line.lower() or '.dwallet' in line:
                # Поиск по различным форматам
                # Формат: "wallet_name (path)"
                match = re.search(r'(\w+)\s*\(([^)]+)\)', line)
                if match:
                    name = match.group(1)
                    path = match.group(2)
                    is_enabled = 'enabled' in line.lower() or 'active' in line.lower()
                    wallets.append(WalletListItem(name=name, path=path, is_enabled=is_enabled))
                else:
                    # Простое имя кошелька
                    if '.' in line:
                        name = line.split('.')[0].strip()
                    else:
                        name = line.strip()
                    wallets.append(WalletListItem(name=name, path=line, is_enabled=True))
        
        return wallets
    
    @staticmethod
    def parse_wallet_info(output: List[str]) -> Optional[WalletInfo]:
        """
        Парсит вывод команды 'wallet info'
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            WalletInfo или None если не удалось распарсить
        """
        info = {
            'name': '',
            'network': '',
            'address': '',
            'balance': '0',
            'token': ''
        }
        
        for line in output:
            if not line.strip():
                continue
                
            # Поиск имени кошелька
            if 'wallet' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    info['name'] = parts[1].strip()
            
            # Поиск сети
            elif 'network' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    info['network'] = parts[1].strip()
            
            # Поиск адреса
            elif 'address' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    info['address'] = parts[1].strip()
            
            # Поиск баланса
            elif 'balance' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    balance_str = parts[1].strip()
                    # Поиск числовой части
                    match = re.search(r'([\d.]+)', balance_str)
                    if match:
                        info['balance'] = match.group(1)
            
            # Поиск токена
            elif 'token' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    info['token'] = parts[1].strip()
        
        if info['name'] or info['address']:
            return WalletInfo(
                name=info['name'],
                network=info['network'],
                address=info['address'],
                balance=info['balance'],
                token=info['token']
            )
        return None
    
    @staticmethod
    def parse_wallet_new(output: List[str]) -> Dict[str, str]:
        """
        Парсит вывод команды 'wallet new'
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Словарь с информацией о созданном кошельке
        """
        result = {
            'status': 'unknown',
            'name': '',
            'path': '',
            'seed': '',
            'error': ''
        }
        
        for line in output:
            if not line.strip():
                continue
                
            # Успешное создание
            if 'created' in line.lower() or 'success' in line.lower():
                result['status'] = 'created'
                
            # Ошибка создания
            elif 'error' in line.lower() or 'failed' in line.lower():
                result['status'] = 'error'
                result['error'] = line.strip()
                
            # Имя кошелька
            elif 'name' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['name'] = parts[1].strip()
                    
            # Путь к кошельку
            elif 'path' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['path'] = parts[1].strip()
                    
            # Seed фраза
            elif 'seed' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['seed'] = parts[1].strip()
        
        return result
    
    @staticmethod
    def parse_wallet_balance(output: List[str]) -> List[Dict[str, str]]:
        """
        Парсит вывод команды для баланса кошелька
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Список словарей с информацией о балансах
        """
        balances = []
        
        for line in output:
            if not line.strip():
                continue
                
            # Поиск формата "TOKEN: amount"
            if ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    token = parts[0].strip()
                    amount_str = parts[1].strip()
                    
                    # Извлечение числового значения
                    match = re.search(r'([\d.]+)', amount_str)
                    if match:
                        amount = match.group(1)
                        balances.append({
                            'token': token,
                            'amount': amount,
                            'formatted': amount_str
                        })
        
        return balances 