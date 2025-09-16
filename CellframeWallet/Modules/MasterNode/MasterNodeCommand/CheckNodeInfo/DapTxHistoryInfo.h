#pragma once

#include <QObject>
#include "../DapTxHistoryCommand.h"
#include "NetworkManager/DapNetworksTypes.h"
#include "DapExtendedNetworkInfo.h"

class DapTxHistoryInfo : public DapTxHistoryCommand
{
    Q_OBJECT
public:
    DapTxHistoryInfo();
    ~DapTxHistoryInfo();

    void processNetworksInfo(const QList<DapExtendedNetworkInfo>& netInfo);

    QMap<QString, QVariantMap> getResults() const { return m_resultInfo; }

    bool isFinished() const { return m_isFinished; }

signals:
    void txHistoryReceived(const QJsonObject& txHistory);
    void txHistoryError(int errorNumber, const QString& message);
    void processingFinished();

protected:
    void txHistoryFound(const QJsonObject& txHistory) override;
    void errorReceived(int errorNumber, const QString& message) override;
    void txHistoryNotFound() override;

private:
    void processNextTxHistory();
    void finishProcessing();

    QList<DapExtendedNetworkInfo> m_netsInformation = {};
    int m_currentIndex = 0;
    bool m_isFinished = true;

    QMap<QString, QVariantMap> m_resultInfo = {};
}; 
