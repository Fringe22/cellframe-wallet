#ifndef DAPCERTIFICATESPROXYMODEL_H
#define DAPCERTIFICATESPROXYMODEL_H

#include <QSortFilterProxyModel>
#include <QObject>
#include <QString>

/**
 * @brief Proxy model for filtering certificates by privacy, ownership and name
 * 
 * Provides 9 filter types:
 * - "all" - all certificates
 * - "w_cert" - all wallet certificates  
 * - "n_cert" - all node certificates
 * - "pub_w_cert" - public wallet certificates
 * - "priv_w_cert" - private wallet certificates
 * - "pub_n_cert" - public node certificates
 * - "priv_n_cert" - private node certificates
 * - "all_public" - all public certificates (wallet + node)
 * - "all_private" - all private certificates (wallet + node)
 * 
 * Additionally supports name filtering by completeBaseName (case insensitive).
 * Both type and name filters must match for item to be shown.
 * 
 * Use setFilters(type, name) to set both filters efficiently in one call.
 */
class DapCertificatesProxyModel : public QSortFilterProxyModel
{
    Q_OBJECT
    
    Q_PROPERTY(QString filterType READ getFilterType WRITE setFilterType NOTIFY filterTypeChanged)
    Q_PROPERTY(QString nameFilter READ getNameFilter WRITE setNameFilter NOTIFY nameFilterChanged)
    Q_PROPERTY(int count READ getCount NOTIFY countChanged)

public:
    explicit DapCertificatesProxyModel(QObject *parent = nullptr);
    ~DapCertificatesProxyModel() = default;

    Q_INVOKABLE QString getFilterType() const { return m_filterType; }
    Q_INVOKABLE void setFilterType(const QString& filterType);
    
    Q_INVOKABLE QString getNameFilter() const { return m_nameFilter; }
    Q_INVOKABLE void setNameFilter(const QString& nameFilter);
    
    Q_INVOKABLE void setFilters(const QString& filterType, const QString& nameFilter);
    
    Q_INVOKABLE int getCount() const {return rowCount(); }
    
    Q_INVOKABLE QVariantMap get(int index) const;
    Q_INVOKABLE QVariantMap getObject(int index) const;
    
    Q_INVOKABLE QVariantMap getObjectByFilePath(const QString& filePath) const;

signals:
    void filterTypeChanged(const QString& filterType);
    void nameFilterChanged(const QString& nameFilter);
    void sizeChanged();
    void countChanged();

protected:
    bool filterAcceptsRow(int source_row, const QModelIndex &source_parent) const override;

private:
    QString m_filterType = "all";
    QString m_nameFilter = "";
    
    bool matchesFilter(const QString& privacy, const QString& ownership, const QString& completeBaseName) const;
    
    static const QString FILTER_ALL;
    static const QString FILTER_WALLET_ALL;
    static const QString FILTER_NODE_ALL;
    static const QString FILTER_WALLET_PUBLIC;
    static const QString FILTER_WALLET_PRIVATE;
    static const QString FILTER_NODE_PUBLIC;
    static const QString FILTER_NODE_PRIVATE;
    static const QString FILTER_ALL_PUBLIC;
    static const QString FILTER_ALL_PRIVATE;
};

#endif // DAPCERTIFICATESPROXYMODEL_H 