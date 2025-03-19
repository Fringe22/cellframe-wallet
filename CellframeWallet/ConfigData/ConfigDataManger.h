#ifndef CONFIGDATAMANGER_H
#define CONFIGDATAMANGER_H

#include <QObject>
#include <QSettings>

class ConfigDataManger : public QObject
{
    Q_OBJECT
public:
    explicit ConfigDataManger(QObject *parent = nullptr);
    ~ConfigDataManger();

    QSettings* getSettings() { return m_settings; }
    void migrateNativeToFile();
private:
    void migrateBrand(const QString& brand);
private:
    QSettings* m_settings = nullptr;
    const QString FILE_CONFIG_NAME = "config.conf";
    const QString DASHBOARD_BRAND = "Cellframe-Dashboard";
    const QString WALLET_BRAND = "Cellframe-Wallet";
    const QString ADDITIONAL_KEY = "-migrate";
};

#endif // CONFIGDATAMANGER_H
