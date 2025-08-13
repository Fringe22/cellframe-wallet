#ifndef DAPCERTIFICATESPROXYMODEL_H
#define DAPCERTIFICATESPROXYMODEL_H

#include <QSortFilterProxyModel>
#include <QObject>
#include <QString>

/**
 * @brief Proxy model for filtering certificates by privacy and ownership
 * 
 * Provides 7 filter types:
 * - "all" - all certificates
 * - "w_cert" - all wallet certificates  
 * - "n_cert" - all node certificates
 * - "pub_w_cert" - public wallet certificates
 * - "priv_w_cert" - private wallet certificates
 * - "pub_n_cert" - public node certificates
 * - "priv_n_cert" - private node certificates
 */
class DapCertificatesProxyModel : public QSortFilterProxyModel
{
    Q_OBJECT
    
    Q_PROPERTY(QString filterType READ getFilterType WRITE setFilterType NOTIFY filterTypeChanged)

public:
    explicit DapCertificatesProxyModel(QObject *parent = nullptr);
    ~DapCertificatesProxyModel() = default;

    Q_INVOKABLE QString getFilterType() const { return m_filterType; }
    Q_INVOKABLE void setFilterType(const QString& filterType);
    
    Q_INVOKABLE QVariantMap getObject(int index) const;
    
    Q_INVOKABLE QVariantMap getObjectByFilePath(const QString& filePath) const;

signals:
    void filterTypeChanged(const QString& filterType);
    void sizeChanged();

protected:
    bool filterAcceptsRow(int source_row, const QModelIndex &source_parent) const override;

private:
    QString m_filterType = "all";
    
    bool matchesFilter(const QString& privacy, const QString& ownership) const;
    
    static const QString FILTER_ALL;
    static const QString FILTER_WALLET_ALL;
    static const QString FILTER_NODE_ALL;
    static const QString FILTER_WALLET_PUBLIC;
    static const QString FILTER_WALLET_PRIVATE;
    static const QString FILTER_NODE_PUBLIC;
    static const QString FILTER_NODE_PRIVATE;
};

#endif // DAPCERTIFICATESPROXYMODEL_H 