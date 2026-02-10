import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.3
import "Components"

Flickable
{
    property int scrollBarPolicy: ScrollBar.AlwaysOn

    id: dexScreen
    contentWidth: width
    contentHeight: content.implicitHeight
    clip: true

    // ========== GLOBAL DEX STATUS PROPERTIES ==========
    // Node status
    readonly property bool isNodeInstalled: cellframeNodeWrapper.nodeInstalled
    readonly property bool isNodeServiceLoaded: cellframeNodeWrapper.nodeServiceLoaded
    readonly property bool isNodeConnected: modulesController.nodeIsConnected
    readonly property bool isLocalNodeMode: app.nodeMode === 0
    
    // Network status (reactive - updated via Connections)
    readonly property string currentNetwork: srvDexModule.networkFilter || srvDexModule.network || ""
    property string networkState: ""
    readonly property bool isNetworkOnline: networkState === "NET_STATE_ONLINE"
    readonly property bool isNetworkOffline: networkState === "NET_STATE_OFFLINE"
    readonly property bool isNetworkResyncChains: networkState === "NET_STATE_RESYNC_CHAINS"
    readonly property bool isNetworkSyncing: networkState !== "" && !isNetworkOnline && !isNetworkOffline && !isNetworkResyncChains
    // DEX operations allowed when online OR resync_chains (can still create orders during chain resync)
    readonly property bool isNetworkDexReady: isNetworkOnline || isNetworkResyncChains
    
    // Combined ready status - true when DEX operations are safe
    readonly property bool isDexReady: isNodeConnected && isNetworkOnline && 
                                        (!isLocalNodeMode || (isNodeInstalled && isNodeServiceLoaded))
    
    // Update network state from networkModel
    function updateNetworkState() {
        if (!currentNetwork || !networkModel) {
            networkState = ""
            return
        }
        for (var i = 0; i < networkModel.count; i++) {
            var item = networkModel.get(i)
            if (item.networkName === currentNetwork) {
                networkState = item.networkState || ""
                return
            }
        }
        networkState = ""
    }
    
    // React to network model changes
    Connections {
        target: networkModel
        function onDataChanged() { dexScreen.updateNetworkState() }
        function onModelReset() { dexScreen.updateNetworkState() }
    }
    
    // React to current network changes
    onCurrentNetworkChanged: updateNetworkState()
    // ===================================================

    // Signal for purchase order from OrdersTabs
    signal purchaseOrderRequested(var orderData)

    // Alias for CreateOrder form
    property alias createOrderForm: createOrderForm

    // Handle purchase order request - switch to By Hash and fill order data
    onPurchaseOrderRequested: function(orderData) {
        createOrderForm.setOrderForPurchase(orderData)
        // Scroll to top to show the order form
        dexScreen.contentY = 0
    }

    // TapHandler to clear focus from inputs on any tap
    TapHandler {
        onTapped: forceActiveFocus()
    }

    Component.onCompleted:
    {
        srvDexModule.setStatusProcessing(true)
        updateNetworkState()
    }

    Component.onDestruction:
    {
        srvDexModule.setStatusProcessing(false)
    }

    ScrollBar.vertical: ScrollBar {
        policy: scrollBarPolicy
        // Respect policy explicitly
        visible: scrollBarPolicy === ScrollBar.AlwaysOn
                 ? true
                 : (scrollBarPolicy === ScrollBar.AlwaysOff
                    ? false
                    : (dexScreen.contentHeight > dexScreen.height))
        interactive: visible
        implicitWidth: visible ? 10 * pt : 0
        contentItem: Rectangle {
            implicitWidth: 5 * pt
            radius: 8 * pt
            color: currTheme.border
            visible: parent && parent.visible
        }
    }

    ColumnLayout
    {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 20 * pt
        spacing: 20 * pt

        TopRow {
            Layout.topMargin: 20 * pt
            Layout.fillWidth: true
            Layout.preferredHeight: 48 * pt
        }

        // Two columns below
        RowLayout
        {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 20 * pt

            // Left column
            ColumnLayout
            {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Row 2: Pair selector + Stats
                StatsRow{
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48 * pt
                }

                // Chart
                DexGraph {
                    Layout.topMargin: 12 * pt
                    Layout.fillWidth: true
                    Layout.preferredHeight: 440 * pt
                    Layout.minimumHeight: 420 * pt
                }

                // Orders tabs (All orders / My orders / Order history)
                OrdersTabs
                {
                    Layout.topMargin: 20 * pt
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    onPurchaseRequested: function(orderData) { dexScreen.purchaseOrderRequested(orderData) }
                }
            }

            // Right column
            ColumnLayout
            {
                Layout.preferredWidth: 380 * pt
                Layout.fillHeight: true
                spacing: 20 * pt

                // Create Order form (Market/Limit)
                CreateOrder
                {
                    id: createOrderForm
                    Layout.preferredWidth: 370 * pt
                    Layout.preferredHeight: implicitHeight
                }

                // OrderBook
                OrderBook
                {
                    Layout.preferredWidth: 370 * pt
                    Layout.preferredHeight: 600 * pt
                }
            }
        }
    }
}
