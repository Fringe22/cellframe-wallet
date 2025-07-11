#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Модуль для работы с удаленной нодой Cellframe через HTTP API
"""

import json
import urllib.request
import urllib.parse
import urllib.error
from typing import Dict, List, Optional, Any, Tuple
import logging

# Настройка логирования
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class RemoteNodeClient:
    """Клиент для работы с удаленной нодой Cellframe"""
    
    def __init__(self, base_url: str = "http://rpc.cellframe.net"):
        """
        Инициализация клиента
        
        Args:
            base_url: Базовый URL удаленной ноды
        """
        self.base_url = base_url.rstrip('/')
        self.timeout = 30  # Таймаут запроса в секундах
        
    def _make_request(self, method: str, params: List[str], request_id: str = "1") -> Dict[str, Any]:
        """
        Выполняет HTTP запрос к удаленной ноде
        
        Args:
            method: Метод API
            params: Параметры запроса
            request_id: ID запроса
            
        Returns:
            Ответ от API в формате JSON
        """
        try:
            # Формируем данные запроса
            request_data = {
                "method": method,
                "params": params,
                "id": request_id
            }
            
            # Преобразуем в JSON
            json_data = json.dumps(request_data).encode('utf-8')
            
            # Создаем HTTP запрос
            request = urllib.request.Request(
                self.base_url,
                data=json_data,
                headers={
                    'Content-Type': 'application/json',
                    'Accept': 'application/json'
                }
            )
            
            # Выполняем запрос
            logger.info(f"Making request to {self.base_url} with method {method}")
            
            with urllib.request.urlopen(request, timeout=self.timeout) as response:
                response_data = response.read().decode('utf-8')
                return json.loads(response_data)
                
        except urllib.error.HTTPError as e:
            logger.error(f"HTTP Error: {e.code} - {e.reason}")
            return {"error": f"HTTP Error: {e.code} - {e.reason}"}
        except urllib.error.URLError as e:
            logger.error(f"URL Error: {e.reason}")
            return {"error": f"Connection error: {e.reason}"}
        except json.JSONDecodeError as e:
            logger.error(f"JSON Decode Error: {e}")
            return {"error": f"Invalid JSON response: {e}"}
        except Exception as e:
            logger.error(f"Unexpected error: {e}")
            return {"error": f"Unexpected error: {e}"}

    def get_transaction_history(self, address: str, network: str = "Backbone", 
                              limit: int = 50, offset: int = 0) -> Dict[str, Any]:
        """
        Получает историю транзакций для указанного адреса
        
        Args:
            address: Адрес кошелька
            network: Сеть (по умолчанию "Backbone")
            limit: Лимит транзакций (по умолчанию 50)
            offset: Смещение (по умолчанию 0)
            
        Returns:
            Ответ от API с историей транзакций
        """
        # Формируем параметры запроса в правильном формате
        # API ожидает параметры в виде одной строки с разделителями ";"
        params = [
            f"tx_history;-net;{network};-addr;{address};-limit;{limit};-offset;{offset};-head"
        ]
        
        return self._make_request("tx_history", params)

    def get_wallet_list(self) -> Dict[str, Any]:
        """
        Получает список кошельков от удаленной ноды
        
        Returns:
            Ответ от API с списком кошельков
        """
        params = ["wallet;list;"]
        return self._make_request("wallet", params)
        
    def get_wallet_info(self, wallet_name: str, network: str = "Backbone") -> Dict[str, Any]:
        """
        Получает информацию о кошельке от удаленной ноды
        
        Args:
            wallet_name: Имя кошелька
            network: Сеть
            
        Returns:
            Ответ от API с информацией о кошельке
        """
        params = [f"wallet;info;-w;{wallet_name};-net;{network};"]
        return self._make_request("wallet", params)
    
    def get_networks_list(self) -> Dict[str, Any]:
        """
        Получает список доступных сетей от удаленной ноды
        
        Returns:
            Ответ от API с списком сетей
        """
        params = ["-net;list"]
        return self._make_request("net", params)
    
    def get_networks(self) -> List[str]:
        """
        Получает список доступных сетей
        
        Returns:
            Список названий сетей
        """
        try:
            response = self.get_networks_list()
            
            if "result" in response and isinstance(response["result"], list):
                if len(response["result"]) > 0:
                    first_item = response["result"][0]
                    if isinstance(first_item, dict) and "networks" in first_item:
                        return first_item["networks"]
            
            logger.warning("Could not get networks from API, using fallback")
            # Возвращаем известные сети как fallback
            return ["Backbone", "Kelvin", "Subzero", "Mileena"]
            
        except Exception as e:
            logger.error(f"Error getting networks from API: {e}")
            return ["Backbone", "Kelvin", "Subzero", "Mileena"]

    def test_connection(self) -> Dict[str, Any]:
        """
        Тестирует соединение с удаленной нодой
        
        Returns:
            Результат тестирования
        """
        try:
            # Простой тест - попытка получить пустую историю
            test_params = [
                "tx_history;-net;Backbone;-addr;test_address;-limit;1;-offset;0"
            ]
            
            result = self._make_request("tx_history", test_params, "test")
            
            if "error" in result:
                return {
                    "success": False,
                    "message": f"Connection failed: {result['error']}"
                }
            else:
                return {
                    "success": True,
                    "message": "Connection successful",
                    "url": self.base_url
                }
                
        except Exception as e:
            return {
                "success": False,
                "message": f"Connection test failed: {str(e)}"
            }

class RemoteNodeTransactionParser:
    """Парсер для данных полученных от удаленной ноды"""
    
    @staticmethod
    def parse_transaction_history(api_response: Dict[str, Any]) -> List[Dict[str, Any]]:
        """
        Парсит ответ API в унифицированный формат транзакций
        
        Args:
            api_response: Ответ от API
            
        Returns:
            Список транзакций в унифицированном формате
        """
        transactions = []
        
        try:
            # Проверяем наличие ошибок
            if "error" in api_response:
                logger.error(f"API Error: {api_response['error']}")
                return []
            
            # Проверяем формат ответа
            if "result" not in api_response:
                logger.error("No result in API response")
                return []
                
            result = api_response["result"]
            if not isinstance(result, list):
                logger.error("Invalid result format: result is not a list")
                return []
                
            # Проверяем на ошибки в первом элементе
            if len(result) >= 1 and isinstance(result[0], dict) and "errors" in result[0]:
                errors = result[0]["errors"]
                for error in errors:
                    logger.error(f"API Error: {error.get('message', 'Unknown error')} (code: {error.get('code', 'N/A')})")
                return []
                
            if len(result) < 2:
                logger.error("Invalid result format: insufficient elements")
                return []
            
            # Анализируем структуру ответа
            logger.info(f"Result structure: {type(result)}, length: {len(result)}")
            
            # Проверяем правильную структуру ответа
            # result[0] - список с адресом, лимитом и транзакциями
            # result[1] - статистика сети
            tx_list = []
            
            if len(result) >= 1 and isinstance(result[0], list):
                # Первый элемент - список с данными
                data_list = result[0]
                logger.info(f"Data list length: {len(data_list)}")
                
                # Транзакции начинаются с 3-го элемента (индекс 2)
                # Первые два элемента - адрес и лимит
                for i in range(2, len(data_list)):
                    item = data_list[i]
                    if isinstance(item, dict) and "hash" in item:
                        tx_list.append(item)
                        logger.info(f"Found transaction: {item.get('hash', 'N/A')}")
                        
            logger.info(f"Found {len(tx_list)} transactions to parse")
            
            for tx_data in tx_list:
                if isinstance(tx_data, dict):
                    parsed_tx = RemoteNodeTransactionParser._parse_single_transaction(tx_data)
                    if parsed_tx:
                        transactions.append(parsed_tx)
                        
        except Exception as e:
            logger.error(f"Error parsing transaction history: {e}")
            
        return transactions
    
    @staticmethod
    def _parse_single_transaction(tx_data: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        """
        Парсит одну транзакцию в унифицированный формат
        
        Args:
            tx_data: Данные транзакции от API
            
        Returns:
            Транзакция в унифицированном формате
        """
        try:
            # Извлекаем базовую информацию
            # ВАЖНО: Все значения должны быть простыми типами для PyOtherSide
            # Функция для безопасного преобразования в строку
            def safe_str(value):
                return str(value) if value is not None else ""
            
            def safe_int(value, default=-1):
                try:
                    return int(value) if value is not None else default
                except (ValueError, TypeError):
                    return default
            
            transaction = {
                "hash": safe_str(tx_data.get("hash", "")),
                "status": safe_str(tx_data.get("status", "UNKNOWN")),
                "date": safe_str(tx_data.get("tx_created", "")),
                "network": "Unknown",  # Будет определено из контекста
                "type": "UNKNOWN",
                "amount": "0",
                "token": "UNKNOWN",
                "from": "",
                "to": "",
                "fee": "0",
                "atom_hash": safe_str(tx_data.get("atom_hash", "")),
                "service": safe_str(tx_data.get("service", "UNKNOWN")),
                "action": safe_str(tx_data.get("action", "UNKNOWN")),
                "ret_code": safe_int(tx_data.get("ret_code"), -1),
                "ret_code_str": safe_str(tx_data.get("ret_code_str", "Unknown"))
            }
            
            # Парсим данные транзакции
            tx_items = tx_data.get("data", [])
            
            if tx_items:
                # Берем первый элемент для основной информации
                first_item = tx_items[0]
                tx_type = first_item.get("tx_type", "unknown")
                
                if tx_type == "recv":
                    transaction["type"] = "IN"
                    transaction["amount"] = safe_str(first_item.get("recv_coins", "0"))
                    transaction["token"] = safe_str(first_item.get("token", "UNKNOWN"))
                    transaction["from"] = safe_str(first_item.get("source_address", ""))
                    transaction["to"] = ""  # Получатель - наш адрес
                    
                elif tx_type == "send":
                    transaction["type"] = "OUT"
                    transaction["amount"] = safe_str(first_item.get("send_coins", "0"))
                    transaction["token"] = safe_str(first_item.get("token", "UNKNOWN"))
                    transaction["from"] = ""  # Отправитель - наш адрес
                    transaction["to"] = safe_str(first_item.get("destination_address", ""))
                    
                    # Ищем комиссию в других элементах
                    for item in tx_items:
                        if item.get("destination_address") == "DAP_CHAIN_TX_OUT_COND_SUBTYPE_FEE":
                            transaction["fee"] = safe_str(item.get("send_coins", "0"))
                            break
                else:
                    transaction["type"] = "OTHER"
                    transaction["amount"] = safe_str(first_item.get("recv_coins", first_item.get("send_coins", "0")))
                    transaction["token"] = safe_str(first_item.get("token", "UNKNOWN"))
            
            return transaction
            
        except Exception as e:
            logger.error(f"Error parsing single transaction: {e}")
            return None
    
    @staticmethod
    def parse_wallet_list(api_response: Dict[str, Any]) -> List[str]:
        """
        Парсит список кошельков от API
        
        Args:
            api_response: Ответ от API
            
        Returns:
            Список названий кошельков
        """
        wallets = []
        
        try:
            # Проверяем наличие ошибок
            if "error" in api_response:
                logger.error(f"API Error: {api_response['error']}")
                return []
            
            # Проверяем формат ответа
            if "result" not in api_response:
                logger.error("No result in wallet list API response")
                return []
                
            result = api_response["result"]
            if not isinstance(result, list):
                logger.error("Invalid wallet list result format: result is not a list")
                return []
                
            # Ищем кошельки в структуре ответа
            for item in result:
                if isinstance(item, list):
                    # Кошельки находятся в списке внутри result
                    for wallet_data in item:
                        if isinstance(wallet_data, dict) and "Wallet" in wallet_data:
                            wallet_name = wallet_data["Wallet"]
                            # Убираем расширение .dwallet если есть
                            if wallet_name.endswith(".dwallet"):
                                wallet_name = wallet_name[:-8]
                            wallets.append(wallet_name)
                            logger.info(f"Found wallet: {wallet_name}")
                            
        except Exception as e:
            logger.error(f"Error parsing wallet list: {e}")
            
        return wallets
    
    @staticmethod
    def parse_networks_list(api_response: Dict[str, Any]) -> List[str]:
        """
        Парсит список сетей от API
        
        Args:
            api_response: Ответ от API
            
        Returns:
            Список названий сетей
        """
        networks = []
        
        try:
            # Проверяем наличие ошибок
            if "error" in api_response:
                logger.error(f"API Error: {api_response['error']}")
                return []
            
            # Проверяем формат ответа
            if "result" not in api_response:
                logger.error("No result in networks list API response")
                return []
                
            result = api_response["result"]
            if not isinstance(result, list):
                logger.error("Invalid networks list result format: result is not a list")
                return []
                
            # Ищем сети в структуре ответа
            for item in result:
                if isinstance(item, dict) and "networks" in item:
                    network_list = item["networks"]
                    if isinstance(network_list, list):
                        networks.extend(network_list)
                        logger.info(f"Found networks: {network_list}")
                        
        except Exception as e:
            logger.error(f"Error parsing networks list: {e}")
            
        return networks
    
    @staticmethod
    def parse_wallet_info(api_response: Dict[str, Any]) -> Dict[str, Any]:
        """
        Парсит информацию о кошельке от API
        
        Args:
            api_response: Ответ от API
            
        Returns:
            Словарь с информацией о кошельке (включая адрес)
        """
        wallet_info = {}
        
        try:
            # Проверяем наличие ошибок
            if "error" in api_response:
                logger.error(f"API Error: {api_response['error']}")
                return {}
            
            # Проверяем формат ответа
            if "result" not in api_response:
                logger.error("No result in wallet info API response")
                return {}
                
            result = api_response["result"]
            if not isinstance(result, list):
                logger.error("Invalid wallet info result format: result is not a list")
                return {}
                
            # Ищем информацию о кошельке в структуре ответа
            for item in result:
                if isinstance(item, list):
                    # Информация о кошельке находится в списке внутри result
                    for wallet_data in item:
                        if isinstance(wallet_data, dict):
                            # Проверяем разные возможные ключи для адреса
                            for key in ['addr', 'address', 'wallet_address']:
                                if key in wallet_data:
                                    wallet_info['address'] = wallet_data[key]
                                    logger.info(f"Found wallet address: {wallet_data[key]}")
                                    break
                            
                            # Дополнительная информация
                            for key in ['network', 'balance', 'fee', 'wallet', 'sign', 'signs']:
                                if key in wallet_data:
                                    wallet_info[key] = wallet_data[key]
                elif isinstance(item, dict):
                    # Проверяем разные возможные ключи для адреса
                    for key in ['addr', 'address', 'wallet_address']:
                        if key in item:
                            wallet_info['address'] = item[key]
                            logger.info(f"Found wallet address: {item[key]}")
                            break
                    
                    # Дополнительная информация
                    for key in ['network', 'balance', 'fee', 'wallet', 'sign', 'signs']:
                        if key in item:
                            wallet_info[key] = item[key]
                            
        except Exception as e:
            logger.error(f"Error parsing wallet info: {e}")
            
        return wallet_info

# Функции для интеграции с QML
def get_transaction_history_from_remote_node(wallet_name_or_address: str, network: str = "", 
                                           limit: int = 50, offset: int = 0, base_url: str = "http://rpc.cellframe.net") -> List[Dict[str, Any]]:
    """
    Получает историю транзакций от удаленной ноды для QML
    
    Args:
        wallet_name_or_address: Имя кошелька или адрес кошелька
        network: Сеть (пустая строка для Backbone)
        limit: Лимит транзакций
        offset: Смещение
        base_url: URL удаленной ноды
        
    Returns:
        Список транзакций
    """
    if not wallet_name_or_address:
        return []
        
    network = network or "Backbone"
    
    try:
        client = RemoteNodeClient(base_url)
        
        # Определяем, передано ли имя кошелька или адрес
        # Адрес кошелька обычно длинная строка (50+ символов)
        # Имя кошелька обычно короткое (до 20 символов)
        address = wallet_name_or_address
        
        if len(wallet_name_or_address) < 50:
            # Вероятно, это имя кошелька - получаем адрес
            logger.info(f"Getting address for wallet name: {wallet_name_or_address}")
            wallet_info_response = client.get_wallet_info(wallet_name_or_address, network)
            
            parser = RemoteNodeTransactionParser()
            wallet_info = parser.parse_wallet_info(wallet_info_response)
            
            if wallet_info and 'address' in wallet_info:
                address = wallet_info['address']
                logger.info(f"Found address for wallet {wallet_name_or_address}: {address}")
            else:
                logger.error(f"Could not get address for wallet: {wallet_name_or_address}")
                return []
        
        # Получаем историю транзакций по адресу
        response = client.get_transaction_history(address, network, limit, offset)
        
        parser = RemoteNodeTransactionParser()
        transactions = parser.parse_transaction_history(response)
        
        # Добавляем информацию о сети
        for tx in transactions:
            tx["network"] = network
            
        return transactions
        
    except Exception as e:
        logger.error(f"Error getting transaction history from remote node: {e}")
        return []

def test_remote_node_connection(base_url: str = "http://rpc.cellframe.net") -> Dict[str, Any]:
    """
    Тестирует соединение с удаленной нодой для QML
    
    Args:
        base_url: URL удаленной ноды
    
    Returns:
        Результат тестирования
    """
    try:
        client = RemoteNodeClient(base_url)
        result = client.test_connection()
        
        # Убеждаемся, что возвращаем простые типы данных для PyOtherSide
        return {
            "success": bool(result.get("success", False)),
            "message": str(result.get("message", "Unknown")),
            "url": str(base_url)
        }
    except Exception as e:
        return {
            "success": False,
            "message": f"Test failed: {str(e)}",
            "url": str(base_url)
        }

def get_remote_node_networks(base_url: str = "http://rpc.cellframe.net") -> List[str]:
    """
    Получает список сетей от удаленной ноды для QML
    
    Args:
        base_url: URL удаленной ноды
    
    Returns:
        Список сетей
    """
    try:
        client = RemoteNodeClient(base_url)
        response = client.get_networks_list()
        
        parser = RemoteNodeTransactionParser()
        networks = parser.parse_networks_list(response)
        
        return networks if networks else ["Backbone"]
    except Exception as e:
        logger.error(f"Error getting networks: {e}")
        return ["Backbone"]

def get_remote_node_wallets(base_url: str = "http://rpc.cellframe.net") -> List[str]:
    """
    Получает список кошельков от удаленной ноды для QML
    
    Args:
        base_url: URL удаленной ноды
    
    Returns:
        Список кошельков
    """
    try:
        client = RemoteNodeClient(base_url)
        response = client.get_wallet_list()
        
        parser = RemoteNodeTransactionParser()
        wallets = parser.parse_wallet_list(response)
        
        return wallets
    except Exception as e:
        logger.error(f"Error getting wallets from remote node: {e}")
        return []

# Функции для тестирования
def test_remote_node_parsing():
    """Тестирует парсинг ответа от удаленной ноды"""
    sample_response = {
        "type": 2,
        "result": [
            [
                {"address": "test_address"},
                {"limit": 50},
                {
                    "status": "ACCEPTED",
                    "hash": "0x9B5EC43972F053D48DA47B9EF16810BE7E637887017395BC9D7330A15E26A02A",
                    "tx_created": "Thu, 29 Sep 2022 07:50:24 +0000",
                    "service": "transfer",
                    "action": "regular",
                    "ret_code": 0,
                    "ret_code_str": "No error",
                    "data": [
                        {
                            "tx_type": "recv",
                            "recv_coins": "100.0",
                            "token": "CELL",
                            "source_address": "test_sender_address"
                        }
                    ]
                }
            ]
        ],
        "id": 1
    }
    
    parser = RemoteNodeTransactionParser()
    transactions = parser.parse_transaction_history(sample_response)
    
    print("Parsed transactions:")
    for tx in transactions:
        print(f"  Hash: {tx['hash']}")
        print(f"  Type: {tx['type']}")
        print(f"  Amount: {tx['amount']} {tx['token']}")
        print(f"  Status: {tx['status']}")
        print("  ---")
    
    return transactions

def test_remote_node_wallets_and_networks():
    """Тестирует получение кошельков и сетей от удаленной ноды"""
    print("=== Тестирование получения кошельков и сетей ===")
    
    # Тест получения кошельков
    print("\n1. Тест получения кошельков:")
    wallets = get_remote_node_wallets()
    print(f"Получено кошельков: {len(wallets)}")
    for wallet in wallets[:5]:  # Показываем первые 5
        print(f"  - {wallet}")
    
    # Тест получения сетей
    print("\n2. Тест получения сетей:")
    networks = get_remote_node_networks()
    print(f"Получено сетей: {len(networks)}")
    for network in networks:
        print(f"  - {network}")
    
    # Тест парсинга примеров ответов
    print("\n3. Тест парсинга примеров ответов:")
    
    # Пример ответа для кошельков
    wallet_response = {
        "type": 2,
        "result": [
            [
                {"Wallet": "12323.dwallet", "status": "unprotected", "deprecated": "false"},
                {"Wallet": "test.dwallet", "status": "unprotected", "deprecated": "false"},
                {"Wallet": "Rrr.dwallet", "status": "unprotected", "deprecated": "false"}
            ]
        ],
        "id": 1,
        "version": 1
    }
    
    parser = RemoteNodeTransactionParser()
    parsed_wallets = parser.parse_wallet_list(wallet_response)
    print(f"  Распарсенные кошельки: {parsed_wallets}")
    
    # Пример ответа для сетей
    networks_response = {
        "type": 2,
        "result": [
            {"networks": ["Backbone", "KelVPN"]}
        ],
        "id": 1,
        "version": 1
    }
    
    parsed_networks = parser.parse_networks_list(networks_response)
    print(f"  Распарсенные сети: {parsed_networks}")
    
    return {
        "wallets": wallets,
        "networks": networks,
        "parsed_wallets": parsed_wallets,
        "parsed_networks": parsed_networks
    }

def get_module_version_info():
    """
    Возвращает информацию о версии модуля для диагностики
    
    Returns:
        Информация о модуле
    """
    import sys
    import inspect
    
    # Проверяем наличие функции safe_str в _parse_single_transaction
    parse_func = RemoteNodeTransactionParser._parse_single_transaction
    source_lines = inspect.getsourcelines(parse_func)[0]
    has_safe_str = any('safe_str' in line for line in source_lines)
    has_safe_int = any('safe_int' in line for line in source_lines)
    
    version_info = {
        "module_name": __name__,
        "file_path": __file__,
        "has_safe_str_fix": has_safe_str,
        "has_safe_int_fix": has_safe_int,
        "is_fixed": has_safe_str and has_safe_int,
        "module_in_cache": __name__ in sys.modules,
        "python_version": sys.version
    }
    
    logger.info(f"Module version info: {version_info}")
    return version_info

def diagnose_pyotherside_issue():
    """
    Диагностирует проблему с PyOtherSide
    
    Returns:
        Результат диагностики
    """
    try:
        print("🔍 Диагностика проблемы PyOtherSide")
        print("=" * 50)
        
        # Проверяем версию модуля
        version_info = get_module_version_info()
        print(f"📋 Информация о модуле:")
        for key, value in version_info.items():
            print(f"   {key}: {value}")
        
        if not version_info["is_fixed"]:
            print("❌ ПРОБЛЕМА: Исправления не применились!")
            print("💡 Решение: Нажмите кнопку 'Перезагрузить' в интерфейсе")
        else:
            print("✅ Исправления применены")
            
        # Тестируем парсинг с проблемными данными
        test_data = {
            "hash": "test",
            "status": None,
            "tx_created": 123,
            "ret_code": "0",
            "data": [{
                "tx_type": "recv",
                "recv_coins": None,
                "token": 456
            }]
        }
        
        print("\n🧪 Тест парсинга проблемных данных:")
        result = RemoteNodeTransactionParser._parse_single_transaction(test_data)
        
        if result:
            print("✅ Парсинг успешен")
            for key, value in result.items():
                print(f"   {key}: {type(value)} = {repr(value)}")
        else:
            print("❌ Ошибка парсинга")
            
        return {
            "success": True,
            "version_info": version_info,
            "test_result": result is not None
        }
        
    except Exception as e:
        print(f"❌ Ошибка диагностики: {e}")
        return {
            "success": False,
            "error": str(e)
        }

if __name__ == "__main__":
    # Тестирование
    print("Testing remote node parsing...")
    test_remote_node_parsing()
    
    print("\nTesting connection...")
    result = test_remote_node_connection()
    print(f"Connection test: {result}")
    
    print("\nTesting wallets and networks...")
    wallets_networks_result = test_remote_node_wallets_and_networks()
    print(f"Wallets and networks test completed")
    
    print("\nTesting module diagnostics...")
    diagnose_pyotherside_issue() 