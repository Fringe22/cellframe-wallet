#pragma once

#include <QObject>
#include "../DapBlockCountListCommand.h"
#include "NetworkManager/DapNetworksTypes.h"
#include "DapExtendedNetworkInfo.h"

class DapBlockCountListInfo : public DapBlockCountListCommand
{
    Q_OBJECT
public:
    DapBlockCountListInfo();
    ~DapBlockCountListInfo();

    void processNetworksInfo(const QList<DapExtendedNetworkInfo>& netInfo);

    QMap<QString, QVariantMap> getResults() const { return m_resultInfo; }

    bool isFinished() const { return m_isFinished; }

signals:
    void blockCountInfoReceived(const QJsonObject& blockCountInfo);
    void blockCountInfoError(int errorNumber, const QString& message);
    void processingFinished();

protected:
    void blockCountFound(const QJsonObject& blockCountInfo) override;
    void errorReceived(int errorNumber, const QString& message) override;
    void blockCountNotFound() override;

private:
    void processNextNode();
    void finishProcessing();

    QList<DapExtendedNetworkInfo> m_netsInformation = {};
    int m_currentIndex = 0;
    bool m_isFinished = true;

    QMap<QString, QVariantMap> m_resultInfo = {};
}; 