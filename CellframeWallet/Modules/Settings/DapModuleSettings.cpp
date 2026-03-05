#include "NodeGlobals.h"
#include "DapModuleSettings.h"
#include "ConfigData/ConfigDataManger.h"
#include <QQmlApplicationEngine>
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "DapNotificationController.h"

DapModuleSettings::DapModuleSettings(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_timerVersionCheck(new QTimer())
    , m_timerTimeoutService(new QTimer())
    , m_instMngr(new DapNodeInstallManager())
    , m_guiVersionController(new DapVersionController())
{

    connect(m_modulesCtrl, &DapModulesController::sigNodeModeChagned, this, &DapModuleSettings::slotUpdateData);
    if(DapNodeMode::getNodeMode() == DapNodeMode::LOCAL)
    {
        connect(m_instMngr, &DapNodeInstallManager::singnalReadyUpdateToNode, [this] (bool isReady)
                {
                    emit checkedUrlSignal(isReady);
                });
    }

    connect(m_modulesCtrl, &DapModulesController::initDone, [this] ()
    {
        qDebug() << "[DapModuleSettings] initDone";
        initConnect();
        setStatusInit(true);
    });
    connect(m_guiVersionController, &DapVersionController::sigVersionInfo, this, &DapModuleSettings::guiVersionRespond);
    connect(m_modulesCtrl, &DapModulesController::sigNodeModeChagned, this, [this]
    {
        m_timerVersionCheck->stop();
        setNodeUpdateType(nodeUpdateType::NONE);
        setNodeVersion(QString());
    });
    m_isNodeAutoRun = ConfigDataManger().getSettings()->value(SETTINGS_NODE_ENABLE_KEY, true).toBool();
    
    // Load popup notification settings (default to true for new users)
    m_showWalletUpdatePopup = ConfigDataManger().getSettings()->value(SETTINGS_SHOW_WALLET_UPDATE_POPUP_KEY, true).toBool();
    m_showNodeUpdatePopup = ConfigDataManger().getSettings()->value(SETTINGS_SHOW_NODE_UPDATE_POPUP_KEY, true).toBool();
}

DapModuleSettings::~DapModuleSettings()
{
    disconnect();
    delete m_instMngr;
    delete m_timerVersionCheck;
    delete m_timerTimeoutService;
}

void DapModuleSettings::slotUpdateData()
{
    checkNodeVersion();
}

void DapModuleSettings::updateUrlUpdateNode()
{
    // Prevent multiple connections - only connect once
    if (!m_checkedUrlSignalConnected)
    {
        m_checkedUrlSignalConnected = true;
    connect(this, &DapModuleSettings::checkedUrlSignal, [this](bool isReady)
            {
                QString maxVer = QString(MAX_NODE_VERSION);
                QString ver = isReady ? maxVer : "";
                m_urlUpdateNode = getNodeUrl(ver);
                m_isNodeUrlUpdated = true;
                emit nodeUrlUpdated();
                
                if(!isReady)
                {
                    qWarning() << "[DapModuleSettings] MAX version" << maxVer 
                               << "not available on server (404), falling back to 'latest' as last resort";
                    qWarning() << "[DapModuleSettings] WARNING: 'latest' version may be ABOVE max version!";
                }
            });
    }

    tryCheckUrl(getNodeUrl(QString(MAX_NODE_VERSION)));
}

void DapModuleSettings::checkNeedDownload()
{
    /// Checking whether the node's local mode has been started.
    if(DapNodeMode::getNodeMode() == DapNodeMode::LOCAL && m_modulesCtrl->getCountRestart() > 1)
    {
        return;
    }

    bool isInstalled = cellframe_node::getCellframeNodeInterface(DapNodeMode::getNodeMode()==DapNodeMode::LOCAL ? "local": DapNodeMode::getRPCAddress())->nodeInstalled();

     // && !m_modulesCtrl->getCountRestart()
    if (!isInstalled)
    {
        emit signalIsNeedInstallNode(true, getUrlForNodeDownload());
    }
    else {
        emit signalIsNeedInstallNode(false, "");
    }
}

void DapModuleSettings::resetNodeVersion()
{
    m_nodeVersion = "";
}

void DapModuleSettings::tryCheckUrl(const QString& url)
{
    m_instMngr->checkUpdateNode(url);
}

QString DapModuleSettings::getUrlForNodeDownload()
{
    return m_instMngr->getUrlForDownload();
}

QString DapModuleSettings::getNodeUrl(const QString& ver)
{
    if(ver.isEmpty())
    {
        return getUrlForNodeDownload();
    }
    return m_instMngr->getUrl(ver);
}

void DapModuleSettings::initConnect()
{
    connect(s_serviceCtrl, &DapServiceController::rcvRemoveResult, this, &DapModuleSettings::resultCrearData);


    connect(m_timerVersionCheck, &QTimer::timeout, this, [this]() {
        checkNodeVersion(false);
    });
    connect(m_timerTimeoutService, &QTimer::timeout, this, &DapModuleSettings::timeoutVersionInfo);

}

void DapModuleSettings::rcvVersionInfo(const QVariant& resultJson)
{
    QByteArray result = convertJsonResult(resultJson.toByteArray());
    auto resultObject = QJsonDocument::fromJson(result).object();


    QString ver = resultObject["lastVersion"].toString();
    
    if(ver.isEmpty())
    {
        qWarning() << "[DapModuleSettings::rcvVersionInfo] Version is EMPTY! Raw response:" 
                   << resultObject;
        return;
    }
    
    if(m_nodeVersion == ver && !m_isManualNodeCheck)
    {
        return;
    }

    if(DapNodeMode::getNodeMode() == DapNodeMode::LOCAL)
    {
        if(ver.isEmpty())
        {
            if(nodeUpdateType::DOWNLOAD != m_nodeUpdateType)
            {
                setNodeUpdateType(nodeUpdateType::NONE);
            }
        }
        setNodeVersion(ver);

        if(m_nodeVersion == QString(MAX_NODE_VERSION))
        {
            setNodeUpdateType(nodeUpdateType::EQUAL);
            m_isNodeUrlUpdated = true;
            emit nodeUrlUpdated();
            bool isManual = m_isManualNodeCheck;
            m_isManualNodeCheck = false;
            if(isManual) 
            {
                qDebug() << "[DapModuleSettings::rcvVersionInfo] Emitting needNodeUpdateSignal(true) for EQUAL (early return)";
                emit needNodeUpdateSignal(true);
            }
            return;
        }

        int minMinor, maxMinor, minMaj, maxMaj, minPat, maxPat, min, maj, pat;
        QRegularExpression regular(R"([0-9]{0,6}.[0-9]{0,6}-[0-9]{0,6})");
        auto separateData = [regular](const QString& ver, int& pat, int& min, int& maj) -> bool
        {
            if(!ver.contains(regular))
            {
                return false;
            }
            auto tmpMain = ver.split('.');
            if(tmpMain.size() != 2) return false;

            auto tmpPat = tmpMain[1].split('-');
            if(tmpPat.size() != 2) return false;

            pat = tmpPat[1].toInt();
            min = tmpPat[0].toInt();
            maj = tmpMain[0].toInt();
            return true;
        };

        if(!separateData(QString(MIN_NODE_VERSION), minPat, minMinor, minMaj))
        {
            qWarning() << "[DapModuleSettings] Problems parsing the minimum allowed version of a node";
            return;
        }
        if(!separateData(QString(MAX_NODE_VERSION), maxPat, maxMinor, maxMaj))
        {
            qWarning() << "[DapModuleSettings] Problems parsing the maximum allowed version of a node";
            return;
        }
        if(!separateData(m_nodeVersion, pat, min, maj))
        {
            qWarning() << "[DapModuleSettings] Problems parsing the current allowed version of a node";
            return;
        }

        auto comaperVer = [](const int cur, const int min, const int max) -> nodeUpdateType
        {
            if(cur == max && cur == min)
            {
                return nodeUpdateType::EQUAL;
            }
            else if(cur <= max && cur >= min)
            {
                if(cur < max)
                {
                    return nodeUpdateType::UPDATE;
                }
                else
                {
                    return nodeUpdateType::EQUAL;
                }
            }
            else if(cur < min)
            {
                return nodeUpdateType::LESS;
            }

            return nodeUpdateType::MORE;
        };

        auto majorType = comaperVer(maj, minMaj, maxMaj);
        
        auto emitNeedUpdate = [this](nodeUpdateType type)
        {
            if(DapNodeMode::getNodeMode() == DapNodeMode::LOCAL && m_modulesCtrl->getCountRestart() > 1)
            {
                qWarning() << "[DapModuleSettings::rcvVersionInfo] Update signal blocked by getCountRestart():"
                           << m_modulesCtrl->getCountRestart();
                return;
            }
            
            bool isCriticalType = (type == nodeUpdateType::LESS || type == nodeUpdateType::MORE);
            bool isManual = m_isManualNodeCheck;
            m_isManualNodeCheck = false;
            
            updateUrlUpdateNode();
            
            if(isCriticalType) 
            {
                qDebug() << "[DapModuleSettings::rcvVersionInfo] Critical type" << type << "- showing popup always";
                emit needNodeUpdateSignal(false);
            }
            else 
            {
                qDebug() << "[DapModuleSettings::rcvVersionInfo] Node version update needed, isManual:" << isManual;
                qDebug() << "[DapModuleSettings::rcvVersionInfo] Emitting needNodeUpdateSignal with isManual:" << isManual;
                emit needNodeUpdateSignal(isManual);
            }
        };


        if(majorType != nodeUpdateType::EQUAL)
        {
            setNodeUpdateType(majorType);
            emitNeedUpdate(majorType);
            return;
        }
        auto minorType = comaperVer(min, minMinor, maxMinor);
        if(minorType != nodeUpdateType::EQUAL)
        {
            setNodeUpdateType(minorType);
            emitNeedUpdate(minorType);
            return;
        }
        auto patType = comaperVer(pat, minPat, maxPat);
        if(patType != nodeUpdateType::EQUAL)
        {
            setNodeUpdateType(patType);
            emitNeedUpdate(patType);
            return;
        }
        setNodeUpdateType(nodeUpdateType::EQUAL);
        m_isNodeUrlUpdated = true;
        emit nodeUrlUpdated();
        bool isManual = m_isManualNodeCheck;
        m_isManualNodeCheck = false;
        qDebug() << "[DapModuleSettings::rcvVersionInfo] EQUAL version, isManual:" << isManual;
        if(isManual) 
        {
            qDebug() << "[DapModuleSettings::rcvVersionInfo] Emitting needNodeUpdateSignal(true) for EQUAL";
            emit needNodeUpdateSignal(true);
        }
        return;
    }
    else
    {
        if(resultObject["lastVersion"].toString().contains("cellframe-node version"))
        {
            QJsonObject objRes = QJsonDocument::fromJson(resultObject["lastVersion"].toVariant().toByteArray()).object();
            QString dirtVersion = objRes["result"].toArray().at(0).toObject()["status"].toString();
            ver = dirtVersion.remove("cellframe-node version").simplified();
        }

        setNodeVersion(ver);
    }

}

void DapModuleSettings::setNodeUpdateType(int type)
{
    nodeUpdateType tmpType = static_cast<nodeUpdateType>(type);
    if(m_nodeUpdateType != tmpType)
    {
        m_nodeUpdateType = tmpType;
        emit nodeUpdateTypeChanged();
    }
}

void DapModuleSettings::setShowWalletUpdatePopup(bool show)
{
    if (m_showWalletUpdatePopup != show)
    {
        m_showWalletUpdatePopup = show;
        ConfigDataManger().getSettings()->setValue(SETTINGS_SHOW_WALLET_UPDATE_POPUP_KEY, show);
        emit showWalletUpdatePopupChanged();
    }
}

void DapModuleSettings::setShowNodeUpdatePopup(bool show)
{
    if (m_showNodeUpdatePopup != show)
    {
        m_showNodeUpdatePopup = show;
        ConfigDataManger().getSettings()->setValue(SETTINGS_SHOW_NODE_UPDATE_POPUP_KEY, show);
        emit showNodeUpdatePopupChanged();
    }
}

void DapModuleSettings::setNeedDownloadNode()
{
    setNodeUpdateType(nodeUpdateType::DOWNLOAD);
}

QString DapModuleSettings::getUrlUpload()
{
    return m_urlUpdateNode;
}

void DapModuleSettings::restartNode()
{
    QVariantMap request = {{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};
    AppCommandRunner::runUI("DapNodeRestart", request);
}

void DapModuleSettings::checkNodeVersion(bool isManual)
{
    qDebug() << "[DapModuleSettings] checkNodeVersion called with isManual:" << isManual;
    m_isManualNodeCheck = isManual;
    m_timerVersionCheck->stop();
    QVariantMap request = {{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};
    
    // Use appropriate session based on call context
    CommandExecution::IExecutionSession* session = isManual 
        ? static_cast<CommandExecution::IExecutionSession*>(CommandExecution::SessionRegistry::instance()->uiSession())
        : static_cast<CommandExecution::IExecutionSession*>(CommandExecution::SessionRegistry::instance()->systemSession());
    AppCommandRunner::runWithSession("DapGetNodeVersionCommand", request, session, this, &DapModuleSettings::rcvVersionInfo);
    
    if(!isManual) 
    {
        m_timerVersionCheck->start(30000);
    }
}

void DapModuleSettings::checkGuiVersion(bool isManual)
{
    qDebug() << "[DapModuleSettings] checkGuiVersion called with isManual:" << isManual;
    
    // Skip automatic check if it was already performed this session
    if(!isManual && m_guiVersionAutoChecked) 
    {
        qDebug() << "[DapModuleSettings] Automatic GUI version check skipped - already performed this session";
        return;
    }
    
    if(!m_guiVersionRequest)
    {
        qDebug() << "[DapModuleSettings] Starting GUI version check, isManual:" << isManual;
        m_guiVersionRequest = true;
        m_isManualCheck = isManual;
        
        // Mark automatic check as completed if this is automatic check
        if (!isManual) {
            m_guiVersionAutoChecked = true;
            qDebug() << "[DapModuleSettings] Marked automatic check as completed";
        }
        
        emit guiRequestChanged();
        m_timerTimeoutService->stop();

        if(m_guiVersionController->isCheckVersionData())
        {
            guiVersionRespond(m_guiVersionController->getVersionData());
        }
        else
        {
            m_timerTimeoutService->start(10000);
            m_guiVersionController->checkActualVersion();
        }        
    }
    else
    {
        qDebug() << "[DapModuleSettings] GUI version check already in progress, skipping";
    }
}

void DapModuleSettings::timeoutVersionInfo()
{
    QJsonObject objRes;
    objRes.insert("message", "Service not found");
    emit sigVersionInfo(objRes);
    m_timerTimeoutService->stop();
    m_guiVersionRequest = false;
    emit guiRequestChanged();

    DapNotificationController::instance()->warning(tr("Version service not found"));
}

void DapModuleSettings::clearNodeData()
{
    QVariantMap request = {{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};
    AppCommandRunner::runUI("DapRemoveChainsOrGdbCommand", request);

    m_clearDataProcessing = true;
    clearDataProcessingChanged();

    DapNotificationController::instance()->warning(tr("Node data cleared"));

    emit sigNodeDataRemoved();
}

void DapModuleSettings::resultCrearData(const QVariant& result)
{
    m_clearDataProcessing = false;
    clearDataProcessingChanged();
//    emit sigNodeDataRemoved();
//    qDebug()<<result;
}

void DapModuleSettings::setNodeStatus(bool isStart)
{
    m_isNodeStarted = isStart;
    emit isNodeStartedChanged();
}

void DapModuleSettings::setNodeAutorun(bool isEnable)
{
    if(m_isNodeAutoRun != isEnable)
    {
        m_isNodeAutoRun = isEnable;
        ConfigDataManger().getSettings()->setValue(SETTINGS_NODE_ENABLE_KEY, m_isNodeAutoRun);
        emit isNodeAutorunChanged();
    }
}

void DapModuleSettings::nodeInfoRcv(const QVariant& rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();
    if(replyObj.contains("activeNode"))
    {
        setNodeStatus(replyObj["activeNode"].toBool());
    }
    else if(replyObj.contains("result"))
    {
        emit resultNodeRequest(replyObj["result"].toString());
    }
    else if(replyObj.contains("error"))
    {
        emit errorNodeRequest(replyObj["error"].toString());
    }
}

void DapModuleSettings::guiVersionRespond(const QVariant &rcvData)
{
    qDebug() << "[DapModuleSettings] guiVersionRespond called, isManualCheck:" << m_isManualCheck;
    
    // Add information about manual check to the response
    QJsonDocument doc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject obj = doc.object();
    obj.insert("isManualCheck", m_isManualCheck);
    
    qDebug() << "[DapModuleSettings] Sending version info with isManualCheck:" << m_isManualCheck 
             << "hasUpdate:" << obj.value("hasUpdate").toBool();
    
    emit sigVersionInfo(QJsonDocument(obj).toJson());
    m_guiVersionRequest = false;
    m_isManualCheck = false; // Reset flag
    emit guiRequestChanged();
}

void DapModuleSettings::setNodeVersion(const QString &ver)
{
    if(m_nodeVersion != ver)
    {
        m_nodeVersion = ver;
        emit nodeVersionChanged();
    }
}
