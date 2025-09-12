#include "DapSharedFundsModel.h"
#include <QDebug>
#include <QJsonArray>
#include <QJsonValue>
#include <QJsonObject>
#include <QList>
#include <QMetaEnum>

// ItemSharedFundsBridge implementation
struct ItemSharedFundsBridge::Data
{
    DapSharedFundsModel *model;
    DapSharedFundsModel::Item *item;
    QModelIndex begin, end;

    Data(DapSharedFundsModel *a_model, DapSharedFundsModel::Item *a_item) : model(a_model), item(a_item) {}
    Data(const Data &a_src) = default;
    Data(Data &&a_src) = default;

    Data &operator=(const Data &a_src) = default;
    Data &operator=(Data &&a_src) = default;
};

static const QHash<QString, DapSharedFundsModel::FieldId> s_fieldIdMap =
    {
        {"publicKeyHash", DapSharedFundsModel::FieldId::publicKeyHash},
        {"walletName", DapSharedFundsModel::FieldId::walletName},
        {"walletPath", DapSharedFundsModel::FieldId::walletPath},
        {"network", DapSharedFundsModel::FieldId::network},
        {"txHash", DapSharedFundsModel::FieldId::txHash},
        {"txHashFinal", DapSharedFundsModel::FieldId::txHashFinal},
        {"tag", DapSharedFundsModel::FieldId::tag},
        {"balance", DapSharedFundsModel::FieldId::balance},
        {"token", DapSharedFundsModel::FieldId::token},
        {"creator", DapSharedFundsModel::FieldId::creator},
        {"signatureThreshold", DapSharedFundsModel::FieldId::signatureThreshold},
        {"verificators", DapSharedFundsModel::FieldId::verificators},
        {"waitingOperationsCount", DapSharedFundsModel::FieldId::waitingOperationsCount},
        {"waitingOperationsHashes", DapSharedFundsModel::FieldId::waitingOperationsHashes},
        {"ownerHashes", DapSharedFundsModel::FieldId::ownerHashes},
        {"haveFunds", DapSharedFundsModel::FieldId::haveFunds}};

// ItemSharedFundsBridge methods
ItemSharedFundsBridge::ItemSharedFundsBridge(Data *a_data)
    : d(a_data)
{
}

ItemSharedFundsBridge::ItemSharedFundsBridge(QObject *a_parent)
    : d(new Data(nullptr, nullptr))
{
}

ItemSharedFundsBridge::ItemSharedFundsBridge(const ItemSharedFundsBridge &a_src)
    : d(new Data(*a_src.d))
{
}

ItemSharedFundsBridge::ItemSharedFundsBridge(ItemSharedFundsBridge &&a_src)
    : d(a_src.d)
{
    a_src.d = nullptr;
}

ItemSharedFundsBridge::~ItemSharedFundsBridge()
{
    delete d;
}

QString ItemSharedFundsBridge::publicKeyHash() const { return d->item ? d->item->publicKeyHash : QString(); }
QString ItemSharedFundsBridge::walletName() const { return d->item ? d->item->walletName : QString(); }
QString ItemSharedFundsBridge::walletPath() const { return d->item ? d->item->walletPath : QString(); }
QString ItemSharedFundsBridge::network() const { return d->item ? d->item->network : QString(); }
QString ItemSharedFundsBridge::txHash() const { return d->item ? d->item->txHash : QString(); }
QString ItemSharedFundsBridge::txHashFinal() const { return d->item ? d->item->txHashFinal : QString(); }
QString ItemSharedFundsBridge::tag() const { return d->item ? d->item->tag : QString(); }
QString ItemSharedFundsBridge::balance() const { return d->item ? d->item->balance : QString(); }
QString ItemSharedFundsBridge::token() const { return d->item ? d->item->token : QString(); }
QString ItemSharedFundsBridge::creator() const { return d->item ? d->item->creator : QString(); }
int ItemSharedFundsBridge::signatureThreshold() const { return d->item ? d->item->signatureThreshold : 0; }
int ItemSharedFundsBridge::verificators() const { return d->item ? d->item->verificators : 0; }
int ItemSharedFundsBridge::waitingOperationsCount() const { return d->item ? d->item->waitingOperationsCount : 0; }
QStringList ItemSharedFundsBridge::waitingOperationsHashes() const { return d->item ? d->item->waitingOperationsHashes : QStringList(); }
QStringList ItemSharedFundsBridge::ownerHashes() const { return d->item ? d->item->ownerHashes : QStringList(); }
bool ItemSharedFundsBridge::haveFunds() const { return d->item ? d->item->haveFunds : false; }

