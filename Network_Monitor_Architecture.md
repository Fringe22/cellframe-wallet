# Network Monitor & Health Dashboard - Архитектура плагина

## 🏗️ Архитектура плагина

### **1. Главный экран - Network Overview**
```
┌─────────────────────────────────────────────────────────────┐
│ 🌐 NETWORK HEALTH DASHBOARD                    [🟢 ONLINE] │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐         │
│  │   ACTIVE    │  │  CONNECTED  │  │   BLOCK     │         │
│  │   NODES     │  │   PEERS     │  │   HEIGHT    │         │
│  │             │  │             │  │             │         │
│  │    1,247    │  │     89      │  │  2,847,392  │         │
│  │   📈 +12%   │  │   📉 -3%    │  │   🔄 +156   │         │
│  └─────────────┘  └─────────────┘  └─────────────┘         │
│                                                             │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │                    NETWORK STATUS                       │ │
│  │  🟢 Mainnet: Operational    🟢 Testnet: Operational     │ │
│  │  🟡 Devnet: Maintenance     🔴 Staging: Down            │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

### **2. Детальная статистика - Network Stats**
```
┌─────────────────────────────────────────────────────────────┐
│ 📊 NETWORK STATISTICS                                       │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐         │
│  │ TRANSACTIONS│  │   BLOCKS    │  │   FEES      │         │
│  │  PER HOUR   │  │  PER HOUR   │  │   AVERAGE   │         │
│  │             │  │             │  │             │         │
│  │   12,847    │  │    720      │  │   0.0012    │         │
│  │   📈 +8%    │  │   📈 +2%    │  │   📉 -5%    │         │
│  └─────────────┘  └─────────────┘  └─────────────┘         │
│                                                             │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │                    LATENCY MAP                          │ │
│  │  🇪🇺 Europe: 45ms    🌏 Asia: 120ms    🌎 Americas: 85ms │ │
│  │  🌍 Africa: 180ms   🌏 Australia: 200ms                 │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

### **3. Node Explorer - Детальная информация о нодах**
```
┌─────────────────────────────────────────────────────────────┐
│ 🔍 NODE EXPLORER                                            │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │  NODE: cellframe-node-01.example.com                   │ │
│  │  🟢 Status: Online    📍 Location: Frankfurt, DE        │ │
│  │  ⚡ Uptime: 99.8%     🔗 Connections: 45               │ │
│  │  📊 Version: 2.1.0    🧱 Last Block: 2,847,392         │ │
│  │  💾 Storage: 85%      🌐 Bandwidth: 2.1 GB/s           │ │
│  └─────────────────────────────────────────────────────────┘ │
│                                                             │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │  NODE: cellframe-node-02.example.com                   │ │
│  │  🟡 Status: Syncing   📍 Location: Tokyo, JP            │ │
│  │  ⚡ Uptime: 98.2%     🔗 Connections: 32               │ │
│  │  📊 Version: 2.1.0    🧱 Last Block: 2,847,156         │ │
│  │  💾 Storage: 92%      🌐 Bandwidth: 1.8 GB/s           │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## 🔧 CLI команды для получения данных

### **1. Основная статистика сети**
```bash
# Получение общей статистики
cellframe-node-cli.exe stats

# Получение информации о сети
cellframe-node-cli.exe net

# Получение информации о ноде
cellframe-node-cli.exe node

# Получение информации о блокчейне
cellframe-node-cli.exe block
```

### **2. Детальная информация о нодах**
```bash
# Список подключенных пиров
cellframe-node-cli.exe net_srv

# Информация о глобальной базе данных
cellframe-node-cli.exe global_db

# Поиск конкретных нодов
cellframe-node-cli.exe find node
```

### **3. Мониторинг транзакций**
```bash
# Статистика мемпула
cellframe-node-cli.exe mempool

# История транзакций
cellframe-node-cli.exe tx_history

# Информация о токенах
cellframe-node-cli.exe token
```

### **4. Примеры данных CLI**

#### **Пример вывода cellframe-node-cli.exe stats**
```bash
Network Statistics:
- Active Nodes: 1,247
- Connected Peers: 89
- Block Height: 2,847,392
- Transactions per hour: 12,847
- Blocks per hour: 720
- Average fee: 0.0012 CELL
```

#### **Пример вывода cellframe-node-cli.exe net**
```bash
Network Information:
- Network ID: cellframe-mainnet
- Protocol Version: 2.1.0
- Connected Peers: 89
- Network Status: Operational
- Last Sync: 2025-01-11 14:45:32
```

#### **Пример вывода cellframe-node-cli.exe node**
```bash
Node Information:
- Node ID: cellframe-node-01
- Version: 2.1.0
- Uptime: 99.8%
- Connections: 45
- Last Block: 2,847,392
- Storage Usage: 85%
- Bandwidth: 2.1 GB/s
```

## 🎯 Структура данных для плагина

### **NetworkData Structure**
```json
{
  "networkOverview": {
    "activeNodes": 1247,
    "connectedPeers": 89,
    "blockHeight": 2847392,
    "networkStatus": "online",
    "lastUpdate": "2025-01-11T14:45:32Z"
  },
  "networkStats": {
    "transactionsPerHour": 12847,
    "blocksPerHour": 720,
    "averageFee": 0.0012,
    "latencyMap": {
      "europe": 45,
      "asia": 120,
      "americas": 85,
      "africa": 180,
      "australia": 200
    }
  },
  "nodeExplorer": [
    {
      "nodeId": "cellframe-node-01",
      "hostname": "cellframe-node-01.example.com",
      "status": "online",
      "location": "Frankfurt, DE",
      "uptime": 99.8,
      "connections": 45,
      "version": "2.1.0",
      "lastBlock": 2847392,
      "storageUsage": 85,
      "bandwidth": 2.1
    }
  ]
}
```

## 🔄 Алгоритм обновления данных

### **1. Инициализация**
```
1. Запуск плагина
2. Проверка доступности CLI
3. Первичная загрузка данных
4. Инициализация UI компонентов
```

### **2. Цикл обновления (каждые 5 секунд)**
```
1. Выполнение команды: cellframe-node-cli.exe stats
2. Парсинг JSON/текстового вывода
3. Выполнение команды: cellframe-node-cli.exe net
4. Парсинг сетевой информации
5. Выполнение команды: cellframe-node-cli.exe node
6. Парсинг информации о ноде
7. Объединение данных в единую структуру
8. Отправка данных в QML интерфейс
9. Обновление UI элементов
```

### **3. Обработка ошибок**
```
1. Таймаут команды CLI (>10 секунд)
2. Некорректный вывод команды
3. Недоступность CLI
4. Ошибки парсинга данных
5. Показ fallback UI с сообщением об ошибке
```

---

*Архитектура плагина Network Monitor & Health Dashboard для Cellframe Wallet* 