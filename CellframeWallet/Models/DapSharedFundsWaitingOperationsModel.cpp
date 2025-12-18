#include "DapSharedFundsWaitingOperationsModel.h"
#include <QDebug>
#include <QJsonArray>
#include <QJsonValue>
#include <QJsonObject>
#include <QJsonDocument>
#include <QList>
#include <QMetaEnum>

// WaitingOperationBridge implementation
struct WaitingOperationBridge::Data
{
    DapSharedFundsWaitingOperationsModel *model;
    DapSharedFundsWaitingOperationsModel::WaitingOperationItem *item;
    QModelIndex begin, end;

    Data(DapSharedFundsWaitingOperationsModel *a_model, DapSharedFundsWaitingOperationsModel::WaitingOperationItem *a_item)
        : model(a_model), item(a_item) {}
    Data(const Data &a_src) = default;
    Data(Data &&a_src) = default;

    Data &operator=(const Data &a_src) = default;
    Data &operator=(Data &&a_src) = default;
};

static const QHash<QString, DapSharedFundsWaitingOperationsModel::FieldId> s_fieldIdMap =
    {
        {"operationHash", DapSharedFundsWaitingOperationsModel::FieldId::operationHash},
        {"operationType", DapSharedFundsWaitingOperationsModel::FieldId::operationType},
        {"operationData", DapSharedFundsWaitingOperationsModel::FieldId::operationData},
        {"outputs", DapSharedFundsWaitingOperationsModel::FieldId::outputs},
        {"createdTimestamp", DapSharedFundsWaitingOperationsModel::FieldId::createdTimestamp},
        {"votingStatus", DapSharedFundsWaitingOperationsModel::FieldId::votingStatus},
        {"votingStatusString", DapSharedFundsWaitingOperationsModel::FieldId::votingStatusString},
        {"requiredSignatures", DapSharedFundsWaitingOperationsModel::FieldId::requiredSignatures},
        {"currentSignatures", DapSharedFundsWaitingOperationsModel::FieldId::currentSignatures},
        {"parentSharedFundHash", DapSharedFundsWaitingOperationsModel::FieldId::parentSharedFundHash}};

// WaitingOperationBridge methods
WaitingOperationBridge::WaitingOperationBridge(Data *a_data)
    : d(a_data)
{
}

WaitingOperationBridge::WaitingOperationBridge(QObject *a_parent)
    : d(new Data(nullptr, nullptr))
{
}

WaitingOperationBridge::WaitingOperationBridge(const WaitingOperationBridge &a_src)
    : d(new Data(*a_src.d))
{
}

WaitingOperationBridge::WaitingOperationBridge(WaitingOperationBridge &&a_src)
    : d(a_src.d)
{
    a_src.d = nullptr;
}

WaitingOperationBridge::~WaitingOperationBridge()
{
    delete d;
}

QString WaitingOperationBridge::operationHash() const
{
    return d->item ? d->item->operationHash : QString();
}

QString WaitingOperationBridge::operationType() const
{
    return d->item ? d->item->operationType : QString();
}

QVariantMap WaitingOperationBridge::operationData() const
{
    return d->item ? d->item->operationData : QVariantMap();
}

QDateTime WaitingOperationBridge::createdTimestamp() const
{
    return d->item ? d->item->createdTimestamp : QDateTime();
}

QMap<QString, bool> WaitingOperationBridge::votingStatus() const
{
    return d->item ? d->item->votingStatus : QMap<QString, bool>();
}

int WaitingOperationBridge::requiredSignatures() const
{
    return d->item ? d->item->requiredSignatures : 0;
}

int WaitingOperationBridge::currentSignatures() const
{
    return d->item ? d->item->currentSignatures : 0;
}

QString WaitingOperationBridge::parentSharedFundHash() const
{
    return d->item ? d->item->parentSharedFundHash : QString();
}

