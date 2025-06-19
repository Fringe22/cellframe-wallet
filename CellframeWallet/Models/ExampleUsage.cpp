#include "DapGenericModel.h"
#include "HistoryItemStruct.h"
#include "DapHistoryProxyModel.h"
#include <QQmlContext>
#include <QQmlEngine>
#include <QDateTime>
#include <QDebug>

// Type aliases for convenience (optional)
using HistoryModel = DapGenericModel<HistoryItem>;
using HistoryBridge = DapGenericBridge<HistoryItem>;

// Example of usage in C++
void exampleUsage()
{
    // Create the generic history model - direct usage!
    auto* historyModel = new DapGenericModel<HistoryItem>();
    
    // Or using the type alias for convenience
    auto* historyModel2 = new HistoryModel();
    
    // Add some test data
    HistoryItem item1;
    item1.tx_hash = "0x1234567890abcdef";
    item1.network = "Ethereum";
    item1.value = "1.5";
    item1.token = "ETH";
    item1.status = "Confirmed";
    item1.date_to_secs = QDateTime::currentSecsSinceEpoch();
    
    HistoryItem item2;
    item2.tx_hash = "0xfedcba0987654321";
    item2.network = "Bitcoin";
    item2.value = "0.025";
    item2.token = "BTC";
    item2.status = "Pending";
    item2.date_to_secs = QDateTime::currentSecsSinceEpoch() - 3600; // 1 hour ago
    
    // Add items to model - individual adding
    historyModel->add(item1);
    historyModel->add(item2);
    
    // Or update entire model at once with new data
    QList<HistoryItem> newHistoryData = {item1, item2};
    historyModel->updateModel(newHistoryData);  // Universal method for any struct!
    
    // The proxy model will work exactly the same as before
    auto* proxyModel = new DapHistoryProxyModel();
    proxyModel->setSourceModel(historyModel);
    proxyModel->setNetworkFilter("Ethereum");
    
    // Register with QML (would be done in main.cpp)
    // Note: Qt MOC doesn't support template classes, so we register concrete instantiations
    // qmlRegisterType<HistoryModel>("DapModels", 1, 0, "HistoryModel");
    // qmlRegisterType<HistoryBridge>("DapModels", 1, 0, "HistoryBridge");
    
    // // Or register directly without aliases
    // qmlRegisterType<DapGenericModel<HistoryItem>>("DapModels", 1, 0, "DapGenericHistoryModel");
    // qmlRegisterType<DapGenericBridge<HistoryItem>>("DapModels", 1, 0, "DapGenericHistoryBridge");
    
    // // Base classes with Q_OBJECT are also available for registration if needed
    // qmlRegisterType<DapGenericModelBase>("DapModels", 1, 0, "DapGenericModelBase");
    // qmlRegisterType<DapGenericBridgeBase>("DapModels", 1, 0, "DapGenericBridgeBase");
    
    // In QML context
    QQmlEngine engine;
    QQmlContext* context = engine.rootContext();
    context->setContextProperty("historyModel", historyModel);
    context->setContextProperty("historyProxyModel", proxyModel);
}

/*
Example QML usage - EXACTLY the same as before:

ListView {
    model: historyProxyModel
    delegate: Rectangle {
        width: parent.width
        height: 50
        
        Row {
            Text { text: model.tx_hash || "" }
            Text { text: model.network || "" }
            Text { text: model.value || "" }
            Text { text: model.token || "" }
            Text { text: model.status || "" }
        }
        
        MouseArea {
            anchors.fill: parent
            onClicked: {
                // Access item data
                var item = historyModel.get(index)
                console.log("Hash:", item.tx_hash)
                console.log("Network:", item.network)
                console.log("Value:", item.value)
                
                // Or access individual properties
                console.log("Status:", model.status)
            }
        }
    }
}

// Creating new structures is now very simple:

struct TokenItem 
{
    QString name;
    QString symbol;
    double balance;
    QString network;
    
    static constexpr auto fields() 
    {
        return std::make_tuple(
            std::make_pair("name", &TokenItem::name),
            std::make_pair("symbol", &TokenItem::symbol),
            std::make_pair("balance", &TokenItem::balance),
            std::make_pair("network", &TokenItem::network)
        );
    }
    
    bool operator==(const TokenItem& other) const 
    {
        return name == other.name && symbol == other.symbol;
    }
};

// Direct usage of template classes
using TokenModel = DapGenericModel<TokenItem>;
using TokenBridge = DapGenericBridge<TokenItem>;

// And it will work exactly the same way in QML and with proxy models!
*/

// Example of creating different models from the same base
void createDifferentModels()
{
    // History Model - Direct template usage
    auto* historyModel = new DapGenericModel<HistoryItem>();
    
    // Token Model - Direct template usage
    // auto* tokenModel = new DapGenericModel<TokenItem>();
    
    // // Or using type aliases for convenience
    // using OrderModel = DapGenericModel<OrderItem>; // OrderItem struct would be defined similarly
    // auto* orderModel = new OrderModel();
    
    // All models have the same interface:
    // - get(index), set(index, item), add(item), remove(index)
    // - size(), isEmpty(), clear(), updateModel(newItems)
    // - Standard Qt model methods: data(), roleNames(), rowCount(), etc.
    // - Work with any QSortFilterProxyModel
    // - Accessible from QML with proper property names
    
    // Example usage:
    // TokenItem token;
    // token.name = "Bitcoin";
    // token.symbol = "BTC";
    // token.balance = 1.5;
    // token.network = "Bitcoin";
    
    // tokenModel->add(token);
    
    // // Or batch update
    // QList<TokenItem> tokens = {token, /*...more tokens...*/};
    // tokenModel->updateModel(tokens);
}

// Example demonstrating the new getItem method
void exampleGetItem()
{
    auto* model = new DapGenericModel<HistoryItem>();
    
    // Add some test data
    HistoryItem item1;
    item1.tx_hash = "hash1";
    item1.network = "TestNet";
    item1.value = "100";
    item1.token = "CELL";
    
    HistoryItem item2;
    item2.tx_hash = "hash2";
    item2.network = "MainNet";
    item2.value = "200";
    item2.token = "BTC";
    
    model->add(item1);
    model->add(item2);
    
    // Example: Using getItem method (equivalent to DapHistoryModel::getItem)
    const HistoryItem& firstItem = model->getItem(0);
    qDebug() << "First item via getItem():" << firstItem.tx_hash << firstItem.value;
    
    const HistoryItem& secondItem = model->getItem(1);
    qDebug() << "Second item via getItem():" << secondItem.tx_hash << secondItem.network;
    
    // Test out-of-bounds access (should return empty dummy item)
    const HistoryItem& dummyItem = model->getItem(999);
    qDebug() << "Out-of-bounds access returns empty item:" << dummyItem.tx_hash.isEmpty();
    
    // This is the same method that DapHistoryProxyModel can safely use
    // for filtering without risk of crashes
    
    delete model;
} 
