#!/usr/bin/env python3
"""
Token Parser для Cellframe CLI
Парсер для команд работы с токенами
"""

from typing import List, Dict, Optional
import re
from dataclasses import dataclass

@dataclass
class TokenInfo:
    """Информация о токене"""
    ticker: str
    name: str
    total_supply: str
    circulating_supply: str
    emission_rate: str
    type: str
    network: str
    
@dataclass
class TokenListItem:
    """Элемент списка токенов"""
    ticker: str
    name: str
    network: str
    type: str

class TokenParser:
    """Парсер для вывода команд token"""
    
    @staticmethod
    def parse_token_list(output: List[str]) -> List[TokenListItem]:
        """
        Парсит вывод команды 'token list'
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Список объектов TokenListItem
        """
        tokens = []
        
        for line in output:
            if not line.strip():
                continue
                
            # Поиск строки с информацией о токене
            # Формат может быть: "TICKER - Token Name (Network)"
            if '|' in line:
                # Табличный формат
                parts = [part.strip() for part in line.split('|') if part.strip()]
                if len(parts) >= 3:
                    ticker = parts[0]
                    name = parts[1] if len(parts) > 1 else ""
                    network = parts[2] if len(parts) > 2 else ""
                    token_type = parts[3] if len(parts) > 3 else "unknown"
                    tokens.append(TokenListItem(
                        ticker=ticker,
                        name=name,
                        network=network,
                        type=token_type
                    ))
            elif '-' in line:
                # Формат: "TICKER - Token Name"
                parts = line.split('-', 1)
                if len(parts) == 2:
                    ticker = parts[0].strip()
                    name_part = parts[1].strip()
                    
                    # Поиск сети в скобках
                    network_match = re.search(r'\(([^)]+)\)', name_part)
                    network = network_match.group(1) if network_match else ""
                    
                    # Удаление сети из имени
                    name = re.sub(r'\s*\([^)]+\)', '', name_part).strip()
                    
                    tokens.append(TokenListItem(
                        ticker=ticker,
                        name=name,
                        network=network,
                        type="unknown"
                    ))
            else:
                # Простое имя токена
                if len(line.strip()) > 1 and not line.startswith('*'):
                    tokens.append(TokenListItem(
                        ticker=line.strip(),
                        name="",
                        network="",
                        type="unknown"
                    ))
        
        return tokens
    
    @staticmethod
    def parse_token_info(output: List[str]) -> Optional[TokenInfo]:
        """
        Парсит вывод команды 'token info'
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            TokenInfo или None если не удалось распарсить
        """
        info = {
            'ticker': '',
            'name': '',
            'total_supply': '0',
            'circulating_supply': '0',
            'emission_rate': '0',
            'type': '',
            'network': ''
        }
        
        for line in output:
            if not line.strip():
                continue
                
            # Поиск различных полей
            if 'ticker' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    info['ticker'] = parts[1].strip()
            
            elif 'name' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    info['name'] = parts[1].strip()
            
            elif 'total supply' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    supply_str = parts[1].strip()
                    # Извлечение числового значения
                    match = re.search(r'([\d,]+)', supply_str)
                    if match:
                        info['total_supply'] = match.group(1).replace(',', '')
            
            elif 'circulating' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    supply_str = parts[1].strip()
                    match = re.search(r'([\d,]+)', supply_str)
                    if match:
                        info['circulating_supply'] = match.group(1).replace(',', '')
            
            elif 'emission' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    rate_str = parts[1].strip()
                    match = re.search(r'([\d.]+)', rate_str)
                    if match:
                        info['emission_rate'] = match.group(1)
            
            elif 'type' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    info['type'] = parts[1].strip()
            
            elif 'network' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    info['network'] = parts[1].strip()
        
        if info['ticker'] or info['name']:
            return TokenInfo(
                ticker=info['ticker'],
                name=info['name'],
                total_supply=info['total_supply'],
                circulating_supply=info['circulating_supply'],
                emission_rate=info['emission_rate'],
                type=info['type'],
                network=info['network']
            )
        return None
    
    @staticmethod
    def parse_token_emission(output: List[str]) -> Dict[str, str]:
        """
        Парсит вывод команды 'token emit'
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Словарь с информацией об эмиссии
        """
        result = {
            'status': 'unknown',
            'token': '',
            'amount': '',
            'hash': '',
            'error': ''
        }
        
        for line in output:
            if not line.strip():
                continue
                
            if 'success' in line.lower() or 'emitted' in line.lower():
                result['status'] = 'success'
                
            elif 'error' in line.lower() or 'failed' in line.lower():
                result['status'] = 'error'
                result['error'] = line.strip()
                
            elif 'token' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['token'] = parts[1].strip()
                    
            elif 'amount' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['amount'] = parts[1].strip()
                    
            elif 'hash' in line.lower() and ':' in line:
                parts = line.split(':', 1)
                if len(parts) == 2:
                    result['hash'] = parts[1].strip()
        
        return result
    
    @staticmethod
    def parse_token_balance(output: List[str]) -> List[Dict[str, str]]:
        """
        Парсит вывод команды для баланса токенов
        
        Args:
            output: Список строк вывода команды
            
        Returns:
            Список словарей с информацией о балансах токенов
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