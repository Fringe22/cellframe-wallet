#pragma once

#include <QObject>
#include "DapServiceControllerBase.h"

class DapDataManager;

class DapTransactionChooser : public QObject
{
public:
    DapTransactionChooser(DapServiceControllerBase* service);

    void sendTx(const QString& nodeTx, const QString& appTx, const QVariantMap &request);
private:
    DapServiceControllerBase* m_serviseController = nullptr;
};
