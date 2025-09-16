#ifndef DAPMODULEWALLET_H
#define DAPMODULEWALLET_H

#include <QObject>
#include <QDebug>
#include <QMap>
#include <QPair>
#include <QStringList>

#include "../DapTypes/DapCoin.h"
#include "../DapAbstractModule.h"
#include "../DapModulesController.h"
#include "../../Models/DapListWalletsModel.h"
#include "../../Models/DapInfoWalletModel.h"

#include "WalletRestore/wallethashmanager.h"
#include "DataManager/WalletInfo.h"
#include "Helpers/CommandKeys.h"
#include "DataManager/WalletsManager/DapWalletsManagerBase.h"
#include "DataManager/DapDataManager.h"
#include "DapWalletOutdatedChecker.h"

class DapWalletsManagerBase;
class DWalletController;

class DapModuleWallet : public DapAbstractModule
{
    Q_OBJECT
public:
    enum DapErrors{
        DAP_NO_ERROR = 0,
        DAP_RCV_FEE_ERROR = 1,
        DAP_NOT_ENOUGHT_TOKENS,
        DAP_NOT_ENOUGHT_TOKENS_FOR_PAY_FEE,
        DAP_NO_TOKENS,
        DAP_UNKNOWN_ERROR
    };

public:
    explicit DapModuleWallet(DapModulesController *parent);
    ~DapModuleWallet();

    Q_PROPERTY(QString currentNetworkName   READ getCurrentNetworkName  WRITE setCurrentNetworkName     NOTIFY currentNetworkChanged)
    Q_PROPERTY(int     currentWalletIndex   READ getCurrentIndex        NOTIFY currentWalletChanged)
    Q_PROPERTY(QString currentWalletName    READ getCurrentWalletName   NOTIFY currentWalletChanged)

    Q_INVOKABLE void createWallet(const QStringList &args);
    Q_INVOKABLE void removeWallet(QStringList args);
    Q_INVOKABLE void createPassword(QStringList args);
    Q_INVOKABLE virtual void setCurrentWallet(int index);
    Q_INVOKABLE virtual void setCurrentWallet(const QString& walletName);
    Q_INVOKABLE int getCurrentIndex() const;
    Q_INVOKABLE QString getCurrentWalletName() const;
    Q_INVOKABLE QString getWalletStatus(const QString &walletName) const;
    Q_INVOKABLE QString getCurrentNetworkName() const;
    Q_INVOKABLE void setCurrentNetworkName(const QString& name);
    Q_INVOKABLE QVariantMap getFee(QString net);
    Q_INVOKABLE QVariantMap getAvailableBalance(QVariantMap);
    Q_INVOKABLE QVariant calculatePrecentAmount(QVariantMap);
    Q_INVOKABLE QVariantMap approveTx(QVariantMap);
    Q_INVOKABLE void sendTx(QVariantMap);
    Q_INVOKABLE void setWalletTokenModel(const QString& network);
    Q_INVOKABLE QString getTokenBalance(const QString &network, const QString& tokenName, const QString& walletName = "") const;
    Q_INVOKABLE QString getAddressWallet(const QString &network, const QString& walletName = "") const;
    Q_INVOKABLE QString getCurrentAddressWallet() const;

    Q_INVOKABLE void updateWalletList();
    Q_INVOKABLE void updateWalletInfo();
    Q_INVOKABLE void activateOrDeactivateWallet(const QString& walletName,
                                                const QString& target, const QString& pass = "", const QString& ttl = "");
    Q_INVOKABLE bool isConteinListWallets(const QString& walletName);

    // Wallet export/import methods - now use controller
    Q_INVOKABLE QVariantMap exportWallet(const QString &walletName, const QString &exportPath);
    Q_INVOKABLE QVariantMap importWallet(const QString &importPath);
    Q_INVOKABLE void updateFee(const QString &network);

    // Public access to wallet manager for controller
    DapWalletsManager* getWalletManager() const;

private:
    const QMap<QString, CommonWallet::WalletInfo>& getWalletsInfo() const;

protected:
    QString getSavedWallet();
    int getIndexWallet(const QString& walletName) const;
    QString getSavedNetwork();

signals:
    void sigWalletInfo(const QVariant& result);
    void sigWalletsInfo(const QVariant& result);
    void sigTxCreate(const QVariant& result);
    void sigWalletCreate(const QVariant& result);
    void sigWalletRemove(const QVariant& result);
    void sigFeeUpdated();

    void walletsModelChanged(QString walletName);
    void listWalletChanged();
    void listWalletFirstChenged();
    void currentWalletChanged();
    void currentNetworkChanged();

    void tokenModelChanged();

    void passwordCreated(const QString& message);
    void duplicateWalletsAppeared(const QVariantList& wallets);

    void rcvActivateOrDeactivateReply(const QVariant& rcvData);
    
    void walletOperationSuccess(const QString& message);
    void walletOperationError(const QString& error);

    // Outdated wallets signals
    void showOutdatedWalletsPopup(const QString& title, const QString& message, const QVariantList& wallets);

protected slots:
    virtual void rcvCreateTx(const QVariant &rcvData);
    void rcvCreateWallet(const QVariant &rcvData);
    void rcvRemoveWallet(const QVariant &rcvData);
private slots:
    void slotUpdateData() override;
    void slotFeeUpdated();

    void createTx(const QVariantMap &args);

    void requestWalletTokenInfo(QStringList args);

    void walletListChangedSlot();
    void walletInfoChangedSlot(const QString &walletName, const QString &networkName);
    void currentWalletChangedSlot();
    void saveWalletConfig(const QString &walletName);
    void updateWalletModels(const QString &walletName, const QString &networkName);
    void updateAllWalletsInfoSlot();

    //new slot
    void rcvDefatultTxReply(const QVariant &rcvData);
    void rcvPasswordCreated(const QVariant &rcvData);

    void checkCurrentNetwork();

    void rcvActivateOrDeActivateNode(const QVariant &rcvData);
    
    // Outdated wallets slot
    void onShowOutdatedWalletsPopupRequested(const QString& title, const QString& message, const QVariantList& wallets);

private:
    const QStringList& getNetworkList() const;
    const QPair<int,QString>& getCurrentWallet() const;
    void setCurrentWallet(const QPair<int,QString>& wallet);

protected:
    DapTokensWalletModel* m_tokenModel = nullptr;
    QByteArray m_walletListTest;

    DapListWalletsModel* m_walletModel = nullptr;
    DapInfoWalletModel* m_infoWallet = nullptr;
    QByteArray m_walletInfoTest;
    QByteArray m_walletsInfoTest;

private:
    WalletHashManager *m_walletHashManager;
    DWalletController *m_walletController;
    DapWalletOutdatedChecker *m_outdatedChecker = nullptr;
    bool m_isFirstUpdate = false;
    bool m_isSendDoubleWallets = false;
    QString m_currentNetworkName = "";

    const QMap<QString, QString> m_nativeTokens = {{"Backbone", QString("CELL")}
                                                  ,{"KelVPN",   QString("KEL")}
                                                  ,{"raiden",   QString("tCELL")}
                                                  ,{"riemann",  QString("tKEL")}
                                                  ,{"mileena",  QString("tMIL")}
                                                  ,{"subzero",  QString("tCELL")}};
};

#endif // DAPMODULEWALLET_H
