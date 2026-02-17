# 09 - Диаграммы последовательностей

## 1. Запуск GUI и начальная синхронизация

```mermaid
sequenceDiagram
    participant GUI as GUI-процесс
    participant GB as GuiBridge
    participant T as IServiceTransport
    participant SB as ServiceBridge
    participant DM as DapDataManager
    participant NQ as NotificationQueue

    GUI->>GB: connectToService()
    GB->>T: start()
    T-->>SB: connected
    T-->>GB: connected

    Note over GB: Отправка рукопожатия
    GB->>T: Handshake(protocolVersion, clientVersion)
    T->>SB: messageReceived(Handshake)
    SB->>T: HandshakeAck(protocolVersion, lastSeqNum)
    T->>GB: messageReceived(HandshakeAck)

    Note over GB: Запрос полного снимка состояния
    GB->>T: DataSyncRequest
    T->>SB: messageReceived(DataSyncRequest)
    SB->>DM: serializeNetworksSnapshot()
    SB->>DM: serializeWalletsSnapshot()
    SB->>DM: serializeFeesSnapshot()
    SB->>T: DataSnapshot(allManagersData)
    T->>GB: messageReceived(DataSnapshot)
    GB->>GB: m_mirrorManager->applySnapshot()

    Note over GB: Запрос пропущенных нотификаций
    GB->>T: NotificationHistoryRequest(lastSeqNum=0)
    T->>SB: messageReceived(NotificationHistoryRequest)
    SB->>NQ: getAfter(0, 200)
    NQ-->>SB: entries[]
    loop Для каждой пропущенной нотификации
        SB->>T: Notification(seqNum, type, data)
        T->>GB: messageReceived(Notification)
    end

    GB->>GUI: emit dataReady()
    Note over GUI: QML начинает рендеринг с данными зеркал
```

## 2. Выполнение команды (GUI -> Сервис)

```mermaid
sequenceDiagram
    participant QML as QML UI
    participant SC as DapServiceController
    participant GB as GuiBridge
    participant T as IServiceTransport
    participant SB as ServiceBridge
    participant CMD as AppCommandDispatcher
    participant TR as DapTaskRunner
    participant Handler as DapAbstractCommand

    QML->>SC: requestToService("DapGetListTokensCommand", params)
    SC->>GB: executeCommand("DapGetListTokensCommand", params, onSuccess, onError)
    Note over GB: Генерация requestId, сохранение callbacks
    GB->>T: CommandRequest(requestId, commandName, params)
    T->>SB: messageReceived(CommandRequest)

    SB->>CMD: dispatch(CommandRequest::forUI(...))
    CMD->>TR: runWithContext(commandName, params, ...)
    TR->>Handler: respondToClient(params)
    Handler-->>TR: result
    TR-->>CMD: callback(result)
    CMD-->>SB: onSuccess(result)

    SB->>T: CommandResponse(requestId, result)
    T->>GB: messageReceived(CommandResponse)
    Note over GB: Сопоставление requestId, вызов callback
    GB->>SC: onSuccess(result)
    SC->>QML: emit signal с результатом
```

## 3. Push обновления данных (Сервис -> GUI)

```mermaid
sequenceDiagram
    participant Node as Cellframe Node
    participant NC as DapNotifyController
    participant NM as DapNetworksManagerLocal
    participant DM as DapDataManager
    participant SB as ServiceBridge
    participant NQ as NotificationQueue
    participant T as IServiceTransport
    participant GB as GuiBridge
    participant MM as MirrorNetworksManager
    participant QML as QML UI

    Node->>NC: notification callback
    NC->>NC: parseData()
    NC->>NM: sigNotifyRcvNetInfo(jsonDoc)
    NM->>NM: обновление внутреннего состояния
    NM->>DM: emit networkInfoUpdated(info)
    DM->>SB: networkInfoUpdated(info)

    Note over SB: Сериализация изменённой сети
    SB->>NQ: push("NetworkStateChanged", data)
    NQ-->>SB: sequenceNumber

    SB->>T: DataUpdate("networks", changedData, seqNum)
    T->>GB: messageReceived(DataUpdate)
    GB->>MM: applyUpdate(data)
    MM->>MM: обновление внутреннего состояния
    MM->>QML: emit networkInfoUpdated(info)
    Note over QML: UI обновляется автоматически через привязки

    SB->>T: Notification("NetworkStateChanged", data, seqNum)
    T->>GB: messageReceived(Notification)
    GB->>QML: emit notificationReceived(type, data)
```

