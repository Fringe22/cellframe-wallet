#pragma once

#include <QObject>
#include "../DapNodeIPCommand.h"
#include "NetworkManager/DapNetworksTypes.h"
#include "DapExtendedNetworkInfo.h"

class DapNodeIPInfo : public DapNodeIPCommand
{
    Q_OBJECT
public:
    DapNodeIPInfo();
    ~DapNodeIPInfo();

    void processNetworksInfo(const QList<DapExtendedNetworkInfo>& netInfo);

    QMap<QString, QVariantMap> getResults() const { return m_resultInfo; }

    bool isFinished() const { return m_isFinished; }

signals:
    void nodeIPReceived(const QJsonObject& nodeInfo);
    void nodeIPError(int errorNumber, const QString& message);
    void processingFinished();

protected:
    void nodeIPFound(const QJsonObject& nodeInfo) override;
    void errorReceived(int errorNumber, const QString& message) override;
    void nodeIPNotFound() override;

private:
    void processNextNode();
    void finishProcessing();

    QList<DapExtendedNetworkInfo> m_netsInformation = {};
    int m_currentIndex = 0;
    bool m_isFinished = true;

    QMap<QString, QVariantMap> m_resultInfo = {};
}; 