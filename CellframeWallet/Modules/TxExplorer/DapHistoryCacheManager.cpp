#include "DapHistoryCacheManager.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QDateTime>
#include <QDebug>

#include "DapCoin.h"
#include "handlers/Factory/DapTaskRunner.h"
#include "node_globals/NodeGlobals.h"
#include "Helpers/CommandKeys.h"

DapHistoryCacheManager::DapHistoryCacheManager(QObject* parent)
    : QObject(parent)
    , m_timerHistoryUpdate(new QTimer(this))
    , m_alarmHistoryRequest(new QTimer(this))
{
    connect(m_timerHistoryUpdate, &QTimer::timeout,
            this, &DapHistoryCacheManager::onTimerHistoryUpdate, Qt::QueuedConnection);

    connect(m_alarmHistoryRequest, &QTimer::timeout,
            this, &DapHistoryCacheManager::onAlarmTimeout);
}

DapHistoryCacheManager::~DapHistoryCacheManager()
{
    m_timerHistoryUpdate->stop();
    m_alarmHistoryRequest->stop();
}

void DapHistoryCacheManager::setWalletInfoGetter(WalletInfoGetter getter)
{
    m_walletInfoGetter = std::move(getter);
}

void DapHistoryCacheManager::setCurrentWalletGetter(CurrentWalletGetter getter)
{
    m_currentWalletGetter = std::move(getter);
}

void DapHistoryCacheManager::setCurrentNetworkGetter(CurrentNetworkGetter getter)
{
    m_currentNetworkGetter = std::move(getter);
}

void DapHistoryCacheManager::setCurrentWallet(const QString& walletName)
{
    if(m_currentWalletName != walletName)
    {
        m_currentWalletName = walletName;
        m_processedNetworks.clear();
        m_isRequestInProgress = false;
    }
}

void DapHistoryCacheManager::onNodeModeChanged()
{
    m_walletCache.clear();
    clearCache();
}

void DapHistoryCacheManager::requestUpdate()
{
    if(m_isRequestInProgress)
    {
        return;
    }

    // Get current wallet name
    QString currentWallet = m_currentWalletGetter ? m_currentWalletGetter() : m_currentWalletName;
    if(currentWallet.isEmpty())
    {
        return;
    }

    if(m_currentWalletName != currentWallet)
    {
        m_currentWalletName = currentWallet;
        m_processedNetworks.clear();
    }

    if(!m_walletInfoGetter)
    {
        qWarning() << "[DapHistoryCacheManager] WalletInfoGetter not set";
        return;
    }

    const auto walletInfo = m_walletInfoGetter(m_currentWalletName);

    // Skip if wallet is not active or has no network info
    if(walletInfo.status == Dap::WalletStatus::NON_ACTIVE_KEY || walletInfo.walletInfo.isEmpty())
    {
        return;
    }

    requestNextNetwork();
}

