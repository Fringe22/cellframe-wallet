#pragma once

#include <QObject>
#include <QTimer>
#include "../DapAbstractMasterNodeCommand.h"
#include "DapServiceController.h"

class DapWalletUpdateInfo : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapWalletUpdateInfo(DapServiceController* serviceController);
    ~DapWalletUpdateInfo();

    void startWalletUpdate();

signals:
    void walletUpdateError(int errorNumber, const QString& message);
    void processingFinished();

private slots:
    void onWalletUpdateFinished();
    void onTimeout();

private:
    void finishProcessing();

private:
    QTimer* m_timeoutTimer = nullptr;
    QPointer<DapServiceController> m_serviceController = nullptr;
    
    static const int TIMEOUT_MS = 30000;
}; 