WaitingOperationBridge &WaitingOperationBridge::operator=(const WaitingOperationBridge &a_src)
{
    if (this != &a_src)
    {
        *d = *a_src.d;
    }
    return *this;
}

WaitingOperationBridge &WaitingOperationBridge::operator=(WaitingOperationBridge &&a_src)
{
    if (this != &a_src)
    {
        delete d;
        d = a_src.d;
        a_src.d = nullptr;
    }
    return *this;
}

// DapSharedFundsWaitingOperationsModel implementation
DapSharedFundsWaitingOperationsModel::DapSharedFundsWaitingOperationsModel(QObject *a_parent)
    : QAbstractTableModel(a_parent)
{
}

DapSharedFundsWaitingOperationsModel::DapSharedFundsWaitingOperationsModel(const DapSharedFundsWaitingOperationsModel &a_src)
    : QAbstractTableModel(a_src.parent()), m_operations(a_src.m_operations)
{
}

DapSharedFundsWaitingOperationsModel::DapSharedFundsWaitingOperationsModel(DapSharedFundsWaitingOperationsModel &&a_src)
    : QAbstractTableModel(a_src.parent()), m_operations(std::move(a_src.m_operations))
{
}

DapSharedFundsWaitingOperationsModel::~DapSharedFundsWaitingOperationsModel()
{
}

int DapSharedFundsWaitingOperationsModel::rowCount(const QModelIndex &) const
{
    return m_operations.size();
}

int DapSharedFundsWaitingOperationsModel::columnCount(const QModelIndex &) const
{
    return 1;
}

QVariant DapSharedFundsWaitingOperationsModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_operations.size())
        return QVariant();

    const WaitingOperationItem &item = m_operations[index.row()];

    switch (static_cast<FieldId>(role))
    {
    case FieldId::operationHash:
        return item.operationHash;
    case FieldId::operationType:
        return item.operationType;
    case FieldId::operationData:
        return item.operationData;
    case FieldId::outputs:
        return item.outputs;
    case FieldId::createdTimestamp:
        return item.createdTimestamp;
    case FieldId::votingStatus:
        return QVariant::fromValue(item.votingStatus);
    case FieldId::votingStatusString:
        return item.votingStatusString;
    case FieldId::requiredSignatures:
        return item.requiredSignatures;
    case FieldId::currentSignatures:
        return item.currentSignatures;
    case FieldId::parentSharedFundHash:
        return item.parentSharedFundHash;
    case FieldId::network:
        return item.network;
    case FieldId::createdDate:
        return item.createdDate;
    case FieldId::createdTime:
        return item.createdTime;
    case FieldId::isLoad:
        return item.isLoad;
    default:
        return QVariant();
    }
}

QHash<int, QByteArray> DapSharedFundsWaitingOperationsModel::roleNames() const
{
    return {
        {Qt::DisplayRole, "operationHash"},
        {static_cast<int>(FieldId::operationType), "operationType"},
        {static_cast<int>(FieldId::operationData), "operationData"},
        {static_cast<int>(FieldId::outputs), "outputs"},
        {static_cast<int>(FieldId::createdTimestamp), "createdTimestamp"},
        {static_cast<int>(FieldId::votingStatus), "votingStatus"},
        {static_cast<int>(FieldId::votingStatusString), "votingStatusString"},
        {static_cast<int>(FieldId::requiredSignatures), "requiredSignatures"},
        {static_cast<int>(FieldId::currentSignatures), "currentSignatures"},
        {static_cast<int>(FieldId::parentSharedFundHash), "parentSharedFundHash"},
        {static_cast<int>(FieldId::network), "network"},
        {static_cast<int>(FieldId::createdDate), "createdDate"},
        {static_cast<int>(FieldId::createdTime), "createdTime"},
        {static_cast<int>(FieldId::isLoad), "isLoad"}};
}

