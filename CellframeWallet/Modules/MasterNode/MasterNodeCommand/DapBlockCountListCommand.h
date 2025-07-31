#pragma once

#include <QObject>
#include "DapAbstractMasterNodeCommand.h"

class DapBlockCountListCommand : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapBlockCountListCommand();
    ~DapBlockCountListCommand();

    void getBlockCount(const QString& network, const QString& nodeAddr);

signals:
    void responseRequest(const QJsonObject& blockCountInfo);
    void errorResponse(int errorNumber, const QString& message);

protected:
    virtual void blockCountFound(const QJsonObject& blockCountInfo);
    virtual void errorReceived(int errorNumber, const QString& message);
    virtual void blockCountNotFound();

private slots:
    void respondBlockCount(const QVariant &rcvData);

protected:
    QString m_requiredNode;
    QString m_networkName;
}; 