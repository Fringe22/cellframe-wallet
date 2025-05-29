#include "DapVersionController.h"
#include "DapPathDefines.h"
#include "handlers/Factory/DapTaskRunner.h"
#include "CommandKeys.h"
#include <QJsonDocument>
#include <QJsonObject>

const QString DapVersionController::LAST_VERSION = "lastVersion";
const QString DapVersionController::HAS_UPDATE = "hasUpdate";
const QString DapVersionController::MESSAGE = "message";
const QString DapVersionController::URL = "url";

DapVersionController::DapVersionController(QObject *parent)
    : QObject()
{
    QString os_name;
    QString latest_url;
    QString branch = "release-4.0";

#ifdef Q_OS_WIN
    os_name = "windows";
    latest_url = "latest.amd64";
#elif defined Q_OS_LINUX
    os_name = "linux";
    latest_url = "latest.amd64";
#elif defined Q_OS_MAC
    os_name = "macos";
    latest_url = "latest.universal";
#elif defined Q_OS_ANDROID
    os_name = "android";
    latest_url = "latest.universal";
#endif

    m_domain = QString("https://pub.cellframe.net");
    m_httpPath = QString("/%1/%2/%3/%4").arg(os_name, DAP_BRAND_LO, branch, latest_url);
    m_urlPath = QString(m_domain + m_httpPath);

    checkActualVersion();
}

bool DapVersionController::isCheckVersionData() const
{
    return !m_urlPath.isEmpty() &&  !m_lastVersion.isEmpty() && !m_numberVersion.isEmpty();
}

QVariant DapVersionController::getVersionData() const
{
    QJsonObject data;
    data.insert(LAST_VERSION,QJsonValue(m_numberVersion));
    data.insert(HAS_UPDATE,QJsonValue(s_hasUpdate));
    data.insert(MESSAGE,QJsonValue("Reply version"));
    data.insert(URL,QJsonValue(QString(m_urlPath + "../" + m_lastVersion)));
    return QJsonDocument(data).toJson();
}

void DapVersionController::lastVersionRespond(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();

    if(replyObj.contains(Dap::JsonKeys::ERROR_KEY))
    {
        qDebug() << "[DapVersionController] Error respond " << replyObj.value(Dap::JsonKeys::ERROR_KEY).toObject().value(Dap::JsonKeys::MESSAGE).toString();
        return;
    }
    if(replyObj.contains(Dap::JsonKeys::RESULT_KEY))
    {
        QJsonObject resultObject = replyObj.value(Dap::JsonKeys::RESULT_KEY).toObject();
        if(!resultObject.contains(Dap::JsonKeys::LAST_VERSION))
        {
            qDebug() << "[DapVersionController] last version not found";
            return;
        }
        m_lastVersion = resultObject.value(Dap::JsonKeys::LAST_VERSION).toString();
        s_hasUpdate = compareVersion();
        emit sigVersionInfo(getVersionData());
    }
}

void DapVersionController::checkActualVersion()
{
    QVariantMap request = {{Dap::KeysParam::DOMAIN_NAME, m_domain}
                           ,{Dap::KeysParam::PATH, m_httpPath}};
    DapTaskRunner::run("DapCheckUrlByHttplib", request, this, &DapVersionController::lastVersionRespond);
}

bool DapVersionController::compareVersion()
{
    QString currVersion = DAP_VERSION;

    m_numberVersion = m_lastVersion.split("_").at(1).split("_").at(0);
    QStringList ver = m_numberVersion.split(".");
    m_numberVersion.replace(m_numberVersion.lastIndexOf('.'), 1, '-');

    //Test operator >
    //    return s_numberVersion > currVersion ? true : false;
    //    int res = QString::compare(s_numberVersion, currVersion);

    int lastMaj = ver[0].toInt();
    int currMaj = currVersion.split(".").at(0).toInt();

    int lastMin = ver[1].toInt();
    int currMin = currVersion.split(".").at(1).split("-").at(0).toInt();

    int lastPat = ver[2].toInt();
    int currPat = currVersion.split(".").at(1).split("-").at(1).toInt();

    qDebug()<<"Last " << lastMaj << "." << lastMin << "-" <<lastPat << " ---- " <<
        "Curr " << currMaj << "." << currMin << "-" <<currPat;

    if(lastMaj > currMaj)
        return true;
    else if(lastMaj < currMaj)
        return false;

    if(lastMin > currMin)
        return true;
    else if(lastMin < currMin)
        return false;

    if(lastPat > currPat)
        return true;
    else if(lastPat < currPat)
        return false;

    return false;
}