DapSharedFundsWaitingOperationsModel::WaitingOperationItem
DapSharedFundsWaitingOperationsModel::getItem(int a_index) const
{
    if (a_index >= 0 && a_index < m_operations.size())
    {
        return m_operations[a_index];
    }
    return WaitingOperationItem();
}

QVariant DapSharedFundsWaitingOperationsModel::get(int a_index)
{
    return getVariantListItem(a_index);
}

const QVariant DapSharedFundsWaitingOperationsModel::get(int a_index) const
{
    return getVariantListItem(a_index);
}

void DapSharedFundsWaitingOperationsModel::addOperation(const WaitingOperationItem &item)
{
    beginInsertRows(QModelIndex(), m_operations.size(), m_operations.size());
    m_operations.append(item);
    endInsertRows();
    emit sizeChanged();
    emit operationAdded(item.operationHash);
}

void DapSharedFundsWaitingOperationsModel::updateOperation(const QString &operationHash, const WaitingOperationItem &updatedItem)
{
    for (int i = 0; i < m_operations.size(); ++i)
    {
        if (m_operations[i].operationHash == operationHash)
        {
            m_operations[i] = updatedItem;
            QModelIndex index = createIndex(i, 0);
            emit dataChanged(index, index);
            emit operationUpdated(operationHash);
            break;
        }
    }
}

void DapSharedFundsWaitingOperationsModel::updateOperationVoting(
    const QString &operationHash, const QString &voterPublicKeyHash, bool voted)
{
    for (int i = 0; i < m_operations.size(); ++i)
    {
        if (m_operations[i].operationHash == operationHash)
        {
            m_operations[i].votingStatus[voterPublicKeyHash] = voted;

            // Recalculate current signatures
            m_operations[i].currentSignatures = 0;
            for (bool hasVoted : m_operations[i].votingStatus)
            {
                if (hasVoted)
                    m_operations[i].currentSignatures++;
            }

            // Serialize voting status to string: "hash:0,hash:1"
            {
                QStringList pairs;
                const auto &vs = m_operations[i].votingStatus;
                for (auto it = vs.cbegin(); it != vs.cend(); ++it)
                {
                    pairs << QString("%1:%2").arg(it.key(), it.value() ? "1" : "0");
                }
                m_operations[i].votingStatusString = pairs.join(',');
            }

            QModelIndex index = createIndex(i, 0);
            emit dataChanged(index, index);
            emit operationUpdated(operationHash);
            break;
        }
    }
}

void DapSharedFundsWaitingOperationsModel::removeOperation(const QString &operationHash)
{
    for (int i = 0; i < m_operations.size(); ++i)
    {
        if (m_operations[i].operationHash == operationHash)
        {
            beginRemoveRows(QModelIndex(), i, i);
            m_operations.removeAt(i);
            endRemoveRows();
            emit sizeChanged();
            emit operationRemoved(operationHash);
            break;
        }
    }
}

void DapSharedFundsWaitingOperationsModel::clear()
{
    beginResetModel();
    m_operations.clear();
    endResetModel();
    emit sizeChanged();
}

DapSharedFundsWaitingOperationsModel::WaitingOperationItem
DapSharedFundsWaitingOperationsModel::getOperationByHash(const QString &operationHash) const
{
    for (const WaitingOperationItem &item : m_operations)
    {
        if (item.operationHash == operationHash)
        {
            return item;
        }
    }
    return WaitingOperationItem();
}

QList<DapSharedFundsWaitingOperationsModel::WaitingOperationItem>
DapSharedFundsWaitingOperationsModel::getOperationsForSharedFund(const QString &sharedFundHash) const
{
    QList<WaitingOperationItem> result;
    for (const WaitingOperationItem &item : m_operations)
    {
        if (item.parentSharedFundHash == sharedFundHash)
        {
            result.append(item);
        }
    }
    return result;
}