## 4. Поток подтверждения Web3 (Сервис -> GUI -> Сервис)

```mermaid
sequenceDiagram
    participant dApp as dApp
    participant W3D as Web3Dispatcher
    participant CMD as AppCommandDispatcher
    participant CR as CommandRouter
    participant OUIM as DapOperationUIManager
    participant W3DM as Web3DataManager
    participant SB as ServiceBridge
    participant T as IServiceTransport
    participant GB as GuiBridge
    participant QML as QML-попап

    dApp->>W3D: request(method, params)
    W3D->>CMD: dispatch(CommandRequest)
    CMD->>CR: writeHandler(request)
    CR->>OUIM: setOperation(processor)
    OUIM->>OUIM: formatOperation()

    Note over OUIM: Режим моста - маршрутизация через транспорт
    OUIM->>W3DM: requestApproval(formattedData)
    W3DM->>SB: sendWeb3ApprovalRequest(requestId, data)
    SB->>T: Web3ApprovalRequest(requestId, operationData)
    T->>GB: messageReceived(Web3ApprovalRequest)
    GB->>QML: emit web3ApprovalRequired(requestId, data)

    Note over QML: Пользователь видит попап подтверждения
    QML->>GB: respondToWeb3Approval(requestId, true)
    GB->>T: Web3ApprovalResponse(requestId, approved=true)
    T->>SB: messageReceived(Web3ApprovalResponse)
    SB->>W3DM: onApprovalResponse(requestId, true, {})
    W3DM->>OUIM: emit approvalReceived(true)
    OUIM->>CR: userOperationApproved(true)
    CR->>CMD: продолжение выполнения операции

    Note over CMD: Транзакция создана и отправлена
    CMD-->>W3D: result
    W3D-->>dApp: response
```

## 5. Переподключение GUI после разрыва

```mermaid
sequenceDiagram
    participant GB as GuiBridge
    participant T as IServiceTransport
    participant SB as ServiceBridge
    participant NQ as NotificationQueue

    Note over GB: Соединение потеряно
    T-->>GB: disconnected()
    GB->>GB: Сбой ожидающих запросов
    GB->>GB: Запуск таймера переподключения (1с)

    Note over GB: Ожидание... попытка переподключения
    GB->>T: start()
    T-->>GB: connected()
    T-->>SB: connected()

    GB->>T: Handshake
    T->>SB: Handshake
    SB->>T: HandshakeAck(lastSeqNum=1542)
    T->>GB: HandshakeAck

    GB->>T: DataSyncRequest
    T->>SB: DataSyncRequest
    SB->>T: DataSnapshot(fullState)
    T->>GB: DataSnapshot
    GB->>GB: applySnapshot (обновление всех зеркал)

    Note over GB: lastReceivedSequence был 1480
    GB->>T: NotificationHistoryRequest(lastSeqNum=1480)
    T->>SB: NotificationHistoryRequest(1480)
    SB->>NQ: isSequenceAvailable(1480)?
    NQ-->>SB: true (буфер начинается с 1050)
    SB->>NQ: getAfter(1480, 200)
    NQ-->>SB: записи 1481..1542

    loop 62 пропущенные нотификации
        SB->>T: Notification(seqNum, type, data)
        T->>GB: Notification
        GB->>GB: обновление lastReceivedSequence
    end

    Note over GB: GUI полностью синхронизирован
```

## 6. Переподключение GUI - Последовательность истекла

