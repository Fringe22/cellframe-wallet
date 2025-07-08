#!/usr/bin/env python3
"""
Token Info Viewer - Демонстрационное dApps приложение
Просмотрщик информации о токенах Cellframe
"""

import sys
import os
from typing import List, Dict, Any

# Добавляем родительскую директорию в path для импорта модулей
current_dir = os.path.dirname(os.path.abspath(__file__))
parent_dir = os.path.dirname(current_dir)
sys.path.insert(0, parent_dir)

from cellframe_cli import CellframeCLI, CLIResponse
from parsers.token_parser import TokenParser, TokenListItem, TokenInfo

class TokenViewer:
    """Класс для просмотра информации о токенах"""
    
    def __init__(self):
        """Инициализация"""
        self.cli = CellframeCLI()
        self.current_tokens = {}
        self.current_networks = []
    
    def get_network_list(self) -> List[Dict[str, Any]]:
        """
        Получить список доступных сетей
        
        Returns:
            Список словарей с информацией о сетях
        """
        try:
            response = self.cli.net_list()
            if not response.success:
                return [{"error": f"Ошибка получения списка сетей: {response.error}"}]
            
            networks = []
            for line in response.data:
                if line.strip() and not line.startswith('#'):
                    networks.append({
                        "name": line.strip(),
                        "type": "network",
                        "status": "active"
                    })
            
            self.current_networks = [net["name"] for net in networks]
            return networks
            
        except Exception as e:
            return [{"error": f"Исключение при получении сетей: {str(e)}"}]
    
    def get_tokens_for_network(self, network: str) -> List[Dict[str, Any]]:
        """
        Получить список токенов для указанной сети
        
        Args:
            network: Имя сети
            
        Returns:
            Список словарей с информацией о токенах
        """
        try:
            response = self.cli.token_list(network)
            if not response.success:
                return [{"error": f"Ошибка получения токенов для сети {network}: {response.error}"}]
            
            # Парсим ответ
            tokens = TokenParser.parse_token_list(response.data)
            
            # Сохраняем токены
            if network not in self.current_tokens:
                self.current_tokens[network] = {}
            
            # Конвертируем в словари для QML
            result = []
            for token in tokens:
                token_data = {
                    "ticker": token.ticker,
                    "name": token.name,
                    "network": network,
                    "type": token.type
                }
                self.current_tokens[network][token.ticker] = token_data
                result.append(token_data)
            
            return result
            
        except Exception as e:
            return [{"error": f"Исключение при получении токенов: {str(e)}"}]
    
    def get_token_detailed_info(self, ticker: str, network: str) -> Dict[str, Any]:
        """
        Получить детальную информацию о токене
        
        Args:
            ticker: Тикер токена
            network: Сеть
            
        Returns:
            Словарь с детальной информацией о токене
        """
        try:
            response = self.cli.token_info(ticker, network)
            if not response.success:
                return {"error": f"Ошибка получения информации о токене {ticker}: {response.error}"}
            
            # Парсим ответ
            token_info = TokenParser.parse_token_info(response.data)
            if not token_info:
                return {"error": "Не удалось распарсить информацию о токене"}
            
            return {
                "ticker": token_info.ticker,
                "name": token_info.name,
                "total_supply": token_info.total_supply,
                "circulating_supply": token_info.circulating_supply,
                "emission_rate": token_info.emission_rate,
                "type": token_info.type,
                "network": token_info.network,
                "status": "success"
            }
            
        except Exception as e:
            return {"error": f"Исключение при получении информации о токене: {str(e)}"}
    
    def search_tokens(self, query: str) -> List[Dict[str, Any]]:
        """
        Поиск токенов по названию или тикеру
        
        Args:
            query: Поисковый запрос
            
        Returns:
            Список найденных токенов
        """
        found_tokens = []
        query_lower = query.lower()
        
        try:
            for network, tokens in self.current_tokens.items():
                for ticker, token_data in tokens.items():
                    if (query_lower in ticker.lower() or 
                        query_lower in token_data.get("name", "").lower()):
                        
                        found_tokens.append({
                            **token_data,
                            "match_type": "ticker" if query_lower in ticker.lower() else "name"
                        })
            
            return found_tokens
            
        except Exception as e:
            return [{"error": f"Ошибка поиска: {str(e)}"}]
    
    def get_all_tokens(self) -> Dict[str, List[Dict[str, Any]]]:
        """
        Получить все токены из всех сетей
        
        Returns:
            Словарь со списками токенов по сетям
        """
        all_tokens = {}
        
        try:
            # Получаем список сетей
            networks = self.get_network_list()
            
            for network_data in networks:
                if "error" in network_data:
                    continue
                    
                network_name = network_data["name"]
                tokens = self.get_tokens_for_network(network_name)
                
                if tokens and not any("error" in token for token in tokens):
                    all_tokens[network_name] = tokens
                else:
                    all_tokens[network_name] = []
            
            return all_tokens
            
        except Exception as e:
            return {"error": f"Ошибка получения всех токенов: {str(e)}"}
    
    def get_token_statistics(self) -> Dict[str, Any]:
        """
        Получить статистику по токенам
        
        Returns:
            Словарь со статистикой
        """
        try:
            total_tokens = 0
            networks_count = len(self.current_tokens)
            tokens_by_type = {}
            
            for network, tokens in self.current_tokens.items():
                total_tokens += len(tokens)
                
                for ticker, token_data in tokens.items():
                    token_type = token_data.get("type", "unknown")
                    if token_type not in tokens_by_type:
                        tokens_by_type[token_type] = 0
                    tokens_by_type[token_type] += 1
            
            return {
                "total_tokens": total_tokens,
                "networks_count": networks_count,
                "tokens_by_type": tokens_by_type,
                "networks": list(self.current_tokens.keys()),
                "status": "success"
            }
            
        except Exception as e:
            return {"error": f"Ошибка получения статистики: {str(e)}"}

