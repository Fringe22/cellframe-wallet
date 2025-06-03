#pragma once

#include <QObject>
#include <QString>

class DapVersionController : public QObject
{
    Q_OBJECT
public:

    static const QString LAST_VERSION;
    static const QString HAS_UPDATE;
    static const QString MESSAGE;
    static const QString URL;

    explicit DapVersionController(QObject *parent = nullptr);
    bool isCheckVersionData() const;
    QVariant getVersionData() const;
    void checkActualVersion();
signals:
    void sigVersionInfo(const QVariant& result);
private slots:
    void lastVersionRespond(const QVariant& rcvData);
private:
    bool compareVersion();

private:
    bool s_hasUpdate = false;
    QString m_urlPath = "";
    QString m_domain = "";
    QString m_httpPath = "";
    QString m_lastVersion = "";
    QString m_numberVersion = "";
    QString m_latest_url = "";
};

