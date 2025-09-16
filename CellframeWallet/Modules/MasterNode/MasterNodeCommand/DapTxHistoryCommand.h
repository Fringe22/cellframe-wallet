#pragma once

#include <QObject>
#include "DapAbstractMasterNodeCommand.h"

class DapTxHistoryCommand : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapTxHistoryCommand();
    ~DapTxHistoryCommand();

    void getTxHistory(const QString& network, const QString& txHash);
    
    QVariantMap getTxHistoryData() const { return m_txHistoryData; }

signals:
    void responseRequest(const QJsonObject& txHistory);
    void errorResponse(int errorNumber, const QString& message);

protected:
    virtual void txHistoryFound(const QJsonObject& txHistory);
    virtual void errorReceived(int errorNumber, const QString& message);
    virtual void txHistoryNotFound();

private slots:
    void respondTxHistory(const QVariant &rcvData);

protected:
    QString m_requiredTxHash;
    QString m_networkName;
    QVariantMap m_txHistoryData;
}; 