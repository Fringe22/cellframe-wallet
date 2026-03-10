#ifndef DAPWALLETPATHDEFINES_H
#define DAPWALLETPATHDEFINES_H

#include <QString>
#include "Helpers/DapPathDefines.h"

namespace Dap
{

namespace WalletDefines
{

struct DApps
{
static const QString PLUGINS_CONFIG;
static const QString PLUGINS_PATH;
static const QString PLUGINS_DOWNLOAD_PATH;
};

struct WalletStorage
{
static const QString STORAGE_PATH;
static const QString DATA_PATH;
static const QString LOG_PATH;
static const QString DAPPS_PATH;
static const QString DAPPS_DOWNLOAD_PATH;
static const QString WALLET_PATH;
static const QString WALLET_NODE_PATH;
static const QString DEFAULT_CA_DIR;
static const QString SHARE_CA_DIR;
};

}

}

#endif // DAPWALLETPATHDEFINES_H