# Функции для интеграции с QML через PyOtherSide
_token_viewer = None

def init_token_viewer() -> List[str]:
    """Инициализация модуля просмотра токенов"""
    global _token_viewer
    try:
        _token_viewer = TokenViewer()
        return ["Token Viewer инициализирован успешно"]
    except Exception as e:
        return [f"Ошибка инициализации Token Viewer: {str(e)}"]

def get_networks_for_qml() -> List[str]:
    """Получить список сетей для QML"""
    global _token_viewer
    if not _token_viewer:
        init_token_viewer()
    
    try:
        networks = _token_viewer.get_network_list()
        result = []
        
        for network in networks:
            if "error" in network:
                result.append(f"Ошибка: {network['error']}")
            else:
                result.append(f"🌐 {network['name']} ({network.get('status', 'unknown')})")
        
        return result if result else ["Сети не найдены"]
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def get_tokens_for_qml(network: str) -> List[str]:
    """Получить список токенов для QML"""
    global _token_viewer
    if not _token_viewer:
        init_token_viewer()
    
    try:
        tokens = _token_viewer.get_tokens_for_network(network)
        result = []
        
        for token in tokens:
            if "error" in token:
                result.append(f"Ошибка: {token['error']}")
            else:
                name_part = f" - {token['name']}" if token.get("name") else ""
                result.append(f"🪙 {token['ticker']}{name_part}")
        
        return result if result else [f"Токены для сети {network} не найдены"]
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def get_token_info_for_qml(ticker: str, network: str) -> List[str]:
    """Получить детальную информацию о токене для QML"""
    global _token_viewer
    if not _token_viewer:
        init_token_viewer()
    
    try:
        info = _token_viewer.get_token_detailed_info(ticker, network)
        
        if "error" in info:
            return [f"Ошибка: {info['error']}"]
        
        result = []
        result.append(f"🏷️ Тикер: {info.get('ticker', 'N/A')}")
        result.append(f"📝 Название: {info.get('name', 'N/A')}")
        result.append(f"🌐 Сеть: {info.get('network', 'N/A')}")
        result.append(f"🏭 Тип: {info.get('type', 'N/A')}")
        result.append(f"💰 Общий выпуск: {info.get('total_supply', 'N/A')}")
        result.append(f"🔄 В обращении: {info.get('circulating_supply', 'N/A')}")
        result.append(f"📊 Скорость эмиссии: {info.get('emission_rate', 'N/A')}")
        
        return result
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def search_tokens_for_qml(query: str) -> List[str]:
    """Поиск токенов для QML"""
    global _token_viewer
    if not _token_viewer:
        init_token_viewer()
    
    try:
        # Сначала загружаем все токены если еще не загружены
        if not _token_viewer.current_tokens:
            _token_viewer.get_all_tokens()
        
        tokens = _token_viewer.search_tokens(query)
        result = []
        
        for token in tokens:
            if "error" in token:
                result.append(f"Ошибка: {token['error']}")
            else:
                match_type = "📍" if token.get("match_type") == "ticker" else "📝"
                name_part = f" - {token['name']}" if token.get("name") else ""
                result.append(f"{match_type} {token['ticker']}{name_part} ({token['network']})")
        
        return result if result else [f"Токены по запросу '{query}' не найдены"]
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

def get_token_statistics_for_qml() -> List[str]:
    """Получить статистику токенов для QML"""
    global _token_viewer
    if not _token_viewer:
        init_token_viewer()
    
    try:
        stats = _token_viewer.get_token_statistics()
        
        if "error" in stats:
            return [f"Ошибка: {stats['error']}"]
        
        result = []
        result.append("📊 Статистика токенов:")
        result.append(f"🪙 Всего токенов: {stats.get('total_tokens', 0)}")
        result.append(f"🌐 Сетей: {stats.get('networks_count', 0)}")
        
        # Статистика по типам
        tokens_by_type = stats.get('tokens_by_type', {})
        if tokens_by_type:
            result.append("📋 По типам:")
            for token_type, count in tokens_by_type.items():
                result.append(f"  • {token_type}: {count}")
        
        # Список сетей
        networks = stats.get('networks', [])
        if networks:
            result.append("🌐 Сети:")
            for network in networks:
                result.append(f"  • {network}")
        
        return result
        
    except Exception as e:
        return [f"Ошибка: {str(e)}"]

# Функция для тестирования
def test_token_viewer() -> List[str]:
    """Тестовая функция для проверки работы Token Viewer"""
    try:
        result = []
        result.append("=== Тест Token Viewer ===")
        
        # Инициализация
        init_result = init_token_viewer()
        result.extend(init_result)
        
        # Получение сетей
        networks = get_networks_for_qml()
        result.append("Найденные сети:")
        result.extend(networks[:3])  # Показываем первые 3
        
        return result
        
    except Exception as e:
        return [f"Ошибка тестирования: {str(e)}"] 