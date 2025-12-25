#include "DapWalletUpdateInfo.h"
#include "DataManager/DapDataManager.h"
#include "DapServiceController.h"
#include <QDebug>

DapWalletUpdateInfo::DapWalletUpdateInfo(DapServiceController* serviceController)
    : DapAbstractMasterNodeCommand()
    , m_timeoutTimer(new QTimer(this))
    , m_serviceController(serviceController)
{
    m_timeoutTimer->setSingleShot(true);
    connect(m_timeoutTimer, &QTimer::timeout, this, &DapWalletUpdateInfo::onTimeout);
    
    qInfo() << "[DapWalletUpdateInfo] Constructor called";
}

DapWalletUpdateInfo::~DapWalletUpdateInfo()
{
    if (m_timeoutTimer && m_timeoutTimer->isActive())
    {
        m_timeoutTimer->stop();
    }
    qInfo() << "[DapWalletUpdateInfo] Destructor called";
}

void DapWalletUpdateInfo::startWalletUpdate()
{
    qInfo() << "[DapWalletUpdateInfo] Starting wallet update process";
    
    if (!m_serviceController)
    {
        qWarning() << "[DapWalletUpdateInfo] Service controller is null";
        return;
    }
    
    auto walletsManager = m_serviceController->getDataManager()->getWalletManager();
    if (!walletsManager)
    {
        qWarning() << "[DapWalletUpdateInfo] Wallet manager is null";
        return;
    }
    
    connect(walletsManager, &DapWalletsManager::allWalletsInfoUpdated,
            this, &DapWalletUpdateInfo::onWalletUpdateFinished, Qt::UniqueConnection);
    
    m_timeoutTimer->start(TIMEOUT_MS);
    
    qInfo() << "[DapWalletUpdateInfo] Starting wallet update with 30 second timeout";

    walletsManager->updateAllWalletsInfo();
}

void DapWalletUpdateInfo::onWalletUpdateFinished()
{
    qInfo() << "[DapWalletUpdateInfo] Wallet update finished successfully";
    
    if (m_timeoutTimer && m_timeoutTimer->isActive())
    {
        m_timeoutTimer->stop();
    }
    
    if (m_serviceController && m_serviceController->getDataManager())
    {
        auto walletsManager = m_serviceController->getDataManager()->getWalletManager();
        if (walletsManager)
        {
            disconnect(walletsManager, &DapWalletsManager::allWalletsInfoUpdated,
                      this, &DapWalletUpdateInfo::onWalletUpdateFinished);
        }
    }
    
    finishProcessing();
}

void DapWalletUpdateInfo::onTimeout()
{
    qWarning() << "[DapWalletUpdateInfo] Wallet update timeout after 30 seconds";
    
    if (m_serviceController && m_serviceController->getDataManager())
    {
        auto walletsManager = m_serviceController->getDataManager()->getWalletManager();
        if (walletsManager)
        {
            disconnect(walletsManager, &DapWalletsManager::allWalletsInfoUpdated,
                      this, &DapWalletUpdateInfo::onWalletUpdateFinished);
        }
    }
    
    emit walletUpdateError(3, "Wallet update timeout after 30 seconds");
    finishProcessing();
}

void DapWalletUpdateInfo::finishProcessing()
{
    emit processingFinished();
    qInfo() << "[DapWalletUpdateInfo] Processing finished";
} 