#pragma once

#include <QObject>
#include <QList>
#include <QMap>
#include <QVariantMap>
#include "../DapSrvStakeCheckCommand.h"
#include "DapExtendedNetworkInfo.h"

class DapSrvStakeCheckInfo : public DapSrvStakeCheckCommand
{
    Q_OBJECT
public:
    explicit DapSrvStakeCheckInfo(QObject *parent = nullptr);
    ~DapSrvStakeCheckInfo();

    void processNetworksInfo(const QList<DapExtendedNetworkInfo>& networksInfo);
    
    QMap<QString, QVariantMap> getResults() const { return m_results; }
    
    bool isFinished() const { return m_isFinished; }

signals:
    void srvStakeCheckReceived(const QVariantMap& srvStakeData);
    void srvStakeCheckError(int errorNumber, const QString& message);
    void processingFinished();

protected:
    void srvStakeCheckFound(const QVariantMap& srvStakeData) override;
    void errorReceived(int errorNumber, const QString& message) override;
    void srvStakeCheckNotFound() override;

private:
    void processNextNetwork();
    void finishProcessing();

private:
    QList<DapExtendedNetworkInfo> m_networksToProcess = {};
    QMap<QString, QVariantMap> m_results = {};
    int m_currentIndex = 0;
    bool m_isFinished = true;
};
