#pragma once

#include <QAbstractTableModel>
#include "DapInfoWalletModel.h"
#include <QJsonDocument>
#include "DataManager/WalletInfo.h"

class DapListWalletsModel;

class ItemListWalletBridge : public QObject
{
    Q_OBJECT

    friend class DapListWalletsModel;

protected:
    struct Data;

    Q_PROPERTY (QString walletName         READ walletName        NOTIFY walletNameChanged)
    Q_PROPERTY (QString signature          READ signature         NOTIFY signatureChanged)
    Q_PROPERTY (QString statusProtected    READ statusProtected   NOTIFY statusProtectedChanged)
    Q_PROPERTY (QString publicKeyHash      READ publicKeyHash     NOTIFY publicKeyHashChanged)
    Q_PROPERTY (bool isLoad                READ isLoad            NOTIFY isLoadChanged)
    Q_PROPERTY (bool isMigrate             READ isMigrate         NOTIFY isMigrateChanged)
    Q_PROPERTY (bool isNodeWallet          READ isNodeWallet      NOTIFY isNodeWalletChanged)
    Q_PROPERTY (bool isSignatureOutdated  READ isSignatureOutdated NOTIFY isSignatureOutdatedChanged)

protected:
    Data *d;

protected:
    ItemListWalletBridge(Data *a_data);

public:
    ItemListWalletBridge(QObject *a_parent = nullptr);
    ItemListWalletBridge(const ItemListWalletBridge &a_src);
    ItemListWalletBridge(ItemListWalletBridge &&a_src);
    ~ItemListWalletBridge();

public:
    Q_INVOKABLE QString walletName() const;
    Q_INVOKABLE QString signature() const;

    Q_INVOKABLE QString statusProtected() const;
    Q_INVOKABLE QString publicKeyHash() const;
    Q_INVOKABLE bool isSignatureOutdated() const;

    Q_INVOKABLE bool isLoad() const;
    Q_INVOKABLE bool isMigrate() const;
    Q_INVOKABLE bool isNodeWallet() const;

signals:
    void walletNameChanged();
    void signatureChanged();
    void statusProtectedChanged();
    void publicKeyHashChanged();
    void isLoadChanged();
    void isMigrateChanged();
    void isNodeWalletChanged();
    void isSignatureOutdatedChanged();

public:
    ItemListWalletBridge &operator=(const ItemListWalletBridge &a_src);
    ItemListWalletBridge &operator=(ItemListWalletBridge &&a_src);
};
Q_DECLARE_METATYPE(ItemListWalletBridge);

class DapListWalletsModel : public QAbstractTableModel
{
    Q_OBJECT

public:
    enum class FieldId
    {
        invalid = -1,
        walletName = Qt::DisplayRole,
        signature,
        isLoad     = Qt::UserRole,
        isMigrate,
        isNodeWallet,
        statusProtected,
        publicKeyHash,
        isSignatureOutdated
    };
    Q_ENUM(FieldId)

    struct Item
    {
        QString walletName = QString();
        QString signature = QString();
        QString statusProtected = QString();
        QString publicKeyHash = QString();
        bool isLoad = false;
        bool isMigrate = false;
        bool isNodeWallet = false;
        bool isSignatureOutdated = false;
    };

    using itemListType = QList<DapListWalletsModel::Item>;

    Q_PROPERTY(int count READ size NOTIFY sizeChanged)
    Q_PROPERTY(int revision READ revision NOTIFY revisionChanged)

    typedef QList<DapListWalletsModel::Item>::Iterator Iterator;
    typedef QList<DapListWalletsModel::Item>::ConstIterator ConstIterator;

public:
    explicit DapListWalletsModel(QObject *a_parent = nullptr);
    explicit DapListWalletsModel(const DapListWalletsModel &a_src);
    explicit DapListWalletsModel(DapListWalletsModel &&a_src);
    ~DapListWalletsModel();

    Q_INVOKABLE int size() const { return m_items.size(); }
    Q_INVOKABLE QVariant get(int a_index);
    Q_INVOKABLE const QVariant get(int a_index) const;
    // Find item by role name and value. Returns index or -1 if not found.
    Q_INVOKABLE int indexOf(const QString &a_roleName, const QVariant &a_value) const;
    // Return bridged item by role/value or invalid QVariant if not found.
    Q_INVOKABLE QVariant getBy(const QString &a_roleName, const QVariant &a_value) const;

    int revision() const;

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    int columnCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    void updateWallets(const QMap<QString, CommonWallet::WalletInfo> &wallets);
    void updateWallet(const CommonWallet::WalletInfo& wallet);
    void clear();

private:
    DapListWalletsModel::Item &_get(int a_index);
    const DapListWalletsModel::Item &_get(int a_index) const;
signals:
    void createModel();

    void sizeChanged();
    void sigSizeChanged(int a_newSize);
    void revisionChanged();

protected:
    itemListType m_items;
    int m_revision = 0;

private:
    void bumpRevision();
};
