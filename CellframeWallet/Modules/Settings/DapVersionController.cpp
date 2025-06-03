#include "DapVersionController.h"
#include "CommandKeys.h"
#include "DapPathDefines.h"
#include "Factory/DapTaskRunner.h"
#include <QJsonDocument>
#include <QJsonObject>


const QString DapVersionController::LAST_VERSION = "lastVersion";
const QString DapVersionController::HAS_UPDATE = "hasUpdate";
const QString DapVersionController::MESSAGE = "message";
const QString DapVersionController::URL = "url";

DapVersionController::DapVersionController(QObject *parent) : QObject() {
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
  m_httpPath =
      QString("/%1/%2/%3/%4").arg(os_name, DAP_BRAND_LO, branch, latest_url);
  m_urlPath = QString(m_domain + m_httpPath);

  checkActualVersion();
}

<<<<<<< HEAD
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
=======
bool DapVersionController::isCheckVersionData() const {
  return !m_urlPath.isEmpty() && !m_lastVersion.isEmpty() &&
         !m_numberVersion.isEmpty();
}

QVariant DapVersionController::getVersionData() const {
  QJsonObject data;
  data.insert(LAST_VERSION, QJsonValue(m_numberVersion));
  data.insert(HAS_UPDATE, QJsonValue(s_hasUpdate));
  data.insert(MESSAGE, QJsonValue("Reply version"));
  data.insert(URL, QJsonValue(QString(m_urlPath + "../" + m_lastVersion)));
  return QJsonDocument(data).toJson();
>>>>>>> af9455c3f808ab53310fd7f3634d57873000856b
}

void DapVersionController::lastVersionRespond(const QVariant &rcvData) {
  QJsonDocument replyDoc = QJsonDocument::fromJson(rcvData.toByteArray());
  QJsonObject replyObj = replyDoc.object();

<<<<<<< HEAD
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
=======
  if (replyObj.contains(Dap::JsonKeys::ERROR_KEY)) {
    qDebug() << "[DapVersionController] Error respond "
             << replyObj.value(Dap::JsonKeys::ERROR_KEY)
                    .toObject()
                    .value(Dap::JsonKeys::MESSAGE)
                    .toString();
    return;
  }
  if (replyObj.contains(Dap::JsonKeys::RESULT_KEY)) {
    QJsonObject resultObject =
        replyObj.value(Dap::JsonKeys::RESULT_KEY).toObject();
    if (!resultObject.contains(Dap::JsonKeys::LAST_VERSION)) {
      qDebug() << "[DapVersionController] last version not found";
      return;
>>>>>>> af9455c3f808ab53310fd7f3634d57873000856b
    }
    m_lastVersion = resultObject.value(Dap::JsonKeys::LAST_VERSION).toString();
    s_hasUpdate = compareVersion();
    emit sigVersionInfo(getVersionData());
  }
}

<<<<<<< HEAD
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
=======
void DapVersionController::checkActualVersion() {
  QVariantMap request = {{Dap::KeysParam::DOMAIN_NAME, m_domain},
                         {Dap::KeysParam::PATH, m_httpPath}};
  DapTaskRunner::run("DapCheckUrlByHttplib", request, this,
                     &DapVersionController::lastVersionRespond);
>>>>>>> af9455c3f808ab53310fd7f3634d57873000856b
}

bool DapVersionController::compareVersion()
{
<<<<<<< HEAD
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
=======
  QString currVersion = DAP_VERSION;
>>>>>>> af9455c3f808ab53310fd7f3634d57873000856b

  // Safe parsing of version string with bounds checking
  QStringList lastVersionParts = m_lastVersion.split("_");
  if (lastVersionParts.size() < 2) {
    qDebug() << "[DapVersionController] Invalid lastVersion format:"
             << m_lastVersion;
    return false;
  }

  QStringList numberParts = lastVersionParts.at(1).split("_");
  if (numberParts.isEmpty()) {
    qDebug() << "[DapVersionController] Invalid number version format";
    return false;
  }

  m_numberVersion = numberParts.at(0);
  QStringList ver = m_numberVersion.split(".");
  if (ver.size() < 3) {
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
  if (currVersionParts.isEmpty()) {
    qDebug() << "[DapVersionController] Invalid current version format:"
             << currVersion;
    return false;
  }
  int currMaj = currVersionParts.at(0).toInt();

  int lastMin = ver[1].toInt();

  if (currVersionParts.size() < 2) {
    qDebug() << "[DapVersionController] Invalid current version format - "
                "missing minor version";
    return false;
  }

  QStringList currMinorParts = currVersionParts.at(1).split("-");
  if (currMinorParts.isEmpty()) {
    qDebug() << "[DapVersionController] Invalid current minor version format";
    return false;
  }
  int currMin = currMinorParts.at(0).toInt();

  int lastPat = ver[2].toInt();

  if (currMinorParts.size() < 2) {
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
