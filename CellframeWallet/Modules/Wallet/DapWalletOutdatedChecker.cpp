#include "DapWalletOutdatedChecker.h"
#include "DapModuleWallet.h"
#include <QDebug>
#include <QTimer>
#include <QDateTime>
#include <QApplication>
#include "dap_sign.h"

DapWalletOutdatedChecker::DapWalletOutdatedChecker(QObject *parent)
    : QObject(parent)
    , m_checkTimer(new QTimer(this))
{
    qDebug() << "[DapWalletOutdatedChecker] Constructor started";

    m_checkTimer->setSingleShot(true);
    m_checkTimer->setInterval(5000);

    connect(m_checkTimer, &QTimer::timeout, this, &DapWalletOutdatedChecker::checkWallets);

    qDebug() << "[DapWalletOutdatedChecker] Constructor completed";
}

DapWalletOutdatedChecker::~DapWalletOutdatedChecker()
{
    if (m_checkTimer && m_checkTimer->isActive()) {
        m_checkTimer->stop();
    }
}

void DapWalletOutdatedChecker::onWalletsUpdated()
{
    qDebug() << "[DapWalletOutdatedChecker] Wallets updated, starting check";
    checkWalletSignatures();
}

void DapWalletOutdatedChecker::resetPopupShownFlag()
{
    qDebug() << "[DapWalletOutdatedChecker] Resetting popup shown flag";
    m_hasShownPopup = false;
}

void DapWalletOutdatedChecker::reshowPopupIfNeeded()
{
    qDebug() << "[DapWalletOutdatedChecker] Checking if popup should be reshown";
    
    // If we have outdated wallets and popup was shown before, reshow it
    if (!m_outdatedWallets.isEmpty()) {
        QString title = "Wallets with outdated signatures";
        QString message = "Our service is performing a security upgrade. Your current wallet uses an outdated signature type. Please, to avoid issues, create a new wallet and transfer your funds.";
        emit showPopupRequested(title, message, m_outdatedWallets);
        qDebug() << "[DapWalletOutdatedChecker] Reshowing popup with" << m_outdatedWallets.size() << "wallets";
    }
}

void DapWalletOutdatedChecker::checkWallets()
{
    qDebug() << "[DapWalletOutdatedChecker] Starting wallet outdated check";

    // Check wallets immediately
    checkWalletSignatures();
}

void DapWalletOutdatedChecker::checkWalletSignatures()
{
    auto *walletModule = qobject_cast<DapModuleWallet*>(parent());
    if (!walletModule) {
        qWarning() << "[DapWalletOutdatedChecker] Cannot access wallet module";
        return;
    }

    auto *walletsManager = walletModule->getWalletManager();
    if (!walletsManager) {
        return;
    }

    const auto &walletsInfo = walletsManager->getWalletsInfo();
    QVariantList outdatedWallets;

    for (auto it = walletsInfo.begin(); it != walletsInfo.end(); ++it) {
        const QString &walletName = it.key();
        const auto &walletInfo = it.value();

        QVariantMap walletData;
        walletData["name"] = walletName;
        walletData["isMigrate"] = walletInfo.isMigrate;
        walletData["isNodeWallet"] = walletInfo.isNodeWallet;
        walletData["statusProtected"] = walletInfo.status;

        // if at least one signature among all networks is outdated, then the wallet is outdated
        for (auto it = walletInfo.walletInfo.begin(); it != walletInfo.walletInfo.end(); ++it) {
            const QString &networkName = it.key();
            const auto &networkInfo = it.value();

            if (isWalletOutdated(networkInfo.walletSign)) {
                walletData["signature"] = networkInfo.walletSign;
                walletData["isOutdated"] = true;
                break;
            }
        }
        
        // Only add wallet if it has outdated signatures
        if (walletData.contains("signature")) {
            outdatedWallets.append(walletData);
        }
    }

    // Update the list of outdated wallets
    bool listChanged = (m_outdatedWallets != outdatedWallets);
    if (listChanged) {
        m_outdatedWallets = outdatedWallets;
        qDebug() << "[DapWalletOutdatedChecker] Outdated wallets list updated, count:" << outdatedWallets.size();
    }

    // Only show popup if there are outdated wallets and popup hasn't been shown yet (app startup)
    const bool hasOutdated = !outdatedWallets.isEmpty();
    if (hasOutdated && !m_hasShownPopup) {
        QString title = "Wallets with outdated signatures";
        QString message = "Our service is performing a security upgrade. Your current wallet uses an outdated signature type. Please, to avoid issues, create a new wallet and transfer your funds.";
        emit showPopupRequested(title, message, m_outdatedWallets);
        m_hasShownPopup = true;
    }
}

// Centralized logic for determining if a signature is outdated
bool DapWalletOutdatedChecker::isSignatureOutdated(const QString &signature)
{
    if (signature.isEmpty()) {
        return false;
    }
    return dap_sign_type_is_depricated(dap_sign_type_from_str(signature.toStdString().c_str()));
}

bool DapWalletOutdatedChecker::isWalletOutdated(const QString &walletSign)
{
    // Use the static method to avoid code duplication
    bool isOutdated = isSignatureOutdated(walletSign);
    if (isOutdated) {
        qDebug() << "[DapWalletOutdatedChecker] Marking signature as outdated:" << walletSign;
    }
    return isOutdated;
}
