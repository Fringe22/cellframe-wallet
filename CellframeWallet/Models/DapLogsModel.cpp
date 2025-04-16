#include "DapLogsModel.h"

#include <QList>
#include <QMetaEnum>

/* DEFS */

struct DapLogBridge::Data
{
    DapLogsModel *model;
    DapLogsModel::Item *item;
    QModelIndex begin, end;

    Data (DapLogsModel *a_model, DapLogsModel::Item *a_item) : model (a_model), item (a_item) {}
    Data (const Data &a_src) = default;
    Data (Data &&a_src) = default;

    Data &operator =(const Data &a_src) = default;
    Data &operator =(Data &&a_src) = default;
};

/* VARS */

static const QHash<QString, DapLogsModel::DapLogsModel::FieldId> s_fieldIdMap =
    {
        {"type", DapLogsModel::FieldId::type},
        {"info", DapLogsModel::FieldId::info},
        {"file", DapLogsModel::FieldId::file},
        {"time", DapLogsModel::FieldId::time},
        {"date", DapLogsModel::FieldId::date},
        {"isFilled", DapLogsModel::FieldId::isFilled},
        //////////////////////////////////
};

/* LINKS */
//static QVariant _getValue (const UserModel::Item &a_item, UserModel::FieldId a_field);
//static void _setValue (UserModel::Item &a_item, UserModel::FieldId a_field, const QVariant &a_value);
static DapLogsModel::Item _dummy();

/********************************************
 * CONSTRUCT/DESTRUCT
 *******************************************/

DapLogsModel::DapLogsModel (QObject *a_parent)
    : QAbstractTableModel (a_parent)
    , m_items (new QList<DapLogsModel::Item>())
{
    //qmlRegisterType<UserModel::Item> ("com.dap.model.UserModelItem", 1, 0, "UserModelItem");
    connect (this, &DapLogsModel::sigSizeChanged,
            this, [this]
            {
                emit sizeChanged();
            });
}

DapLogsModel::DapLogsModel (const DapLogsModel &a_src)
    : QAbstractTableModel (a_src.parent())
    , m_items (new QList<DapLogsModel::Item>())
{
    operator= (a_src);
}

DapLogsModel::DapLogsModel (DapLogsModel &&a_src)
    : QAbstractTableModel (a_src.parent())
    , m_items (new QList<DapLogsModel::Item>())
{
    operator= (a_src);
}

DapLogsModel::~DapLogsModel()
{
    delete m_items;
}

/********************************************
 * OVERRIDE
 *******************************************/

int DapLogsModel::rowCount (const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;

    return m_items->size();
}

int DapLogsModel::columnCount (const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;

    return s_fieldIdMap.size();
}

QVariant DapLogsModel::data (const QModelIndex &index, int role) const
{
    if (!index.isValid())
        return QVariant();

    auto field        = DapLogsModel::FieldId (role);
    const auto &item  = m_items->at (index.row());
    return _getValue (item, int (field));
}

QHash<int, QByteArray> DapLogsModel::roleNames() const
{
    static QHash<int, QByteArray> names;

    if (names.isEmpty())
        for (auto i = s_fieldIdMap.cbegin(), e = s_fieldIdMap.cend(); i != e; i++)
            names[int (i.value())] = i.key().toUtf8();

    return names;
}

/********************************************
 * METHODS
 *******************************************/

DapLogsModel *DapLogsModel::global()
{
    static DapLogsModel model;
    return &model;
}

int DapLogsModel::add (const DapLogsModel::Item &a_item)
{
    int index = m_items->size();

    beginInsertRows (QModelIndex(), index, index);

    {
        m_items->append (a_item);
        emit sigSizeChanged (index + 1);
    }

    endInsertRows();

    return index;
}

void DapLogsModel::insert (int a_index, const DapLogsModel::Item &a_item)
{
    beginInsertRows (QModelIndex(), a_index, a_index);

    {
        m_items->insert (a_index, a_item);
        emit sigItemAdded (a_index);
        emit sigSizeChanged (size());
    }

    endInsertRows();

}

void DapLogsModel::remove (int a_index)
{
    if (a_index < 0 || a_index >= m_items->size())
        return;

    beginRemoveRows (QModelIndex(), a_index, a_index);

    {
        m_items->removeAt (a_index);
        emit sigItemRemoved (a_index);
        emit sigSizeChanged (size());
    }

    endRemoveRows();
}

int DapLogsModel::indexOf (const DapLogsModel::Item &a_item) const
{
    int index = 0;

    for (auto i = m_items->cbegin(), e = m_items->cend(); i != e; i++, index++)
        if (i->type == a_item.type &&
            i->info == a_item.info &&
            i->file == a_item.file &&
            i->time == a_item.time &&
            i->date == a_item.date)
            return index;
    //////////////////////////////////

    return -1;
}

/*int TokenPairModel::indexOfTime(qint64 time) const
{
    int index = 0;

    for (auto i = m_items->cbegin(), e = m_items->cend(); i != e; i++, index++)
      if (i->system_time_update_unix < time)
        return index;

    return index;
}*/

