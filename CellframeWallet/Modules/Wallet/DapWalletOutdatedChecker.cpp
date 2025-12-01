#include "DapWalletOutdatedChecker.h"
#include "DapModuleWallet.h"
#include "../DapModulesController.h"
#include <QDebug>
#include <QTimer>
#include <QDateTime>
#include <QApplication>
#include "dap_sign.h"

DapWalletOutdatedChecker::DapWalletOutdatedChecker(DapModulesController *parent)
    : QObject(parent)
    , m_controller(parent)
{
    auto *walletsManager = getWalletManager();
    connect(walletsManager, &DapWalletsManager::walletListChanged, this, &DapWalletOutdatedChecker::walletsUpdatedSlot);
}

DapWalletOutdatedChecker::~DapWalletOutdatedChecker()
{
}

DapWalletsManager *DapWalletOutdatedChecker::getWalletManager() const
{
    Q_ASSERT_X(m_controller, "DapWalletOutdatedChecker", "Controller not found");
    auto* service = m_controller->getServiceController();
    Q_ASSERT_X(service, "DapWalletOutdatedChecker", "Service not found");
    Q_ASSERT_X(service, "DapWalletOutdatedChecker", "ModuleController not found");
    Q_ASSERT_X(service->getDataManager(), "DapWalletOutdatedChecker", "ManagerController not found");
    Q_ASSERT_X(service->getDataManager()->getWalletManager(), "DapWalletOutdatedChecker", "WalletManager not found");
    return service->getDataManager()->getWalletManager();
}

void DapWalletOutdatedChecker::walletsUpdatedSlot()
{
    qDebug() << "[DapWalletOutdatedChecker] Wallets updated, starting check";
    checkWalletSignatures();
}

void DapWalletOutdatedChecker::resetPopupShownFlag()
{
    qDebug() << "[DapWalletOutdatedChecker] Resetting popup shown flag";
    m_hasShownPopup = false;
    m_isWindowClosed = false;
}

void DapWalletOutdatedChecker::reshowPopupIfNeeded()
{
    qDebug() << "[DapWalletOutdatedChecker] Checking if popup should be reshown";

    if(!m_outdatedWallets.isEmpty() && !m_isWindowClosed)
    {
        showPopup();
    }
}

void DapWalletOutdatedChecker::reshowPopup()
{
    qDebug() << "[DapWalletOutdatedChecker] Show popup";

    if(!m_outdatedWallets.isEmpty())
    {
        showPopup();
    }
}

void DapWalletOutdatedChecker::windowClosed()
{
    m_isWindowClosed = true;
}

void DapWalletOutdatedChecker::showPopup()
{
    QString title = tr("Wallets with outdated signatures");
    QString message = tr("Our service is performing a security upgrade. Your current wallet uses an outdated signature type. Please, to avoid issues, create a new wallet and transfer your funds.");
    emit showPopupRequested(title, message, m_outdatedWallets);
    qDebug() << "[DapWalletOutdatedChecker] Reshowing popup with" << m_outdatedWallets.size() << "wallets";
}

void DapWalletOutdatedChecker::checkWallets()
{
    qDebug() << "[DapWalletOutdatedChecker] Starting wallet outdated check";
    checkWalletSignatures();
}

void DapWalletOutdatedChecker::checkWalletSignatures()
{   
    auto *walletsManager = getWalletManager();
    if(!walletsManager)
    {
        return;
    }

    const auto &walletsInfo = walletsManager->getWalletsInfo();
    QVariantList outdatedWallets;

    for(auto it = walletsInfo.begin(); it != walletsInfo.end(); ++it)
    {
        const QString &walletName = it.key();
        const auto &walletInfo = it.value();

        if(!walletInfo.isSignDeprecated)
        {
            continue;
        }
        QVariantMap walletData;
        walletData["name"] = walletName;
        walletData["isMigrate"] = walletInfo.isMigrate;
        walletData["isNodeWallet"] = walletInfo.isNodeWallet;
        walletData["statusProtected"] = walletInfo.status;
        walletData["signature"] = walletInfo.walletSign;
        walletData["isOutdated"] = walletInfo.isSignDeprecated;

        outdatedWallets.append(walletData);
    }

    if(m_outdatedWallets != outdatedWallets)
    {
        m_outdatedWallets = outdatedWallets;
        qDebug() << "[DapWalletOutdatedChecker] Outdated wallets list updated, count:" << outdatedWallets.size();
    }

    const bool hasOutdated = !outdatedWallets.isEmpty();
    if(hasOutdated && !m_hasShownPopup)
    {
        showPopup();
        m_hasShownPopup = true;
    }
}

