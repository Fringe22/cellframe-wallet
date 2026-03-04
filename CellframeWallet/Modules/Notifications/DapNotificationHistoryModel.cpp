#include "DapNotificationHistoryModel.h"

#include <QDateTime>

DapNotificationHistoryModel::DapNotificationHistoryModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

DapNotificationHistoryModel::~DapNotificationHistoryModel()
{
}

int DapNotificationHistoryModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;
    return m_entries.size();
}

QVariant DapNotificationHistoryModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_entries.size())
        return QVariant();

    const DapNotificationEntry &entry = m_entries.at(index.row());

    switch (role)
    {
    case IdRole:
        return entry.id;
    case TitleRole:
        return entry.title;
    case MessageRole:
        return entry.message;
    case TypeRole:
        return entry.type;
    case TypeStringRole:
        return typeToString(entry.type);
    case TimestampRole:
        return entry.timestamp;
    case TimeStringRole:
    {
        QDateTime dt = QDateTime::fromMSecsSinceEpoch(entry.timestamp);
        return dt.toString("HH:mm");
    }
    case DateStringRole:
    {
        QDateTime dt = QDateTime::fromMSecsSinceEpoch(entry.timestamp);
        return dt.toString("dd MMM yyyy");
    }
    default:
        return QVariant();
    }
}

QHash<int, QByteArray> DapNotificationHistoryModel::roleNames() const
{
    static const QHash<int, QByteArray> roles = {
        {IdRole,         "id"},
        {TitleRole,      "title"},
        {MessageRole,    "message"},
        {TypeRole,       "type"},
        {TypeStringRole, "typeString"},
        {TimestampRole,  "timestamp"},
        {TimeStringRole, "timeString"},
        {DateStringRole, "dateString"},
    };
    return roles;
}

void DapNotificationHistoryModel::addEntry(const DapNotificationEntry &entry)
{
    // Insert at the beginning (newest first)
    beginInsertRows(QModelIndex(), 0, 0);
    m_entries.prepend(entry);
    endInsertRows();

    enforceLimit();
}

void DapNotificationHistoryModel::setEntries(const QVector<DapNotificationEntry> &entries)
{
    beginResetModel();
    m_entries = entries;
    endResetModel();

    enforceLimit();
}

void DapNotificationHistoryModel::clear()
{
    beginResetModel();
    m_entries.clear();
    endResetModel();
}

int DapNotificationHistoryModel::count() const
{
    return m_entries.size();
}

const QVector<DapNotificationEntry> &DapNotificationHistoryModel::entries() const
{
    return m_entries;
}

void DapNotificationHistoryModel::setMaxEntries(int max)
{
    m_maxEntries = max;
    enforceLimit();
}

int DapNotificationHistoryModel::maxEntries() const
{
    return m_maxEntries;
}

void DapNotificationHistoryModel::enforceLimit()
{
    if (m_entries.size() > m_maxEntries)
    {
        int removeCount = m_entries.size() - m_maxEntries;
        int firstToRemove = m_entries.size() - removeCount;

        beginRemoveRows(QModelIndex(), firstToRemove, m_entries.size() - 1);
        m_entries.resize(m_maxEntries);
        endRemoveRows();
    }
}

QString DapNotificationHistoryModel::typeToString(int type)
{
    switch (type)
    {
    case 0:  return QStringLiteral("Info");
    case 1:  return QStringLiteral("Error");
    case 2:  return QStringLiteral("Warning");
    default: return QStringLiteral("Info");
    }
}