const DapLogsModel::Item &DapLogsModel::at (int a_index) const
{
    return const_cast<DapLogsModel *> (this)->_get (a_index);
}

DapLogsModel::Item DapLogsModel::value (int a_index) const
{
    return at (a_index);
}

int DapLogsModel::size() const
{
    return m_items->size();
}

bool DapLogsModel::isEmpty() const
{
    return 0 == m_items->size();
}

void DapLogsModel::clear()
{
    beginResetModel();

    {
        m_items->clear();
        emit sigSizeChanged (size());
    }

    endResetModel();
}

QVariant DapLogsModel::get (int a_index)
{
    return QVariant::fromValue (
        new DapLogBridge
        (new DapLogBridge::Data (this, &_get (a_index))));
}

const QVariant DapLogsModel::get(int a_index) const
{
    return const_cast<DapLogsModel*>(this)->get (a_index);
}

DapLogsModel::Item &DapLogsModel::_get(int a_index)
{
    static DapLogsModel::Item dummy;

    if (a_index < 0 || a_index >= m_items->size())
    {
        dummy = _dummy();
        return dummy;
    }

    return (*m_items) [a_index];
}

const DapLogsModel::Item &DapLogsModel::_get(int a_index) const
{
    return const_cast<DapLogsModel*>(this)->_get (a_index);
}

void DapLogsModel::set (int a_index, const DapLogsModel::Item &a_item)
{
    if (a_index < 0 || a_index >= m_items->size())
        return;
    _get (a_index) = a_item;
    emit sigItemChanged (a_index);
    emit dataChanged (index (a_index, 0), index (a_index, 0));
}

void DapLogsModel::set (int a_index, DapLogsModel::Item &&a_item)
{
    if (a_index < 0 || a_index >= m_items->size())
        return;
    _get (a_index) = std::move (a_item);
    emit sigItemChanged (a_index);
    emit dataChanged (index (a_index, 0), index (a_index, 0));
}

int DapLogsModel::fieldId (const QString &a_fieldName) const
{
    return int (s_fieldIdMap.value (a_fieldName, DapLogsModel::FieldId::invalid));
}

const DapLogsModel::Item &DapLogsModel::getItem(int a_index) const
{
    static DapLogsModel::Item dummy;

    if (a_index < 0 || a_index >= m_items->size())
    {
        dummy = _dummy();
        return dummy;
    }

    return (*m_items) [a_index];
}

DapLogsModel::Iterator DapLogsModel::begin()
{
    return m_items->begin();
}

DapLogsModel::ConstIterator DapLogsModel::cbegin() const
{
    return m_items->cbegin();
}

DapLogsModel::Iterator DapLogsModel::end()
{
    return m_items->end();
}

DapLogsModel::ConstIterator DapLogsModel::cend()
{
    return m_items->cend();
}

QVariant DapLogsModel::_getValue (const DapLogsModel::Item &a_item, int a_fieldId)
{
    switch (DapLogsModel::FieldId (a_fieldId))
    {
    case DapLogsModel::FieldId::invalid:
        break;
    case DapLogsModel::FieldId::type:
        return a_item.type;
    case DapLogsModel::FieldId::info:
        return a_item.info;
    case DapLogsModel::FieldId::file:
        return a_item.file;
    case DapLogsModel::FieldId::time:
        return a_item.time;
    case DapLogsModel::FieldId::date:
        return a_item.date;
    case DapLogsModel::FieldId::isFilled:
        return a_item.isFilled;
        //////////////////////////////////
    }

    return QVariant();
}

void DapLogsModel::_setValue (DapLogsModel::Item &a_item, int a_fieldId, const QVariant &a_value)
{
    switch (DapLogsModel::FieldId (a_fieldId))
    {
    case DapLogsModel::FieldId::invalid:
        break;
    case DapLogsModel::FieldId::type:
        a_item.type = a_value.toString();
        break;
    case DapLogsModel::FieldId::info:
        a_item.info = a_value.toString();
        break;
    case DapLogsModel::FieldId::file:
        a_item.file = a_value.toString();
        break;
    case DapLogsModel::FieldId::time:
        a_item.time = a_value.toString();
        break;
    case DapLogsModel::FieldId::date:
        a_item.date = a_value.toString();
        break;
    case DapLogsModel::FieldId::isFilled:
        a_item.isFilled = a_value.toBool();
        break;
        //////////////////////////////////
    }
}

/********************************************
 * OPERATORS
 *******************************************/

QVariant DapLogsModel::operator[] (int a_index)
{
    return get (a_index);
}

const QVariant DapLogsModel::operator[] (int a_index) const
{
    return get (a_index);
}

DapLogsModel &DapLogsModel::operator= (const DapLogsModel &a_src)
{
    *m_items  = *a_src.m_items;
    return *this;
}

DapLogsModel &DapLogsModel::operator= (DapLogsModel &&a_src)
{
    if (this != &a_src)
    {
        delete m_items;
        m_items       = a_src.m_items;
        a_src.m_items = nullptr;
    }
    return *this;
}

