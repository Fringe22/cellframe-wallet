#include "DapSharedFundsWaitingOperationsProxyModel.h"
#include "DapSharedFundsWaitingOperationsModel.h"
#include <QDebug>

DapSharedFundsWaitingOperationsProxyModel::DapSharedFundsWaitingOperationsProxyModel(QObject *parent)
    : QSortFilterProxyModel(parent)
{
    setDynamicSortFilter(true);
}

QString DapSharedFundsWaitingOperationsProxyModel::userPublicKeyHash() const
{
    return m_userPublicKeyHash;
}

void DapSharedFundsWaitingOperationsProxyModel::setUserPublicKeyHash(const QString &hash)
{
    if (m_userPublicKeyHash != hash)
    {
        m_userPublicKeyHash = hash;
        invalidateFilter();
        emit userPublicKeyHashChanged();

        // Re-emit dataChanged for entire proxy range for userNotVoted role
        if (rowCount() > 0)
        {
            QModelIndex topLeft = index(0, 0);
            QModelIndex bottomRight = index(rowCount() - 1, 0);
            QVector<int> roles;
            roles.append(UserNotVotedRole);
            emit dataChanged(topLeft, bottomRight, roles);
        }
    }
}

QString DapSharedFundsWaitingOperationsProxyModel::txHash() const
{
    return m_txHash;
}

void DapSharedFundsWaitingOperationsProxyModel::setTxHash(const QString &hash)
{
    if (m_txHash != hash)
    {
        m_txHash = hash;
        invalidateFilter();
        emit txHashChanged();

        // Re-emit dataChanged for entire proxy range for userNotVoted role
        if (rowCount() > 0)
        {
            QModelIndex topLeft = index(0, 0);
            QModelIndex bottomRight = index(rowCount() - 1, 0);
            QVector<int> roles;
            roles.append(UserNotVotedRole);
            emit dataChanged(topLeft, bottomRight, roles);
        }
    }
}

bool DapSharedFundsWaitingOperationsProxyModel::showOnlyUserOperations() const
{
    return m_showOnlyUserOperations;
}

void DapSharedFundsWaitingOperationsProxyModel::setShowOnlyUserOperations(bool showOnly)
{
    if (m_showOnlyUserOperations != showOnly)
    {
        m_showOnlyUserOperations = showOnly;
        invalidateFilter();
        emit showOnlyUserOperationsChanged();
    }
}

bool DapSharedFundsWaitingOperationsProxyModel::filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const
{
    Q_UNUSED(sourceParent)

    const auto *model = qobject_cast<const DapSharedFundsWaitingOperationsModel *>(sourceModel());
    if (!model)
        return false;

    const auto item = model->getItem(sourceRow);

    const bool matchTx = m_txHash.isEmpty() || item.parentSharedFundHash == m_txHash;
    const bool matchUser = !m_showOnlyUserOperations || (!m_userPublicKeyHash.isEmpty() && item.votingStatus.contains(m_userPublicKeyHash));

    return matchTx && matchUser;
}

QVariant DapSharedFundsWaitingOperationsProxyModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid())
        return QVariant();

    if (role == UserNotVotedRole)
    {
        const DapSharedFundsWaitingOperationsModel *model = static_cast<const DapSharedFundsWaitingOperationsModel *>(sourceModel());
        if (!model)
            return QVariant(false);
        const auto item = model->getItem(mapToSource(index).row());
        if (m_userPublicKeyHash.isEmpty())
            return QVariant(false);
        return QVariant(!item.votingStatus.value(m_userPublicKeyHash, false));
    }

    return QSortFilterProxyModel::data(index, role);
}

QHash<int, QByteArray> DapSharedFundsWaitingOperationsProxyModel::roleNames() const
{
    QHash<int, QByteArray> roles;
    if (sourceModel())
        roles = sourceModel()->roleNames();
    else
        roles = QSortFilterProxyModel::roleNames();
    roles[UserNotVotedRole] = "userNotVoted";
    return roles;
}

void DapSharedFundsWaitingOperationsProxyModel::setSourceModel(QAbstractItemModel *source)
{
    if (this->sourceModel() == source)
        return;

    if (this->sourceModel())
    {
        disconnect(m_sourceDataConnection);
    }

    QSortFilterProxyModel::setSourceModel(source);

    if (source)
    {
        m_sourceDataConnection = connect(source, &QAbstractItemModel::dataChanged,
                                         this, [this](const QModelIndex &topLeft, const QModelIndex &bottomRight, const QVector<int> &roles)
                                         {
                                             Q_UNUSED(roles)
                                             QModelIndex proxyTopLeft = mapFromSource(topLeft);
                                             QModelIndex proxyBottomRight = mapFromSource(bottomRight);
                                             if (proxyTopLeft.isValid() && proxyBottomRight.isValid())
                                             {
                                                 QVector<int> extraRoles;
                                                 extraRoles.append(UserNotVotedRole);
                                                 emit dataChanged(proxyTopLeft, proxyBottomRight, extraRoles);
                                             } });
    }
}