void DapHistoryCacheManager::requestNextNetwork()
{
    QString network = getNextNetworkToUpdate();
    if(network.isEmpty())
    {
        // All networks processed, start timer for next update cycle
        startUpdateTimer();
        qDebug() << QString("[DapHistoryCacheManager] History survey for wallet %1 completed")
                        .arg(m_currentWalletName);
        m_processedNetworks.clear();
        emit historyUpdateCompleted();
        return;
    }

    if(!m_walletInfoGetter)
    {
        return;
    }

    const auto walletInfo = m_walletInfoGetter(m_currentWalletName);
    QString walletAddr = walletInfo.walletInfo.value(network).address;

    if(walletAddr.isEmpty())
    {
        startUpdateTimer();
        qWarning() << QString("[DapHistoryCacheManager] Wallet address not found. wallet: %1 network: %2")
                          .arg(m_currentWalletName, network);
        return;
    }

    QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL
                           ? Dap::NodeMode::LOCAL_MODE
                           : Dap::NodeMode::REMOTE_MODE;

    QVariantMap request =
    {
        {Dap::KeysParam::NETWORK_NAME, network},
        {Dap::KeysParam::WALLET_ADDRESS, walletAddr},
        {Dap::KeysParam::WALLET_NAME, m_currentWalletName},
        {Dap::KeysParam::NODE_MODE_KEY, nodeMode},
        {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
    };

    DapTaskRunner::run("DapGetWalletHistoryCommand", request,
                       this, &DapHistoryCacheManager::processHistoryResponse);

    stopUpdateTimer();
    m_alarmHistoryRequest->start(TIME_OUT_ALARM_HISTORY);
    m_isRequestInProgress = true;
}

QString DapHistoryCacheManager::getNextNetworkToUpdate()
{
    if(!m_walletInfoGetter)
    {
        return QString();
    }

    const auto walletInfo = m_walletInfoGetter(m_currentWalletName);
    auto netList = walletInfo.walletInfo.keys();

    if(m_processedNetworks.isEmpty())
    {
        if(!netList.isEmpty())
        {
            m_processedNetworks.append(netList.first());
            return netList.first();
        }
        return QString();
    }

    for(int i = 0; i < netList.size(); i++)
    {
        const QString& net = netList[i];
        if(!m_processedNetworks.contains(net) &&
            !walletInfo.walletInfo[net].address.isEmpty())
        {
            m_processedNetworks.append(net);
            return net;
        }
    }

    // All networks processed
    m_processedNetworks.clear();
    return QString();
}

void DapHistoryCacheManager::processHistoryResponse(const QVariant& rcvData)
{
    m_alarmHistoryRequest->stop();
    m_isRequestInProgress = false;

    auto historyByte = rcvData.toByteArray();
    QJsonDocument doc = QJsonDocument::fromJson(historyByte);

    if(!doc.isObject())
    {
        requestNextNetwork();
        return;
    }

    QJsonObject historyObject = doc.object();
    QString walletName = historyObject.value("walletName").toString();
    QString networkName = historyObject.value("networkName").toString();

    // Check if this is still the current wallet
    QString currentWallet = m_currentWalletGetter ? m_currentWalletGetter() : m_currentWalletName;
    if(currentWallet != walletName)
    {
        return;
    }

    auto& walletData = m_walletCache[walletName];
    auto& cachedResponse = walletData.responseCache[networkName];

    // Check if data actually changed
    if(cachedResponse == historyByte)
    {
        // Data unchanged, continue to next network
        requestNextNetwork();
        return;
    }

    // Update cache
    cachedResponse = historyByte;

    QJsonArray historyArray = historyObject.value("history").toArray();
    HistoryList resultList;

    int historySize = historyArray.size();
    for(int i = 0; i < historySize; i++)
    {
        resultList.append(parseHistoryItem(historyArray.at(i).toObject()));
    }

    walletData.history[networkName] = std::move(resultList);

    // Emit signal with full history for this wallet
    HistoryList fullHistory = getFullHistory(walletName);
    emit historyDataChanged(walletName, fullHistory);
    emit dataLoadStateChanged(true);

    // Continue to next network
    requestNextNetwork();
}

HistoryItem DapHistoryCacheManager::parseHistoryItem(const QJsonObject& value)
{
    HistoryItem item;

    item.value = value.value("value").toString();
    item.m_value = value.value("m_value").toString();
    item.m_token = value.value("m_token").toString();
    item.m_direction = value.value("m_direction").toString();
    item.x_value = value.value("x_value").toString();
    item.x_token = value.value("x_token").toString();
    item.x_direction = value.value("x_direction").toString();
    item.direction = value.value("direction").toString();
    item.token = value.value("token").toString();
    item.status = value.value("status").toString();
    item.address = value.value("address").toString();
    item.date_to_secs = value.value("date_to_secs").toString().toLongLong();
    item.date = value.value("date").toString();
    item.wallet_name = value.value("wallet_name").toString();
    item.network = value.value("network").toString();
    item.atom = value.value("atom").toString();
    item.tx_hash = value.value("tx_hash").toString();
    item.tx_status = value.value("tx_status").toString();
    item.queue_hash = value.value(Dap::KeysParam::HASH_QUEUE_KEY).toString();

    item.fee_token = value.value("fee_token").toString();
    item.fee_net = value.value("fee_net").toString();
    item.fee_validator = value.value("fee").toString();
    item.wallet_addr = value.value(Dap::JsonKeys::WALLET_ADDRESS).toString();

    Dap::Coin validatorFee(item.fee_validator);
    Dap::Coin networkFee(item.fee_net);
    Dap::Coin sumFee = validatorFee + networkFee;

    item.fee = sumFee.toCoinsString();

    QDateTime time = QDateTime::fromSecsSinceEpoch(item.date_to_secs);
    item.time = time.toString("hh:mm:ss");

    return item;
}

void DapHistoryCacheManager::clearCache()
{
    m_walletCache.clear();
    m_currentWalletName.clear();
    m_processedNetworks.clear();
    m_isRequestInProgress = false;
    emit cacheCleared();
}

void DapHistoryCacheManager::clearCacheForWallet(const QString& walletName)
{
    m_walletCache.remove(walletName);
    if(m_currentWalletName == walletName)
    {
        m_processedNetworks.clear();
        m_isRequestInProgress = false;
    }
}

void DapHistoryCacheManager::deleteNetworks(const QStringList& networks)
{
    for(auto& walletData : m_walletCache)
    {
        for(const auto& net : networks)
        {
            walletData.history.remove(net);
            walletData.responseCache.remove(net);
        }
    }
}

DapHistoryCacheManager::HistoryList DapHistoryCacheManager::getFullHistory(const QString& walletName) const
{
    HistoryList resultList;

    if(!m_walletCache.contains(walletName))
    {
        return resultList;
    }

    const auto& walletData = m_walletCache.value(walletName);
    for(const auto& netHistory : walletData.history)
    {
        for(const auto& item : netHistory)
        {
            resultList.append(item);
        }
    }

    // Sort by date descending
    std::sort(resultList.begin(), resultList.end(),
              [](const HistoryItem& a, const HistoryItem& b)
              {
                  return a.date_to_secs > b.date_to_secs;
              });

    return resultList;
}

bool DapHistoryCacheManager::hasCachedData(const QString& walletName) const
{
    if(!m_walletCache.contains(walletName))
    {
        return false;
    }
    return !m_walletCache.value(walletName).history.isEmpty();
}

bool DapHistoryCacheManager::hasCachedDataForNetwork(const QString& walletName, const QString& network) const
{
    if(!m_walletCache.contains(walletName))
    {
        return false;
    }
    return m_walletCache.value(walletName).history.contains(network);
}

void DapHistoryCacheManager::onTimerHistoryUpdate()
{
    requestUpdate();
}

void DapHistoryCacheManager::onAlarmTimeout()
{
    qWarning() << "[DapHistoryCacheManager] ALARM TIMEOUT - request took too long";
    m_isRequestInProgress = false;
    startUpdateTimer();
    requestUpdate();
}

void DapHistoryCacheManager::startUpdateTimer()
{
    m_timerHistoryUpdate->start(TIME_OUT_HISTORY_UPDATE);
}

void DapHistoryCacheManager::stopUpdateTimer()
{
    m_timerHistoryUpdate->stop();
}


