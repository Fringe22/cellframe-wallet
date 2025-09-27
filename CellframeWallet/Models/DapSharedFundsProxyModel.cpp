#include "DapSharedFundsProxyModel.h"
#include "DapSharedFundsModel.h"

DapSharedFundsProxyModel::DapSharedFundsProxyModel(QObject *parent)
    : QSortFilterProxyModel{parent}
{
    // Track structural changes to update count
    connect(this, &QAbstractItemModel::rowsInserted, this, [this](const QModelIndex &, int, int)
            { emit countChanged(rowCount()); });
    connect(this, &QAbstractItemModel::rowsRemoved, this, [this](const QModelIndex &, int, int)
            { emit countChanged(rowCount()); });
    connect(this, &QAbstractItemModel::modelReset, this, [this]()
            { emit countChanged(rowCount()); });
    connect(this, &QAbstractItemModel::layoutChanged, this, [this]()
            { emit countChanged(rowCount()); });

    // Sorting settings
    setSortRole(int(DapSharedFundsModel::FieldId::network));
    setDynamicSortFilter(true);
    sort(0, Qt::AscendingOrder);

    // Keep sorting active and update count when source model changes
    connect(this, &QSortFilterProxyModel::sourceModelChanged, this, [this]()
            {
        sort(0, sortOrder());
        emit countChanged(rowCount()); });
}

void DapSharedFundsProxyModel::setWalletFilter(const QString &walletName)
{
    if (m_walletFilter != walletName)
    {
        m_walletFilter = walletName;
        invalidateFilter();
        emit countChanged(rowCount());
    }
}

void DapSharedFundsProxyModel::setNetworkFilter(const QString &networkName)
{
    if (m_networkFilter != networkName)
    {
        m_networkFilter = networkName;
        invalidateFilter();
        emit countChanged(rowCount());
    }
}

void DapSharedFundsProxyModel::clearWalletFilter()
{
    if (!m_walletFilter.isEmpty())
    {
        m_walletFilter.clear();
        invalidateFilter();
        emit countChanged(rowCount());
    }
}

void DapSharedFundsProxyModel::clearNetworkFilter()
{
    if (!m_networkFilter.isEmpty())
    {
        m_networkFilter.clear();
        invalidateFilter();
        emit countChanged(rowCount());
    }
}

QString DapSharedFundsProxyModel::getCurrentWalletFilter() const
{
    return m_walletFilter;
}

QString DapSharedFundsProxyModel::getCurrentNetworkFilter() const
{
    return m_networkFilter;
}

bool DapSharedFundsProxyModel::filterAcceptsRow(int source_row, const QModelIndex &source_parent) const
{
    Q_UNUSED(source_parent)

    if (m_walletFilter.isEmpty() && m_networkFilter.isEmpty())
        return true;

    const DapSharedFundsModel *model = static_cast<const DapSharedFundsModel *>(sourceModel());
    if (!model)
        return true;

    const auto item = model->getItem(source_row);

    if(m_networkFilter.isEmpty() && !m_walletFilter.isEmpty())
        return (item.haveFunds && item.walletName == m_walletFilter);
    else if(m_walletFilter.isEmpty() && !m_networkFilter.isEmpty())
        return (item.haveFunds && item.network == m_networkFilter);
    else
        return (item.haveFunds && item.walletName == m_walletFilter && m_networkFilter == item.network);
}

bool DapSharedFundsProxyModel::lessThan(const QModelIndex &left, const QModelIndex &right) const
{
    const auto *model = qobject_cast<const DapSharedFundsModel *>(sourceModel());
    if (!model)
        return QSortFilterProxyModel::lessThan(left, right);

    const auto l = model->getItem(left.row());
    const auto r = model->getItem(right.row());

    if (l.network != r.network)
        return l.network < r.network;

    if (l.tag != r.tag)
        return l.tag < r.tag;

    return l.txHash < r.txHash;
}
