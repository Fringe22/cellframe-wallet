#pragma once

#include <QObject>
#include "Modules/MasterNode/MasterNodeCommand/DapAbstractMasterNodeCommand.h"

class DapNodeDelStage : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
public:
    DapNodeDelStage();

    void tryDeleteNode(const QVariantMap& masterNodeInfo);
private slots:
    void deletedNode(const QVariant &rcvData);
};

