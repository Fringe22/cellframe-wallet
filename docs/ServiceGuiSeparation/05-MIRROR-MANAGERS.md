# 05 - Зеркальные менеджеры

## Обзор

Зеркальные менеджеры - это read-only реплики менеджеров на стороне сервиса, которые живут в GUI-процессе. Они поддерживают те же структуры данных и эмитят те же Qt-сигналы, поэтому QML-код работает без изменений. Данные применяются через методы `applyUpdate()` / `applySnapshot()`, вызываемые из `GuiBridge`.

## Структура файлов

```
CellframeWallet/Mirrors/
    MirrorNetworksManager.h/.cpp
    MirrorWalletsManager.h/.cpp
    MirrorFeeManager.h/.cpp
    MirrorDataManager.h/.cpp        // Реализует IManagerProvider
```

## MirrorNetworksManager

Зеркалирует данные `DapNetworksManagerBase`. Хранит те же поля, но заполняется JSON-сообщениями вместо опроса.

### Интерфейс класса

```cpp
class MirrorNetworksManager : public QObject
{
    Q_OBJECT
public:
    explicit MirrorNetworksManager(QObject* parent = nullptr);

    // --- Read access (same as DapNetworksManagerBase) ---

    const QStringList& getNetworkList() const { return m_netList; }
    const QList<NetworkInfo>& getNetsInfo() const { return m_netsInfo; }
    const QMap<QString, NetworkLoadProgress>& getLoadProgress() const { return m_netsLoadProgress; }

    // Find network info by name
    const NetworkInfo* findNetworkInfo(const QString& networkName) const;

    // --- Data application (called by GuiBridge) ---

    // Apply full snapshot - replaces all data
    void applySnapshot(const QJsonObject& data);

    // Apply incremental update - merge changed data
    void applyUpdate(const QJsonObject& data);

signals:
    // Same signals as DapNetworksManagerBase
    void networkListChanged();
    void networkInfoUpdated(const NetworkInfo& info);
    void loadProgressChanged();
    void isConnectedChanged(bool connected);

private:
    // --- Deserialization helpers ---
    static NetworkInfo networkInfoFromJson(const QJsonObject& obj);
    static NetworkLoadProgress loadProgressFromJson(const QJsonObject& obj);

    // --- Data (mirrors of DapNetworksManagerBase fields) ---
    QStringList m_netList;
    QMap<QString, NetworkLoadProgress> m_netsLoadProgress;
    QList<NetworkInfo> m_netsInfo;
};
```

### Логика применения данных

```cpp
void MirrorNetworksManager::applySnapshot(const QJsonObject& data)
{
    // Replace network list
    m_netList.clear();
    QJsonArray netListArr = data["networkList"].toArray();
    for(const auto& v : netListArr)
        m_netList.append(v.toString());

    // Replace network info
    m_netsInfo.clear();
    QJsonArray netsInfoArr = data["netsInfo"].toArray();
    for(const auto& v : netsInfoArr)
        m_netsInfo.append(networkInfoFromJson(v.toObject()));

    // Replace load progress
    m_netsLoadProgress.clear();
    QJsonObject progressObj = data["loadProgress"].toObject();
    for(auto it = progressObj.begin(); it != progressObj.end(); ++it)
        m_netsLoadProgress[it.key()] = loadProgressFromJson(it.value().toObject());

    emit networkListChanged();
}

void MirrorNetworksManager::applyUpdate(const QJsonObject& data)
{
    bool listChanged = false;

    // Update network list if present
    if(data.contains("networkList"))
    {
        m_netList.clear();
        QJsonArray arr = data["networkList"].toArray();
        for(const auto& v : arr)
            m_netList.append(v.toString());
        listChanged = true;
    }

    // Update specific network info if present
    if(data.contains("changedNetworks"))
    {
        QJsonArray changed = data["changedNetworks"].toArray();
        for(const auto& v : changed)
        {
            NetworkInfo info = networkInfoFromJson(v.toObject());
            // Find and update or append
            bool found = false;
            for(int i = 0; i < m_netsInfo.size(); ++i)
            {
                if(m_netsInfo[i].networkName == info.networkName)
                {
                    m_netsInfo[i] = info;
                    found = true;
                    break;
                }
            }
            if(!found)
                m_netsInfo.append(info);

            emit networkInfoUpdated(info);
        }
    }

    if(listChanged)
        emit networkListChanged();
}
```

