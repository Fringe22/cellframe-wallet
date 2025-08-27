#include "DapSharedFundsController.h"
#include "handlers/Factory/DapTaskRunner.h"
#include "Helpers/CommandKeys.h"
#include "DapServiceController.h"
#include "../../cpp-cellframe/NodeInterface/node_globals/NodeGlobals.h"

DapSharedFundsController::DapSharedFundsController(QObject *parent)
    : QObject(parent)
{
}

DapSharedFundsController::~DapSharedFundsController()
{
}

void DapSharedFundsController::sharedHold(const QVariantMap &args)
{
    qDebug() << "[DapSharedFundsController] sharedHold called with args:" << args;

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    request.insert(Dap::KeysParam::NODE_MODE_KEY, DapNodeMode::getNodeModeString());

    DapTaskRunner::run("DapTxSharedHold", request, this, &DapSharedFundsController::rcvSharedHold);
}

void DapSharedFundsController::sharedRefill(const QVariantMap &args)
{
    qDebug() << "[DapSharedFundsController] sharedRefill called with args:" << args;

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    request.insert(Dap::KeysParam::NODE_MODE_KEY, DapNodeMode::getNodeModeString());

    DapTaskRunner::run("DapTxSharedRefill", request, this, &DapSharedFundsController::rcvSharedRefill);
}

void DapSharedFundsController::sharedTake(const QVariantMap &args)
{
    qDebug() << "[DapSharedFundsController] sharedTake called with args:" << args;

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    request.insert(Dap::KeysParam::NODE_MODE_KEY, DapNodeMode::getNodeModeString());

    DapTaskRunner::run("DapTxSharedTake", request, this, &DapSharedFundsController::rcvSharedTake);
}

void DapSharedFundsController::sharedSign(const QVariantMap &args)
{
    qDebug() << "[DapSharedFundsController] sharedSign called with args:" << args;

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    request.insert(Dap::KeysParam::NODE_MODE_KEY, DapNodeMode::getNodeModeString());

    DapTaskRunner::run("DapTxSharedSign", request, this, &DapSharedFundsController::rcvSharedSign);
}

void DapSharedFundsController::sharedInfo(const QVariantMap &args)
{
    qDebug() << "[DapSharedFundsController] sharedInfo called with args:" << args;

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());

    DapTaskRunner::run("DapWalletSharedInfoCommand", request, this, &DapSharedFundsController::rcvSharedInfo);
}

void DapSharedFundsController::sharedList(const QVariantMap &args)
{
    qDebug() << "[DapSharedFundsController] sharedList called with args:" << args;

    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());

    DapTaskRunner::run("DapWalletSharedListCommand", request, this, &DapSharedFundsController::rcvSharedList);
}

void DapSharedFundsController::rcvSharedHold(const QVariant &rcvData)
{
    qDebug() << "[DapSharedFundsController] rcvSharedHold received:" << rcvData;
    emit sigSharedHold(rcvData);
}

void DapSharedFundsController::rcvSharedRefill(const QVariant &rcvData)
{
    qDebug() << "[DapSharedFundsController] rcvSharedRefill received:" << rcvData;
    emit sigSharedRefill(rcvData);
}

void DapSharedFundsController::rcvSharedTake(const QVariant &rcvData)
{
    qDebug() << "[DapSharedFundsController] rcvSharedTake received:" << rcvData;
    emit sigSharedTake(rcvData);
}

void DapSharedFundsController::rcvSharedSign(const QVariant &rcvData)
{
    qDebug() << "[DapSharedFundsController] rcvSharedSign received:" << rcvData;
    emit sigSharedSign(rcvData);
}

void DapSharedFundsController::rcvSharedInfo(const QVariant &rcvData)
{
    qDebug() << "[DapSharedFundsController] rcvSharedInfo received:" << rcvData;
    emit sigSharedInfo(rcvData);
}

void DapSharedFundsController::rcvSharedList(const QVariant &rcvData)
{
    qDebug() << "[DapSharedFundsController] rcvSharedList received:" << rcvData;
    emit sigSharedList(rcvData);
}
