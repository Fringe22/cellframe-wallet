#ifndef DAPNOTIFICATIONHISTORYMODEL_H
#define DAPNOTIFICATIONHISTORYMODEL_H

#include <QAbstractListModel>
#include <QVector>
#include <QString>

#include "DapNotificationEntry.h"

/**
 * @brief QAbstractListModel for notification history, exposed to QML.
 *
 * Roles: id, title, message, type, typeString, timestamp, timeString, dateString
 */
class DapNotificationHistoryModel : public QAbstractListModel
{
    Q_OBJECT

public:
    enum Roles
    {
        IdRole = Qt::UserRole + 1,
        TitleRole,
        MessageRole,
        TypeRole,
        TypeStringRole,
        TimestampRole,
        TimeStringRole,
        DateStringRole
    };

    explicit DapNotificationHistoryModel(QObject *parent = nullptr);
    ~DapNotificationHistoryModel() override;

    // --- QAbstractListModel interface ---
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    // --- Data manipulation ---
    void addEntry(const DapNotificationEntry &entry);
    void setEntries(const QVector<DapNotificationEntry> &entries);
    void clear();
    int count() const;

    const QVector<DapNotificationEntry> &entries() const;

    // --- Limits ---
    void setMaxEntries(int max);
    int maxEntries() const;

private:
    void enforceLimit();

    static QString typeToString(int type);

    QVector<DapNotificationEntry> m_entries;
    int m_maxEntries = 200;
};

#endif // DAPNOTIFICATIONHISTORYMODEL_H
