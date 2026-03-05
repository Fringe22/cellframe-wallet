#include "CommandHelperController.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QDir>
#include <QDebug>
#include "Dispatcher/AppCommandRunner.h"
#include "DataManager/DapDataManager.h"
#include "DataManager/WalletInfo.h"
#include "DataManager/NetworkManager/DapNetworksManagerBase.h"
#include "DataManager/WalletsManager/DapWalletsManager.h"
#include "Helpers/DapPathDefines.h"

CommandHelperController::CommandHelperController(DapDataManager* dataManager, QObject *parent)
    : QObject(parent)
    , m_helpController(new HelpDictionaryController())
    , m_dictionaryService(new HelpDictionaryServiceController(this))
    , m_dataManager(dataManager)
{
    loadDictionary();
    collectData();

    if(m_dataManager && m_dataManager->getNetworkManager())
    {
        connect(m_dataManager->getNetworkManager(), &DapNetworksManagerBase::networkListChanged,
                this, &CommandHelperController::refreshData);
    }
    if(m_dataManager && m_dataManager->getWalletManager())
    {
        connect(m_dataManager->getWalletManager(), &DapWalletsManager::walletListChanged,
                this, &CommandHelperController::refreshData);
    }
    connect(m_dictionaryService, &HelpDictionaryServiceController::dictionaryNeedsUpdate,
            this, &CommandHelperController::requestHelpDictionary);
}

CommandHelperController::~CommandHelperController()
{
    delete m_helpController;
}

bool CommandHelperController::isDictionary()
{
    return m_helpController->isDictionary();
}

void CommandHelperController::tryListGetting(const QString& text, int cursorPosition)
{
    emit helpListGeted(m_helpController->getHelpList(text, cursorPosition));
}

void CommandHelperController::loadDictionary()
{
    QJsonDocument doc = m_dictionaryService->getJsonDictionary();
    if(!doc.isEmpty())
    {
        QString version = m_dictionaryService->getNodeVersion();
        qDebug() << "[CommandHelperController] loadDictionary: loaded from cache, version:"
                 << version;
        if(version != m_helpController->getNodeVersion())
        {
            m_helpController->setNodeVersion(version);
        }
        m_helpController->setDictionary(doc.object());
    }
    else
    {
        qDebug() << "[CommandHelperController] loadDictionary: no cache, requesting from node";
        requestHelpDictionary();
    }
}

void CommandHelperController::refreshData()
{
    collectData();
}

void CommandHelperController::requestHelpDictionary()
{
    if(m_dictionaryRequested)
    {
        qDebug() << "[CommandHelperController] requestHelpDictionary skipped (already requested)";
        return;
    }
    m_dictionaryRequested = true;

    QVariantMap params;

    AppCommandRunner::runSystem("DapHelpDictionaryCommand", params,
        this, &CommandHelperController::onHelpDictionaryReceived);
}

