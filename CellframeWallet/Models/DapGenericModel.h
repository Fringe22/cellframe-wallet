#ifndef DAPGENERICMODEL_H
#define DAPGENERICMODEL_H

#include "DapGenericModelBase.h"
#include <QVariant>
#include <QHash>
#include <QByteArray>
#include <QMetaType>
#include <type_traits>
#include <tuple>

template<typename T>
struct FieldExtractor
{
    static constexpr auto getFields() { return T::fields(); }
    static constexpr size_t getFieldCount() { return std::tuple_size_v<decltype(T::fields())>; }
};

template<typename ItemStruct>
class DapGenericBridge : public DapGenericBridgeBase
{
    template<typename T> friend class DapGenericModel;

protected:
    struct Data
    {
        ItemStruct item;
        DapGenericBridge* bridge = nullptr;
    };

protected:
    Data* d;

protected:
    DapGenericBridge(Data* a_data);

public:
    DapGenericBridge(QObject* a_parent = nullptr);
    DapGenericBridge(const DapGenericBridge& a_src);
    DapGenericBridge(DapGenericBridge&& a_src);
    ~DapGenericBridge();

public:
    Q_INVOKABLE QVariant getValue(const QString& fieldName) const;
    Q_INVOKABLE void setValue(const QString& fieldName, const QVariant& value);

    QVariant operator[](const QString& fieldName) const;

    DapGenericBridge& operator=(const DapGenericBridge& a_src);
    DapGenericBridge& operator=(DapGenericBridge&& a_src);

private:
    static QVariant getFieldValue(const ItemStruct& item, const QString& fieldName);
    static bool setFieldValue(ItemStruct& item, const QString& fieldName, const QVariant& value);
};

template<typename ItemStruct>
class DapGenericModel : public DapGenericModelBase
{

public:
    using Item = ItemStruct;
    using Bridge = DapGenericBridge<ItemStruct>;
    
    enum class FieldId 
    {
        invalid = -1,
    };
    
    typedef typename QList<Item>::Iterator Iterator;
    typedef typename QList<Item>::ConstIterator ConstIterator;

    Q_PROPERTY(int size READ size NOTIFY sizeChanged)
    Q_PROPERTY(int count READ size NOTIFY sizeChanged)

public:
    explicit DapGenericModel(QObject* a_parent = nullptr);
    ~DapGenericModel() = default;

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    int columnCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE int size() const { return m_items.size(); }
    Q_INVOKABLE bool isEmpty() const { return m_items.isEmpty(); }

    Q_INVOKABLE void clear();
    Q_INVOKABLE bool updateModel(const QList<Item>& newItems);
    Q_INVOKABLE int add(const Item& item);
    Q_INVOKABLE void insert(int index, const Item& item);
    Q_INVOKABLE void remove(int index);
    Q_INVOKABLE const Item& at(int index) const;
    Q_INVOKABLE Item value(int index) const;
    Q_INVOKABLE QVariant get(int index);
    Q_INVOKABLE const QVariant get(int index) const;
    Q_INVOKABLE void set(int index, const Item& item);
    Q_INVOKABLE int indexOf(const Item& item) const;
    Q_INVOKABLE int fieldId(const QString& fieldName) const;
    
    const Item& getItem(int index) const;

    Iterator begin() { return m_items.begin(); }
    ConstIterator cbegin() const { return m_items.cbegin(); }
    Iterator end() { return m_items.end(); }
    ConstIterator cend() const { return m_items.cend(); }

public:
    Q_INVOKABLE QVariant operator[](int index) { return get(index); }
    Q_INVOKABLE const QVariant operator[](int index) const { return get(index); }

protected:
    QList<Item> m_items;
    QHash<int, QByteArray> m_roleNames;

private:
    void setupRoleNames();
    
    template<size_t... I>
    void setupRoleNamesHelper(const auto& fields, std::index_sequence<I...>);
    
    QVariant getFieldValueByRole(const Item& item, int role) const;
};

#endif // DAPGENERICMODEL_H 