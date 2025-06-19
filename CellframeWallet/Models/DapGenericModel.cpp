#include "DapGenericModelBase.h"
#include "DapGenericModel.h"
// #include "HistoryItemStruct.h"

template<typename ItemStruct>
DapGenericBridge<ItemStruct>::DapGenericBridge(Data* a_data) : d(a_data)
{
    if (d) d->bridge = this;
}

template<typename ItemStruct>
DapGenericBridge<ItemStruct>::DapGenericBridge(QObject* a_parent) 
    : DapGenericBridgeBase(a_parent), d(new Data())
{
    d->bridge = this;
}

template<typename ItemStruct>
DapGenericBridge<ItemStruct>::DapGenericBridge(const DapGenericBridge& a_src) 
    : DapGenericBridgeBase(a_src.parent()), d(new Data(*a_src.d))
{
    d->bridge = this;
}

template<typename ItemStruct>
DapGenericBridge<ItemStruct>::DapGenericBridge(DapGenericBridge&& a_src) 
    : DapGenericBridgeBase(a_src.parent()), d(a_src.d)
{
    a_src.d = nullptr;
    if (d) d->bridge = this;
}

template<typename ItemStruct>
DapGenericBridge<ItemStruct>::~DapGenericBridge()
{
    delete d;
}

template<typename ItemStruct>
QVariant DapGenericBridge<ItemStruct>::getValue(const QString& fieldName) const
{
    if (!d) return QVariant();
    return getFieldValue(d->item, fieldName);
}

template<typename ItemStruct>
void DapGenericBridge<ItemStruct>::setValue(const QString& fieldName, const QVariant& value)
{
    if (!d) return;
    if (setFieldValue(d->item, fieldName, value))
    {
        // Emit appropriate signal (would need signal mapping)
        emit valueChanged(fieldName);
    }
}

template<typename ItemStruct>
QVariant DapGenericBridge<ItemStruct>::operator[](const QString& fieldName) const
{
    return getValue(fieldName);
}

template<typename ItemStruct>
DapGenericBridge<ItemStruct>& DapGenericBridge<ItemStruct>::operator=(const DapGenericBridge& a_src)
{
    if (this != &a_src)
    {
        if (d) delete d;
        d = new Data(*a_src.d);
        d->bridge = this;
    }
    return *this;
}

template<typename ItemStruct>
DapGenericBridge<ItemStruct>& DapGenericBridge<ItemStruct>::operator=(DapGenericBridge&& a_src)
{
    if (this != &a_src)
    {
        if (d) delete d;
        d = a_src.d;
        a_src.d = nullptr;
        if (d) d->bridge = this;
    }
    return *this;
}

// DapGenericModel implementation

template<typename ItemStruct>
DapGenericModel<ItemStruct>::DapGenericModel(QObject* a_parent)
    : DapGenericModelBase(a_parent)
{
    setupRoleNames();
}

template<typename ItemStruct>
int DapGenericModel<ItemStruct>::rowCount(const QModelIndex& parent) const
{
    Q_UNUSED(parent)
    return m_items.size();
}

template<typename ItemStruct>
int DapGenericModel<ItemStruct>::columnCount(const QModelIndex& parent) const
{
    Q_UNUSED(parent)
    return FieldExtractor<ItemStruct>::getFieldCount();
}

template<typename ItemStruct>
QVariant DapGenericModel<ItemStruct>::data(const QModelIndex& index, int role) const
{
    if (!index.isValid() || index.row() >= m_items.size())
        return QVariant();

    const Item& item = m_items.at(index.row());
    return getFieldValueByRole(item, role);
}

template<typename ItemStruct>
QHash<int, QByteArray> DapGenericModel<ItemStruct>::roleNames() const
{
    return m_roleNames;
}

template<typename ItemStruct>
void DapGenericModel<ItemStruct>::clear()
{
    beginResetModel();
    m_items.clear();
    endResetModel();
    emit sizeChanged();
}

template<typename ItemStruct>
bool DapGenericModel<ItemStruct>::updateModel(const QList<Item>& newItems)
{
    beginResetModel();
    m_items = newItems;
    endResetModel();
    emit sizeChanged();
    emit sigSizeChanged(m_items.size());
    return true;
}

template<typename ItemStruct>
int DapGenericModel<ItemStruct>::add(const Item& item)
{
    int index = m_items.size();
    beginInsertRows(QModelIndex(), index, index);
    m_items.append(item);
    endInsertRows();
    emit sizeChanged();
    return index;
}

