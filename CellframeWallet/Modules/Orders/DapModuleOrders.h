#ifndef DAPMODULEORDERS_H
#define DAPMODULEORDERS_H

#include <QObject>
#include <QDebug>
#include <QQmlContext>

#include "../DapAbstractModule.h"
#include "../DapModulesController.h"
#include "Models/DapOrdersModel.h"
#include "Models/OrdersProxyModel.h"

class DapModuleOrders : public DapAbstractModule
{
    Q_OBJECT
public:
    explicit DapModuleOrders(DapModulesController *parent);
    ~DapModuleOrders();

    Q_INVOKABLE void getOrdersList();

    Q_PROPERTY(int currentTab READ currentTab WRITE setCurrentTab)
    Q_PROPERTY(qreal currentScrollPosition READ currentScrollPosition WRITE setCurrentScrollPosition NOTIFY currentScrollPositionChanged)

    Q_PROPERTY(QString pkeyFilter READ getPkeyFilterText WRITE setPkeyFilterText NOTIFY pkeyFilterChanged)
    Q_INVOKABLE QString getPkeyFilterText() const { return m_pkeyFilter; }

    Q_PROPERTY(QString nodeAddrFilter READ getNodeAddrFilterText WRITE setNodeAddrFilterText NOTIFY nodeAddrFilterChanged)
    Q_INVOKABLE QString getNodeAddrFilterText() const { return m_pkeyFilter; }

    int currentTab() const
    {
        return m_currentTab;
    }

    qreal currentScrollPosition() const
    {
        return m_currentScrollPosition;
    }

    void setStatusProcessing(bool status) override;
public slots:
    void setCurrentTab(int tabIndex);
    void setCurrentScrollPosition(qreal scrollPosition);
    void setPkeyFilterText(const QString &pkey);
    void setNodeAddrFilterText(const QString &nodeAddr);

private:
    QHash<QString, int> m_hashToIndexMap; // hash -> model index mapping for O(1) lookup

    // Lightweight content hashes for each tab to detect changes
    uint m_lastVpnContentHash = 0;
    uint m_lastDexContentHash = 0;
    uint m_lastStakeContentHash = 0;

    // Flag to force UI update on first load
    bool m_isFirstLoad = true;

    // Track last active tab to force UI update on tab change
    int m_lastActiveTab = -1;

    enum tabs
    {
        VPN = 0,
        DEX = 1,
        Stake = 2
    };
    int m_currentTab{VPN};
    qreal m_currentScrollPosition{0.0};

    QTimer *m_timerUpdateOrders;

    QPair<bool, bool> s_statusModel{false, false};

    QQmlContext *context;

    OrdersProxyModel m_ordersProxyModel;
    DapOrdersModel m_ordersModel;
    QByteArray buffDexOrders;
    QByteArray buffVPNOrders;

protected:
    QString m_pkeyFilter = "";
    QString m_nodeAddrFilter = "";

public:
    void initConnect();
    Q_INVOKABLE void createStakeOrder(const QString &net, const QString &fee, const QString &certName);
    Q_INVOKABLE void createVPNOrder(QStringList args);

private:
    void modelProcessing(const QVariant &rcvData, bool dexFlag);
    void updateOrdersModel();
    bool containsHash(const QString &hash);
    void addHashWithIndex(const QString &hash, int index);
    void clearHashes();
    int getIndexByHash(const QString &hash);
    void updateOrAddItem(const DapOrdersModel::Item &item);
    bool hasTabDataChanged(const QList<DapOrdersModel::Item> &newItems);
    uint calculateContentHash(const QList<DapOrdersModel::Item> &items);

signals:
    void sigCreateVPNOrder(const QVariant &result);
    void sigCreateStakeOrder(const QVariant &result);
    void pkeyFilterChanged(const QString &pkey);
    void nodeAddrFilterChanged(const QString &nodeAddr);
    void currentScrollPositionChanged(qreal scrollPosition);

private slots:
    void slotUpdateOrders();

    void rcvOrdersList(const QVariant &rcvData);
    void rcvXchangeOrderList(const QVariant &rcvData);

    void rcvCreateVPNOrder(const QVariant &rcvData);
    void rcvCreateStakeOrder(const QVariant &rcvData);
};

#endif // DAPMODULEORDERS_H
