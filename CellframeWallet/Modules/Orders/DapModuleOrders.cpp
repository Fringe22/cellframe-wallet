#include "NodeGlobals.h"
#include "DapModuleOrders.h"
#include "DataManager/DapDataManager.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "handlers/Core/SessionRegistry.h"
#include "DapNotificationController.h"

static DapOrdersModel *s_ordersModel = DapOrdersModel::global();

DapModuleOrders::DapModuleOrders(DapModulesController *parent)
    : DapAbstractModule(parent), m_timerUpdateOrders(new QTimer())
{

    m_ordersProxyModel.setSourceModel(&m_ordersModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("modelOrders", s_ordersModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("modelOrdersProxy", &m_ordersProxyModel);

    connect(m_modulesCtrl, &DapModulesController::initDone, [this]()
            {
        qDebug() << "[DapModuleOrders] initDone";
        initConnect(); });
}

DapModuleOrders::~DapModuleOrders()
{
    disconnect(m_timerUpdateOrders, &QTimer::timeout, this, &DapModuleOrders::slotUpdateOrders);

    delete m_timerUpdateOrders;
}

void DapModuleOrders::setPkeyFilterText(const QString &pkey)
{
    m_pkeyFilter = pkey;
    m_ordersProxyModel.setPkeyFilter(pkey);
    emit pkeyFilterChanged(m_pkeyFilter);
}

void DapModuleOrders::setNodeAddrFilterText(const QString &nodeAddr)
{
    if (!nodeAddr.isEmpty())
    {
        m_nodeAddrFilter = nodeAddr;
        m_ordersProxyModel.setNodeAddrFilter(nodeAddr);
        emit nodeAddrFilterChanged(m_nodeAddrFilter);
    }
}

void DapModuleOrders::getOrdersList()
{
    // Q_INVOKABLE: called from UI
    executeGetOrdersList(CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapModuleOrders::executeGetOrdersList(CommandExecution::IExecutionSession* session)
{
    QStringList netList = s_serviceCtrl->getDataManager()->getNetworkList();
    QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL ? Dap::NodeMode::LOCAL_MODE : Dap::NodeMode::REMOTE_MODE;
    QVariantMap request = {
        {Dap::KeysParam::NODE_MODE_KEY, nodeMode}, {Dap::KeysParam::NETWORK_LIST, netList}, {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};
    AppCommandRunner::runWithSession("DapGetListOrdersCommand", request, session, this, &DapModuleOrders::rcvOrdersList);

    AppCommandRunner::runWithSession("DapGetXchangeOrdersList", request, session, this, &DapModuleOrders::rcvXchangeOrderList);
}

void DapModuleOrders::rcvXchangeOrderList(const QVariant &rcvData)
{
    if (buffDexOrders != rcvData.toByteArray() || !statusInit())
    {
        s_statusModel.first = false;
        buffDexOrders = rcvData.toByteArray();
        modelProcessing(rcvData, true);
    }
}

void DapModuleOrders::rcvCreateVPNOrder(const QVariant &rcvData)
{
    QJsonObject json = QJsonDocument::fromJson(rcvData.toByteArray()).object();
    if (json.contains("error"))
        DapNotificationController::instance()->error(
            tr("VPN order creation failed: %1").arg(json["error"].toString()));
    else
        DapNotificationController::instance()->info(
            tr("VPN order created successfully"));

    slotUpdateOrders();
    emit sigCreateVPNOrder(rcvData);
}

void DapModuleOrders::rcvCreateStakeOrder(const QVariant &rcvData)
{
    QJsonObject json = QJsonDocument::fromJson(rcvData.toByteArray()).object();
    if (json.contains("error"))
        DapNotificationController::instance()->error(
            tr("Stake order creation failed: %1").arg(json["error"].toString()));
    else
        DapNotificationController::instance()->info(
            tr("Stake order created successfully"));

    slotUpdateOrders();
    emit sigCreateStakeOrder(rcvData);
}

void DapModuleOrders::rcvOrdersList(const QVariant &rcvData)
{
    if (buffVPNOrders != rcvData.toByteArray() || !statusInit())
    {
        s_statusModel.second = false;
        buffVPNOrders = rcvData.toByteArray();
        modelProcessing(rcvData, false);
    }
}

void DapModuleOrders::initConnect()
{
    connect(m_timerUpdateOrders, &QTimer::timeout,
            this, &DapModuleOrders::slotUpdateOrders,
            Qt::QueuedConnection);
}

void DapModuleOrders::setStatusProcessing(bool status)
{
    DapAbstractModule::setStatusProcessing(status);
    qDebug() << "m_statusProcessing" << statusProcessing();
    if (status)
    {
        if (s_statusModel.first && s_statusModel.second && s_ordersModel->size())
        {
            setDataIsLoad(true);
            slotUpdateOrders();
        }
        else
            slotUpdateOrders();
    }
    else
    {
        setDataIsLoad(false);

        m_timerUpdateOrders->stop();
    }
}

void DapModuleOrders::createStakeOrder(const QString &net, const QString &fee, const QString &certName)
{
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, net}, {Dap::KeysParam::FEE, fee}, {Dap::KeysParam::CERT_NAME, certName}, {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    AppCommandRunner::runUI("DapCreateStakeOrder", request, this, &DapModuleOrders::rcvCreateStakeOrder);
}

void DapModuleOrders::createVPNOrder(QStringList args)
{
    QVariantMap request = {{Dap::KeysParam::NETWORK_NAME, args[0]},
                           {Dap::KeysParam::DIRECTION, args[1]},
                           {Dap::KeysParam::SRV_UID, args[2]},
                           {Dap::KeysParam::AMOUNT, args[3]},     // price
                           {Dap::KeysParam::UNIT, args[4]},       // price unit
                           {Dap::KeysParam::TOKEN_NAME, args[5]}, // price token
                           {Dap::KeysParam::UNITS, args[6]},
                           {Dap::KeysParam::ADDR, args[7]}, // node addr
                           {Dap::KeysParam::CERT_NAME, args[8]},
                           {Dap::KeysParam::REGION, args[9]},
                           {Dap::KeysParam::CONTINENT, args[10]},
                           {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    AppCommandRunner::runUI("DapCreateVPNOrder", request, this, &DapModuleOrders::rcvCreateVPNOrder);
}

void DapModuleOrders::slotUpdateOrders()
{
    m_timerUpdateOrders->stop();
    // Timer/init context: use system session
    executeGetOrdersList(CommandExecution::SessionRegistry::instance()->systemSession());
    m_timerUpdateOrders->start(20000);
}

void DapModuleOrders::setCurrentTab(int tabIndex)
{
    if (m_currentTab != tabIndex)
    {
        m_currentTab = tabIndex;
        updateOrdersModel();
        emit currentTabChanged();
    }
}

void DapModuleOrders::modelProcessing(const QVariant &rcvData, bool dexFlag)
{
    auto byteArrayData = DapCommonMethods::convertJsonResult(rcvData.toByteArray());
    QJsonDocument document = QJsonDocument::fromJson(byteArrayData);
    if (document.isNull() || document.isEmpty())
    {
        return;
    }

    QJsonObject resultObj = document.object();

    if (s_statusModel.first && s_statusModel.second)
    {
        s_statusModel.first = false;
        s_statusModel.second = false;
        m_ordersModel.clear();
        clearHashes(); // Clear hash map when model is cleared
    }

    QStringList networks = resultObj.keys();

    for (const QString &network : std::as_const(networks))
    {
        QJsonArray ordersArr = resultObj[network].toArray();

        for (auto itr = ordersArr.begin(); itr != ordersArr.end(); itr++)
        {
            DapOrdersModel::Item itemOrder;
            QJsonObject obj = itr->toObject();

            if (dexFlag && !s_statusModel.first)
            {

                if (obj["sell_token"].toString() == "BUSD" ||
                    obj["sell_token"].toString() == "USDT" ||
                    obj["sell_token"].toString().contains("m") ||
                    obj["buy_token"].toString() == "BUSD" ||
                    obj["buy_token"].toString() == "USDT" ||
                    obj["buy_token"].toString().contains("m"))
                    continue;

                itemOrder.hash = obj["order_hash"].toString();
                itemOrder.network = network;
                itemOrder.created = obj["created"].toString();
                itemOrder.status = obj["status"].toString();
                itemOrder.amount = obj["amount"].toString();
                itemOrder.sellToken = obj["sell_token"].toString();
                itemOrder.buyToken = obj["buy_token"].toString();
                itemOrder.filled = obj["filled"].toString();
                itemOrder.rate = obj["rate"].toString();
                itemOrder.srv_uid = "DEX";
            }
            else if (!dexFlag && !s_statusModel.second)
            {
                if (obj["srv_uid"].toString() == "Other")
                    continue;

                itemOrder.hash = obj["hash"].toString();
                itemOrder.network = network;
                itemOrder.version = obj["version"].toString();
                itemOrder.direction = obj["direction"].toString() == "SERV_DIR_SELL" ? "SELL" : "BUY";
                itemOrder.created = obj["created"].toString();
                itemOrder.srv_uid = obj["srv_uid"].toString();
                itemOrder.price = obj["price_coins"].toString();
                itemOrder.price_unit = obj["price_unit"].toString();
                itemOrder.price_token = obj["price_token"].toString();
                itemOrder.node_addr = obj["node_addr"].toString();
                itemOrder.node_location = obj["node_location"].toString();
                itemOrder.tx_cond_hash = obj["tx_cond_hash"].toString();
                itemOrder.ext = obj["ext"].toString();
                itemOrder.pkey = obj["pkey"].toString();
                itemOrder.units = obj["units"].toString();
            }

            // Use centralized update/add logic with deduplication
            updateOrAddItem(itemOrder);
        }
    }
    if (dexFlag)
        s_statusModel.first = true;
    else
        s_statusModel.second = true;

    if (s_statusModel.first && s_statusModel.second)
    {
        setDataIsLoad(true);
        updateOrdersModel();
    }
}

void DapModuleOrders::updateOrdersModel()
{
    // TODO: set current tab and sort items

    QList<DapOrdersModel::Item> filteredItems;

    for (auto i = 0; i < m_ordersModel.size(); ++i)
    {
        const DapOrdersModel::Item &item = m_ordersModel.getItem(i);

        if (m_currentTab == VPN && item.srv_uid == "VPN")
            filteredItems.append(item);
        else if (m_currentTab == DEX && item.srv_uid == "DEX")
            filteredItems.append(item);
        else if (m_currentTab == Stake && item.srv_uid == "Stake")
            filteredItems.append(item);
    }

    // Check if data actually changed for current tab
    if (!hasTabDataChanged(filteredItems))
    {
        // No changes detected - skip expensive UI update
        return;
    }

    s_ordersModel->replaceAll(filteredItems);
}

void DapModuleOrders::addHashWithIndex(const QString &hash, int index)
{
    m_hashToIndexMap.insert(hash, index);
}

bool DapModuleOrders::containsHash(const QString &hash)
{
    return m_hashToIndexMap.contains(hash);
}

void DapModuleOrders::clearHashes()
{
    m_hashToIndexMap.clear();

    // Reset content hashes to force UI update on first load
    m_lastVpnContentHash = 0;
    m_lastDexContentHash = 0;
    m_lastStakeContentHash = 0;

    // Reset tab tracking
    m_lastActiveTab = -1;
    m_isFirstLoad = true;
}

int DapModuleOrders::getIndexByHash(const QString &hash)
{
    return m_hashToIndexMap.value(hash, -1); // Returns -1 if not found
}

uint DapModuleOrders::calculateContentHash(const QList<DapOrdersModel::Item> &items)
{
    // Fast hash calculation based on key fields
    uint hash = 0;

    for (const auto &item : items)
    {
        // Combine hashes of key fields that affect UI
        hash ^= qHash(item.hash);
        hash ^= qHash(item.status) << 1;
        hash ^= qHash(item.price) << 2;
        hash ^= qHash(item.rate) << 3;
        hash ^= qHash(item.units) << 4;
        hash ^= qHash(item.created) << 5;
        hash ^= qHash(item.srv_uid) << 6;
    }

    // Include list size in hash
    hash ^= qHash(items.size()) << 7;

    return hash;
}

bool DapModuleOrders::hasTabDataChanged(const QList<DapOrdersModel::Item> &newItems)
{
    // Force update on first load
    if (m_isFirstLoad)
    {
        m_isFirstLoad = false;
        m_lastActiveTab = m_currentTab;

        // Set initial hashes
        uint newContentHash = calculateContentHash(newItems);
        switch (m_currentTab)
        {
        case VPN:
            m_lastVpnContentHash = newContentHash;
            break;
        case DEX:
            m_lastDexContentHash = newContentHash;
            break;
        case Stake:
            m_lastStakeContentHash = newContentHash;
            break;
        }
        return true;
    }

    // Force update on tab change (regardless of content)
    if (m_lastActiveTab != m_currentTab)
    {
        m_lastActiveTab = m_currentTab;

        // Update hash for new tab
        uint newContentHash = calculateContentHash(newItems);
        switch (m_currentTab)
        {
        case VPN:
            m_lastVpnContentHash = newContentHash;
            break;
        case DEX:
            m_lastDexContentHash = newContentHash;
            break;
        case Stake:
            m_lastStakeContentHash = newContentHash;
            break;
        }
        return true;
    }

    // Calculate hash of new items content
    uint newContentHash = calculateContentHash(newItems);

    uint *lastContentHash = nullptr;

    switch (m_currentTab)
    {
    case VPN:
        lastContentHash = &m_lastVpnContentHash;
        break;
    case DEX:
        lastContentHash = &m_lastDexContentHash;
        break;
    case Stake:
        lastContentHash = &m_lastStakeContentHash;
        break;
    }

    if (!lastContentHash)
        return true;

    // Fast O(1) comparison of content hashes
    if (*lastContentHash != newContentHash)
    {
        *lastContentHash = newContentHash;
        return true;
    }

    return false; // No changes detected
}

void DapModuleOrders::updateOrAddItem(const DapOrdersModel::Item &item)
{
    // Fast O(1) lookup using hash map
    int existingIndex = getIndexByHash(item.hash);

    if (existingIndex >= 0)
    {
        // Update existing item at known index
        m_ordersModel.set(existingIndex, item);
    }
    else
    {
        // Add new item and update hash map
        int newIndex = m_ordersModel.size();
        m_ordersModel.add(item);
        addHashWithIndex(item.hash, newIndex);
    }
}