template<typename ItemStruct>
void DapGenericModel<ItemStruct>::insert(int index, const Item& item)
{
    if (index < 0 || index > m_items.size())
        return;
        
    beginInsertRows(QModelIndex(), index, index);
    m_items.insert(index, item);
    endInsertRows();
    emit sizeChanged();
}

template<typename ItemStruct>
void DapGenericModel<ItemStruct>::remove(int index)
{
    if (index < 0 || index >= m_items.size())
        return;
        
    beginRemoveRows(QModelIndex(), index, index);
    m_items.removeAt(index);
    endRemoveRows();
    emit sizeChanged();
}

template<typename ItemStruct>
const typename DapGenericModel<ItemStruct>::Item& DapGenericModel<ItemStruct>::at(int index) const
{
    return m_items.at(index);
}

template<typename ItemStruct>
typename DapGenericModel<ItemStruct>::Item DapGenericModel<ItemStruct>::value(int index) const
{
    if (index < 0 || index >= m_items.size())
        return Item{};
    return m_items.at(index);
}

template<typename ItemStruct>
QVariant DapGenericModel<ItemStruct>::get(int index)
{
    if (index < 0 || index >= m_items.size())
        return QVariant();
        
    auto bridge = new Bridge(new typename Bridge::Data{m_items[index], nullptr});
    return QVariant::fromValue(*bridge);
}

template<typename ItemStruct>
const QVariant DapGenericModel<ItemStruct>::get(int index) const
{
    return const_cast<DapGenericModel*>(this)->get(index);
}

template<typename ItemStruct>
void DapGenericModel<ItemStruct>::set(int index, const Item& item)
{
    if (index < 0 || index >= m_items.size())
        return;
        
    m_items[index] = item;
    QModelIndex modelIndex = createIndex(index, 0);
    emit dataChanged(modelIndex, modelIndex);
}

template<typename ItemStruct>
int DapGenericModel<ItemStruct>::indexOf(const Item& item) const
{
    return m_items.indexOf(item);
}

template<typename ItemStruct>
int DapGenericModel<ItemStruct>::fieldId(const QString& fieldName) const
{
    for (auto it = m_roleNames.begin(); it != m_roleNames.end(); ++it)
    {
        if (it.value() == fieldName.toUtf8())
            return it.key();
    }
    return -1;
}

template<typename ItemStruct>
const typename DapGenericModel<ItemStruct>::Item& DapGenericModel<ItemStruct>::getItem(int index) const
{
    static Item dummy{};

    if (index < 0 || index >= m_items.size())
    {
        // Return static dummy item for out-of-bounds access
        return dummy;
    }

    return m_items[index];
}

template<typename ItemStruct>
void DapGenericModel<ItemStruct>::setupRoleNames()
{
    // Setup role names based on struct fields
    constexpr auto fields = FieldExtractor<ItemStruct>::getFields();
    setupRoleNamesHelper(fields, std::make_index_sequence<std::tuple_size_v<decltype(fields)>>{});
}

template<typename ItemStruct>
template<size_t... I>
void DapGenericModel<ItemStruct>::setupRoleNamesHelper(const auto& fields, std::index_sequence<I...>)
{
    int role = Qt::UserRole;
    ((m_roleNames[role++] = std::get<I>(fields).first), ...);
}

template<typename ItemStruct>
QVariant DapGenericModel<ItemStruct>::getFieldValueByRole(const Item& item, int role) const
{
    // Get field value by Qt role
    if (role < Qt::UserRole)
        return QVariant();
        
    auto it = m_roleNames.find(role);
    if (it == m_roleNames.end())
        return QVariant();
        
    QString fieldName = QString::fromUtf8(it.value());
    return Bridge::getFieldValue(item, fieldName);
}

// // Template specialization for Bridge methods
// template<>
// QVariant DapGenericBridge<HistoryItem>::getFieldValue(const HistoryItem& item, const QString& fieldName)
// {
//     return HistoryItem::getFieldValue(item, fieldName);
// }

// template<>
// bool DapGenericBridge<HistoryItem>::setFieldValue(HistoryItem& item, const QString& fieldName, const QVariant& value)
// {
//     return HistoryItem::setFieldValue(item, fieldName, value);
// }

// // Explicit template instantiation for HistoryItem
// template class DapGenericModel<HistoryItem>;
// template class DapGenericBridge<HistoryItem>; 