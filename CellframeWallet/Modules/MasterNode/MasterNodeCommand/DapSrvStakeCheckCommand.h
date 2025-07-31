#pragma once

#include <QObject>
#include <QVariantMap>
#include <QTimer>
#include "Factory/DapTaskRunner.h"
#include "NetworkManager/DapNetworksTypes.h"

class DapSrvStakeCheckCommand : public QObject
{
    Q_OBJECT
public:
    explicit DapSrvStakeCheckCommand(QObject *parent = nullptr);

    void getSrvStakeCheckData(const QString& network, const QString& txHash);
    
    const QVariantMap& getSrvStakeCheckData() const { return m_srvStakeCheckData; }

signals:
    void srvStakeCheckError(int errorNumber, const QString& message);
    void srvStakeCheckFinished();

protected:
    virtual void srvStakeCheckFound(const QVariantMap& srvStakeData);
    virtual void errorReceived(int errorNumber, const QString& message);
    virtual void srvStakeCheckNotFound();

private slots:
    void onSrvStakeCheckReceived(const QVariant& result);
    void onSrvStakeCheckError();

protected:
    QString m_networkName;
    QVariantMap m_srvStakeCheckData;

private:
    QTimer* m_timeoutTimer;
    
    static const int TIMEOUT_MS = 30000; // 30 seconds timeout
}; 
