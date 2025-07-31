#pragma once

#include <QObject>
#include <QString>
#include <QJsonObject>
#include <QJsonDocument>
#include <QMap>

#include "DapExtendedNetworkInfo.h"
#include "../DapBlockListSignedListCommand.h"

class DapBlockListSignedListInfo : public DapBlockListSignedListCommand
{
    Q_OBJECT
public:
    explicit DapBlockListSignedListInfo(QObject *parent = nullptr);

    void startCheckingBlockListSigned(const QList<DapExtendedNetworkInfo>& networkInfoList);
    
    QMap<QString, QVariantMap> getResults() const { return m_resultInfo; }
    
    bool isFinished() const { return m_isFinished; }

signals:
    void blockListSignedInfoReceived(const QJsonObject& blockListSignedInfo);
    void blockListSignedInfoError(int errorNumber, const QString& message);
    void processingFinished();

protected:
    void blockListSignedFound(const QJsonObject& blockListSignedInfo) override;
    void errorReceived(int errorNumber, const QString& message) override;
    void blockListSignedNotFound() override;

private:
    void processNextNode();
    void finishProcessing();
    void getBlockListSigned(const QString& network, const QString& pKeyHash);

private:
    QList<DapExtendedNetworkInfo> m_networkInfoList;
    int m_currentIndex = 0;
    bool m_isFinished = true;
    
    QMap<QString, QVariantMap> m_resultInfo = {};
}; 