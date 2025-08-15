#pragma once

#include <QObject>
#include "DapAbstractMasterNodeCommand.h"

class DapNodeIPCommand : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapNodeIPCommand();
    ~DapNodeIPCommand();

    void getNodeIP(const QString& network, const QString& nodeAddr);
    
    QVariantMap getNodeIPData() const { return m_nodeIPData; }

signals:
    void responseRequest(const QJsonObject& nodeInfo);
    void errorResponse(int errorNumber, const QString& message);

protected:
    virtual void nodeIPFound(const QJsonObject& nodeInfo);
    virtual void errorReceived(int errorNumber, const QString& message);
    virtual void nodeIPNotFound();

private slots:
    void respondNodeIP(const QVariant &rcvData);

protected:
    QString m_requiredNode;
    QString m_networkName;
    QVariantMap m_nodeIPData;
}; 