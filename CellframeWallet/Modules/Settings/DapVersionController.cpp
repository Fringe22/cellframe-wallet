#include "DapVersionController.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "Helpers/CommandKeys.h"
#include <QJsonDocument>
#include <QJsonObject>

const QString DapVersionController::LAST_VERSION = "lastVersion";
const QString DapVersionController::HAS_UPDATE = "hasUpdate";
const QString DapVersionController::MESSAGE = "message";
const QString DapVersionController::URL = "url";

DapVersionController::DapVersionController(QObject *parent) : QObject()
{
    QString os_name;
    QString branch = "master";

#ifdef Q_OS_WIN
    os_name = "windows";
    m_latest_url = "latest.amd64";
#elif defined(Q_OS_LINUX) && !defined(Q_OS_ANDROID)
    os_name = "linux";
    // Determine architecture based on CPU
    QString cpuArch = QSysInfo::currentCpuArchitecture();
    if (cpuArch == "x86_64")
        m_latest_url = "latest.amd64";
    else if (cpuArch == "arm64" || cpuArch == "aarch64")
        m_latest_url = "latest.arm64";
    else if (cpuArch == "arm" || cpuArch == "armv7l")
        m_latest_url = "latest.armhf";
    else
        m_latest_url = "latest." + cpuArch;
#elif defined Q_OS_MACOS
    os_name = "macos";
    m_latest_url = "latest.universal";
#elif defined Q_OS_IOS
    os_name = "ios";
    m_latest_url = "latest.universal";
#elif defined Q_OS_ANDROID
    os_name = "android";
    m_latest_url = "latest.universal";
#endif

    m_domain = QString("https://pub.cellframe.net");
    m_httpPath =
        QString("/%1/%2/%3/%4").arg(os_name, DAP_BRAND_LO, branch, m_latest_url);
    m_urlPath = QString(m_domain + m_httpPath);

    checkActualVersion();
}

bool DapVersionController::isCheckVersionData() const
{
    return !m_urlPath.isEmpty() && !m_lastVersion.isEmpty() &&
           !m_numberVersion.isEmpty();
}

QVariant DapVersionController::getVersionData() const
{
    QString url = m_urlPath;
    url.remove(m_latest_url);

    QJsonObject data;
    data.insert(LAST_VERSION, QJsonValue(m_numberVersion));
    data.insert(HAS_UPDATE, QJsonValue(s_hasUpdate));
    data.insert(MESSAGE, QJsonValue("Reply version"));
    data.insert(URL, QJsonValue(QString(url + m_lastVersion)));
    return QJsonDocument(data).toJson();
}

void DapVersionController::lastVersionRespond(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();

    if (replyObj.contains(Dap::JsonKeys::ERROR_KEY))
    {
        qDebug() << "[DapVersionController] Error respond "
                 << replyObj.value(Dap::JsonKeys::ERROR_KEY)
                        .toObject()
                        .value(Dap::JsonKeys::MESSAGE)
                        .toString();
        
        // Emit error response to reset m_guiVersionRequest flag in DapModuleSettings
        QJsonObject errorData;
        errorData.insert(MESSAGE, replyObj.value(Dap::JsonKeys::ERROR_KEY).toObject().value(Dap::JsonKeys::MESSAGE).toString());
        errorData.insert(HAS_UPDATE, false);
        emit sigVersionInfo(QJsonDocument(errorData).toJson());
        return;
    }
    if (replyObj.contains(Dap::JsonKeys::RESULT_KEY))
    {
        QJsonObject resultObject =
            replyObj.value(Dap::JsonKeys::RESULT_KEY).toObject();
        if (!resultObject.contains(Dap::JsonKeys::LAST_VERSION))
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
    QString domain = m_domain;
    QString path = m_httpPath;

    if (domain.startsWith("https://"))
    {
        domain.remove(0, 8);
    }
    else if (domain.startsWith("http://"))
    {
        domain.remove(0, 7);
    }

    QVariantMap request = {
        {Dap::KeysParam::DOMAIN_NAME, domain},
        {Dap::KeysParam::PATH, path}};

    qDebug() << "[DapVersionController] Checking version with domain:" << domain << "path:" << path;

    AppCommandRunner::runSystem("DapCheckUrlWithHttpClient", request, this, &DapVersionController::lastVersionRespond);
}

bool DapVersionController::compareVersion()
{
    QString currVersion = DAP_VERSION;

    // Safe parsing of version string with bounds checking
    QStringList lastVersionParts = m_lastVersion.split("_");
    if (lastVersionParts.size() < 2)
    {
        qDebug() << "[DapVersionController] Invalid lastVersion format:"
                 << m_lastVersion;
        return false;
    }

    QStringList numberParts = lastVersionParts.at(1).split("_");
    if (numberParts.isEmpty())
    {
        qDebug() << "[DapVersionController] Invalid number version format";
        return false;
    }

    m_numberVersion = numberParts.at(0);
    QStringList ver = m_numberVersion.split(".");
    if (ver.size() < 3)
    {
        qDebug() << "[DapVersionController] Invalid version format:"
                 << m_numberVersion;
        return false;
    }

    m_numberVersion.replace(m_numberVersion.lastIndexOf('.'), 1, '-');

    // Test operator >
    //     return s_numberVersion > currVersion ? true : false;
    //     int res = QString::compare(s_numberVersion, currVersion);

    int lastMaj = ver[0].toInt();

    QStringList currVersionParts = currVersion.split(".");
    if (currVersionParts.isEmpty())
    {
        qDebug() << "[DapVersionController] Invalid current version format:"
                 << currVersion;
        return false;
    }
    int currMaj = currVersionParts.at(0).toInt();

    int lastMin = ver[1].toInt();

    if (currVersionParts.size() < 2)
    {
        qDebug() << "[DapVersionController] Invalid current version format - "
                    "missing minor version";
        return false;
    }

    QStringList currMinorParts = currVersionParts.at(1).split("-");
    if (currMinorParts.isEmpty())
    {
        qDebug() << "[DapVersionController] Invalid current minor version format";
        return false;
    }
    int currMin = currMinorParts.at(0).toInt();

    int lastPat = ver[2].toInt();

    if (currMinorParts.size() < 2)
    {
        qDebug() << "[DapVersionController] Invalid current patch version format";
        return false;
    }
    int currPat = currMinorParts.at(1).toInt();

    qDebug() << "Last " << lastMaj << "." << lastMin << "-" << lastPat << " ---- "
             << "Curr " << currMaj << "." << currMin << "-" << currPat;

    if (lastMaj > currMaj)
        return true;
    else if (lastMaj < currMaj)
        return false;

    if (lastMin > currMin)
        return true;
    else if (lastMin < currMin)
        return false;

    if (lastPat > currPat)
        return true;
    else if (lastPat < currPat)
        return false;

    return false;
}