ItemSharedFundsBridge &ItemSharedFundsBridge::operator=(const ItemSharedFundsBridge &a_src)
{
    if (this != &a_src)
    {
        *d = *a_src.d;
    }
    return *this;
}

ItemSharedFundsBridge &ItemSharedFundsBridge::operator=(ItemSharedFundsBridge &&a_src)
{
    if (this != &a_src)
    {
        delete d;
        d = a_src.d;
        a_src.d = nullptr;
    }
    return *this;
}

// DapSharedFundsModel implementation
DapSharedFundsModel::DapSharedFundsModel(QObject *a_parent)
    : QAbstractTableModel(a_parent)
{
    connect(this, &DapSharedFundsModel::sigSizeChanged,
            this, [this]
            { emit sizeChanged(); });
}

DapSharedFundsModel::DapSharedFundsModel(const DapSharedFundsModel &a_src)
    : QAbstractTableModel(a_src.parent())
{
}

DapSharedFundsModel::DapSharedFundsModel(DapSharedFundsModel &&a_src)
    : QAbstractTableModel(a_src.parent())
{
}

DapSharedFundsModel::~DapSharedFundsModel()
{
}

int DapSharedFundsModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;

    // If no wallet filter is set, return all items
    if (m_selectedWalletPublicKey.isEmpty())
    return m_items.size();

    // Count only items for the selected wallet
    int count = 0;
    for (const Item &item : m_items)
    {
        if (item.publicKeyHash == m_selectedWalletPublicKey)
            count++;
    }
    return count;
}

int DapSharedFundsModel::columnCount(const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;

    return s_fieldIdMap.size();
}

QVariant DapSharedFundsModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid())
        return QVariant();

    // Get the actual item considering wallet filter
    const Item *item = nullptr;
    if (m_selectedWalletPublicKey.isEmpty())
    {
        // No filter - use direct index
        if (index.row() >= 0 && index.row() < m_items.size())
            item = &m_items.at(index.row());
    }
    else
    {
        // Filtered - find item by filtered index
        int filteredIndex = 0;
        for (const Item &i : m_items)
        {
            if (i.publicKeyHash == m_selectedWalletPublicKey)
            {
                if (filteredIndex == index.row())
                {
                    item = &i;
                    break;
                }
                filteredIndex++;
            }
        }
    }

    if (!item)
        return QVariant();

    switch (DapSharedFundsModel::FieldId(role))
    {
    case DapSharedFundsModel::FieldId::invalid:
        break;

    case DapSharedFundsModel::FieldId::publicKeyHash:
        return item->publicKeyHash;
    case DapSharedFundsModel::FieldId::walletName:
        return item->walletName;
    case DapSharedFundsModel::FieldId::walletPath:
        return item->walletPath;
    case DapSharedFundsModel::FieldId::network:
        return item->network;
    case DapSharedFundsModel::FieldId::txHash:
        return item->txHash;
    case DapSharedFundsModel::FieldId::txHashFinal:
        return item->txHashFinal;
    case DapSharedFundsModel::FieldId::tag:
        return item->tag;
    case DapSharedFundsModel::FieldId::balance:
        return item->balance;
    case DapSharedFundsModel::FieldId::token:
        return item->token;
    case DapSharedFundsModel::FieldId::creator:
        return item->creator;
    case DapSharedFundsModel::FieldId::signatureThreshold:
        return item->signatureThreshold;
    case DapSharedFundsModel::FieldId::verificators:
        return item->verificators;
    case DapSharedFundsModel::FieldId::waitingOperationsCount:
        return item->waitingOperationsCount;
    case DapSharedFundsModel::FieldId::waitingOperationsHashes:
        return item->waitingOperationsHashes;
    case DapSharedFundsModel::FieldId::ownerHashes:
        return item->ownerHashes;
    case DapSharedFundsModel::FieldId::haveFunds:
        return item->haveFunds;
    }
    return QVariant();
}