## MirrorWalletsManager

Зеркалирует данные `DapWalletsManager`.

### Интерфейс класса

```cpp
class MirrorWalletsManager : public QObject
{
    Q_OBJECT
public:
    explicit MirrorWalletsManager(QObject* parent = nullptr);

    // --- Read access (same as DapWalletsManager) ---

    const QMap<QString, CommonWallet::WalletInfo>& getWalletsInfo() const { return m_walletsInfo; }
    const QPair<int, QString>& getCurrentWallet() const { return m_currentWallet; }
    const QString& getCurrentNetwork() const { return m_currentNetwork; }
    const QVariantList& getDuplicateWallets() const { return m_duplicateWallets; }
    QStringList getWalletNames() const;

    // --- Data application ---

    void applySnapshot(const QJsonObject& data);
    void applyUpdate(const QJsonObject& data);

signals:
    void walletListChanged();
    void walletInfoChanged(const QString& walletName);
    void currentWalletChanged();
    void currentNetworkChanged();
    void duplicateWalletsChanged();

private:
    static CommonWallet::WalletInfo walletInfoFromJson(const QJsonObject& obj);
    static CommonWallet::WalletNetworkInfo networkInfoFromJson(const QJsonObject& obj);
    static CommonWallet::WalletTokensInfo tokenInfoFromJson(const QJsonObject& obj);

    QMap<QString, CommonWallet::WalletInfo> m_walletsInfo;
    QPair<int, QString> m_currentWallet;
    QString m_currentNetwork;
    QVariantList m_duplicateWallets;
};
```

### Типы обновлений

Зеркало кошельков поддерживает несколько уровней гранулярности обновлений:

- **"full"** - полная замена списка кошельков (используется в снимке)
- **"walletList"** - изменился только список кошельков (добавление/удаление кошелька)
- **"single"** - обновилась информация одного кошелька (изменение баланса, информация о сети)
- **"currentWallet"** - изменился текущий выбор
- **"currentNetwork"** - изменилась текущая сеть

```cpp
void MirrorWalletsManager::applyUpdate(const QJsonObject& data)
{
    QString updateType = data["updateType"].toString();

    if(updateType == "walletList" || updateType == "full")
    {
        // Re-parse all wallets
        m_walletsInfo.clear();
        QJsonObject walletsObj = data["wallets"].toObject();
        for(auto it = walletsObj.begin(); it != walletsObj.end(); ++it)
            m_walletsInfo[it.key()] = walletInfoFromJson(it.value().toObject());
        emit walletListChanged();
    }
    else if(updateType == "single")
    {
        QString name = data["walletName"].toString();
        if(data.contains("walletData"))
        {
            m_walletsInfo[name] = walletInfoFromJson(data["walletData"].toObject());
            emit walletInfoChanged(name);
        }
    }

    if(data.contains("currentWallet"))
    {
        QJsonObject cw = data["currentWallet"].toObject();
        m_currentWallet = {cw["index"].toInt(), cw["name"].toString()};
        emit currentWalletChanged();
    }

    if(data.contains("currentNetwork"))
    {
        m_currentNetwork = data["currentNetwork"].toString();
        emit currentNetworkChanged();
    }
}
```

## MirrorFeeManager

Зеркалирует данные `DapFeeManagerBase`.

### Интерфейс класса

```cpp
class MirrorFeeManager : public QObject
{
    Q_OBJECT
public:
    explicit MirrorFeeManager(QObject* parent = nullptr);

    // --- Read access ---

    const QMap<QString, CommonWallet::FeeInfo>& getAllFees() const { return m_feeInfo; }
    const CommonWallet::FeeInfo& getFee(const QString& network) const;
    bool isFeeEmpty() const { return m_feeInfo.isEmpty(); }
    bool isFeeNetEmpty(const QString& net) const;

    // --- Data application ---

    void applySnapshot(const QJsonObject& data);
    void applyUpdate(const QJsonObject& data);

signals:
    void feeUpdated(const QString& network);
    void allFeesUpdated();

private:
    static CommonWallet::FeeInfo feeInfoFromJson(const QJsonObject& obj);

    QMap<QString, CommonWallet::FeeInfo> m_feeInfo;
    CommonWallet::FeeInfo m_emptyFee;  // returned for unknown networks
};
```

