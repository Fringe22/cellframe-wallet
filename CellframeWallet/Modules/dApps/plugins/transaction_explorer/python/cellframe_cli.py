#!/usr/bin/env python3
"""
Cellframe CLI Python Module
Модуль для работы с cellframe-node-cli из Python
Основа для новой архитектуры dApps
"""

import subprocess
import json
import os
import sys
from typing import Dict, List, Optional, Union, Any
from dataclasses import dataclass
from enum import Enum

class CellframeCLIError(Exception):
    """Базовое исключение для ошибок CLI"""
    pass

class CommandType(Enum):
    """Типы команд CLI"""
    WALLET = "wallet"
    TOKEN = "token"
    LEDGER = "ledger"
    TRANSACTION = "tx"
    NETWORK = "net"
    NODE = "node"
    CHAIN = "chain"
    MEMPOOL = "mempool"
    STATS = "stats"

@dataclass
class CLIResponse:
    """Структура ответа от CLI"""
    success: bool
    data: List[str]
    error: Optional[str] = None
    raw_output: Optional[str] = None
    return_code: int = 0

class CellframeCLI:
    """Основной класс для работы с Cellframe CLI"""
    
    def __init__(self, cli_path: str = None):
        """
        Инициализация CLI клиента
        
        Args:
            cli_path: Путь к исполняемому файлу cellframe-node-cli
        """
        self.cli_path = cli_path or self._get_default_cli_path()
        self._validate_cli_path()
    
    def _get_default_cli_path(self) -> str:
        """Получить путь к CLI по умолчанию"""
        if sys.platform == 'win32':
            return r'C:\Program Files\cellframe-node\cellframe-node-cli.exe'
        elif sys.platform == 'darwin':
            return '/Applications/Cellframe.app/Contents/MacOS/cellframe-node-cli'
        else:  # Linux
            return '/usr/bin/cellframe-node-cli'
    
    def _validate_cli_path(self) -> None:
        """Проверить доступность CLI"""
        if not os.path.exists(self.cli_path):
            raise CellframeCLIError(f"CLI executable not found at: {self.cli_path}")
    
    def _execute_command(self, command: List[str], timeout: int = 30) -> CLIResponse:
        """
        Выполнить команду CLI
        
        Args:
            command: Список аргументов команды
            timeout: Таймаут выполнения в секундах
            
        Returns:
            CLIResponse: Результат выполнения
        """
        try:
            full_command = [self.cli_path] + command
            result = subprocess.run(
                full_command,
                capture_output=True,
                text=True,
                timeout=timeout
            )
            
            if result.returncode != 0:
                return CLIResponse(
                    success=False,
                    data=[],
                    error=result.stderr.strip(),
                    raw_output=result.stdout,
                    return_code=result.returncode
                )
            
            # Разделить вывод на строки и очистить от пустых
            lines = [line.strip() for line in result.stdout.split('\n') if line.strip()]
            
            return CLIResponse(
                success=True,
                data=lines,
                raw_output=result.stdout,
                return_code=result.returncode
            )
            
        except subprocess.TimeoutExpired:
            return CLIResponse(
                success=False,
                data=[],
                error=f"Command timeout after {timeout} seconds",
                return_code=-1
            )
        except Exception as e:
            return CLIResponse(
                success=False,
                data=[],
                error=str(e),
                return_code=-1
            )
    
    def get_version(self) -> CLIResponse:
        """Получить версию CLI"""
        return self._execute_command(['version'])
    
    def get_help(self, command: str = None) -> CLIResponse:
        """
        Получить справку по команде
        
        Args:
            command: Команда для получения справки (или общая справка если None)
        """
        if command:
            return self._execute_command([command, 'help'])
        else:
            return self._execute_command(['help'])
    
    # Методы для работы с кошельком
    def wallet_list(self) -> CLIResponse:
        """Получить список кошельков"""
        return self._execute_command(['wallet', 'list'])
    
    def wallet_info(self, wallet_name: str) -> CLIResponse:
        """Получить информацию о кошельке"""
        return self._execute_command(['wallet', 'info', '-w', wallet_name])
    
    def wallet_new(self, wallet_name: str, password: str = None) -> CLIResponse:
        """Создать новый кошелек"""
        cmd = ['wallet', 'new', '-w', wallet_name]
        if password:
            cmd.extend(['-password', password])
        return self._execute_command(cmd)
    
    # Методы для работы с токенами
    def token_list(self, network: str = None) -> CLIResponse:
        """Получить список токенов"""
        cmd = ['token', 'list']
        if network:
            cmd.extend(['-net', network])
        return self._execute_command(cmd)
    
    def token_info(self, token_ticker: str, network: str = None) -> CLIResponse:
        """Получить информацию о токене"""
        cmd = ['token', 'info', '-token', token_ticker]
        if network:
            cmd.extend(['-net', network])
        return self._execute_command(cmd)
    
    # Методы для работы с транзакциями
    def tx_create(self, wallet_name: str, from_addr: str, to_addr: str, 
                  amount: str, token: str, network: str) -> CLIResponse:
        """Создать транзакцию"""
        return self._execute_command([
            'tx_create',
            '-w', wallet_name,
            '-from', from_addr,
            '-to', to_addr,
            '-value', amount,
            '-token', token,
            '-net', network
        ])
    
    def tx_history(self, wallet_name: str = None, address: str = None, 
                   network: str = None) -> CLIResponse:
        """Получить историю транзакций"""
        cmd = ['tx_history']
        if wallet_name:
            cmd.extend(['-w', wallet_name])
        if address:
            cmd.extend(['-addr', address])
        if network:
            cmd.extend(['-net', network])
        return self._execute_command(cmd)
    
    # Методы для работы с реестром
    def ledger_list(self, network: str = None) -> CLIResponse:
        """Получить список в реестре"""
        cmd = ['ledger', 'list']
        if network:
            cmd.extend(['-net', network])
        return self._execute_command(cmd)
    
    # Методы для работы с сетью
    def net_list(self) -> CLIResponse:
        """Получить список сетей"""
        return self._execute_command(['net', 'list'])
    
    def net_stats(self, network: str) -> CLIResponse:
        """Получить статистику сети"""
        return self._execute_command(['net', 'stats', '-net', network])
    
    # Методы для работы с узлом
    def node_status(self) -> CLIResponse:
        """Получить статус узла"""
        return self._execute_command(['node', 'status'])
    
    def get_stats(self) -> CLIResponse:
        """Получить общую статистику"""
        return self._execute_command(['stats'])

