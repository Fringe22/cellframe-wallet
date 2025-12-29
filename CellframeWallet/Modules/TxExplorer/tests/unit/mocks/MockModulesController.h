#pragma once

#include <QObject>
#include <QString>
#include <QVariant>
#include <QHash>
#include <functional>

/**
 * @brief Mock class for DapModulesController testing
 * 
 * Provides isolated testing of TxExplorer module without 
 * actual UI framework dependencies.
 */
class MockModulesController : public QObject
{
    Q_OBJECT

public:
    explicit MockModulesController(QObject* parent = nullptr)
        : QObject(parent)
    {
        reset();
    }

    // ==================== Simulated Properties ====================

    bool isNodeWorking() const { return m_isNodeWorking; }
    void setIsNodeWorking(bool working)
    {
        if(m_isNodeWorking != working)
        {
            m_isNodeWorking = working;
            emit nodeWorkingChanged();
        }
    }

    bool initDoneEmitted() const { return m_initDoneEmitted; }

    // ==================== Signal Simulation ====================

    void emitInitDone()
    {
        m_initDoneEmitted = true;
        emit initDone();
    }

    void emitNodeWorkingChanged()
    {
        emit nodeWorkingChanged();
    }

    void emitSigNodeModeChanged()
    {
        emit sigNodeModeChagned();
    }

    // ==================== Reset ====================

    void reset()
    {
        m_isNodeWorking = true;
        m_initDoneEmitted = false;
    }

signals:
    void initDone();
    void nodeWorkingChanged();
    void sigNodeModeChagned();

private:
    bool m_isNodeWorking = true;
    bool m_initDoneEmitted = false;
};


/**
 * @brief Mock class for wallet manager operations
 */
class MockWalletManager : public QObject
{
    Q_OBJECT

public:
    struct NetworkInfo
    {
        QString address;
        QString balance;
        QString status;
    };

    struct WalletInfo
    {
        QString name;
        QString status;
        QHash<QString, NetworkInfo> walletInfo;
    };

    explicit MockWalletManager(QObject* parent = nullptr)
        : QObject(parent)
    {
        reset();
    }

    // ==================== Wallet Operations ====================

    QPair<QString, QString> getCurrentWallet() const
    {
        return {m_currentWalletPath, m_currentWalletName};
    }

    void setCurrentWallet(const QString& path, const QString& name)
    {
        m_currentWalletPath = path;
        m_currentWalletName = name;
        emit currentWalletChanged();
    }

    WalletInfo getWalletInfo(const QString& walletName) const
    {
        return m_wallets.value(walletName);
    }

    WalletInfo getCurrentWalletInfo() const
    {
        return m_wallets.value(m_currentWalletName);
    }

    QHash<QString, WalletInfo> getWalletsInfo() const
    {
        return m_wallets;
    }

    QString getWalletNameByAddr(const QString& addr) const
    {
        for(auto it = m_wallets.constBegin(); it != m_wallets.constEnd(); ++it)
        {
            for(auto netIt = it.value().walletInfo.constBegin();
                netIt != it.value().walletInfo.constEnd(); ++netIt)
            {
                if(netIt.value().address == addr)
                {
                    return it.key();
                }
            }
        }
        return QString();
    }

    // ==================== Test Data Setup ====================

    void addWallet(const QString& name, const WalletInfo& info)
    {
        m_wallets[name] = info;
    }

    void setCurrentNetwork(const QString& network)
    {
        if(m_currentNetwork != network)
        {
            m_currentNetwork = network;
            emit currentNetworkChanged();
        }
    }

    QString getCurrentNetwork() const
    {
        return m_currentNetwork;
    }

    // ==================== Signal Simulation ====================

    void emitCurrentWalletChanged()
    {
        emit currentWalletChanged();
    }

    void emitCurrentNetworkChanged()
    {
        emit currentNetworkChanged();
    }

    void emitWalletInfoChanged(const QString& walletName, const QString& networkName)
    {
        emit walletInfoChanged(walletName, networkName);
    }

    void emitWalletStatusChanged(const QString& walletName)
    {
        emit walletStatusChanged(walletName);
    }

    // ==================== Reset ====================

    void reset()
    {
        m_wallets.clear();
        m_currentWalletPath.clear();
        m_currentWalletName.clear();
        m_currentNetwork.clear();
    }

    // ==================== Test Helper ====================

    static WalletInfo createTestWallet(const QString& name,
                                        const QStringList& networks,
                                        const QString& status = "active")
    {
        WalletInfo info;
        info.name = name;
        info.status = status;

        for(const QString& network : networks)
        {
            NetworkInfo netInfo;
            netInfo.address = QString("Rj7J7MiX_%1_%2").arg(name).arg(network);
            netInfo.balance = "100.0";
            netInfo.status = "ok";
            info.walletInfo[network] = netInfo;
        }

        return info;
    }

signals:
    void currentWalletChanged();
    void currentNetworkChanged();
    void walletInfoChanged(const QString& walletName, const QString& networkName);
    void walletStatusChanged(const QString& walletName);

private:
    QHash<QString, WalletInfo> m_wallets;
    QString m_currentWalletPath;
    QString m_currentWalletName;
    QString m_currentNetwork;
};


/**
 * @brief Mock class for data manager operations
 */
class MockDataManager : public QObject
{
    Q_OBJECT

public:
    explicit MockDataManager(QObject* parent = nullptr)
        : QObject(parent)
        , m_walletManager(new MockWalletManager(this))
    {
    }

    MockWalletManager* getWalletManager() const
    {
        return m_walletManager;
    }

    QPair<QString, QString> getCurrentWallet() const
    {
        return m_walletManager->getCurrentWallet();
    }

    QString getCurrentNetwork() const
    {
        return m_walletManager->getCurrentNetwork();
    }

private:
    MockWalletManager* m_walletManager;
};


/**
 * @brief Mock class for network manager operations
 */
class MockNetworkManager : public QObject
{
    Q_OBJECT

public:
    explicit MockNetworkManager(QObject* parent = nullptr)
        : QObject(parent)
    {
    }

    void emitDeleteNetworksSignal(const QStringList& networks)
    {
        emit deleteNetworksSignal(networks);
    }

signals:
    void deleteNetworksSignal(const QStringList& networks);
};