QHash<int, QByteArray> DapSharedFundsModel::roleNames() const
{
    static QHash<int, QByteArray> names;

    if (names.isEmpty())
        for (auto i = s_fieldIdMap.cbegin(), e = s_fieldIdMap.cend(); i != e; i++)
            names[int(i.value())] = i.key().toUtf8();

    return names;
}

DapSharedFundsModel::Item DapSharedFundsModel::getItem(int a_index) const
{
    if (a_index < 0 || a_index >= m_items.size())
    {
        static Item emptyItem;
        return emptyItem;
    }
    return m_items.at(a_index);
}

QVariant DapSharedFundsModel::get(int a_index)
{
    return QVariant::fromValue(new ItemSharedFundsBridge(new ItemSharedFundsBridge::Data(this, &_get(a_index))));
}

const QVariant DapSharedFundsModel::get(int a_index) const
{
    return const_cast<DapSharedFundsModel *>(this)->get(a_index);
}

DapSharedFundsModel::Item &DapSharedFundsModel::_get(int a_index)
{
    static DapSharedFundsModel::Item dummy;

    if (a_index < 0 || a_index >= m_items.size())
    {
        return dummy;
    }

    return m_items[a_index];
}

const DapSharedFundsModel::Item &DapSharedFundsModel::_get(int a_index) const
{
    return const_cast<DapSharedFundsModel *>(this)->_get(a_index);
}

void DapSharedFundsModel::addItem(const Item &item)
{
    beginInsertRows(QModelIndex(), m_items.size(), m_items.size());
    m_items.append(item);
    endInsertRows();
    emit sigSizeChanged();
}

void DapSharedFundsModel::addItems(const itemListType &items)
{
    if (items.isEmpty())
        return;

    beginInsertRows(QModelIndex(), m_items.size(), m_items.size() + items.size() - 1);
    m_items.append(items);
    endInsertRows();
    emit sigSizeChanged();
}

void DapSharedFundsModel::clear()
{
    if (m_items.isEmpty())
        return;

    beginResetModel();
    m_items.clear();
    endResetModel();
    emit sigSizeChanged();
}

int DapSharedFundsModel::size() const
{
    return m_items.size();
}

DapSharedFundsModel::Iterator DapSharedFundsModel::begin()
{
    return m_items.begin();
}

DapSharedFundsModel::Iterator DapSharedFundsModel::end()
{
    return m_items.end();
}

DapSharedFundsModel::ConstIterator DapSharedFundsModel::begin() const
{
    return m_items.begin();
}

DapSharedFundsModel::ConstIterator DapSharedFundsModel::end() const
{
    return m_items.end();
}

void DapSharedFundsModel::removeNetworkItems(const QString &network)
{
    QList<int> indicesToRemove;

    // Find items from specified network
    for (int i = 0; i < m_items.size(); ++i)
    {
        if (m_items[i].network == network)
        {
            indicesToRemove.append(i);
        }
    }

    // Remove items from specified network (reverse order to maintain indices)
    for (int i = indicesToRemove.size() - 1; i >= 0; --i)
    {
        int index = indicesToRemove[i];
        beginRemoveRows(QModelIndex(), index, index);
        m_items.removeAt(index);
        endRemoveRows();
    }

    if (!indicesToRemove.isEmpty())
    {
        qDebug() << "[DapSharedFundsModel] Removed" << indicesToRemove.size()
                 << "shared fund items from network:" << network;
        emit sigSizeChanged();
    }
}

// New methods for smart incremental updates
QStringList DapSharedFundsModel::getCurrentWalletPublicKeys() const
{
    QStringList publicKeys;
    for (const Item &item : m_items)
    {
        if (!item.publicKeyHash.isEmpty() && !publicKeys.contains(item.publicKeyHash))
        {
            publicKeys.append(item.publicKeyHash);
        }
    }
    return publicKeys;
}

QStringList DapSharedFundsModel::getCurrentWalletNetworks(const QString &publicKeyHash) const
{
    QStringList networks;
    for (const Item &item : m_items)
    {
        if (item.publicKeyHash == publicKeyHash && !item.network.isEmpty() && !networks.contains(item.network))
        {
            networks.append(item.network);
        }
    }
    return networks;
}

