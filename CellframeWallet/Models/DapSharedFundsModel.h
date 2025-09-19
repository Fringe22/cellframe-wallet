#pragma once

#include <QAbstractTableModel>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QMap>
#include <QList>

class DapSharedFundsModel;

class ItemSharedFundsBridge : public QObject
{
    Q_OBJECT

    friend class DapSharedFundsModel;

protected:
    struct Data;

    Q_PROPERTY(QString publicKeyHash READ publicKeyHash NOTIFY publicKeyHashChanged)
    Q_PROPERTY(QString walletName READ walletName NOTIFY walletNameChanged)
    Q_PROPERTY(QString walletPath READ walletPath NOTIFY walletPathChanged)
    Q_PROPERTY(QString network READ network NOTIFY networkChanged)
    Q_PROPERTY(QString txHash READ txHash NOTIFY txHashChanged)
    Q_PROPERTY(QString tag READ tag NOTIFY tagChanged)
    Q_PROPERTY(QString balance READ balance NOTIFY balanceChanged)
    Q_PROPERTY(QString token READ token NOTIFY tokenChanged)
    Q_PROPERTY(QString creator READ creator NOTIFY creatorChanged)
    Q_PROPERTY(int signatureThreshold READ signatureThreshold NOTIFY signatureThresholdChanged)
    Q_PROPERTY(int verificators READ verificators NOTIFY verificatorsChanged)
    Q_PROPERTY(int waitingOperationsCount READ waitingOperationsCount NOTIFY waitingOperationsCountChanged)
    Q_PROPERTY(QString txHashFinal READ txHashFinal NOTIFY txHashFinalChanged)
    Q_PROPERTY(QStringList waitingOperationsHashes READ waitingOperationsHashes NOTIFY waitingOperationsHashesChanged)
    Q_PROPERTY(QStringList ownerHashes READ ownerHashes NOTIFY ownerHashesChanged)
    Q_PROPERTY(bool haveFunds READ haveFunds NOTIFY haveFundsChanged)

protected:
    Data *d;

protected:
    ItemSharedFundsBridge(Data *a_data);

public:
    ItemSharedFundsBridge(QObject *a_parent = nullptr);
    ItemSharedFundsBridge(const ItemSharedFundsBridge &a_src);
    ItemSharedFundsBridge(ItemSharedFundsBridge &&a_src);
    ~ItemSharedFundsBridge();

public:
    Q_INVOKABLE QString publicKeyHash() const;
    Q_INVOKABLE QString walletName() const;
    Q_INVOKABLE QString walletPath() const;
    Q_INVOKABLE QString network() const;
    Q_INVOKABLE QString txHash() const;
    Q_INVOKABLE QString txHashFinal() const;
    Q_INVOKABLE QString tag() const;
    Q_INVOKABLE QString balance() const;
    Q_INVOKABLE QString token() const;
    Q_INVOKABLE QString creator() const;
    Q_INVOKABLE int signatureThreshold() const;
    Q_INVOKABLE int verificators() const;
    Q_INVOKABLE int waitingOperationsCount() const;
    Q_INVOKABLE QStringList waitingOperationsHashes() const;
    Q_INVOKABLE QStringList ownerHashes() const;
    Q_INVOKABLE bool haveFunds() const;

signals:
    void publicKeyHashChanged();
    void walletNameChanged();
    void walletPathChanged();
    void networkChanged();
    void txHashChanged();
    void tagChanged();
    void balanceChanged();
    void tokenChanged();
    void creatorChanged();
    void signatureThresholdChanged();
    void verificatorsChanged();
    void waitingOperationsCountChanged();
    void waitingOperationsHashesChanged();
    void txHashFinalChanged();
    void ownerHashesChanged();
    void haveFundsChanged();

public:
    ItemSharedFundsBridge &operator=(const ItemSharedFundsBridge &a_src);
    ItemSharedFundsBridge &operator=(ItemSharedFundsBridge &&a_src);
};
Q_DECLARE_METATYPE(ItemSharedFundsBridge);

class DapSharedFundsModel : public QAbstractTableModel
{
    Q_OBJECT

public:
    enum class FieldId
    {
        invalid = -1,
        publicKeyHash = Qt::DisplayRole,
        walletName = Qt::UserRole,
        walletPath,
        network,
        txHash,
        txHashFinal,
        tag,
        balance,
        token,
        creator,
        signatureThreshold,
        verificators,
        waitingOperationsCount,
        waitingOperationsHashes,
        ownerHashes,
        haveFunds
    };
    Q_ENUM(FieldId)

    struct Item
    {
        QString publicKeyHash = QString();
        QString walletName = QString();
        QString walletPath = QString();
        QString network = QString();
        QString txHash = QString();
        QString txHashFinal = QString();
        QString tag = QString();
        QString balance = QString();
        QString token = QString();
        QString creator = QString();
        int signatureThreshold = 0;
        int verificators = 0;
        int waitingOperationsCount = 0;
        QStringList waitingOperationsHashes;
        QStringList ownerHashes;
        bool haveFunds = false;
    };

    using itemListType = QList<DapSharedFundsModel::Item>;

    Q_PROPERTY(int count READ size NOTIFY sizeChanged)

    typedef QList<DapSharedFundsModel::Item>::Iterator Iterator;
    typedef QList<DapSharedFundsModel::Item>::ConstIterator ConstIterator;

public:
    explicit DapSharedFundsModel(QObject *a_parent = nullptr);
    explicit DapSharedFundsModel(const DapSharedFundsModel &a_src);
    explicit DapSharedFundsModel(DapSharedFundsModel &&a_src);
    ~DapSharedFundsModel();

public:
    // QAbstractTableModel interface
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    int columnCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

public:
    DapSharedFundsModel::Item getItem(int a_index) const;
    QVariant get(int a_index);
    const QVariant get(int a_index) const;

    void addItem(const Item &item);
    void addItems(const itemListType &items);
    void clear();
    void updateModel(const QVariant &jsonData);
    void removeNetworkItems(const QString &network);
    void updateItemDetails(const QString &txHash, const QString &network, const Item &detailedItem);
    void removeStaleItems(const QStringList &currentTxHashes);
    void updateModelWithDetails(const QVariant &jsonData);

    // New methods for smart incremental updates
    QStringList getCurrentWalletPublicKeys() const;
    QStringList getCurrentWalletNetworks(const QString &publicKeyHash) const;
    void removeWalletItems(const QString &publicKeyHash);
    void removeWalletNetworkItems(const QString &publicKeyHash, const QString &network);

    // Three-layer architecture methods
    void createWalletStructure(const QString &publicKeyHash, const QString &walletName, const QString &walletPath);
    void addNetworkAndAccounts(const QString &publicKeyHash, const QString &network, const QStringList &txHashes);
    void updateAccountDetails(const QString &txHash, const QString &network, const QVariantMap &details);

    // Single item update method
    void updateSingleItem(int index, const Item &item);

    // QML accessible methods
    Q_INVOKABLE QVariantMap getVariantListItem(int index) const;
    Q_INVOKABLE QString getJsonStringItem(int index) const;

    int size() const;
    const Item &_get(int index) const;
    Item &_get(int index);

    Iterator begin();
    Iterator end();
    ConstIterator begin() const;
    ConstIterator end() const;

signals:
    void sizeChanged();
    void sigSizeChanged();
    void selectedWalletPublicKeyChanged();
    void accountDetailsUpdated(const QString &txHash, const QString &network, const QVariantMap &details);

private:
    itemListType m_items;
    QString m_selectedWalletPublicKey;
};
