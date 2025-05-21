#include "ConfigDataManger.h"
#include "DapWalletPathDefines.h"

#define DEBUG qDebug() << "[ConfigDataManger]"

ConfigDataManger::ConfigDataManger(QObject *parent)
    : QObject{parent}
{
    m_settings = new QSettings(Dap::WalletDefines::WalletStorage::DATA_PATH + "/"  + FILE_CONFIG_NAME, QSettings::IniFormat);
}

ConfigDataManger::~ConfigDataManger()
{
    delete m_settings;
}

void ConfigDataManger::migrateNativeToFile()
{
    DEBUG << "file " << m_settings->fileName();
    m_settings->setFallbacksEnabled(false);
    DEBUG << "current keys " << m_settings->allKeys();
    m_settings->sync();
    if(!m_settings->contains(DASHBOARD_BRAND + ADDITIONAL_KEY))
    {
        migrateBrand(DASHBOARD_BRAND);
    }
    if(!m_settings->contains(WALLET_BRAND + ADDITIONAL_KEY))
    {
        migrateBrand(WALLET_BRAND);
    }
}

void ConfigDataManger::migrateBrand(const QString& brand)
{

#ifdef Q_OS_MACOS
    QSettings* brandSettings = new QSettings("cellframe.net", brand);
#else
    QSettings* brandSettings = new QSettings("Cellframe Network", brand);
#endif
    brandSettings->setFallbacksEnabled(false);
    DEBUG << "file " << brandSettings->fileName();
    QStringList keysBrand = brandSettings->allKeys();

    DEBUG << "brand "<< brand <<" keys " << keysBrand;
    for(const auto& key: keysBrand)
    {
        if(m_settings->contains(key))
        {
            continue;
        }
        m_settings->setValue(key, brandSettings->value(key));
    }
    m_settings->sync();
    m_settings->setValue(brand + ADDITIONAL_KEY, "");
    DEBUG << QString("Migration %1 was successful.").arg(brand);
}