# Функции для интеграции с QML через PyOtherSide
def create_cli_instance(cli_path: str = None) -> CellframeCLI:
    """Создать экземпляр CLI для использования в QML"""
    try:
        return CellframeCLI(cli_path)
    except Exception as e:
        print(f"Error creating CLI instance: {e}")
        return None

# Простые функции для интеграции с QML
def get_wallet_list() -> List[str]:
    """Получить список кошельков для QML"""
    try:
        cli = CellframeCLI()
        response = cli.wallet_list()
        if not response.success:
            return [f"Error: {response.error}"]
        
        # Парсинг списка кошельков
        wallets = []
        for line in response.data:
            if line.startswith("Wallet:"):
                # Извлекаем имя кошелька после "Wallet: "
                wallet_name = line.replace("Wallet:", "").strip()
                if wallet_name:
                    wallets.append(wallet_name)
        
        return wallets if wallets else ["No wallets found"]
    except Exception as e:
        return [f"Error: {str(e)}"]

def get_token_list(network: str = None) -> List[str]:
    """Получить список токенов для QML"""
    try:
        cli = CellframeCLI()
        response = cli.token_list(network)
        return response.data if response.success else [f"Error: {response.error}"]
    except Exception as e:
        return [f"Error: {str(e)}"]

def get_node_status() -> List[str]:
    """Получить статус узла для QML"""
    try:
        cli = CellframeCLI()
        response = cli.node_status()
        return response.data if response.success else [f"Error: {response.error}"]
    except Exception as e:
        return [f"Error: {str(e)}"]

def get_network_list() -> List[str]:
    """Получить список сетей для QML"""
    try:
        cli = CellframeCLI()
        response = cli.net_list()
        if not response.success:
            return [f"Error: {response.error}"]
        
        # Парсинг списка сетей
        networks = []
        for line in response.data:
            if line.startswith("networks:"):
                # Извлекаем сети после "networks: "
                network_part = line.replace("networks:", "").strip()
                if network_part:
                    # Разделяем сети по запятой
                    network_list = [net.strip() for net in network_part.split(",")]
                    networks.extend(network_list)
            elif line.strip() and not line.startswith("networks:"):
                # Если строка не начинается с "networks:", добавляем её как сеть
                networks.append(line.strip())
        
        return networks if networks else ["No networks found"]
    except Exception as e:
        return [f"Error: {str(e)}"]

def get_networks() -> List[str]:
    """Получить список сетей для QML (алиас для get_network_list)"""
    return get_network_list()

# Функция для тестирования
def test_cli_connection() -> List[str]:
    """Тестовая функция для проверки соединения с CLI"""
    try:
        cli = CellframeCLI()
        response = cli.get_version()
        if response.success:
            return ['CLI connected successfully', f'Version: {response.data[0] if response.data else "Unknown"}']
        else:
            return ['CLI connection failed', f'Error: {response.error}']
    except Exception as e:
        return ['CLI connection failed', f'Exception: {str(e)}'] 