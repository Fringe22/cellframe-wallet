#pragma once

#include <QSortFilterProxyModel>
#include <QObject>
#include <QString>

class DapSharedFundsProxyModel : public QSortFilterProxyModel
{
    Q_OBJECT

    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)

public:
    explicit DapSharedFundsProxyModel(QObject *parent = nullptr);

    Q_INVOKABLE void setWalletFilter(const QString &walletName);
    Q_INVOKABLE void clearWalletFilter();
    Q_INVOKABLE QString getCurrentWalletFilter() const;

signals:
    void countChanged(int count);

protected:
    bool filterAcceptsRow(int source_row, const QModelIndex &source_parent) const override;
    bool lessThan(const QModelIndex &source_left, const QModelIndex &source_right) const override;

private:
    QString m_walletFilter;
};
