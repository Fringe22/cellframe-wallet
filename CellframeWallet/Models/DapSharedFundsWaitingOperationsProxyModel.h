#pragma once

#include <QSortFilterProxyModel>
#include <QSet>
#include <QVector>

class DapSharedFundsWaitingOperationsProxyModel : public QSortFilterProxyModel
{
    Q_OBJECT

    Q_PROPERTY(QString userPublicKeyHash READ userPublicKeyHash WRITE setUserPublicKeyHash NOTIFY userPublicKeyHashChanged)
    Q_PROPERTY(bool showOnlyUserOperations READ showOnlyUserOperations WRITE setShowOnlyUserOperations NOTIFY showOnlyUserOperationsChanged)
    Q_PROPERTY(QString txHash READ txHash WRITE setTxHash NOTIFY txHashChanged)


public:
    explicit DapSharedFundsWaitingOperationsProxyModel(QObject *parent = nullptr);
    void setSourceModel(QAbstractItemModel *sourceModel) override;

    QString userPublicKeyHash() const;
    void setUserPublicKeyHash(const QString &hash);

    QString txHash() const;
    void setTxHash(const QString &hash);

    bool showOnlyUserOperations() const;
    void setShowOnlyUserOperations(bool showOnly);

    // Get operations where user has voting rights
    QStringList getUserOperations() const;

    // Get operations where user can vote (not voted yet)
    QStringList getPendingUserOperations() const;

    // Get operations where user already voted
    QStringList getVotedUserOperations() const;

protected:
    bool filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

signals:
    void userPublicKeyHashChanged();
    void showOnlyUserOperationsChanged();
    void txHashChanged();

private:
    QString m_userPublicKeyHash;
    QString m_txHash;
    bool m_showOnlyUserOperations = false;

    enum ExtraRoles
    {
        UserNotVotedRole = Qt::UserRole + 5000
    };

    QMetaObject::Connection m_sourceDataConnection;
};