```mermaid
sequenceDiagram
    participant GB as GuiBridge
    participant T as IServiceTransport
    participant SB as ServiceBridge
    participant NQ as NotificationQueue

    Note over GB: Переподключение после длительного офлайна
    GB->>T: Handshake
    SB->>T: HandshakeAck
    GB->>T: DataSyncRequest
    SB->>T: DataSnapshot
    GB->>GB: applySnapshot()

    Note over GB: lastReceivedSequence был 500
    GB->>T: NotificationHistoryRequest(lastSeqNum=500)
    T->>SB: NotificationHistoryRequest(500)
    SB->>NQ: isSequenceAvailable(500)?
    NQ-->>SB: false (буфер начинается с 1050)

    SB->>T: CommandError("Sequence expired, full sync required")
    T->>GB: CommandError

    Note over GB: Часть нотификаций потеряна,<br/>но DataSnapshot уже обеспечивает<br/>консистентное состояние.<br/>Сброс lastReceivedSequence<br/>на HandshakeAck.lastSeqNum.
    GB->>GB: m_lastReceivedSequence = 1542
```

## 7. Обновление баланса кошелька (полный поток)

```mermaid
sequenceDiagram
    participant Node as Node
    participant NC as NotifyCtrl
    participant WM as WalletsManager
    participant DM as DataManager
    participant SB as ServiceBridge
    participant NQ as NotifQueue
    participant T as Transport
    participant GB as GuiBridge
    participant MWM as MirrorWallets
    participant QML as QML

    Node->>NC: уведомление об инфо кошелька
    NC->>WM: sigNotifyRcvWalletInfo(json)
    WM->>WM: парсинг, обновление m_walletsInfo["main_wallet"]
    WM->>DM: walletInfoChanged("main_wallet")
    DM->>SB: walletInfoChanged("main_wallet")

    SB->>SB: сериализация кошелька "main_wallet" в JSON
    SB->>NQ: push("WalletBalanceChanged", data)
    SB->>T: DataUpdate("wallets", singleWalletData)
    SB->>T: Notification("WalletBalanceChanged", data, seqNum)

    T->>GB: DataUpdate
    GB->>MWM: applyUpdate(data)
    MWM->>QML: emit walletInfoChanged("main_wallet")

    T->>GB: Notification
    GB->>QML: emit notificationReceived("WalletBalanceChanged", data)
    Note over QML: Показ тоста нотификации<br/>и обновление отображения баланса
```

## 8. Создание транзакции через Web3

```mermaid
sequenceDiagram
    participant dApp as dApp
    participant WC as WcProtocol
    participant W3D as Web3Dispatcher
    participant CMD as AppCommandDispatcher
    participant TQ as TransactionQueue
    participant TR as DapTaskRunner
    participant SB as ServiceBridge
    participant T as Transport
    participant GB as GuiBridge
    participant QML as QML

    dApp->>WC: запрос send_transaction
    WC->>W3D: dispatch(ctx)
    W3D->>CMD: dispatch(DapTxCreate, params, web3Session)

    Note over CMD: Write-команда -> требуется подтверждение
    CMD-->>SB: запрос подтверждения переслан
    SB->>T: Web3ApprovalRequest
    T->>GB: Web3ApprovalRequest
    GB->>QML: показ попапа подтверждения
    QML->>GB: подтверждено
    GB->>T: Web3ApprovalResponse(approved=true)
    T->>SB: Web3ApprovalResponse
    SB-->>CMD: подтверждение получено

    CMD->>TQ: addOperation(DapTxCreate, context)
    TQ->>TR: runWithContext(DapTxCreate, ...)
    TR->>TR: выполнение транзакции

    Note over TR: Транзакция отправлена в сеть
    TR-->>TQ: получен хэш
    TQ->>SB: queueUpdated
    SB->>T: DataUpdate("transactionQueue", queueState)
    SB->>T: Notification("TransactionSent", txData)

    T->>GB: DataUpdate + Notification
    GB->>QML: обновление отображения очереди + показ нотификации

    TR-->>W3D: result
    W3D-->>WC: response
    WC-->>dApp: хэш транзакции
```
