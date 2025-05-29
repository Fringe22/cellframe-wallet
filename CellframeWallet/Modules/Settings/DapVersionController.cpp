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
#ifdef Q_OS_WIN
    os_name = "windows";
#elif defined Q_OS_LINUX
    os_name = "linux";
#elif defined Q_OS_MAC
    os_name = "macos";
#elif defined Q_OS_ANDROID
    os_name = "android";
#endif

    m_urlPath = QString("https://pub.cellframe.net/%1/%2/master/latest-amd64").arg(os_name, DAP_BRAND_LO);
    checkActualVersion();
}

bool DapVersionController::isCheckVersionData() const
{
    return !m_urlPath.isEmpty() && !m_lastVersion.isEmpty() && !m_numberVersion.isEmpty();
}

QVariant DapVersionController::getVersionData() const
{
    QJsonObject data;
    data.insert(LAST_VERSION, QJsonValue(m_numberVersion));
    data.insert(HAS_UPDATE, QJsonValue(s_hasUpdate));
    data.insert(MESSAGE, QJsonValue("Reply version"));
    data.insert(URL, QJsonValue(QString(m_urlPath + "../" + m_lastVersion)));
    return QJsonDocument(data).toJson();
}

void DapVersionController::lastVersionRespond(const QVariant &rcvData)
{
    QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
    QJsonObject replyObj = replyDoc.object();

    if (replyObj.contains(Dap::JsonKeys::ERROR_KEY))
    {
        qDebug() << "[DapVersionController] Error respond " << replyObj.value(Dap::JsonKeys::ERROR_KEY).toObject().value(Dap::JsonKeys::MESSAGE).toString();
        return;
    }
    if (replyObj.contains(Dap::JsonKeys::RESULT_KEY))
    {
        QJsonObject resultObject = replyObj.value(Dap::JsonKeys::RESULT_KEY).toObject();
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
    // Извлекаем домен и путь из m_urlPath
    QString domain = m_urlPath;
    QString path = "";

    // Удаляем протокол если есть
    if (domain.startsWith("https://"))
    {
        domain.remove(0, 8);
    }
    else if (domain.startsWith("http://"))
    {
        domain.remove(0, 7);
    }

    // Разделяем на домен и путь
    int pathIndex = domain.indexOf('/');
    if (pathIndex > 0)
    {
        path = domain.mid(pathIndex);
        domain = domain.left(pathIndex);
    }

    // Добавляем протокол обратно к домену
    domain = "https://" + domain;

    // Создаем запрос с правильным доменом и путем
    domain = "https://pub.cellframe.net";
    path = "/linux/cellframe-wallet/release-4.0/latest.amd64";
    QVariantMap request = {
        {Dap::KeysParam::DOMAIN_NAME, domain},
        {Dap::KeysParam::PATH, path}};

    qDebug() << "[DapVersionController] Checking version with domain:" << domain << "path:" << path;

    // Используем новый метод с HttpClient
    DapTaskRunner::run("DapCheckUrlWithHttpClient", request, this, &DapVersionController::lastVersionRespond);
}

bool DapVersionController::compareVersion()
{
    QString currVersion = DAP_VERSION;

    m_numberVersion = m_lastVersion.split("_").at(1).split("_").at(0);
    QStringList ver = m_numberVersion.split(".");
    m_numberVersion.replace(m_numberVersion.lastIndexOf('.'), 1, '-');

    // Test operator >
    //     return s_numberVersion > currVersion ? true : false;
    //     int res = QString::compare(s_numberVersion, currVersion);

    int lastMaj = ver[0].toInt();
    int currMaj = currVersion.split(".").at(0).toInt();

    int lastMin = ver[1].toInt();
    int currMin = currVersion.split(".").at(1).split("-").at(0).toInt();

    int lastPat = ver[2].toInt();
    int currPat = currVersion.split(".").at(1).split("-").at(1).toInt();

    qDebug() << "Last " << lastMaj << "." << lastMin << "-" << lastPat << " ---- " << "Curr " << currMaj << "." << currMin << "-" << currPat;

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
