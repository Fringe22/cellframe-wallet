#include "DapWalletOutdatedChecker.h"
#include "DapModuleWallet.h"
#include <QDebug>
#include <QTimer>
#include <QDateTime>
#include <QApplication>

DapWalletOutdatedChecker::DapWalletOutdatedChecker(QObject *parent)
    : QObject(parent)
    , m_checkTimer(new QTimer(this))
{
    qDebug() << "[DapWalletOutdatedChecker] Constructor started";

    m_checkTimer->setSingleShot(true);
    m_checkTimer->setInterval(5000);

    connect(m_checkTimer, &QTimer::timeout, this, &DapWalletOutdatedChecker::checkWallets);

    // Start the timer via QTimer::singleShot for stability
    QTimer::singleShot(100, this, [this]() {
        qDebug() << "[DapWalletOutdatedChecker] Starting check timer";
        if (m_checkTimer->isActive()) {
            qDebug() << "[DapWalletOutdatedChecker] Timer was already active, stopping it first";
            m_checkTimer->stop();
        }
        m_checkTimer->start();
        qDebug() << "[DapWalletOutdatedChecker] Timer started, remaining time:" << m_checkTimer->remainingTime() << "ms";
    });

    qDebug() << "[DapWalletOutdatedChecker] Constructor completed";
}

DapWalletOutdatedChecker::~DapWalletOutdatedChecker()
{
    if (m_checkTimer && m_checkTimer->isActive()) {
        m_checkTimer->stop();
    }
}

void DapWalletOutdatedChecker::checkWallets()
{
    qDebug() << "[DapWalletOutdatedChecker] Starting wallet outdated check";

    auto *walletModule = qobject_cast<DapModuleWallet*>(parent());
    if (!walletModule) {
        qWarning() << "[DapWalletOutdatedChecker] Cannot access wallet module";
        return;
    }

    // auto *walletsManager = walletModule->getWalletManager();
    // if (walletsManager) {
    //     connect(walletsManager, &DapWalletsManager::allWalletsInfoUpdated,
    //             this, &DapWalletOutdatedChecker::onAllWalletsInfoUpdated, Qt::UniqueConnection);
    // }

    // Check wallets immediately
    checkWalletSignatures();
}

void DapWalletOutdatedChecker::checkWalletSignatures()
{
    auto *walletModule = qobject_cast<DapModuleWallet*>(parent());
    if (!walletModule) {
        return;
    }

    auto *walletsManager = walletModule->getWalletManager();
    if (!walletsManager) {
        return;
    }

    const auto &walletsInfo = walletsManager->getWalletsInfo();
    QVariantList outdatedWallets;

    qDebug() << "[DapWalletOutdatedChecker] Checking" << walletsInfo.size() << "wallets";

    for (auto it = walletsInfo.begin(); it != walletsInfo.end(); ++it) {
        const QString &walletName = it.key();
        const auto &walletInfo = it.value();

        QVariantMap walletData;
        walletData["name"] = walletName;

        // if at least one signature among all networks is outdated, then the wallet is outdated
        for (auto it = walletInfo.walletInfo.begin(); it != walletInfo.walletInfo.end(); ++it) {
            const QString &networkName = it.key();
            const auto &networkInfo = it.value();

            if (isWalletOutdated(networkInfo.walletSign)) {
                walletData["signature"] = networkInfo.walletSign;
                break;
            }
        }
        
        // Only add wallet if it has outdated signatures
        if (walletData.contains("signature")) {
            outdatedWallets.append(walletData);
            qDebug() << "[DapWalletOutdatedChecker] Found outdated wallet:" << walletName << "signature: " << walletData["signature"];
        }
    }

    // Update the list of outdated wallets
    if (m_outdatedWallets != outdatedWallets) {
        m_outdatedWallets = outdatedWallets;
    }

    // If there are outdated wallets and this is the first check, show the popup
    const bool hasOutdated = !outdatedWallets.isEmpty();
    if (hasOutdated) {
        QString title = "Wallets with outdated signatures";
        QString message = "Our service is performing a security upgrade. Your current wallet uses an outdated signature type, which will be discontinued after August 31, 2025. Please, to avoid issues, create a new wallet and transfer your funds.";
        emit showPopupRequested(title, message, m_outdatedWallets);
    }
}

bool DapWalletOutdatedChecker::isWalletOutdated(const QString &walletSign)
{
    // TODO: add proper logic for checking outdated signatures
    if (walletSign.contains("sig_dil") || walletSign.contains("sig_bliss") || walletSign.contains("sig_picnic")) {
        qDebug() << "[DapWalletOutdatedChecker] Marking signature as outdated:" << walletSign;
        return true;
    }
    
    return false;
}