/********************************************
 * FUNCTIONS
 *******************************************/

DapLogsModel::Item _dummy()
{
    return DapLogsModel::Item
        {
            QString(),
            QString(),
            QString(),
            QString(),
            QString(),
            false
            //////////////////////////////////
        };
}

/********************************************
 * ITEM BRIDGE
 *******************************************/

DapLogBridge::DapLogBridge (DapLogBridge::Data *a_data)
    : d (a_data)
{
    if (!d || !d->model)
        return;

    connect (d->model, &QAbstractTableModel::dataChanged,
            this, &DapLogBridge::typeChanged);
    connect (d->model, &QAbstractTableModel::dataChanged,
            this, &DapLogBridge::infoChanged);
    connect (d->model, &QAbstractTableModel::dataChanged,
            this, &DapLogBridge::fileChanged);
    connect (d->model, &QAbstractTableModel::dataChanged,
            this, &DapLogBridge::timeChanged);
    connect (d->model, &QAbstractTableModel::dataChanged,
            this, &DapLogBridge::dateChanged);
    connect (d->model, &QAbstractTableModel::dataChanged,
            this, &DapLogBridge::isFilledChanged);
    //////////////////////////////////
}

DapLogBridge::DapLogBridge (QObject *a_parent)
    : QObject (a_parent)
    , d (nullptr)
{

}

DapLogBridge::DapLogBridge (const DapLogBridge &a_src)
{
    operator = (a_src);
}

DapLogBridge::DapLogBridge (DapLogBridge &&a_src)
{
    operator = (std::move (a_src));
}

DapLogBridge::~DapLogBridge()
{
    delete d;
}

/* METHODS */

QString DapLogBridge::type() const
{
    return (d && d->item) ? d->item->type : QString();
}

void DapLogBridge::setType(const QString &value)
{
    if (!_beginSetValue())
        return;
    d->item->type = value;
    emit typeChanged();
    _endSetValue();
}

QString DapLogBridge::info() const
{
    return (d && d->item) ? d->item->info : QString();
}

void DapLogBridge::setInfo(const QString &value)
{
    if (!_beginSetValue())
        return;
    d->item->info = value;
    emit infoChanged();
    _endSetValue();
}

QString DapLogBridge::file() const
{
    return (d && d->item) ? d->item->file : QString();
}

void DapLogBridge::setFile(const QString &value)
{
    if (!_beginSetValue())
        return;
    d->item->file = value;
    emit fileChanged();
    _endSetValue();
}

QString DapLogBridge::time() const
{
    return (d && d->item) ? d->item->time : QString();
}

void DapLogBridge::setTime(const QString &value)
{
    if (!_beginSetValue())
        return;
    d->item->time = value;
    emit timeChanged();
    _endSetValue();
}

QString DapLogBridge::date() const
{
    return (d && d->item) ? d->item->date : QString();
}

void DapLogBridge::setDate(const QString &value)
{
    if (!_beginSetValue())
        return;
    d->item->date = value;
    emit dateChanged();
    _endSetValue();
}

bool DapLogBridge::isFilled() const
{
    return (d && d->item) ? d->item->isFilled : false;
}

void DapLogBridge::setIsFilled(const bool &value)
{
    if (!_beginSetValue())
        return;
    d->item->isFilled = value;
    emit isFilledChanged();
    _endSetValue();
}

//////////////////////////////////

bool DapLogBridge::_beginSetValue()
{
    if (!d || !d->model || !d->item)
        return false;

    int index = d->model->indexOf (*d->item);
    if (index == -1)
        return false;

    int columns = d->model->columnCount() - 1;
    d->begin  = d->model->index(index, 0);
    d->end    = d->model->index(index, columns);
    return true;
}

void DapLogBridge::_endSetValue()
{
    emit d->model->dataChanged (d->begin, d->end);
}

QVariant DapLogBridge::operator[] (const QString &a_valueName)
{
    if (!d || !d->model || !d->item)
        return QVariant();

    int fieldId = d->model->fieldId (a_valueName);


    switch (DapLogsModel::FieldId (fieldId))
    {
    case DapLogsModel::FieldId::type:
        return type();
        break;
    case DapLogsModel::FieldId::info:
        return info();
        break;
    case DapLogsModel::FieldId::file:
        return file();
        break;
    case DapLogsModel::FieldId::time:
        return time();
        break;
    case DapLogsModel::FieldId::date:
        return date();
        break;
        //////////////////////////////////

    case DapLogsModel::FieldId::invalid:
    default:
        break;
    }

    return QVariant();
}

DapLogBridge &DapLogBridge::operator =(const DapLogBridge &a_src)
{
    if (this != &a_src)
        d = new Data (*a_src.d);
    return *this;
}

DapLogBridge &DapLogBridge::operator =(DapLogBridge &&a_src)
{
    if (this != &a_src)
    {
        d = std::move (a_src.d);
        a_src.d = nullptr;
    }
    return *this;
}
