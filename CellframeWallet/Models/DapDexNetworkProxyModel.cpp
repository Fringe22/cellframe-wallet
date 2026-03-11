#include "DapDexNetworkProxyModel.h"
#include "DapNetworkModel.h"

// Default networks to hide from DEX
// Add network names here that should not appear in DEX network selector
const QStringList DapDexNetworkProxyModel::DEFAULT_HIDDEN_NETWORKS =
{
    "KelVPN",
};

DapDexNetworkProxyModel::DapDexNetworkProxyModel(QObject *parent)
    : QSortFilterProxyModel(parent)
{
    // Initialize with default hidden networks
    for (const QString &net : DEFAULT_HIDDEN_NETWORKS)
    {
        m_hiddenNetworks.insert(net.toLower());
    }

    // Enable dynamic sorting/filtering
    setDynamicSortFilter(true);

    // Connect to notify count changes
    connect(this, &QAbstractItemModel::rowsInserted, this, &DapDexNetworkProxyModel::countChanged);
    connect(this, &QAbstractItemModel::rowsRemoved, this, &DapDexNetworkProxyModel::countChanged);
    connect(this, &QAbstractItemModel::modelReset, this, &DapDexNetworkProxyModel::countChanged);
}

QStringList DapDexNetworkProxyModel::hiddenNetworks() const
{
    return QStringList(m_hiddenNetworks.begin(), m_hiddenNetworks.end());
}

void DapDexNetworkProxyModel::setHiddenNetworks(const QStringList &networks)
{
    m_hiddenNetworks.clear();
    for (const QString &net : networks)
    {
        m_hiddenNetworks.insert(net.toLower());
    }
    invalidateFilter();
    emit hiddenNetworksChanged();
}

QVariant DapDexNetworkProxyModel::get(int row) const
{
    if (row < 0 || row >= rowCount())
    {
        return QVariant();
    }

    // Map proxy row to source row and get data from source model
    QModelIndex proxyIndex = index(row, 0);
    QModelIndex sourceIndex = mapToSource(proxyIndex);

    DapNetworkModel *netModel = qobject_cast<DapNetworkModel*>(sourceModel());
    if (netModel)
    {
        return netModel->get(sourceIndex.row());
    }

    return QVariant();
}

int DapDexNetworkProxyModel::findNetworkIndex(const QString &networkName) const
{
    for (int i = 0; i < rowCount(); ++i)
    {
        QModelIndex proxyIndex = index(i, 0);
        QString name = data(proxyIndex, static_cast<int>(DapNetworkModel::FieldId::networkName)).toString();
        if (name == networkName)
        {
            return i;
        }
    }
    return -1;
}

bool DapDexNetworkProxyModel::filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const
{
    Q_UNUSED(sourceParent)

    if (m_hiddenNetworks.isEmpty())
    {
        return true;
    }

    QModelIndex idx = sourceModel()->index(sourceRow, 0, sourceParent);
    QString networkName = sourceModel()->data(idx, static_cast<int>(DapNetworkModel::FieldId::networkName)).toString();

    // Check if network is in hidden list (case-insensitive)
    return !m_hiddenNetworks.contains(networkName.toLower());
}

