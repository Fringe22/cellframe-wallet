#include "DapSrvStakeCheckCommand.h"
#include "Helpers/CommandKeys.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "NodeGlobals.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>

DapSrvStakeCheckCommand::DapSrvStakeCheckCommand(QObject *parent)
    : QObject(parent)
    , m_timeoutTimer(new QTimer(this))
{
    m_timeoutTimer->setSingleShot(true);
    connect(m_timeoutTimer, &QTimer::timeout, this, &DapSrvStakeCheckCommand::onSrvStakeCheckError);
}

void DapSrvStakeCheckCommand::getSrvStakeCheckData(const QString& network, const QString& txHash)
{
    if(network.isEmpty() || txHash.isEmpty())
    {
        qWarning() << "[DapSrvStakeCheckCommand] Invalid parameters: network=" << network 
                   << ", txHash=" << txHash;
        emit srvStakeCheckError(102, "Invalid parameters for srv_stake check");
        return;
    }

    m_srvStakeCheckData.clear();
    
    m_networkName = network;
    
    QVariantMap params;
    params[Dap::KeysParam::NETWORK_NAME] = network;
    params[Dap::KeysParam::TX_HASH] = txHash;
    params[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();

    qInfo() << QString("[DapSrvStakeCheckCommand] Requesting srv_stake check for network: %1, tx: %2")
                   .arg(network, txHash);

    m_timeoutTimer->start(TIMEOUT_MS);
    
    AppCommandRunner::runWithSession("DapGetSrvStakeCheck", params, CommandExecution::SessionRegistry::instance()->systemSession(), this, &DapSrvStakeCheckCommand::onSrvStakeCheckReceived);
}



void DapSrvStakeCheckCommand::onSrvStakeCheckReceived(const QVariant& result)
{
    m_timeoutTimer->stop();
    
    QByteArray data = result.toByteArray();
    QJsonDocument doc = QJsonDocument::fromJson(data);
    QJsonObject obj = doc.object();
    
    if(obj.contains("error"))
    {
        QString errorMsg = obj["error"].toString();
        qWarning() << "[DapSrvStakeCheckCommand] Error:" << errorMsg;
        emit srvStakeCheckError(103, errorMsg);
        return;
    }
    
    if(obj.contains("result"))
    {
        QJsonValue resultValue = obj["result"];
        
        if(resultValue.isObject())
        {
            QJsonObject resultObj = resultValue.toObject();
            QVariantMap data;
            // Convert boolean values to string representations for display
            QJsonValue autoOnlineValue = resultObj[Dap::JsonKeys::SRV_STAKE_AUTO_ONLINE];
            data[Dap::JsonKeys::SRV_STAKE_AUTO_ONLINE] = autoOnlineValue.isBool() ? (autoOnlineValue.toBool() ? "true" : "false") : autoOnlineValue.toString();
            
            QJsonValue autoProcValue = resultObj[Dap::JsonKeys::SRV_STAKE_AUTO_PROC];
            data[Dap::JsonKeys::SRV_STAKE_AUTO_PROC] = autoProcValue.isBool() ? (autoProcValue.toBool() ? "true" : "false") : autoProcValue.toString();
            
            QJsonValue autoUpdateValue = resultObj[Dap::JsonKeys::SRV_STAKE_AUTO_UPDATE];
            data[Dap::JsonKeys::SRV_STAKE_AUTO_UPDATE] = autoUpdateValue.isBool() ? (autoUpdateValue.toBool() ? "true" : "false") : autoUpdateValue.toString();
            
            QJsonValue dataSignedValue = resultObj[Dap::JsonKeys::SRV_STAKE_DATA_SIGNED];
            data[Dap::JsonKeys::SRV_STAKE_DATA_SIGNED] = dataSignedValue.isBool() ? (dataSignedValue.toBool() ? "true" : "false") : dataSignedValue.toString();
            
            QJsonValue foundCertValue = resultObj[Dap::JsonKeys::SRV_STAKE_FOUND_CERT];
            data[Dap::JsonKeys::SRV_STAKE_FOUND_CERT] = foundCertValue.isBool() ? (foundCertValue.toBool() ? "true" : "false") : foundCertValue.toString();
            
            QJsonValue srvStakeOrder = resultObj[Dap::JsonKeys::SRV_STAKE_ORDER];
            data[Dap::JsonKeys::SRV_STAKE_ORDER] = srvStakeOrder.isBool() ? (srvStakeOrder.toBool() ? "true" : "false") : srvStakeOrder.toString();
            
            QJsonValue signCorrectValue = resultObj[Dap::JsonKeys::SRV_STAKE_SIGN_CORRECT];
            data[Dap::JsonKeys::SRV_STAKE_SIGN_CORRECT] = signCorrectValue.isBool() ? (signCorrectValue.toBool() ? "true" : "false") : signCorrectValue.toString();
            data[Dap::JsonKeys::SRV_STAKE_SUMMARY] = resultObj[Dap::JsonKeys::SRV_STAKE_SUMMARY].toString();
            data[Dap::JsonKeys::SRV_STAKE_VERSION] = resultObj[Dap::JsonKeys::SRV_STAKE_VERSION].toString();

            srvStakeCheckFound(data);
        }
        else
        {
            qWarning() << "[DapSrvStakeCheckCommand] Result is not an array";
            errorReceived(104, "Result is not an array");
            return;
        }
    }
    else
    {
        qWarning() << "[DapSrvStakeCheckCommand] No result field in response";
        errorReceived(104, "No result field in response");
        return;
    }
}

void DapSrvStakeCheckCommand::onSrvStakeCheckError()
{
    m_timeoutTimer->stop();
    qWarning() << "[DapSrvStakeCheckCommand] Request timeout";
    errorReceived(105, "Request timeout");
}

void DapSrvStakeCheckCommand::srvStakeCheckFound(const QVariantMap& srvStakeData)
{
    m_srvStakeCheckData = srvStakeData;
    qInfo() << QString("[DapSrvStakeCheckCommand] Successfully received srv_stake check data");
    emit srvStakeCheckFinished();
}

void DapSrvStakeCheckCommand::errorReceived(int errorNumber, const QString& message)
{
    emit srvStakeCheckError(errorNumber, message);
}

void DapSrvStakeCheckCommand::srvStakeCheckNotFound()
{
    qInfo() << QString("[MasterNode] SrvStake check data not found for network %1").arg(m_networkName);
} 
