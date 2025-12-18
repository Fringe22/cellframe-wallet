# Cellframe Web3 API Test Suite

Интерактивный dApp для тестирования всех методов Web3 API Cellframe Wallet.

## Запуск

Просто откройте `index.html` в браузере. Для корректной работы необходимо:

1. Запустить Cellframe Wallet
2. Убедиться, что Web3 API сервер запущен на порту 8045

## Архитектура Web3 API

### Транспорт
- **Протокол**: HTTP GET запросы
- **Порт**: 8045
- **CORS**: Поддерживается (Access-Control-Allow-Origin: *)

### Формат запроса
```
http://localhost:8045/?method=MethodName&param1=value1&param2=value2&id=sessionId
```

### Формат ответа
```json
{
  "status": "ok" | "bad",
  "errorMsg": "Error description if status is bad",
  "data": { /* response data */ }
}
```

## Процесс авторизации

1. **Connect** - Отправить запрос на подключение
2. Пользователь видит диалог в кошельке с названием сайта
3. Пользователь подтверждает или отклоняет подключение
4. При успехе возвращается `sessionId`
5. Все последующие запросы должны включать `id=sessionId`

> **Исключения**: Методы `GetNodeStatus` и `GetVersions` не требуют авторизации.

## Методы API

### Общая информация

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `Connect` | - | Запрос на подключение к кошельку |
| `GetNodeStatus` | - | Статус ноды (Online/Offline) |
| `GetVersions` | - | Версии компонентов |

### Кошельки

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `GetWallets` | - | Список всех кошельков |
| `GetDataWallet` | `walletName` | Детальная информация о кошельке |
| `GetWalletOutputs` | `net`, `walletName`, `value`, `tokenName` | UTXO выходы кошелька |

### Сети

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `GetNetworks` | - | Список доступных сетей |
| `GetNetId` | `net` | ID сети и информация о комиссии |
| `GetFee` | `net` | Текущая комиссия в сети |
| `GetNodeNetState` | `net` | Состояние сети с точки зрения ноды |
| `GetListKeys` | `net` | Список ключей в сети |

### Транзакции

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `GetTransactions` | `net`, `addr` | История транзакций |
| `SendTransaction` | `net`, `walletName`, `addr`, `tokenName`, `value` | Отправка токенов |
| `TxCreateJson` | `json` | Создание транзакции из JSON |
| `GetLedgerTxHash` | `net`, `hashTx` | Транзакция из леджера по хешу |
| `GetMempoolList` | `net`, `addr`, `chain` | Транзакции в мемпуле |
| `GetMempoolTxHash` | `net`, `hashTx` | Проверка транзакции в мемпуле |
| `CondTxCreate` | `net`, `tokenName`, `walletName`, `certName`, `pKeyHash`, `value`, `unit`, `srv_uid` | Условная транзакция |
| `GetQueueHash` | `walletAddr`, `idQueue` | Хеш из очереди транзакций |
| `RemoveItemQueue` | `walletAddr`, `idQueue`, `addParam`, `type` | Удаление из очереди |

### Стейкинг

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `StakeLockHold` | `net`, `walletName`, `timeStaking`, `tokenName`, `value`, `reinvest` | Заморозить токены |
| `StakeLockTake` | `net`, `walletName`, `hashTx` | Разморозить токены |
| `SrvStakeDelegate` | `net`, `walletName`, `certName`, `value`, `nodeAddr` | Делегировать стейк |
| `SrvStakeInvalidate` | `net`, `walletName`, `hashTx` | Отозвать делегированный стейк |
| `CreateOrderStaker` | `net`, `walletName`, `value`, `tax` | Создать ордер стейкера |
| `CreateOrderValidator` | `net`, `valueMin`, `valueMax`, `tax`, `certName` | Создать ордер валидатора |

### Сертификаты

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `GetCertificates` | `categoryCert` | Список сертификатов по категории |
| `CreateCertificate` | `certName`, `certType`, `categoryCert` | Создать сертификат |

### Ордера

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `GetOrdersList` | `net`, `direction`, `srv_uid`, `unit`, `tokenName`, `price_min`, `price_max` | Список ордеров |
| `CreateOrder` | `net`, `direction`, `srv_uid`, `value`, `unit`, `tokenName`, `units`, `addr`, `certName`, `region`, `continent`, `ext`, `expires`, `hashTx` | Создать ордер |
| `GetServiceLimits` | `net`, `srv_uid`, `pr_hash`, `cl_hash` | Лимиты сервиса |