## MirrorDataManager - IManagerProvider для GUI

Это центральный провайдер данных на стороне GUI. Он реализует `IManagerProvider`, оборачивая зеркальные менеджеры. Любой существующий код, использующий `IManagerProvider`, будет работать с `MirrorDataManager` без изменений.

### Интерфейс класса

```cpp
class MirrorDataManager : public QObject, public IManagerProvider
{
    Q_OBJECT
public:
    explicit MirrorDataManager(QObject* parent = nullptr);

    // --- Зеркальные менеджеры (владеет) ---

    MirrorNetworksManager* networksMirror() const { return m_networksMirror; }
    MirrorWalletsManager* walletsMirror() const { return m_walletsMirror; }
    MirrorFeeManager* feeMirror() const { return m_feeMirror; }

    // --- Реализация IManagerProvider ---
    // Returns wrappers/adapters around mirrors

    DapNetworksManagerBase* getNetworkManager() const override;
    DapWalletsManager* getWalletManager() const override;
    DapFeeManagerBase* getFeeManager() const override;
    const QStringList& getNetworkList() const override;
    const CommonWallet::FeeInfo& getFee(const QString& network) override;
    bool isFeeEmpty() override;
    bool isFeeNetEmpty(const QString& net) override;
    const QPair<int, QString>& getCurrentWallet() const override;
    const QString& getCurrentNetwork() const override;

    // --- Применение данных (вызывается из GuiBridge) ---

    void applySnapshot(const QJsonObject& fullSnapshot);
    void applyManagerUpdate(const QString& managerName, const QJsonObject& data);

signals:
    void networkListChanged();
    void walletListChanged();
    void feeUpdated();
    void dataReady();  // emitted after first full snapshot is applied

private:
    MirrorNetworksManager* m_networksMirror;
    MirrorWalletsManager* m_walletsMirror;
    MirrorFeeManager* m_feeMirror;

    bool m_isDataReady = false;
};
```

### Вопрос реализации IManagerProvider

Интерфейс `IManagerProvider` в настоящее время возвращает сырые указатели на `DapNetworksManagerBase*`, `DapWalletsManager*`, `DapFeeManagerBase*`. Зеркальные менеджеры - это другие классы.

Два подхода:

**Вариант A: Зеркала наследуют от базовых менеджеров**
- `MirrorNetworksManager` расширяет `DapNetworksManagerBase`
- Переопределяет все виртуальные методы для возврата зеркальных данных
- Наиболее совместимый, но создаёт сильную связанность

**Вариант B: Расширить IManagerProvider более гранулярными методами**
- Добавить методы типа `getNetworkList()`, `getWalletNames()`, `getWalletInfo(name)` и т.д.
- Не возвращать сырые указатели на менеджеры
- Чище, но требует изменения всех потребителей

**Рекомендуется: Вариант A** для минимальных разрушений. Зеркальные менеджеры могут наследовать от базовых менеджеров и переопределять методы доступа к данным. Методы опроса/команд в базовых менеджерах будут no-op в зеркалах, так как зеркала получают данные от GuiBridge.

## Сравнение: Сервис vs Зеркало

| Аспект | Сервисный менеджер | Зеркальный менеджер |
|--------|-------------------|---------------------|
| Источник данных | Команды ноды / опрос / notify | JSON от ServiceBridge |
| Запись данных | Да (опрашивает, обновляет внутренне) | Только чтение (applyUpdate от GuiBridge) |
| Эмиссия сигналов | Да | Да (тот же набор) |
| Владеет таймерами | Да | Нет |
| Владеет командами | Да | Нет |
| Интерфейс | IManagerProvider | IManagerProvider (тот же) |
| Совместимость с QML | Да | Да (те же сигналы/свойства) |