void CommandHelperController::onHelpDictionaryReceived(const QVariant& result)
{
    m_dictionaryRequested = false;

    QByteArray rawBytes = result.toByteArray();
    qDebug() << "[CommandHelperController] onHelpDictionaryReceived, bytes:"
             << rawBytes.size() << "type:" << result.typeName();

    if(rawBytes.isEmpty())
    {
        qWarning() << "[CommandHelperController] Empty result from DapHelpDictionaryCommand";
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(rawBytes);
    if(doc.isNull() || !doc.isObject())
    {
        qWarning() << "[CommandHelperController] Failed to parse JSON, isNull:"
                   << doc.isNull() << "first 200 bytes:"
                   << rawBytes.left(200);
        return;
    }

    QJsonObject rootObj = doc.object();
    qDebug() << "[CommandHelperController] Root keys:" << rootObj.keys();

    // Set node version BEFORE building dictionary (buildAndSave requires it)
    QString nodeVersion = rootObj["nodeVersion"].toString();
    qDebug() << "[CommandHelperController] nodeVersion:" << nodeVersion;

    if(!nodeVersion.isEmpty())
    {
        m_dictionaryService->setNodeVersion(nodeVersion, false);
    }

    // Build dictionary from raw help data
    QJsonObject helpDataObj = rootObj["helpData"].toObject();
    qDebug() << "[CommandHelperController] helpData commands:" << helpDataObj.size();

    if(!helpDataObj.isEmpty())
    {
        QMap<QString, QString> rawData;
        for(auto it = helpDataObj.begin(); it != helpDataObj.end(); ++it)
        {
            rawData.insert(it.key(), it.value().toString());
        }

        QJsonDocument dictDoc = m_dictionaryService->buildDictionaryFromRawData(rawData);
        qDebug() << "[CommandHelperController] Dictionary built, isEmpty:"
                 << dictDoc.isEmpty();

        if(!dictDoc.isEmpty())
        {
            m_helpController->setNodeVersion(nodeVersion);
            m_helpController->setDictionary(dictDoc.object());
            qDebug() << "[CommandHelperController] Dictionary set, isDictionary:"
                     << m_helpController->isDictionary();
        }
        else
        {
            qWarning() << "[CommandHelperController] buildDictionaryFromRawData returned empty,"
                       << "nodeVersion on service:" << m_dictionaryService->getNodeVersion();
        }
    }

    // Store chains and mempool tokens from command result
    if(rootObj.contains("chains"))
    {
        m_chainsData = rootObj["chains"].toObject();
        qDebug() << "[CommandHelperController] chains networks:" << m_chainsData.size();
    }
    if(rootObj.contains("mempoolTokens"))
    {
        m_mempoolTokensData = rootObj["mempoolTokens"].toObject();
        qDebug() << "[CommandHelperController] mempoolTokens networks:"
                 << m_mempoolTokensData.size();
    }

    collectData();
}

void CommandHelperController::collectData()
{
    auto stringListToJson = [](const QStringList& list) -> QJsonArray
    {
        QJsonArray jsonArray;
        for(const QString& str : list)
        {
            jsonArray.append(str);
        }
        return jsonArray;
    };

    QJsonObject data;

    // Wallets from DapDataManager
    QStringList walletList;
    QStringList nodeWalletList;
    if(m_dataManager && m_dataManager->getWalletManager())
    {
        const auto& walletsInfo = m_dataManager->getWalletManager()->getWalletsInfo();
        for(auto it = walletsInfo.begin(); it != walletsInfo.end(); ++it)
        {
            walletList.append(it.key());

            if(it.value().isNodeWallet)
                nodeWalletList.append(it.key());
        }
    }
    data["wallets"] = stringListToJson(walletList);
    data["nodeWallets"] = stringListToJson(nodeWalletList);

    // Networks from DapDataManager
    QStringList netlist;
    if(m_dataManager && m_dataManager->getNetworkManager())
    {
        netlist = m_dataManager->getNetworkManager()->getNetworkList();
    }
    data["networks"] = stringListToJson(netlist);

    // Certificates from file system
    QStringList pubCertName;
    QStringList privCertName;
    {
        QDir pubDir(QString::fromStdString(Dap::UiSdkDefines::CellframeNode::SHARE_CA_DIR));
        pubDir.setFilter(QDir::Files | QDir::Hidden);
        QStringList files = pubDir.entryList();
        for(int i = 0; i < files.length(); ++i)
        {
            QString s = files[i].remove(".dcert");
            if(s != "." && s != "..")
                pubCertName.append(s);
        }

        QDir privDir(QString::fromStdString(Dap::UiSdkDefines::CellframeNode::DEFAULT_CA_DIR));
        privDir.setFilter(QDir::Files | QDir::Hidden);
        files = privDir.entryList();
        for(int i = 0; i < files.length(); ++i)
        {
            QString s = files[i].remove(".dcert");
            if(s != "." && s != "..")
                privCertName.append(s);
        }
    }
    data["pubCertName"] = stringListToJson(pubCertName);
    data["privCertName"] = stringListToJson(privCertName);

    // Chains from command result
    {
        auto mapStrLToJson = [&stringListToJson](const QJsonObject& chainsObj) -> QJsonArray
        {
            QJsonArray jsonArray;
            for(auto it = chainsObj.begin(); it != chainsObj.end(); ++it)
            {
                QJsonObject tmpObject;
                tmpObject["key"] = it.key();
                QStringList chainList;
                QJsonArray arr = it.value().toArray();
                for(int i = 0; i < arr.size(); ++i)
                {
                    chainList.append(arr[i].toString());
                }
                QJsonArray chainJsonArr;
                for(const QString& c : chainList)
                    chainJsonArr.append(c);
                tmpObject["data"] = chainJsonArr;
                jsonArray.append(std::move(tmpObject));
            }
            return jsonArray;
        };
        data["chains"] = mapStrLToJson(m_chainsData);
    }

    // Tokens per wallet+network from DapDataManager
    {
        QMap<QPair<QString, QString>, QStringList> tokensTicker;
        if(m_dataManager && m_dataManager->getWalletManager())
        {
            const auto& walletsInfo = m_dataManager->getWalletManager()->getWalletsInfo();
            for(auto wIt = walletsInfo.begin(); wIt != walletsInfo.end(); ++wIt)
            {
                const CommonWallet::WalletInfo& info = wIt.value();
                for(auto nIt = info.walletInfo.begin(); nIt != info.walletInfo.end(); ++nIt)
                {
                    const CommonWallet::WalletNetworkInfo& netInfo = nIt.value();
                    QStringList listTicker;
                    for(const auto& token : netInfo.networkInfo)
                    {
                        if(!token.ticker.isEmpty())
                        {
                            listTicker.append(token.ticker);
                        }
                    }
                    if(!listTicker.isEmpty())
                    {
                        tokensTicker.insert({wIt.key(), nIt.key()}, listTicker);
                    }
                }
            }
        }

        auto mapTokenToJson = [&stringListToJson](const QMap<QPair<QString, QString>, QStringList>& tickers) -> QJsonArray
        {
            QJsonArray jsonArray;
            QMapIterator<QPair<QString, QString>, QStringList> it(tickers);
            while(it.hasNext())
            {
                it.next();
                QJsonObject tmpObject;
                tmpObject["wallet"] = it.key().first;
                tmpObject["network"] = it.key().second;
                tmpObject["data"] = stringListToJson(it.value());
                jsonArray.append(std::move(tmpObject));
            }
            return jsonArray;
        };

        data["tokensTicker"] = mapTokenToJson(tokensTicker);
    }

    // Mempool tokens from command result
    {
        auto mapStrLToJson = [&stringListToJson](const QJsonObject& tokensObj) -> QJsonArray
        {
            QJsonArray jsonArray;
            for(auto it = tokensObj.begin(); it != tokensObj.end(); ++it)
            {
                QJsonObject tmpObject;
                tmpObject["key"] = it.key();
                QStringList tokenList;
                QJsonArray arr = it.value().toArray();
                for(int i = 0; i < arr.size(); ++i)
                {
                    tokenList.append(arr[i].toString());
                }
                QJsonArray tokenJsonArr;
                for(const QString& t : tokenList)
                    tokenJsonArr.append(t);
                tmpObject["data"] = tokenJsonArr;
                jsonArray.append(std::move(tmpObject));
            }
            return jsonArray;
        };
        data["mempoolTokensTicker"] = mapStrLToJson(m_mempoolTokensData);
    }

    m_helpController->setData(data);
}