bool DapSharedFundsWaitingOperationsModel::hasUserVoted(
    const QString &operationHash, const QString &userPublicKeyHash) const
{
    for (const WaitingOperationItem &item : m_operations)
    {
        if (item.operationHash == operationHash)
        {
            return item.votingStatus.value(userPublicKeyHash, false);
        }
    }
    return false;
}

QVariantMap DapSharedFundsWaitingOperationsModel::getVariantListItem(int index) const
{
    QVariantMap result;

    if (index < 0 || index >= m_operations.size())
        return result;

    const WaitingOperationItem &item = m_operations[index];

    result["operationHash"] = item.operationHash;
    result["operationType"] = item.operationType;
    result["operationData"] = item.operationData;
    result["outputs"] = item.outputs;
    result["createdTimestamp"] = item.createdTimestamp;
    result["votingStatus"] = QVariant::fromValue(item.votingStatus);
    result["votingStatusString"] = item.votingStatusString;
    result["requiredSignatures"] = item.requiredSignatures;
    result["currentSignatures"] = item.currentSignatures;
    result["parentSharedFundHash"] = item.parentSharedFundHash;

    return result;
}

QString DapSharedFundsWaitingOperationsModel::getJsonStringItem(int index) const
{
    if (index < 0 || index >= m_operations.size())
        return QString();

    const WaitingOperationItem &item = m_operations[index];

    QJsonObject obj;
    obj["operationHash"] = item.operationHash;
    obj["operationType"] = item.operationType;
    obj["parentSharedFundHash"] = item.parentSharedFundHash;
    obj["network"] = item.network;
    obj["operationData"] = QJsonObject::fromVariantMap(item.operationData);

    // Serialize outputs array
    {
        QJsonArray outs;
        for (const QVariant &v : item.outputs)
        {
            const QVariantMap m = v.toMap();
            outs.append(QJsonObject::fromVariantMap(m));
        }
        obj["outputs"] = outs;
    }

    QJsonObject voting;
    for (auto it = item.votingStatus.constBegin(); it != item.votingStatus.constEnd(); ++it)
    {
        voting[it.key()] = it.value();
    }
    obj["votingStatus"] = voting;

    obj["votingStatusString"] = item.votingStatusString;
    obj["requiredSignatures"] = item.requiredSignatures;
    obj["currentSignatures"] = item.currentSignatures;
    obj["createdTimestamp"] = item.createdTimestamp.toUTC().toString(Qt::ISODateWithMs);
    obj["createdDate"] = item.createdDate;
    obj["createdTime"] = item.createdTime;
    obj["isLoad"] = item.isLoad;

    QJsonDocument doc(obj);
    return QString::fromUtf8(doc.toJson(QJsonDocument::Indented));
}

int DapSharedFundsWaitingOperationsModel::size() const
{
    return m_operations.size();
}

const DapSharedFundsWaitingOperationsModel::WaitingOperationItem &
DapSharedFundsWaitingOperationsModel::_get(int index) const
{
    Q_ASSERT(index >= 0 && index < m_operations.size());
    return m_operations[index];
}

DapSharedFundsWaitingOperationsModel::WaitingOperationItem &
DapSharedFundsWaitingOperationsModel::_get(int index)
{
    Q_ASSERT(index >= 0 && index < m_operations.size());
    return m_operations[index];
}

DapSharedFundsWaitingOperationsModel::Iterator DapSharedFundsWaitingOperationsModel::begin()
{
    return m_operations.begin();
}

DapSharedFundsWaitingOperationsModel::Iterator DapSharedFundsWaitingOperationsModel::end()
{
    return m_operations.end();
}

DapSharedFundsWaitingOperationsModel::ConstIterator DapSharedFundsWaitingOperationsModel::begin() const
{
    return m_operations.begin();
}

DapSharedFundsWaitingOperationsModel::ConstIterator DapSharedFundsWaitingOperationsModel::end() const
{
    return m_operations.end();
}
