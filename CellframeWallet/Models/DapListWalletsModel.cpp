#include "DapListWalletsModel.h"
#include <QDebug>
#include <QJsonArray>
#include <QJsonValue>
#include <QJsonObject>
#include <QList>
#include <QMetaEnum>
#include "../Modules/Wallet/DapWalletOutdatedChecker.h"

struct ItemListWalletBridge::Data
{
    DapListWalletsModel *model;
    DapListWalletsModel::Item *item;
    QModelIndex begin, end;

    Data(DapListWalletsModel *a_model, DapListWalletsModel::Item *a_item) : model(a_model), item(a_item) {}
    Data(const Data &a_src) = default;
    Data(Data &&a_src) = default;

    Data &operator=(const Data &a_src) = default;
    Data &operator=(Data &&a_src) = default;
};

static const QHash<QString, DapListWalletsModel::DapListWalletsModel::FieldId> s_fieldIdMap =
    {
        {"walletName",      DapListWalletsModel::FieldId::walletName},
        {"signature",       DapListWalletsModel::FieldId::signature},
        {"statusProtected", DapListWalletsModel::FieldId::statusProtected},
        {"isLoad",          DapListWalletsModel::FieldId::isLoad},
        {"isMigrate",       DapListWalletsModel::FieldId::isMigrate},
        {"isNodeWallet",    DapListWalletsModel::FieldId::isNodeWallet},
        {"isSignatureOutdated", DapListWalletsModel::FieldId::isSignatureOutdated},
    };

DapListWalletsModel::DapListWalletsModel(QObject *a_parent)
    : QAbstractTableModel(a_parent)
{
    connect(this, &DapListWalletsModel::sigSizeChanged,
            this, [this]
            { emit sizeChanged(); });
}

DapListWalletsModel::DapListWalletsModel(const DapListWalletsModel &a_src)
    : QAbstractTableModel(a_src.parent())
{
}

DapListWalletsModel::DapListWalletsModel(DapListWalletsModel &&a_src)
    : QAbstractTableModel(a_src.parent())
{
}

DapListWalletsModel::~DapListWalletsModel()
{
}

int DapListWalletsModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;

    return m_items.size();
}

int DapListWalletsModel::columnCount(const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;

    return s_fieldIdMap.size();
}

QVariant DapListWalletsModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid())
        return QVariant();

    const auto &item = m_items.at(index.row());

    switch (DapListWalletsModel::FieldId(DapListWalletsModel::FieldId(role)))
    {
    case DapListWalletsModel::FieldId::invalid:
        break;

    case DapListWalletsModel::FieldId::walletName:      return item.walletName;
    case DapListWalletsModel::FieldId::signature:       return item.signature;
    case DapListWalletsModel::FieldId::statusProtected: return item.statusProtected;
    case DapListWalletsModel::FieldId::isLoad:          return item.isLoad;
    case DapListWalletsModel::FieldId::isMigrate:       return item.isMigrate;
    case DapListWalletsModel::FieldId::isNodeWallet:    return item.isNodeWallet;
    case DapListWalletsModel::FieldId::isSignatureOutdated: return item.isSignatureOutdated;
    }
    return QVariant();
}

QHash<int, QByteArray> DapListWalletsModel::roleNames() const
{
    static QHash<int, QByteArray> names;

    if (names.isEmpty())
        for (auto i = s_fieldIdMap.cbegin(), e = s_fieldIdMap.cend(); i != e; i++)
            names[int(i.value())] = i.key().toUtf8();

    return names;
}

int DapListWalletsModel::indexOf(const QString &a_roleName, const QVariant &a_value) const
{
    auto it = s_fieldIdMap.constFind(a_roleName);
    if (it == s_fieldIdMap.cend())
        return -1;

    int role = static_cast<int>(it.value());
    for (int i = 0; i < m_items.size(); ++i)
    {
        if (data(index(i, 0), role) == a_value)
            return i;
    }
    return -1;
}

QVariant DapListWalletsModel::getBy(const QString &a_roleName, const QVariant &a_value) const
{
    int idx = indexOf(a_roleName, a_value);
    if (idx < 0)
        return QVariant();
    return get(idx);
}

QVariant DapListWalletsModel::get(int a_index)
{
    return QVariant::fromValue(new ItemListWalletBridge(new ItemListWalletBridge::Data(this, &_get(a_index))));
}

const QVariant DapListWalletsModel::get(int a_index) const
{
    return const_cast<DapListWalletsModel *>(this)->get(a_index);
}

DapListWalletsModel::Item &DapListWalletsModel::_get(int a_index)
{
    static DapListWalletsModel::Item dummy;

    if (a_index < 0 || a_index >= m_items.size())
    {

        return dummy;
    }

    return m_items[a_index];
}

const DapListWalletsModel::Item &DapListWalletsModel::_get(int a_index) const
{
    return const_cast<DapListWalletsModel *>(this)->_get(a_index);
}

bool DapListWalletsModel::isSignatureOutdated(const QString &signature) const
{
    // Use centralized logic from DapWalletOutdatedChecker to avoid code duplication
    return DapWalletOutdatedChecker::isSignatureOutdated(signature);
}

void DapListWalletsModel::updateWallets(const QMap<QString, CommonWallet::WalletInfo>& wallets)
{
    beginResetModel();
    m_items.clear();
    for (const QString &walletName : wallets.keys())
    {
        DapListWalletsModel::Item item;
        const auto &tmpWallet = wallets[walletName];
        item.walletName = tmpWallet.walletName;
        item.signature = tmpWallet.walletInfo.isEmpty() ? QString() : tmpWallet.walletInfo.begin()->walletSign;
        item.statusProtected = tmpWallet.status;
        item.publicKeyHash = tmpWallet.publicKeyHash;
        item.isLoad = tmpWallet.isLoad;
        item.isMigrate = tmpWallet.isMigrate;
        item.isNodeWallet = tmpWallet.isNodeWallet;
        item.isSignatureOutdated = isSignatureOutdated(item.signature);
        m_items.append(std::move(item));
    }

    endResetModel();
    emit dataChanged(index(0, 0), index(m_items.size(), 0));
    emit sizeChanged();
}

