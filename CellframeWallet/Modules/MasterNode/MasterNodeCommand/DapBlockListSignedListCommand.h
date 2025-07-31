#pragma once

#include <QObject>
#include <QString>
#include <QVariant>
#include <QVariantMap>
#include <QJsonObject>
#include <QJsonDocument>

#include "DapAbstractMasterNodeCommand.h"

class DapBlockListSignedListCommand : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    explicit DapBlockListSignedListCommand(QObject *parent = nullptr);

    void getBlockListSigned(const QString& network, const QString& pKeyHash);

protected:
    virtual void blockListSignedFound(const QJsonObject& blockListSignedInfo);
    virtual void errorReceived(int errorNumber, const QString& message);
    virtual void blockListSignedNotFound();

private slots:
    void respondBlockListSigned(const QVariant& rcvData);

signals:
    void responseRequest(const QJsonObject& blockListSignedInfo);
    void errorResponse(int errorNumber, const QString& message);

protected:
    QString m_networkName;
    QString m_pKeyHash;
}; 