void DapSharedFundsModel::removeWalletItems(const QString &publicKeyHash)
{
    QList<int> indicesToRemove;

    // Find items from specified wallet
    for (int i = 0; i < m_items.size(); ++i)
    {
        if (m_items[i].publicKeyHash == publicKeyHash)
        {
            indicesToRemove.append(i);
        }
    }

    // Remove items from specified wallet (reverse order to maintain indices)
    for (int i = indicesToRemove.size() - 1; i >= 0; --i)
    {
        int index = indicesToRemove[i];
        beginRemoveRows(QModelIndex(), index, index);
        m_items.removeAt(index);
        endRemoveRows();
    }

    if (!indicesToRemove.isEmpty())
    {
        qDebug() << "[DapSharedFundsModel] Removed" << indicesToRemove.size()
                 << "shared fund items from wallet:" << publicKeyHash;
        emit sigSizeChanged();
    }
}

// Three-layer architecture methods
void DapSharedFundsModel::createWalletStructure(const QString &publicKeyHash, const QString &walletName, const QString &walletPath)
{
    qDebug() << "[DapSharedFundsModel] Creating wallet structure for:" << walletName << "publicKeyHash:" << publicKeyHash;

    // Check if wallet already exists
    for (const Item &item : m_items)
    {
        if (item.publicKeyHash == publicKeyHash)
        {
            qDebug() << "[DapSharedFundsModel] Wallet already exists, skipping structure creation";
            return;
        }
    }

    // Create placeholder item for wallet structure
    Item walletItem;
    walletItem.publicKeyHash = publicKeyHash;
    walletItem.walletName = walletName;
    walletItem.walletPath = walletPath;
    walletItem.network = "Loading...";
    walletItem.txHash = "";
    walletItem.tag = "Loading...";
    walletItem.balance = "0";
    walletItem.token = "Unknown";

    // Use proper model update notifications
    beginInsertRows(QModelIndex(), m_items.size(), m_items.size());
    m_items.append(walletItem);
    endInsertRows();
    emit sigSizeChanged();

    qDebug() << "[DapSharedFundsModel] Wallet structure created for:" << walletName;
}

void DapSharedFundsModel::addNetworkAndAccounts(const QString &publicKeyHash, const QString &network, const QStringList &txHashes)
{
    qDebug() << "[DapSharedFundsModel] Adding network" << network << "with" << txHashes.size() << "accounts for wallet:" << publicKeyHash;

    // Remove placeholder item if exists
    QString walletName;
    QString walletPath;
    for (int i = 0; i < m_items.size(); ++i)
    {
        if (m_items[i].publicKeyHash == publicKeyHash && m_items[i].network == "Loading...")
        {
            walletName = m_items[i].walletName;
            walletPath = m_items[i].walletPath;
            beginRemoveRows(QModelIndex(), i, i);
            m_items.removeAt(i);
            endRemoveRows();
            emit sigSizeChanged();
            break;
        }
        else if (m_items[i].publicKeyHash == publicKeyHash && m_items[i].network != "Loading...")
        {
            walletName = m_items[i].walletName;
            walletPath = m_items[i].walletPath;
            break;
        }
    }

    if (!txHashes.isEmpty())
    {
        // Add network and accounts
        for (const QString &txHash : txHashes)
        {
            if (txHash.isEmpty())
                continue;

            // Check if account already exists
            bool accountExists = false;
            for (const Item &item : m_items)
            {
                if (item.publicKeyHash == publicKeyHash && item.network == network && item.txHash == txHash)
                {
                    accountExists = true;
                    break;
                }
            }

            if (!accountExists)
            {
                Item accountItem;
                accountItem.publicKeyHash = publicKeyHash;
                accountItem.network = network;
                accountItem.txHash = txHash;
                accountItem.tag = "Loading...";
                accountItem.balance = "0";
                accountItem.token = "Unknown";
                accountItem.haveFunds = true;

                // Assign wallet info if available
                accountItem.walletName = walletName;
                accountItem.walletPath = walletPath;

                // Use proper model update notifications
                beginInsertRows(QModelIndex(), m_items.size(), m_items.size());
                m_items.append(accountItem);
                endInsertRows();
                emit sigSizeChanged();

                qDebug() << "[DapSharedFundsModel] Added account:" << txHash << "for network:" << network;
            }
        }
    }
}

