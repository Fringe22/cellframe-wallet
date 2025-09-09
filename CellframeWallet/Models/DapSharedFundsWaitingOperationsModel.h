#pragma once

#include <QAbstractTableModel>
#include <QMap>
#include <QDateTime>

class DapSharedFundsWaitingOperationsModel;

class WaitingOperationBridge : public QObject
{
    Q_OBJECT

    friend class DapSharedFundsWaitingOperationsModel;

protected:
    struct Data;

    Q_PROPERTY(QString operationHash READ operationHash NOTIFY operationHashChanged)
    Q_PROPERTY(QString operationType READ operationType NOTIFY operationTypeChanged)
    Q_PROPERTY(QVariantMap operationData READ operationData NOTIFY operationDataChanged)
    Q_PROPERTY(QDateTime createdTimestamp READ createdTimestamp NOTIFY createdTimestampChanged)
    Q_PROPERTY(QMap<QString, bool> votingStatus READ votingStatus NOTIFY votingStatusChanged)
    Q_PROPERTY(int requiredSignatures READ requiredSignatures NOTIFY requiredSignaturesChanged)
    Q_PROPERTY(int currentSignatures READ currentSignatures NOTIFY currentSignaturesChanged)
    Q_PROPERTY(QString parentSharedFundHash READ parentSharedFundHash NOTIFY parentSharedFundHashChanged)

protected:
    Data *d;

protected:
    WaitingOperationBridge(Data *a_data);

public:
    WaitingOperationBridge(QObject *a_parent = nullptr);
    WaitingOperationBridge(const WaitingOperationBridge &a_src);
    WaitingOperationBridge(WaitingOperationBridge &&a_src);
    ~WaitingOperationBridge();

public:
    Q_INVOKABLE QString operationHash() const;
    Q_INVOKABLE QString operationType() const;
    Q_INVOKABLE QVariantMap operationData() const;
    Q_INVOKABLE QDateTime createdTimestamp() const;
    Q_INVOKABLE QMap<QString, bool> votingStatus() const;
    Q_INVOKABLE int requiredSignatures() const;
    Q_INVOKABLE int currentSignatures() const;
    Q_INVOKABLE QString parentSharedFundHash() const;

signals:
    void operationHashChanged();
    void operationTypeChanged();
    void operationDataChanged();
    void createdTimestampChanged();
    void votingStatusChanged();
    void requiredSignaturesChanged();
    void currentSignaturesChanged();
    void parentSharedFundHashChanged();

public:
    WaitingOperationBridge &operator=(const WaitingOperationBridge &a_src);
    WaitingOperationBridge &operator=(WaitingOperationBridge &&a_src);
};
Q_DECLARE_METATYPE(WaitingOperationBridge);

class DapSharedFundsWaitingOperationsModel : public QAbstractTableModel
{
    Q_OBJECT

public:
    enum class FieldId
    {
        invalid = -1,
        operationHash = Qt::DisplayRole,
        operationType = Qt::UserRole,
        operationData,
        outputs,
        createdTimestamp,
        votingStatus,
        votingStatusString,
        requiredSignatures,
        currentSignatures,
        parentSharedFundHash,
        network,
        createdDate,
        createdTime,
        isLoad
    };
    Q_ENUM(FieldId)

    struct WaitingOperationItem
    {
        QString operationHash = QString();
        QString operationType = QString(); // "take"
        QString parentSharedFundHash = QString();
        QString network = QString(); // Network name (e.g. "riemann", "backbone")
        QVariantMap operationData;
        QVariantList outputs;                   // List of outputs with time_unlock
        QMap<QString, bool> votingStatus;       // publicKeyHash → voted
        QString votingStatusString = QString(); // Serialized: "hash:0,hash:1"
        int requiredSignatures = 0;
        int currentSignatures = 0;
        QDateTime createdTimestamp = QDateTime::currentDateTime();
        QString createdDate = QString(); // Date part (YYYY-MM-DD)
        QString createdTime = QString(); // Time part (HH:MM:SS)
        bool isLoad = false;             // Whether operation details have been loaded from mempool
    };

    using itemListType = QList<DapSharedFundsWaitingOperationsModel::WaitingOperationItem>;

    Q_PROPERTY(int count READ size NOTIFY sizeChanged)

    typedef QList<DapSharedFundsWaitingOperationsModel::WaitingOperationItem>::Iterator Iterator;
    typedef QList<DapSharedFundsWaitingOperationsModel::WaitingOperationItem>::ConstIterator ConstIterator;

public:
    explicit DapSharedFundsWaitingOperationsModel(QObject *a_parent = nullptr);
    explicit DapSharedFundsWaitingOperationsModel(const DapSharedFundsWaitingOperationsModel &a_src);
    explicit DapSharedFundsWaitingOperationsModel(DapSharedFundsWaitingOperationsModel &&a_src);
    ~DapSharedFundsWaitingOperationsModel();

public:
    // QAbstractTableModel interface
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    int columnCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

public:
    WaitingOperationItem getItem(int a_index) const;
    QVariant get(int a_index);
    const QVariant get(int a_index) const;

    void addOperation(const WaitingOperationItem &item);
    void updateOperation(const QString &operationHash, const WaitingOperationItem &updatedItem);
    void updateOperationVoting(const QString &operationHash, const QString &voterPublicKeyHash, bool voted);
    void removeOperation(const QString &operationHash);
    void clear();

    // Getters
    WaitingOperationItem getOperationByHash(const QString &operationHash) const;
    QList<WaitingOperationItem> getOperationsForSharedFund(const QString &sharedFundHash) const;
    bool hasUserVoted(const QString &operationHash, const QString &userPublicKeyHash) const;

    // QML accessible methods
    Q_INVOKABLE QVariantMap getVariantListItem(int index) const;
    Q_INVOKABLE QString getJsonStringItem(int index) const;

    int size() const;
    const WaitingOperationItem &_get(int index) const;
    WaitingOperationItem &_get(int index);

    Iterator begin();
    Iterator end();
    ConstIterator begin() const;
    ConstIterator end() const;

signals:
    void sizeChanged();
    void operationAdded(const QString &operationHash);
    void operationUpdated(const QString &operationHash);
    void operationRemoved(const QString &operationHash);

private:
    itemListType m_operations;
};
