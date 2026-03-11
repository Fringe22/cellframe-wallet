#ifndef DAPDEXNETWORKPROXYMODEL_H
#define DAPDEXNETWORKPROXYMODEL_H

#include <QSortFilterProxyModel>
#include <QSet>

/**
 * @brief Proxy model that filters out hidden networks for DEX
 * 
 * This model wraps networkModel and excludes networks that should not
 * be available in the DEX interface (e.g., test networks, deprecated networks).
 */
class DapDexNetworkProxyModel : public QSortFilterProxyModel
{
    Q_OBJECT

    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)
    Q_PROPERTY(QStringList hiddenNetworks READ hiddenNetworks WRITE setHiddenNetworks NOTIFY hiddenNetworksChanged)

public:
    explicit DapDexNetworkProxyModel(QObject *parent = nullptr);

    // Property accessors
    QStringList hiddenNetworks() const;
    void setHiddenNetworks(const QStringList &networks);

    // QML-callable methods
    Q_INVOKABLE QVariant get(int row) const;
    Q_INVOKABLE int findNetworkIndex(const QString &networkName) const;

signals:
    void countChanged();
    void hiddenNetworksChanged();

protected:
    bool filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const override;

private:
    QSet<QString> m_hiddenNetworks;

    // Default hidden networks for DEX
    static const QStringList DEFAULT_HIDDEN_NETWORKS;
};

#endif // DAPDEXNETWORKPROXYMODEL_H