void DapSharedFundsModel::updateAccountDetails(const QString &txHash, const QString &network, const QVariantMap &details)
{
    qDebug() << "[DapSharedFundsModel] Updating account details for txHash:" << txHash << "network:" << network;

    for (int i = 0; i < m_items.size(); ++i)
    {
        if (m_items[i].txHash == txHash && m_items[i].network == network)
        {
            // Update account details
            if (details.contains("tag"))
                m_items[i].tag = details["tag"].toString();
            if (details.contains("balance"))
                m_items[i].balance = details["balance"].toString();
            if (details.contains("token"))
                m_items[i].token = details["token"].toString();
            if (details.contains("creator"))
                m_items[i].creator = details["creator"].toString();
            if (details.contains("signatureThreshold"))
                m_items[i].signatureThreshold = details["signatureThreshold"].toInt();
            if (details.contains("verificators"))
                m_items[i].verificators = details["verificators"].toInt();
            if (details.contains("waitingOperationsCount"))
                m_items[i].waitingOperationsCount = details["waitingOperationsCount"].toInt();
            if (details.contains("waitingOperationsHashes"))
                m_items[i].waitingOperationsHashes = details["waitingOperationsHashes"].toStringList();
            if (details.contains("txHashFinal"))
                m_items[i].txHashFinal = details["txHashFinal"].toString();
            if (details.contains("ownerHashes"))
                m_items[i].ownerHashes = details["ownerHashes"].toStringList();

            // Notify view about the update
            QModelIndex indexChanged = createIndex(i, 0);
            emit dataChanged(indexChanged, indexChanged);

            // Emit specific signal for account details update
            emit accountDetailsUpdated(txHash, network, details);
        }
    }
}

void DapSharedFundsModel::updateSingleItem(int index, const Item &item)
{
    if (index < 0 || index >= m_items.size())
    {
        return;
    }

    m_items[index] = item;

    // Notify view about the update
    QModelIndex modelIndex = createIndex(index, 0);
    emit dataChanged(modelIndex, modelIndex);

    qDebug() << "[DapSharedFundsModel] Updated single item at index:" << index;
}

QVariantMap DapSharedFundsModel::getVariantListItem(int index) const
{
    QVariantMap result;

    if (index < 0 || index >= m_items.size())
    {
        return result;
    }

    const Item &item = m_items[index];

    result["publicKeyHash"] = item.publicKeyHash;
    result["walletName"] = item.walletName;
    result["walletPath"] = item.walletPath;
    result["network"] = item.network;
    result["txHash"] = item.txHash;
    result["txHashFinal"] = item.txHashFinal;
    result["tag"] = item.tag;
    result["balance"] = item.balance;
    result["token"] = item.token;
    result["creator"] = item.creator;
    result["signatureThreshold"] = item.signatureThreshold;
    result["verificators"] = item.verificators;
    result["waitingOperationsCount"] = item.waitingOperationsCount;
    result["waitingOperationsHashes"] = item.waitingOperationsHashes;
    result["ownerHashes"] = item.ownerHashes;
    result["haveFunds"] = item.haveFunds;

    return result;
}

QString DapSharedFundsModel::getJsonStringItem(int index) const
{
    if (index < 0 || index >= m_items.size())
    {
        return QString();
    }

    const Item &item = m_items[index];
    QJsonObject obj;
    obj["publicKeyHash"] = item.publicKeyHash;
    obj["network"] = item.network;
    obj["txHash"] = item.txHash;
    obj["txHashFinal"] = item.txHashFinal;
    obj["tag"] = item.tag;
    obj["balance"] = item.balance;
    obj["token"] = item.token;
    obj["creator"] = item.creator;
    obj["signatureThreshold"] = item.signatureThreshold;
    obj["verificators"] = item.verificators;
    obj["waitingOperationsCount"] = item.waitingOperationsCount;
    obj["waitingOperationsHashes"] = QJsonArray::fromStringList(item.waitingOperationsHashes);
    obj["ownerHashes"] = QJsonArray::fromStringList(item.ownerHashes);
    obj["haveFunds"] = item.haveFunds;

    QJsonDocument doc(obj);
    return QString::fromUtf8(doc.toJson(QJsonDocument::Indented));
}