### Голосование

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `VotingList` | `net` | Список голосований |
| `VotingDump` | `net`, `hashTx` | Детали голосования |
| `VotingCreate` | `net`, `walletName`, `question`, `voteOptions`, `expire`, `maxVotesCount`, `delegatedKeyRequired`, `voteChangingAllowed` | Создать голосование |
| `VotingVote` | `net`, `walletName`, `hashTx`, `optionIdx`, `certName` | Проголосовать |

### DEX

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `GetDexOrderList` | `net` | Список DEX ордеров |
| `GetDexPairs` | `net` | Торговые пары |
| `GetDexPairRate` | `net`, `tokenFrom`, `tokenTo` | Курс обмена |
| `DexOrderPurchase` | `hashTx`, `net`, `walletName`, `value` | Купить по ордеру |

### Ноды

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `NodeList` | `net` | Список нод |
| `NodeDump` | `net` | Детальная информация о ноде |
| `GetNodeIP` | `net`, `addr`, `jsonArray` | IP адреса ноды |
| `NodeAdd` | `net`, `addr`, `ip`, `port` | Добавить ноду |

### Shared (Мультиподпись)

| Метод | Параметры | Описание |
|-------|-----------|----------|
| `TxSharedHold` | `net`, `walletName`, `tokenName`, `value`, `pKeyHashes`, `signMinimum`, `tag`, `fee` | Создать shared транзакцию |
| `TxSharedTake` | `net`, `walletName`, `hashTx`, `tokenName`, `addr`, `value`, `fee` | Забрать из shared |
| `TxSharedRefill` | `net`, `walletName`, `hashTx`, `tokenName`, `value`, `fee`, `tsdArray` | Пополнить shared |
| `TxSharedSign` | `net`, `walletName`, `hashTx`, `certName` | Подписать shared транзакцию |

## Пример использования (JavaScript)

```javascript
const API_HOST = 'http://localhost:8045';
let sessionId = null;

// Подключение
async function connect() {
    const response = await fetch(`${API_HOST}/?method=Connect`);
    const data = await response.json();
    
    if (data.status === 'ok') {
        sessionId = data.data.id;
        console.log('Connected:', sessionId);
    }
}

// Получение кошельков
async function getWallets() {
    const response = await fetch(`${API_HOST}/?method=GetWallets&id=${sessionId}`);
    const data = await response.json();
    return data.data;
}

// Отправка транзакции
async function sendTransaction(walletName, toAddr, amount, token, network) {
    const params = new URLSearchParams({
        method: 'SendTransaction',
        id: sessionId,
        net: network,
        walletName: walletName,
        addr: toAddr,
        tokenName: token,
        value: amount
    });
    
    const response = await fetch(`${API_HOST}/?${params}`);
    return await response.json();
}
```

## TxCreateJson формат

Для сложных транзакций можно использовать JSON формат:

```json
{
  "net": "Backbone",
  "compose_type": "tx_create",
  "items": [
    {
      "type": "in",
      "addr_from": "mJUy...",
      "token": "CELL"
    },
    {
      "type": "sign",
      "wallet": "myWallet"
    },
    {
      "type": "out",
      "addr": "recipient...",
      "value": "1000000000000000000",
      "token": "CELL"
    },
    {
      "type": "out_cond",
      "subtype": "fee",
      "value": "100000000000000"
    }
  ]
}
```

## Безопасность

⚠️ **Важно:**
- Методы с меткой `⚠️` изменяют состояние блокчейна или кошелька
- Всегда проверяйте параметры перед отправкой транзакций
- Используйте тестовые сети для разработки
- Не храните sessionId в открытом виде в продакшене

## Ошибки

Типичные ответы при ошибках:

| errorMsg | Описание |
|----------|----------|
| `Connection denied` | Пользователь отклонил подключение |
| `Incorrect id` | Неверный или истёкший sessionId |
| `The wallet is not active` | Кошелек заблокирован или недоступен |
| `Wallet X is not available` | Кошелек не найден |
| `Invalid value was entered` | Неверный формат суммы |
| `Command: 'X' is not supported` | Метод недоступен в текущем режиме |




