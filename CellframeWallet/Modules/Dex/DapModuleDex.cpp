#include "NodeGlobals.h"
#include "DapModuleDex.h"
#include <QJsonObject>
#include <QQmlContext>
#include <QRegularExpression>
#include <QDateTime>
#include "../DapTypes/DapCoin.h"
#include "DapDataManager.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "DapWalletPathDefines.h"
#include "handlers/Core/SessionRegistry.h"

DapModuleDex::DapModuleDex(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_tokenPairsModel(new DapTokenPairModel())
    , m_ordersModel(new DapOrderHistoryModel())
    , m_proxyModel(new OrdersHistoryProxyModel())
    , m_tokenPairsProxyModel(new TokenPairsProxyModel())
    , m_netListModel(new DapStringListModel())
    , m_rightPairListModel(new DapStringListModel())
    , m_stockDataWorker(new StockDataWorker(m_modulesCtrl->getAppEngine()->rootContext(), this))
    , m_DEXTokenModel(new DapTokensWalletModel())
    , m_tokenFilterModelDEX(new TokenProxyModel())
    , m_allTakenPairsUpdateTimer(new QTimer())
    , m_curentTokenPairUpdateTimer(new QTimer())
    , m_ordersHistoryUpdateTimer(new QTimer())
    , m_txListUpdateTimer(new QTimer())
{
    m_tokenPairsProxyModel->setSourceModel(m_tokenPairsModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("modelTokenPair", m_tokenPairsProxyModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("ordersModelNonFilter", m_ordersModel);
    m_proxyModel->setSourceModel(m_ordersModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("ordersModel", m_proxyModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("dexNetModel", m_netListModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("dexRightPairModel", m_rightPairListModel);
    m_tokenFilterModelDEX->setSourceModel(m_DEXTokenModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("dexTokenModel", m_tokenFilterModelDEX);


    m_proxyModel->setIsHashCallback([this](const QString& hash) -> bool
    {
        QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
        if(!m_txListsforWallet.contains(walletName))
        {
            return false;
        }

        if(m_txListsforWallet[walletName].contains(hash))
        {
            return true;
        }

        return false;
    });
    onInit();
}

DapModuleDex::~DapModuleDex()
{
    delete m_tokenPairsModel;
    delete m_ordersModel;
    delete m_proxyModel;
    delete m_netListModel;
    delete m_stockDataWorker;
    delete m_allTakenPairsUpdateTimer;
    delete m_curentTokenPairUpdateTimer;
    delete m_ordersHistoryUpdateTimer;
    delete m_txListUpdateTimer;
}

void DapModuleDex::slotUpdateData()
{
    m_tokenPairsModel->clear();
    m_ordersModel->clear();
    m_netListModel->clear();
}

void DapModuleDex::onInit()
{
    auto* walletsManager = getWalletManager();

    connect(walletsManager, &DapWalletsManager::walletInfoChanged, this, &DapModuleDex::walletInfoChangedSlot);
    connect(walletsManager, &DapWalletsManager::currentWalletChanged, this, &DapModuleDex::currentWalletChangedSlot);

    connect(walletsManager, &DapWalletsManager::walletAllAddressesAssigned, this, [this] (const QString& walletName){
        auto* walletsManager = getWalletManager();
        if(!walletsManager)
        {
            return;
        }
        QString currentWallet = walletsManager->getCurrentWallet().second;
        if(currentWallet != walletName) return;
        requestTXList();
    });

    // connect(m_modulesCtrl, &DapModulesController::initDone, this, &DapModuleDex::startInitData);
    connect(m_allTakenPairsUpdateTimer, &QTimer::timeout, this, &DapModuleDex::requestTokenPairs);
    connect(m_curentTokenPairUpdateTimer, &QTimer::timeout, this, &DapModuleDex::requestCurrentTokenPairs);
    connect(m_ordersHistoryUpdateTimer, &QTimer::timeout, this, &DapModuleDex::requestHistoryOrders);
    connect(m_txListUpdateTimer, &QTimer::timeout, this, &DapModuleDex::requestTXList);
    connect(this, &DapModuleDex::txListChanged, m_proxyModel, &OrdersHistoryProxyModel::tryUpdateFilter);
}

void DapModuleDex::currentWalletChangedSlot()
{
    setWalletInfoIsLoad(false);
    requestTXList();
    requestHistoryOrders();
    updateBalance();
    updateDexTokenModel();
    m_proxyModel->tryUpdateFilter();
}

void DapModuleDex::walletInfoChangedSlot(const QString &walletName, const QString &networkName)
{
    Q_UNUSED(walletName)

    if(walletName != getCurrentWallet().second)
        return;

    if(networkName == m_currentNetwork)
    {
        updateBalance();
    }
    updateDexTokenModel();
}

bool DapModuleDex::isCurrentPair()
{
    if(m_currentPair.displayText.isEmpty() || m_currentPair.network.isEmpty())
    {
        return false;
    }
    return true;
}

void DapModuleDex::startInitData()
{
    requestTokenPairs();
}

void DapModuleDex::respondTokenPairs(const QVariant &rcvData)
{
    m_isSandDapGetXchangeTokenPair = false;
    QByteArray rcvResult = convertJsonResult(rcvData.toByteArray());
    if(m_tokenPairsCash != rcvResult)
    {
        m_tokenPairsCash = rcvResult;
    }
    else
    {
        emit initRequestCompleted();
        return;
    }

    QJsonArray tokenPairsArray = QJsonDocument::fromJson(rcvResult).array();
    if(tokenPairsArray.isEmpty())
    {
        emit initRequestCompleted();
        return;
    }

    bool isFirstUpdate = m_tokensPair.isEmpty();

    m_tokensPair.clear();
    QStringList netList = {};

    for(const QJsonValue& value: tokenPairsArray)
    {
        DEX::InfoTokenPair tmpPair;
        QJsonObject pairObject = value.toObject();

        tmpPair.token1  = pairObject[Dap::KeysParam::TOKEN_FROM].toString();
        tmpPair.token2  = pairObject[Dap::KeysParam::TOKEN_TO].toString();
        tmpPair.rate    = "-";
        tmpPair.network = pairObject["network"].toString();
        tmpPair.displayText = tmpPair.token1 + "/" + tmpPair.token2;

        //Filtring m-tokens, BUSD and USDT
        if(tmpPair.token1 == "BUSD"     ||
           tmpPair.token2 == "BUSD"     ||
           tmpPair.token1 == "USDT"     ||
           tmpPair.token2 == "USDT"     ||
           tmpPair.token1.contains("m") ||
           tmpPair.token2.contains("m"))
        {
            continue;
        }
        //******************************//

        if(!netList.contains(tmpPair.network))
        {
            netList.append(tmpPair.network);
        }

        m_tokensPair.append(std::move(tmpPair));
    }
    netList.sort();
    bool isNetChanged = !m_currentPair.network.isEmpty() && !netList.contains(m_currentPair.network);
    if(isNetChanged)
    {
        m_currentPair.reset();
        m_currentPair.network.clear();
    }

    m_netListModel->setStringList(std::move(netList));
    if(m_currentPair.displayText.isEmpty() && !m_tokensPair.isEmpty())
    {
        setCurrentTokenPair(m_tokensPair.first().displayText, m_tokensPair.first().network);
        if(isNetChanged)
        {
            m_tokenPairsProxyModel->setNetworkFilter(m_currentPair.network);
            emit currentNetworkChanged();
        }
    }
    updateTokenModels();

    if(!m_ordersHistoryCash.isEmpty() && isFirstUpdate)
    {
        setOrdersHistory(m_ordersHistoryCash);
    }

    if(isFirstUpdate)
        DapModuleDex::setNetworkFilterText(netList.first());

    emit dexNetListChanged();
    emit initRequestCompleted();
}

void DapModuleDex::updateTokenModels()
{
    m_tokenPairsModel->updateModel(m_tokensPair);
}

void DapModuleDex::respondCurrentTokenPairs(const QVariant &rcvData)
{
    emit initRequestCompleted();

    m_isSandXchangeTokenPriceAverage = false;
    auto resultObject = QJsonDocument::fromJson(rcvData.toByteArray()).object();

    QJsonObject tokenPairObject = resultObject["result"].toObject();
    if(tokenPairObject.isEmpty())
    {
        return;
    }
    if(!tokenPairObject.contains(Dap::KeysParam::TOKEN_FROM) ||
        !tokenPairObject.contains(Dap::KeysParam::TOKEN_TO) ||
        !tokenPairObject.contains(Dap::KeysParam::NETWORK_NAME) ||
        !tokenPairObject.contains(Dap::KeysParam::RATE))
    {
        qWarning() << "[respondCurrentTokenPairs] there have been changes in the response of the DapGetXchangeTokenPriceAverage command.";
        return;
    }
    QString pairName = tokenPairObject[Dap::KeysParam::TOKEN_FROM].toString() + "/" + tokenPairObject[Dap::KeysParam::TOKEN_TO].toString();

    if(m_currentPair.displayText == pairName)
    {
        QString rate = tokenPairObject["rate"].toString();
        if(rate != m_currentPair.rate)
        {
            m_currentPair.rate = tokenPairObject["rate"].toString();
            m_currentPair.rate_double = m_currentPair.rate.toDouble();
            workersUpdate();
        }
        QString time = tokenPairObject["time"].toString();

        m_stockDataWorker->getCandleChartWorker()->respondCurrentTokenPairs({{time, m_currentPair.rate}});
        m_currentPair.isDataReady = true;
        currentRateFirstTimeSlot();
        emit isReadyDataPairChanged();
        emit currentTokenPairInfoChanged();

        // Rate is ready from current token pairs request, update order book status
        m_rateReady = true;
        updateOrderBookLoadStatus();

        // Update last update time for main screen
        m_mainLastUpdateTime = QDateTime::currentDateTime().toString("HH:mm");
        emit mainLastUpdateTimeChanged();
    }
}

void DapModuleDex::respondTokenPairsHistory(const QVariant &rcvData)
{
    emit initRequestCompleted();

    auto resultObject = QJsonDocument::fromJson(rcvData.toByteArray()).object();
    QJsonObject tokenHistoryObject = resultObject["result"].toObject();
    if(tokenHistoryObject.isEmpty())
    {
        return;
    }
    if(!tokenHistoryObject.contains("history") || !tokenHistoryObject.contains(Dap::KeysParam::TOKEN_FROM)
        ||!tokenHistoryObject.contains(Dap::KeysParam::TOKEN_TO) ||!tokenHistoryObject.contains(Dap::KeysParam::NETWORK_NAME))
    {
        qWarning() << "[respondHistoryTokenPairs] The signature of the story has probably changed";
        return;
    }
    if(m_currentPair.network != tokenHistoryObject[Dap::KeysParam::NETWORK_NAME].toString()
            || m_currentPair.token1 != tokenHistoryObject[Dap::KeysParam::TOKEN_FROM].toString()
            || m_currentPair.token2 != tokenHistoryObject[Dap::KeysParam::TOKEN_TO].toString())
    {
        qDebug() << "[respondHistoryTokenPairs] The current pair has changed. The story is rejected";
        return;
    }

    m_requestHistoryPair.clear();

    m_stockDataWorker->getCandleChartWorker()->respondTokenPairsHistory(tokenHistoryObject["history"].toArray());

    setDataIsLoad(true);

    // Rate is ready from history, update order book status
    m_rateReady = true;
    updateOrderBookLoadStatus();
}

void DapModuleDex::respondTxList(const QVariant &rcvData)
{
    QByteArray data = rcvData.toByteArray();
    if(data == m_txListCash)
    {
        return;
    }
    else
    {
        m_txListCash = data;
    }

    auto resultObject = QJsonDocument::fromJson(data).object();

    QJsonObject object = resultObject["result"].toObject();
    QString walletName = object["walletName"].toString();
    QJsonArray list = object["orderList"].toArray();
    QSet<QString> result;
    for(const auto& item: list)
    {
        QJsonObject itemObject = item.toObject();
        QString hash = itemObject["hash"].toString();
        result.insert(hash);
    }
    if(m_txListsforWallet.contains(walletName))
    {
        m_txListsforWallet[walletName].clear();
    }
    m_txListsforWallet.insert(walletName, result);
    m_proxyModel->tryUpdateFilter();
    emit txListChanged();
}

void DapModuleDex::respondOrdersHistory(const QVariant &rcvData)
{
    emit initRequestCompleted();

    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());
    if(byteArrayData == m_ordersHistoryCash)
    {
        return;
    }
    m_ordersHistoryCash = byteArrayData;
    //TODO: For optimization, it will be necessary to remove unnecessary models.
    setOrdersHistory(byteArrayData);
    m_stockDataWorker->getOrderBookWorker()->setCurrentRate(m_currentPair.rate);
    m_stockDataWorker->getOrderBookWorker()->setBookModel(std::move(byteArrayData));

    // Update last update time for orders
    m_ordersLastUpdateTime = QDateTime::currentDateTime().toString("HH:mm");
    emit ordersLastUpdateTimeChanged();

    // Orders data is ready, update order book status
    m_ordersReady = true;
    updateOrderBookLoadStatus();
}

void DapModuleDex::setOrdersHistory(const QByteArray& data)
{
    QJsonDocument document = QJsonDocument::fromJson(data);
    if(!document.isObject())
    {
        return;
    }
    m_ordersHistory.clear();
    auto object = document.object();
    auto keys = object.keys();
    QStringList listPairs = {"All pairs"};
    for(const auto& netName: keys)
    {
        for(const auto& orderValue: object[netName].toArray())
        {
            auto order = orderValue.toObject();
            DEX::Order tmpData;
            tmpData.amount = order["amount"].toString();
            tmpData.hash = order["order_hash"].toString();

            tmpData.amountDatoshi = order["amount_datoshi"].toString();

            tmpData.time = order["created"].toString();
            tmpData.unixTime = order["created_unix"].toString();
            tmpData.filled = order["filled"].toString();
            tmpData.status = order["status"].toString();

            QString sellToken = order["sell_token"].toString();
            QString buyToken = order["buy_token"].toString();
            QString network = order["network"].toString();
            QString amountToken = order["amount_token"].toString();
            QString rate = order["rate"].toString();
            tmpData.sellTokenOrigin = sellToken;
            tmpData.buyTokenOrigin = buyToken;
            tmpData.rateOrigin = rate;

            tmpData.network = network;

            tmpData.sellToken = sellToken;
            tmpData.buyToken = buyToken;
            if(isPair(buyToken, sellToken, network) == DapModuleDex::PairFoundResultType::IS_MIRROR_PAIR)
            {
                tmpData.rate = invertValue(rate);
                tmpData.side = "Sell";
            }
            else
            {
                listPairs.append(tmpData.buyToken + "/" + tmpData.sellToken);
                tmpData.rate = rate;
                tmpData.side = "Buy";
            }


            m_ordersHistory.append(std::move(tmpData));
        }
    }
    m_rightPairListModel->setStringList(std::move(listPairs));

    std::sort(m_ordersHistory.begin(), m_ordersHistory.end(), [](const DEX::Order& left, const DEX::Order& right){
        Dap::Coin first(left.rate.toStdString());
        Dap::Coin second(right.rate.toStdString());
        return first > second;
    });

    m_ordersModel->updateModel(m_ordersHistory);
    emit orderHistoryChanged();
}

DapModuleDex::PairFoundResultType DapModuleDex::isPair(const QString& token1, const QString& token2, const QString& network)
{
    if(m_tokensPair.isEmpty())
    {
        return DapModuleDex::PairFoundResultType::BASE_IS_EMPTY;
    }

    for(const auto& pair: std::as_const(m_tokensPair))
    {
        if(pair.network != network)
        {
            continue;
        }
        if(pair.token1 == token1 && pair.token2 == token2)
        {
            return DapModuleDex::PairFoundResultType::IS_PAIR;
        }
        if(pair.token1 == token2 && pair.token2 == token1)
        {
            return DapModuleDex::PairFoundResultType::IS_MIRROR_PAIR;
        }
    }

    // qDebug() << QString("isPair() The pair %1 is not found").arg(token1 + "/" + token2);
    return DapModuleDex::PairFoundResultType::NO_PAIR;
}

QString DapModuleDex::invertValue()
{
    if(m_currantPriceForCreate.isEmpty() || m_currantPriceForCreate == "0.0" || m_currantPriceForCreate == "0")
    {
        return "0.0";
    }
    if(!m_currantPriceForCreate.contains('.'))
    {
        m_currantPriceForCreate.append(".0");
    }

    Dap::Coin one("1.0");
    Dap::Coin price(m_currantPriceForCreate.toStdString());
    QString result = QString::fromStdString((one/price).toCoinsString());
    return result;
}

QString DapModuleDex::invertValue(const QString& price)
{
    if(price.isEmpty() || price == "0.0" || price == "0")
    {
        return "0.0";
    }
    QString resPrice(price);
    if(!price.contains('.'))
    {
        resPrice.append(".0");
    }
    else
    {
        auto list = price.split(".");
        if(list[0].isEmpty())
        {
            resPrice = "0." + list[1];
        }
        else if(list[1].isEmpty())
        {
            resPrice = list[0] + ".0";
        }
    }

    Dap::Coin oneVal("1.0");
    Dap::Coin priceVal(resPrice.toStdString());
    return roundCoins(QString::fromStdString((oneVal/priceVal).toCoinsString()));
}

QString DapModuleDex::roundCoins(const QString& str)
{
    QString result;

    auto match = QRegularExpression(R"((\d+\.\d*?)0{3,}\d{1,17}$)").match(str);
    if(match.hasMatch())
    {
        result = match.captured(1);
    }

    if(result.isEmpty() )
    {
        auto match9 = QRegularExpression(R"(\.(9*(9|8){1}){2,17}$)").match(str);
        if(match9.hasMatch())
        {
            auto list = str.split('.');
            qint64 val = list[0].toInt();
            val++;
            result = QString::number(val) + ".0";
            return result;
        }
    }

    if(result.isEmpty() || result == "0.")
    {
        return str;
    }

    if(result[result.size()-1] == '.')
    {
        result.append('0');
        return result;
    }
    return result;
}

QString DapModuleDex::multCoins(const QString& a, const QString& b)
{
    if(a.isEmpty() || a == "0.0" || a == "0")
    {
        return "0.0";
    }
    QString resA(a);
    if(!resA.contains('.'))
    {
        resA.append(".0");
    }
    else if(resA[resA.size()-1] == '.')
    {
        resA.append("0");
    }

    if(b.isEmpty() || b == "0.0" || b == "0")
    {
        return "0.0";
    }
    QString resB(b);
    if(!resB.contains('.'))
    {
        resB.append(".0");
    }
    else if(resB[resB.size()-1] == '.')
    {
        resB.append("0");
    }

    Dap::Coin oneVal(resA.toStdString());
    Dap::Coin twoVal(resB.toStdString());
    return roundCoins(QString::fromStdString((oneVal * twoVal).toCoinsString()));
}

QString DapModuleDex::divCoins(const QString& a, const QString& b)
{
    if(a.isEmpty() || a == "0.0" || a == "0")
    {
        return "0.0";
    }
    QString resA(a);
    if(!resA.contains('.'))
    {
        resA.append(".0");
    }
    else if(resA[resA.size()-1] == '.')
    {
        resA.append("0");
    }

    if(b.isEmpty() || b == "0.0" || b == "0")
    {
        return "0.0";
    }

    QString resB(b);
    if(!resB.contains('.'))
    {
        resB.append(".0");
    }
    else if(resB[resB.size()-1] == '.')
    {
        resB.append("0");
    }
    Dap::Coin oneVal(resA.toStdString());
    Dap::Coin twoVal(resB.toStdString());
    return roundCoins(QString::fromStdString((oneVal / twoVal).toCoinsString()));
}

QString DapModuleDex::minusCoins(const QString& a, const QString& b)
{
    if(a.isEmpty() || a == "0.0" || a == "0")
    {
        return "0.0";
    }
    QString resA(a);
    if(!resA.contains('.'))
    {
        resA.append(".0");
    }
    else if(resA[resA.size()-1] == '.')
    {
        resA.append("0");
    }

    if(b.isEmpty() || b == "0.0" || b == "0")
    {
        return a;
    }
    QString resB(b);
    if(!resB.contains('.'))
    {
        resB.append(".0");
    }
    else if(resB[resB.size()-1] == '.')
    {
        resB.append("0");
    }
    Dap::Coin oneVal(resA.toStdString());
    Dap::Coin twoVal(resB.toStdString());
    return roundCoins(QString::fromStdString((oneVal - twoVal).toCoinsString()));
}

int DapModuleDex::diffNumber(const QString& a, const QString& b)
{
    // 2 - bigger
    // 1 - equally
    // 0 - less
    if(a.isEmpty() || a == "0.0" || a == "0")
    {
        return 0;
    }
    QString resA(a);
    if(!resA.contains('.'))
    {
        resA.append(".0");
    }
    else if(resA[resA.size()-1] == '.')
    {
        resA.append("0");
    }

    if(b.isEmpty() || b == "0.0" || b == "0")
    {
        return 0;
    }
    QString resB(b);
    if(!resB.contains('.'))
    {
        resB.append(".0");
    }
    else if(resB[resB.size()-1] == '.')
    {
        resB.append("0");
    }

    Dap::Coin oneVal(resA.toStdString());
    Dap::Coin twoVal(resB.toStdString());
    if(oneVal > twoVal) return 2;
    else if(oneVal == twoVal) return 1;
    else return 0;
}

QString DapModuleDex::tryCreateOrder(bool isSell, const QString& price, const QString& amount, const QString& fee)
{
    auto checkValue = [](const QString& str) -> QString
    {
        if(str.isEmpty())
        {
            return str;
        }
        QString result = str;
        if(!str.contains('.'))
        {
            result.append(".0");
        }
        return result;
    };

    if(m_ordersModel)
    {
        QString tokenSell = isSell ? m_currentPair.token1 : m_currentPair.token2;
        QString tokenBuy = !isSell ? m_currentPair.token1 : m_currentPair.token2;
        QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
        QString amountOrder = checkValue(amount);
        QString feeOrder = checkValue(fee);
        if(feeOrder == "0.0")
        {
            qWarning() << "[DapModuleDex] The validator's commission is zero. Valur: " << fee;
            feeOrder = "0.05";
        }
        QString priceOrder = checkValue(price);

        auto& model = m_ordersModel->getListModel();


        auto suitableOrder = std::find_if(model.begin(), model.end(), [&](const DapOrderHistoryModel::Item& item){
            if(item.status == "CLOSED")
            {
                return false;
            }
            if(item.tokenSell != tokenBuy || item.tokenBuy != tokenSell || item.network != m_currentPair.network)
            {
                return false;
            }
            if(item.price != priceOrder)
            {
                return false;
            }

            Dap::Coin itemDatoshi(item.amount.toStdString());
            Dap::Coin currantDatoshi(amountOrder.toStdString());
            if(itemDatoshi >= currantDatoshi)
            {
                qInfo() << "HASH: " << item.hash;
                return true;
            }

            return false;
        });

        Dap::Coin amount256(amountOrder.toStdString());
        QString amountDatoshi = QString::fromStdString(amount256.toDatoshiString());
        Dap::Coin feeInt(feeOrder.toStdString());
        QString feeDatoshi = QString::fromStdString(feeInt.toDatoshiString());
        if(isSell)
        {
            priceOrder = invertValue(priceOrder);
        }

        if(suitableOrder == model.end())
        {
            auto& wallets = getWalletManager()->getWalletsInfo();
            QString path = wallets.value(walletName).path;
            QString nodeMode = DapNodeMode::getNodeModeString();
            QVariantMap request = {
                {Dap::KeysParam::NETWORK_NAME, m_currentPair.network}
                ,{Dap::KeysParam::WALLET_NAME, walletName}
                ,{Dap::KeysParam::TOKEN_SELL, tokenSell}
                ,{Dap::KeysParam::TOKEN_BUY, tokenBuy}
                ,{Dap::KeysParam::AMOUNT, amountDatoshi}
                ,{Dap::KeysParam::FEE, feeDatoshi}
                ,{Dap::KeysParam::RATE, priceOrder}
                ,{Dap::KeysParam::NODE_MODE_KEY, nodeMode}
                ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
                ,{Dap::KeysParam::WALLET_PATH, path}
                ,{Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH}
            };
            requestOrderCreate(request);
        }
        else
        {
            QVariantMap request = {
                {Dap::KeysParam::TX_HASH, suitableOrder->hash}
                ,{Dap::KeysParam::NETWORK_NAME, m_currentPair.network}
                ,{Dap::KeysParam::WALLET_NAME, walletName}
                ,{Dap::KeysParam::AMOUNT, amountDatoshi}
                ,{Dap::KeysParam::FEE, feeDatoshi}
                ,{Dap::KeysParam::TOKEN_NAME, tokenSell}
                ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
                ,{Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH}
            };
            requestOrderPurchase(request);
        }

    }
    return "OK";
}

QString DapModuleDex::tryExecuteOrder(const QString& hash, const QString& amount, const QString& fee, const QString& tokenName )
{
    if(hash.isEmpty() || amount.isEmpty() || fee.isEmpty())
    {
        return "There is not enough data";
    }

    auto checkValue = [](const QString& str) -> QString
    {
        if(str.isEmpty())
        {
            return str;
        }
        QString result = str;
        if(!str.contains('.'))
        {
            result.append(".0");
        }
        return result;
    };

    QString walletName = s_serviceCtrl->getDataManager()->getCurrentWallet().second;
    QString amountOrder = checkValue(amount);
    QString feeOrder = checkValue(fee);

    Dap::Coin feeInt(feeOrder.toStdString());
    QString feeDatoshi = QString::fromStdString(feeInt.toDatoshiString());

    Dap::Coin amount256(amountOrder.toStdString());
    QString amountDatoshi = QString::fromStdString(amount256.toDatoshiString());

    QVariantMap request = {
         {Dap::KeysParam::TX_HASH, hash}
        ,{Dap::KeysParam::NETWORK_NAME, m_currentPair.network}
        ,{Dap::KeysParam::WALLET_NAME, walletName}
        ,{Dap::KeysParam::AMOUNT, amountDatoshi}
        ,{Dap::KeysParam::FEE, feeDatoshi}
        ,{Dap::KeysParam::TOKEN_NAME, tokenName}
        ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
        ,{Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH}
    };
    requestOrderPurchase(request);

    return "OK";
}

void DapModuleDex::setNetworkFilterText(const QString &network)
{
    if(!network.isEmpty())
    {
        m_networkFilter = network;
        m_tokenPairsProxyModel->setNetworkFilter(network);
        emit networkFilterChanged(m_networkFilter);
    }
}

void DapModuleDex::setStepChart(const int &index)
{
    m_stepChartIndex = index;
    emit stepChartChanged(m_stepChartIndex);
}

void DapModuleDex::setCurrentTokenPair(const QString& namePair, const QString& network)
{       
    setDataIsLoad(false);
    resetOrderBookFlags();
    // Reset request flags to allow new requests for the new pair
    m_isSandXchangeTokenPriceAverage = false;
    m_isSandDapGetXchangeTokenPair = false;
    m_requestHistoryPair.clear();
    m_currentPair.reset();
    emit isReadyDataPairChanged();
    emit currentTokenPairInfoChanged();

    if(!setCurrentTokenPairVariable(namePair, network)) return;

    workersUpdate();
    emit currentTokenPairChanged();
}

bool DapModuleDex::setCurrentTokenPairVariable(const QString& namePair, const QString &network)
{
    if(namePair.isEmpty())
    {
        m_currentPair = DEX::InfoTokenPair();
    }
    else
    {
        auto tmpPair = std::find_if(m_tokensPair.begin(), m_tokensPair.end(), [namePair, network](const DEX::InfoTokenPair item)
                                    {
                                        return namePair == item.displayText && network == item.network;
                                    });

        if(tmpPair != m_tokensPair.end())
        {
            m_currentPair = *tmpPair ;
        }
        else
        {
            qWarning() << "Not found pair: " << namePair;
            return false;
        }
    }
    return true;
}

void DapModuleDex::workersUpdate()
{
    m_stockDataWorker->getOrderBookWorker()->setTokenPair(m_currentPair);
    m_stockDataWorker->getOrderBookWorker()->setCurrentRate(m_currentPair.rate);
    m_stockDataWorker->getOrderBookWorker()->setBookModel(m_ordersHistoryCash);
    // If we have cached orders, mark orders as ready
    if(!m_ordersHistoryCash.isEmpty())
    {
        m_ordersReady = true;
        updateOrderBookLoadStatus();
    }
    requestHistoryTokenPairs();
    requestCurrentTokenPairs();
    m_stockDataWorker->getCandleChartWorker()->respondTokenPairsHistory(QJsonArray());
    m_proxyModel->setPairAndNetworkOrderFilter(m_currentPair.displayText, m_currentPair.network);
}

void DapModuleDex::setStatusProcessing(bool status)
{
    DapAbstractModule::setStatusProcessing(status);
    if(status)
    {
        requestHistoryTokenPairs();
        requestTokenPairs();
        requestCurrentTokenPairs();
        requestHistoryOrders();
        m_allTakenPairsUpdateTimer->start(ALL_TOKEN_UPDATE_TIMEOUT);
        m_curentTokenPairUpdateTimer->start(CURRENT_TOKEN_UPDATE_TIMEOUT);
        m_ordersHistoryUpdateTimer->start(ORDERS_HISTORY_UPDATE_TIMEOUT);
    }
    else
    {
        m_allTakenPairsUpdateTimer->stop();
        m_curentTokenPairUpdateTimer->stop();
        m_ordersHistoryUpdateTimer->stop();
        m_txListUpdateTimer->stop();
        m_txListTimerRefCount = 0;

        setDataIsLoad(false);
        resetOrderBookFlags();
    }
}

void DapModuleDex::startTxListTimer()
{
    ++m_txListTimerRefCount;
    if(m_txListTimerRefCount == 1)
    {
        requestTXList();
        m_txListUpdateTimer->start(TX_LIST_UPDATE_TIMEOUT);
    }
}

void DapModuleDex::stopTxListTimer()
{
    if(m_txListTimerRefCount > 0)
    {
        --m_txListTimerRefCount;
    }
    if(m_txListTimerRefCount == 0)
    {
        m_txListUpdateTimer->stop();
    }
}

void DapModuleDex::requestTokenPairs()
{
    // Default: use System session (called from timers and init)
    executeRequestTokenPairs(CommandExecution::SessionRegistry::instance()->systemSession());
}

void DapModuleDex::executeRequestTokenPairs(CommandExecution::IExecutionSession* session)
{
    if(!m_isSandDapGetXchangeTokenPair)
    {
        QStringList netList = getListNetwork();

        QString nodeMade = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL ? Dap::NodeMode::LOCAL_MODE : Dap::NodeMode::REMOTE_MODE;
        QVariantMap request = {
             {Dap::KeysParam::NODE_MODE_KEY, nodeMade}
            ,{Dap::KeysParam::NETWORK_LIST, netList}
            ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
        };

        m_isSandDapGetXchangeTokenPair = true;
        AppCommandRunner::runWithSession("DapGetXchangeTokenPair", request, session, this, &DapModuleDex::respondTokenPairs);
    }
    else
    {
        emit initRequestCompleted();
    }
}

void DapModuleDex::requestCurrentTokenPairs()
{
    // Default: use System session (called from timers and init)
    executeRequestCurrentTokenPairs(CommandExecution::SessionRegistry::instance()->systemSession());
}

void DapModuleDex::executeRequestCurrentTokenPairs(CommandExecution::IExecutionSession* session)
{
    if(isCurrentPair())
    {
        if(!m_isSandXchangeTokenPriceAverage)
        {
            QString nodeMade = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL ? Dap::NodeMode::LOCAL_MODE : Dap::NodeMode::REMOTE_MODE;
            QVariantMap request = {
                {Dap::KeysParam::NODE_MODE_KEY, nodeMade}
                ,{Dap::KeysParam::NETWORK_NAME, m_currentPair.network}
                ,{Dap::KeysParam::TOKEN_FROM, m_currentPair.token1}
                ,{Dap::KeysParam::TOKEN_TO, m_currentPair.token2}
                ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
            };

            m_isSandXchangeTokenPriceAverage = true;
            AppCommandRunner::runWithSession("DapGetXchangeTokenPriceAverage", request, session, this, &DapModuleDex::respondCurrentTokenPairs);
        }
        else
        {
            emit initRequestCompleted();
        }
    }
    else
    {
        qWarning() << "The request cannot be executed, there is no data";
        emit initRequestCompleted();
    }
}

void DapModuleDex::tokenPairModelCountChanged(int count)
{
    if(count == 0)
    {
        setCurrentTokenPair("", "");
    }
    else
    {
        auto itemsList = m_tokenPairsProxyModel->getCurrantList();

        if(itemsList.isEmpty())
        {
            setCurrentTokenPair("", "");
            return;
        }

        for(auto& item: itemsList)
        {
            if(item.first == m_currentPair.displayText && item.second == m_currentPair.network)
            {
                return;
            }
        }
        setCurrentTokenPair(itemsList[0].first, itemsList[0].second);
    }
}

void DapModuleDex::requestHistoryTokenPairs()
{
    // Default: use System session (called from workersUpdate and init)
    executeRequestHistoryTokenPairs(CommandExecution::SessionRegistry::instance()->systemSession());
}

void DapModuleDex::executeRequestHistoryTokenPairs(CommandExecution::IExecutionSession* session)
{
    if(isCurrentPair())
    {
        if(m_requestHistoryPair.contains(m_currentPair.token1) && m_requestHistoryPair.contains(m_currentPair.token2))
        {
            emit initRequestCompleted();
            return;
        }
        m_requestHistoryPair.clear();
        m_requestHistoryPair.append(m_currentPair.token1);
        m_requestHistoryPair.append(m_currentPair.token2);

        QString nodeMade = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL ? Dap::NodeMode::LOCAL_MODE : Dap::NodeMode::REMOTE_MODE;
        QVariantMap request = {
            {Dap::KeysParam::NODE_MODE_KEY, nodeMade}
            ,{Dap::KeysParam::NETWORK_NAME, m_currentPair.network}
            ,{Dap::KeysParam::TOKEN_FROM, m_currentPair.token1}
            ,{Dap::KeysParam::TOKEN_TO, m_currentPair.token2}
            ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
        };
        AppCommandRunner::runWithSession("DapGetXchangeTokenPriceHistory", request, session, this, &DapModuleDex::respondTokenPairsHistory);
    }
    else
    {
        qWarning() << "The request cannot be executed, there is no data";
        emit initRequestCompleted();
    }
}

bool DapModuleDex::isValidValue(const QString& value)
{
    return value.contains(REGULAR_VALID_VALUE);
}

void DapModuleDex::setWalletInfoIsLoad(bool isLoad)
{
    m_walletInfoIsLoad = isLoad;
    emit walletInfoIsLoadChanged();
}

void DapModuleDex::setOrderBookIsLoad(bool isLoad)
{
    if(m_orderBookIsLoad != isLoad)
    {
        m_orderBookIsLoad = isLoad;
        emit orderBookIsLoadChanged();
    }
}

void DapModuleDex::updateOrderBookLoadStatus()
{
    // Order book is ready only when both orders and rate are received
    bool newStatus = m_ordersReady && m_rateReady;
    setOrderBookIsLoad(newStatus);
}

void DapModuleDex::resetOrderBookFlags()
{
    m_ordersReady = false;
    m_rateReady = false;
    setOrderBookIsLoad(false);
}

void DapModuleDex::requestHistoryOrders()
{
    // Default: use System session (called from timers)
    executeRequestHistoryOrders(CommandExecution::SessionRegistry::instance()->systemSession());
}

void DapModuleDex::executeRequestHistoryOrders(CommandExecution::IExecutionSession* session)
{
    QStringList netList = getListNetwork();
    QString nodeMade = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL ? Dap::NodeMode::LOCAL_MODE : Dap::NodeMode::REMOTE_MODE;
    QVariantMap request = {
        {Dap::KeysParam::NODE_MODE_KEY, nodeMade}
        ,{Dap::KeysParam::NETWORK_LIST, netList}
        ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
    };
    AppCommandRunner::runWithSession("DapGetXchangeOrdersList", request, session, this, &DapModuleDex::respondOrdersHistory);
}

void DapModuleDex::requestTXList()
{
    // Default: use System session (called from background tasks)
    executeRequestTXList(CommandExecution::SessionRegistry::instance()->systemSession());
}

void DapModuleDex::executeRequestTXList(CommandExecution::IExecutionSession* session)
{
    if(!statusProcessing())
    {
        return;
    }

    const QStringList originNetList = getListNetwork();
    const auto& walletInfo = getWalletManager()->getWalletsInfo().value(getWalletManager()->getCurrentWallet().second);
    auto netList = walletInfo.walletInfo.keys();

    if(!DapCommonMethods::isEqualStringList(netList, originNetList))
    {
        qDebug() << "[DapModuleDex] net list is not equal.";
        return;
    }

    QVariantMap networkAddresses;
    for(const auto& net: std::as_const(netList))
    {
        QString address = walletInfo.walletInfo[net].address;
        if(!address.isEmpty())
        {
            networkAddresses.insert(net, address);
        }
    }
    if(networkAddresses.isEmpty())
    {
        qDebug() << "[DapModuleDex] No networks or wallet addresses were found.";
        return;
    }
    QVariantMap request = {
                             {Dap::KeysParam::WALLET_ADDRESSES, networkAddresses}
                            ,{Dap::KeysParam::WALLET_NAME, getWalletManager()->getCurrentWallet().second}
                            ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
                            };
    AppCommandRunner::runWithSession("DapGetXchangeTxList", request, session, this, &DapModuleDex::respondTxList);
}

void DapModuleDex::requestOrderPurchase(const QVariantMap& params)
{
    auto& model = m_ordersModel->getListModel();
    QString hash = params.value(Dap::KeysParam::TX_HASH).toString();

    auto order = std::find_if(model.begin(), model.end(), [&hash](const DapOrderHistoryModel::Item& item){
        return hash == item.hash;
    });

    QVariantMap paramsMap = params;

    if(order != model.end())
    {
        paramsMap.insert(Dap::KeysParam::TOKEN_SELL, order->tokenSell);
        paramsMap.insert(Dap::KeysParam::TOKEN_BUY, order->tokenBuy);
        paramsMap.insert(Dap::KeysParam::RATE, order->price);
    }

    AppCommandRunner::runUI("DapTxDexPurchase", paramsMap, this, &DapModuleDex::xchangeOrderPurchaseSlot);
}

void DapModuleDex::xchangeOrderPurchaseSlot(const QVariant &rcvData)
{
    emit rcvXchangeOrderPurchase(rcvData);
}

void DapModuleDex::requestOrderCreate(const QVariantMap& params)
{
    QString walletName = params.value(Dap::KeysParam::WALLET_NAME).toString();
    auto walletInfo = s_serviceCtrl->getDataManager()->getWalletManager()->getWalletInfo(walletName);

    AppCommandRunner::runUI("DapTxDexOrderCreate", params, this, &DapModuleDex::xchangeOrderCreateSlot);
}

void DapModuleDex::xchangeOrderCreateSlot(const QVariant &rcvData)
{
    emit rcvXchangeCreate(rcvData);
}

void DapModuleDex::requestOrderDelete(const QString& network, const QString& hash, const QString& fee, const QString& tokenName, const QString& amount)
{
    Dap::Coin feeInt(fee.toStdString());
    QString feeDatoshi = QString::fromStdString(feeInt.toDatoshiString());
        QVariantMap request = {
                             {Dap::KeysParam::NETWORK_NAME, network}
                            ,{Dap::KeysParam::TX_HASH, hash}
                            ,{Dap::KeysParam::WALLET_NAME, s_serviceCtrl->getDataManager()->getCurrentWallet().second}
                            ,{Dap::KeysParam::FEE, feeDatoshi}
                            ,{Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}
                            ,{Dap::KeysParam::DATA_PATH, Dap::WalletDefines::WalletStorage::DATA_PATH}
                            };

    auto& model = m_ordersModel->getListModel();

    auto order = std::find_if(model.begin(), model.end(), [&hash](const DapOrderHistoryModel::Item& item){
        return hash == item.hash;
    });

    if(order != model.end())
    {
        request.insert(Dap::KeysParam::TOKEN_SELL, order->tokenSell);
        request.insert(Dap::KeysParam::TOKEN_BUY, order->tokenBuy);
        request.insert(Dap::KeysParam::RATE, order->price);
        request.insert(Dap::KeysParam::AMOUNT, order->amount);
    }

    AppCommandRunner::runUI("DapTxDexOrderRemove", request, this, &DapModuleDex::orderRemovedSlot);
}

void DapModuleDex::orderRemovedSlot(const QVariant &rcvData)
{
    emit rcvXchangeRemove(rcvData);
}

void DapModuleDex::currentRateFirstTimeSlot()
{
    for(auto& item: m_tokensPair)
    {
        if(item.token1 != m_currentPair.token1 || item.token2 != m_currentPair.token2)
        {
            continue;
        }

        if(item.rate == "-")
        {
            emit currentRateFirstTime();
        }
        item.rate = m_currentPair.rate;
        item.rate_double = m_currentPair.rate_double;
        return;
    }
}

void DapModuleDex::setCurrentRateFromModel()
{
    for(auto& item: m_tokensPair)
    {
        if(item.token1 != m_currentPair.token1 || item.token2 != m_currentPair.token2)
        {
            continue;
        }
        m_currentPair.rate = item.rate;
        m_currentPair.rate_double = item.rate_double;
        break;
    }
}

void DapModuleDex::updateBalance()
{
    emit currentBalanceChanged();
}

const QPair<int,QString>& DapModuleDex::getCurrentWallet() const
{
    auto* walletsManager = getWalletManager();
    return walletsManager->getCurrentWallet();
}

DapWalletsManager* DapModuleDex::getWalletManager() const
{
    Q_ASSERT_X(s_serviceCtrl, "DapModuleWallet", "ModuleController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager(), "DapModuleWallet", "ManagerController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager()->getWalletManager(), "DapModuleWallet", "WalletManager not found");
    return s_serviceCtrl->getDataManager()->getWalletManager();
}

QStringList DapModuleDex::getListNetwork() const
{
    Q_ASSERT_X(s_serviceCtrl, "DapModuleWallet", "ModuleController not found");
    Q_ASSERT_X(s_serviceCtrl->getDataManager(), "DapModuleWallet", "ManagerController not found");
    return s_serviceCtrl->getDataManager()->getNetworkList();
}

QString DapModuleDex::getBalance(const QString& tokenName) const
{
    auto& data = m_DEXTokenModel->getData();
    for(auto& item: data)
    {
        if((item.network == m_tokenFilterModelDEX->getCurrentNetwork()
             || m_tokenFilterModelDEX->getCurrentNetwork().isEmpty()))
        {
            if((tokenName.isEmpty() && m_currentTokenDEX == item.tokenName)
                || (!tokenName.isEmpty() && tokenName == item.tokenName))
            {
                return item.value;
            }
        }
    }
    return tokenName.isEmpty() ? "" : "0.0";
}

void DapModuleDex::setCurrentToken(const QString& token)
{
    m_currentTokenDEX = token;
    updateBalance();
}

QVariantMap DapModuleDex::isCreateOrder(const QString& network, const QString& amount, const QString& tokenName)
{
    /// result message
    /// 0 - OK
    /// 1 - Error. Network not found
    /// 2 - Error. The Internet and the Validate fee have different ticker
    /// 3 - Error. It is not possible to pay fees
    /// 4 - Error. It is not possible to pay
    ///

    auto resultMap = [&](int number, const QString& message = "",  const QString& firstValue = "", const QString& secondValue = "", const QString& tickerName = "") -> QVariantMap
    {
        QVariantMap mapResult;
        mapResult.insert("code", number);
        mapResult.insert("firstValue", firstValue);
        mapResult.insert("secondValue", secondValue);
        mapResult.insert("message", message);
        mapResult.insert("tickerName", tickerName);

        return mapResult;
    };

    auto checkValue = [](const QString& str) -> QString
    {
        if(str.isEmpty())
        {
            return str;
        }
        QString result = str;
        if(!str.contains('.'))
        {
            result.append(".0");
        }
        return result;
    };

    QString normalAmount = checkValue(amount);

    const auto& infoWallet = getWalletManager()->getWalletsInfo().value(getCurrentWallet().second);
    if(!infoWallet.walletInfo.contains(network))
    {
        return resultMap(1, tr("Error. Network not found"));
    }
    const auto& infoNetwork = infoWallet.walletInfo[network];

    auto getCoins = [&infoNetwork](const QString& ticker) -> QString
    {
        auto itemIt = std::find_if(infoNetwork.networkInfo.begin(), infoNetwork.networkInfo.end(), [&ticker](const CommonWallet::WalletTokensInfo& item){
            return item.ticker == ticker;
        });

        return itemIt != infoNetwork.networkInfo.end() ? itemIt->value : QString("0.0");
    };

    const auto& feeInfo = s_serviceCtrl->getDataManager()->getFee(network);

    // Extract fee information with better error handling
    auto extractFeeInfo = [](const QMap<QString, QString>& feeMap, const QString& tickerKey, const QString& amountKey) -> QPair<QString, QString> {
        QString ticker = feeMap.value(tickerKey);
        QString amount = feeMap.value(amountKey);
        return {ticker, amount};
    };

    auto [netFeeTicker, netFee] = extractFeeInfo(feeInfo.netFee, "fee_ticker", "fee_coins");
    auto [valFeeTicker, valFee] = extractFeeInfo(feeInfo.validatorFee, "fee_ticker", "median_fee_coins");

    Dap::Coin result(normalAmount.toStdString());

    if(netFeeTicker != valFeeTicker)
    {
        return resultMap(2, tr("Error. The Network and the Validate fee have different ticker"));
    }
    else
    {
        Dap::Coin totalFee = Dap::Coin(netFee.toStdString()) + Dap::Coin(valFee.toStdString());
        if(netFeeTicker == tokenName)
        {
            result += totalFee;
        }
        else
        {
            Dap::Coin walletBalance(getCoins(netFeeTicker).toStdString());
            if(walletBalance < totalFee)
            {
                return resultMap(3, tr("Error. It is not possible to pay fees"), QString::fromStdString(walletBalance.toCoinsString()), QString::fromStdString(totalFee.toCoinsString()), netFeeTicker);
            }
        }
    }

    QString currentValue = getCoins(tokenName);
    Dap::Coin value(currentValue.toStdString());
    qDebug() << "value = " << QString::fromStdString(value.toCoinsString()) << " result = " << QString::fromStdString(result.toCoinsString());
    if(value < result)
    {
        return resultMap(4, tr("Error. It is not possible to pay"), QString::fromStdString(value.toCoinsString()), QString::fromStdString(result.toCoinsString()), tokenName);
    }

    return resultMap(0, "OK");
}

void DapModuleDex::updateDexTokenModel()
{
    QList<CommonWallet::WalletTokensInfo> tokenInfoConteiner;
    auto walletManager = getWalletManager();

    auto& walletsInfo = walletManager->getWalletsInfo();
    QString currentWallet = getCurrentWallet().second;
    if(walletsInfo.contains(currentWallet))
    {
        for(const auto& networkItem: walletsInfo[getCurrentWallet().second].walletInfo)
        {
            tokenInfoConteiner.append(networkItem.networkInfo);
        }
    }

    m_DEXTokenModel->updateAllToken(tokenInfoConteiner);
    m_tokenFilterModelDEX->updateCount();

    updateBalance();

    setWalletInfoIsLoad(walletManager->walletIsLoad(currentWallet));
}

void DapModuleDex::manualRefreshOrders()
{
    requestTXList();
    requestHistoryOrders();
}

void DapModuleDex::manualRefreshMain()
{
    requestHistoryTokenPairs();
    requestTokenPairs();
    requestCurrentTokenPairs();
    requestHistoryOrders();
}
