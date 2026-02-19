#pragma once

#include <QObject>
#include <QVariantMap>

class DapGetConfigData : public QObject
{
    Q_OBJECT
public:
    DapGetConfigData();

    static QString getConfigValue(QString config, QString group, QString param);
    static QVariantMap getMasterNodeData(const QString &network);

}; 