void DapListWalletsModel::updateWallet(const CommonWallet::WalletInfo &wallet)
{
    for(int i = 0; i < m_items.size(); ++i)
    {
        auto& item = m_items[i];
        if(item.walletName != wallet.walletName)
        {
            continue;
        }
        bool needsUpdate = false;
        
        if(item.statusProtected != wallet.status)
        {
            item.statusProtected = wallet.status;
            needsUpdate = true;
        }
        if (item.publicKeyHash != wallet.publicKeyHash)
        {
            item.publicKeyHash = wallet.publicKeyHash;
            needsUpdate = true;
        }
        if (item.isLoad != wallet.isLoad)
        {
            item.isLoad = wallet.isLoad;
            needsUpdate = true;
        }
        
        // Update signature and outdated status if wallet info is available
        if(!wallet.walletInfo.isEmpty())
        {
            QString newSignature = wallet.walletInfo.begin()->walletSign;
            if(item.signature != newSignature)
            {
                item.signature = newSignature;
                item.isSignatureOutdated = isSignatureOutdated(newSignature);
                needsUpdate = true;
            }
        }
        
        if(needsUpdate)
        {
            // Notify that this specific row has changed
            emit dataChanged(index(i, 0), index(i, 0));
        }
        break;
    }
}

void DapListWalletsModel::updateSignatures(const QMap<QString, CommonWallet::WalletInfo>& wallets)
{
    bool hasChanges = false;
    
    for(auto& item: m_items)
    {
        if(wallets.contains(item.walletName))
        {
            const auto& walletInfo = wallets[item.walletName];
            // since signature is the same for all networks, we can use the first one
            QString newSignature = walletInfo.walletInfo.isEmpty() ? QString() : walletInfo.walletInfo.begin()->walletSign;
            
            if(item.signature != newSignature)
            {
                item.signature = newSignature;
                bool newIsOutdated = isSignatureOutdated(newSignature);
                if(item.isSignatureOutdated != newIsOutdated)
                {
                    item.isSignatureOutdated = newIsOutdated;
                }
                hasChanges = true;
            }
        }
    }
    
    if(hasChanges)
    {
        emit dataChanged(index(0, 0), index(m_items.size() - 1, 0));
    }
}

void DapListWalletsModel::clear()
{
    beginResetModel();
    m_items.clear();
    endResetModel();
    emit sizeChanged();
}

ItemListWalletBridge::ItemListWalletBridge(ItemListWalletBridge::Data *a_data)
    : d(a_data)
{
    if (!d || !d->model)
        return;
    connect (d->model, &QAbstractTableModel::dataChanged, this, &ItemListWalletBridge::walletNameChanged);
    connect (d->model, &QAbstractTableModel::dataChanged, this, &ItemListWalletBridge::signatureChanged);
    connect (d->model, &QAbstractTableModel::dataChanged, this, &ItemListWalletBridge::isLoadChanged);
    connect (d->model, &QAbstractTableModel::dataChanged, this, &ItemListWalletBridge::isMigrateChanged);
    connect (d->model, &QAbstractTableModel::dataChanged, this, &ItemListWalletBridge::isNodeWalletChanged);
    connect (d->model, &QAbstractTableModel::dataChanged, this, &ItemListWalletBridge::statusProtectedChanged);
    connect (d->model, &QAbstractTableModel::dataChanged, this, &ItemListWalletBridge::isSignatureOutdatedChanged);
}

ItemListWalletBridge::ItemListWalletBridge(QObject *a_parent)
    : QObject(a_parent), d(nullptr)
{
}

ItemListWalletBridge::ItemListWalletBridge(const ItemListWalletBridge &a_src)
{
    operator=(a_src);
}

ItemListWalletBridge::ItemListWalletBridge(ItemListWalletBridge &&a_src)
{
    operator=(std::move(a_src));
}

ItemListWalletBridge::~ItemListWalletBridge()
{
    delete d;
}

QString ItemListWalletBridge::walletName() const
{
    return (d && d->item) ? d->item->walletName : QString();
}

QString ItemListWalletBridge::signature() const
{
    return (d && d->item) ? d->item->signature : QString();
}

QString ItemListWalletBridge::statusProtected() const
{
    return (d && d->item) ? d->item->statusProtected : QString();
}

QString ItemListWalletBridge::publicKeyHash() const
{
    return (d && d->item) ? d->item->publicKeyHash : QString();
}

bool ItemListWalletBridge::isLoad() const
{
    return (d && d->item) ? d->item->isLoad : false;
}

bool ItemListWalletBridge::isMigrate() const
{
    return (d && d->item) ? d->item->isMigrate : false;
}

bool ItemListWalletBridge::isNodeWallet() const
{
    return (d && d->item) ? d->item->isNodeWallet : false;
}

bool ItemListWalletBridge::isSignatureOutdated() const
{
    return (d && d->item) ? d->item->isSignatureOutdated : false;
}

ItemListWalletBridge &ItemListWalletBridge::operator =(const ItemListWalletBridge &a_src)
{
    if (this != &a_src)
        d = new Data(*a_src.d);
    return *this;
}

ItemListWalletBridge &ItemListWalletBridge::operator=(ItemListWalletBridge &&a_src)
{
    if (this != &a_src)
    {
        d = std::move(a_src.d);
        a_src.d = nullptr;
    }
    return *this;
}
