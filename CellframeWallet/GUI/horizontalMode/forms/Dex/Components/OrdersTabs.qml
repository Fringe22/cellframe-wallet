import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import DapCoinCalculator
import qmlclipboard 1.0

import "qrc:/widgets"

Rectangle {
    id: root

    color: currTheme.secondaryBackground
    radius: 12 * pt

    // Signal to request purchase of order
    signal purchaseRequested(var orderData)
    
    // Track wallet active state to prevent loading wallet data when deactivated
    property bool walletIsActive: true
    
    // Check if current wallet is active from the model
    function checkWalletIsActive() {
        if (walletModule.currentWalletIndex < 0 || walletModule.currentWalletIndex >= walletModelList.count) {
            return false
        }
        var status = walletModelList.get(walletModule.currentWalletIndex).statusProtected || ""
        // "" (no password) = always active, "Active" = active, "non-Active" = not active
        return status !== "non-Active"
    }
    
    // Listen to wallet changes
    Connections {
        target: walletModule
        function onRcvActivateOrDeactivateReply(rcvData) {
            // Parse response to determine if it was activation or deactivation
            try {
                var response = JSON.parse(rcvData)
                var result = response.result || {}
                var cmd = result.cmd || ""
                var success = result.success || false
                
                if (success) {
                    // Reset wallet data first
                    srvDexModule.resetWalletData()
                    
                    if (cmd === "deactivate") {
                        // Mark wallet as inactive BEFORE any other handlers run
                        root.walletIsActive = false
                        // Wallet deactivated - only load all orders
                        srvDexModule.requestAllOrders()
                    } else if (cmd === "activate") {
                        // Mark wallet as active
                        root.walletIsActive = true
                        // Wallet activated - load all data
                        loadAllData()
                    }
                }
            } catch (e) {
                // Ignore parse errors
            }
        }
        function onCurrentWalletChanged() {
            // Reset wallet-specific data (my orders + trade history) to force full refresh
            srvDexModule.resetWalletData()
            
            // Don't load wallet data if wallet is not active
            if (!root.walletIsActive)
            {
                srvDexModule.requestAllOrders()
                return
            }
            
            // Try to load immediately if address available
            var walletName = walletModule.getCurrentWalletName()
            var network = srvDexModule.network || ""
            var myAddress = walletModule.getAddressWallet(network, walletName) || ""
            
            if (myAddress) {
                root.pendingWalletDataReload = false
                loadAllData()
            } else {
                // Address not available yet - wait for tokenModelChanged
                root.pendingWalletDataReload = true
            }
        }
        function onTokenModelChanged() {
            // Don't load wallet data if wallet is not active
            if (!root.walletIsActive)
            {
                return
            }
            // Token data updated - reload wallet-specific data if pending
            if (root.pendingWalletDataReload) {
                var walletName = walletModule.getCurrentWalletName()
                var network = srvDexModule.network || ""
                var myAddress = walletModule.getAddressWallet(network, walletName) || ""
                
                if (myAddress) {
                    root.pendingWalletDataReload = false
                    loadAllData()
                }
            }
        }
    }
    

    // Clipboard for copy functionality
    QMLClipboard {
        id: clipboard
    }

    // Coin calculator for precise math
    DapCoinCalculator {
        id: coinCalculator
    }

    // Calculate receive amount based on side
    // ASK (sell base): receive = amount * price (quote token)
    // BID (buy base): receive = amount / price (base token)
    function calculateReceive(amount, price, side)
    {
        if (!amount || !price) return "0.00"
        if (side === "ASK")
        {
            return coinCalculator.multiply(amount, price)
        }
        return coinCalculator.divide(amount, price)
    }

    // Get available token based on side
    // ASK: selling base token
    // BID: paying with quote token
    function getAvailableToken(baseToken, quoteToken, side)
    {
        if (side === "ASK") return baseToken
        return quoteToken
    }

    // Get receive token based on side
    // ASK: receive quote token
    // BID: receive base token
    function getReceiveToken(baseToken, quoteToken, side)
    {
        if (side === "ASK") return quoteToken
        return baseToken
    }

    // Cache parent Flickable reference
    property Flickable parentFlickable: null

    // Disable parent scroll when hovering
    HoverHandler {
        onHoveredChanged:
        {
            if (parentFlickable)
            {
                parentFlickable.interactive = !hovered
            }
        }
    }
    
    // Close any open popup on parent scroll
    Connections {
        target: parentFlickable
        enabled: parentFlickable !== null
        function onContentYChanged()
        {
            if (ordersList.activePopup)
            {
                ordersList.activePopup.close()
            }
        }
    }

    // Current tab: 0 = All orders, 1 = My orders, 2 = Trade history
    property int currentTab: 0
    
    // Helper properties for delegate logic
    property bool isTradeHistory: currentTab === 2
    property bool isMyOrdersHistory: currentTab === 1 && myOrdersSubTab === 1
    property bool isMigrationTab: currentTab === 1 && myOrdersSubTab === 2
    property bool isOrderHistory: isTradeHistory || isMyOrdersHistory

    // Side filter: "All", "Buy", "Sell"
    property string sideFilter: "Both"

    // Truncate hash for display (e.g., "0x97d3...84x9")
    function truncateHash(hash)
    {
        if (!hash || hash.length <= 12) return hash || ""
        return hash.substring(0, 6) + "..." + hash.substring(hash.length - 4)
    }

    // Truncate value considering token name length
    // totalLen = max total length for "value token" string
    function truncateValue(value, token, totalLen)
    {
        if (!value) return "0.00"
        var str = value.toString()
        var tokenLen = token ? token.length + 1 : 0  // +1 for space
        var maxValueLen = totalLen - tokenLen
        
        if (maxValueLen < 4) maxValueLen = 4  // minimum for "0..."
        
        if (str.length <= maxValueLen) return str
        
        // Check if integer part is too long
        var dotIndex = str.indexOf('.')
        if (dotIndex < 0) dotIndex = str.length
        
        if (dotIndex > maxValueLen - 3)
        {
            // Integer part too long, show with ellipsis
            return str.substring(0, maxValueLen - 3) + "..."
        }
        
        // Just truncate decimal part
        return str.substring(0, maxValueLen)
    }

    // 3 separate models
    property var allOrdersModel: srvDexAllOrdersModel
    property var myOrdersModel: srvDexMyOrdersModel
    property var historyModel: srvDexHistoryModel
    property var orderHistoryModel: srvDexOrderHistoryModel
    property var tradeHistoryModel: srvDexTradeHistoryModel

    // Current active model based on tab and subtab
    property var currentModel:
    {
        switch (currentTab)
        {
        case 0:
            return allOrdersModel
        case 1:
            // My orders subtabs: 0 = Active, 1 = History, 2 = Migration
            if (myOrdersSubTab === 0) return myOrdersModel
            if (myOrdersSubTab === 1) return orderHistoryModel
            return srvXchangeMigrationOrdersModel // Migration - legacy xchange orders
        case 2:
            return tradeHistoryModel
        default:
            return allOrdersModel
        }
    }

    // Order counts for tabs
    property int allOrdersCount: srvDexModule.ordersWorker ? srvDexModule.ordersWorker.allOrdersCount : 0
    property int myOrdersCount: srvDexModule.ordersWorker ? srvDexModule.ordersWorker.myOrdersCount : 0
    property int orderHistoryCount: srvDexModule.ordersWorker ? srvDexModule.ordersWorker.orderHistoryCount : 0
    property int tradeHistoryCount: srvDexModule.ordersWorker ? srvDexModule.ordersWorker.tradeHistoryCount : 0
    property int migrationOrdersCount: srvDexModule.ordersWorker ? srvDexModule.ordersWorker.migrationOrdersCount : 0
    
    // Subtab for My orders: 0 = Active, 1 = History, 2 = Migration
    property int myOrdersSubTab: 0

    // Request data when tab changes
    onCurrentTabChanged:
    {
        requestOrdersForCurrentTab()
    }

    // Apply side filter
    onSideFilterChanged:
    {
        if (srvDexModule.ordersWorker)
        {
            if (sideFilter === "Buy")
            {
                srvDexModule.ordersWorker.sideFilter = "buy"
            }
            else if (sideFilter === "Sell")
            {
                srvDexModule.ordersWorker.sideFilter = "sell"
            }
            else
            {
                srvDexModule.ordersWorker.sideFilter = "both"
            }
        }
        // Scroll list to beginning when filter changes
        ordersList.positionViewAtBeginning()
    }

    Component.onCompleted:
    {
        // Sync worker filter with QML initial state (fix for tab switch desync)
        if (srvDexModule.ordersWorker)
        {
            srvDexModule.ordersWorker.sideFilter = "both"
        }
        
        // Find parent Flickable once
        var p = parent
        while (p)
        {
            if (p instanceof Flickable)
            {
                parentFlickable = p
                break
            }
            p = p.parent
        }
        
        // Initialize wallet active state from the model
        root.walletIsActive = checkWalletIsActive()
        
        loadAllData()
    }

    // Listen for pair changes
    Connections {
        target: srvDexModule
        function onCurrentPairChanged()
        {
            srvDexModule.resetWalletData()
            loadAllData()
        }
    }
    
    // Listen for wallet model changes (activation status)
    Connections {
        target: walletModelList
        function onDataChanged() {
            var wasActive = root.walletIsActive
            root.walletIsActive = checkWalletIsActive()
            
            // If wallet became active - reload data
            if (!wasActive && root.walletIsActive) {
                loadAllData()
            }
        }
    }
    
    // Track if wallet data needs reload after token model update
    property bool pendingWalletDataReload: false

    function loadAllData()
    {
        // Request all orders
        srvDexModule.requestAllOrders()
        
        // Don't request wallet-specific data if wallet is not active
        if (!root.walletIsActive)
        {
            return
        }
        
        // Request my orders and history
        var walletName = walletModule.getCurrentWalletName()
        var network = srvDexModule.network || ""
        var myAddress = walletModule.getAddressWallet(network, walletName) || ""
        
        if (myAddress)
        {
            srvDexModule.requestMyOrders(myAddress)
            srvDexModule.requestOrderHistory(myAddress)
            srvDexModule.requestMigrationOrders(myAddress)
        }
        else
        {
            // Address not available yet - set pending flag
            root.pendingWalletDataReload = true
        }
    }

    function requestOrdersForCurrentTab()
    {
        if (currentTab === 0)
        {
            srvDexModule.requestAllOrders()
        }
        else if (currentTab === 1)
        {
            // Don't request my orders if wallet is not active
            if (!root.walletIsActive) return
            
            var walletName = walletModule.getCurrentWalletName()
            var network = srvDexModule.network || ""
            var myAddress = walletModule.getAddressWallet(network, walletName) || ""
            if (myAddress)
            {
                // Request based on subtab
                if (myOrdersSubTab === 2)
                {
                    // Migration subtab - request legacy xchange orders
                    srvDexModule.requestMigrationOrders(myAddress)
                }
                else
                {
                    srvDexModule.requestMyOrders(myAddress)
                }
            }
        }
        else if (currentTab === 2)
        {
            // Trade history: request trade events for buyer
            if (!root.walletIsActive) return
            
            var walletName2 = walletModule.getCurrentWalletName()
            var network2 = srvDexModule.network || ""
            var myAddress2 = walletModule.getAddressWallet(network2, walletName2) || ""
            if (myAddress2)
            {
                srvDexModule.requestOrderHistory(myAddress2)
            }
        }
    }
    
    // Request data when subtab changes for My orders
    onMyOrdersSubTabChanged: {
        if (currentTab === 1) {
            requestOrdersForCurrentTab()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * pt
        anchors.rightMargin: 0
        spacing: 0

        // Header row with tabs and side filters
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 24 * pt
            Layout.rightMargin: 16 * pt
            spacing: 24 * pt

            // Tab: All orders
            Text {
                text: qsTr("All orders") + " (" + root.allOrdersCount + ")"
                font: mainFont.dapFont.bold15
                color: root.currentTab === 0 ? currTheme.white : currTheme.lightGray

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.currentTab = 0
                }
            }

            // Tab: My orders
            Text {
                text: qsTr("My orders") + " (" + root.myOrdersCount + ")"
                font: mainFont.dapFont.bold15
                color: root.currentTab === 1 ? currTheme.white : currTheme.lightGray

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.currentTab = 1
                }
            }

            // Tab: Trade history
            Text {
                text: qsTr("Trade history") + " (" + root.tradeHistoryCount + ")"
                font: mainFont.dapFont.bold15
                color: root.currentTab === 2 ? currTheme.white : currTheme.lightGray

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.currentTab = 2
                }
            }

            Item { Layout.fillWidth: true }

            // Side filters row
            Row {
                spacing: 4 * pt

                // Side filter: Buy
                Rectangle {
                    width: buyText.implicitWidth + 12 * pt
                    height: 24 * pt
                    radius: 4 * pt
                    color: root.sideFilter === "Buy" ? currTheme.thirdBackground : "transparent"

                    Text {
                        id: buyText
                        anchors.centerIn: parent
                        text: qsTr("Buy")
                        font: mainFont.dapFont.semiBold14
                        color: root.sideFilter === "Buy" ? currTheme.white : currTheme.lightGray
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.sideFilter = "Buy"
                    }
                }

                // Side filter: Sell
                Rectangle {
                    width: sellText.implicitWidth + 12 * pt
                    height: 24 * pt
                    radius: 4 * pt
                    color: root.sideFilter === "Sell" ? currTheme.thirdBackground : "transparent"

                    Text {
                        id: sellText
                        anchors.centerIn: parent
                        text: qsTr("Sell")
                        font: mainFont.dapFont.semiBold14
                        color: root.sideFilter === "Sell" ? currTheme.white : currTheme.lightGray
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.sideFilter = "Sell"
                    }
                }

                // Side filter: All
                Rectangle {
                    width: allText.implicitWidth + 12 * pt
                    height: 24 * pt
                    radius: 4 * pt
                    color: root.sideFilter === "Both" ? currTheme.thirdBackground : "transparent"

                    Text {
                        id: allText
                        anchors.centerIn: parent
                        text: qsTr("Both")
                        font: mainFont.dapFont.semiBold14
                        color: root.sideFilter === "Both" ? currTheme.white : currTheme.lightGray
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.sideFilter = "Both"
                    }
                }
            }
        }

        // Subtabs for My orders (chips) - separate row below main tabs
        Row {
            Layout.fillWidth: true
            Layout.preferredHeight: root.currentTab === 1 ? 34 * pt : 0
            Layout.topMargin: root.currentTab === 1 ? 8 * pt : 0
            visible: root.currentTab === 1
            spacing: 8 * pt
            
            // Chip: Active
            Rectangle {
                width: activeChipText.implicitWidth + 20 * pt
                height: 28 * pt
                radius: 14 * pt
                color: root.myOrdersSubTab === 0 ? currTheme.green : currTheme.thirdBackground
                
                Text {
                    id: activeChipText
                    anchors.centerIn: parent
                    text: qsTr("Active") + " (" + root.myOrdersCount + ")"
                    font: mainFont.dapFont.semiBold12
                    color: root.myOrdersSubTab === 0 ? currTheme.white : currTheme.lightGray
                }
                
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.myOrdersSubTab = 0
                }
            }
            
            // Chip: History
            Rectangle {
                width: historyChipText.implicitWidth + 20 * pt
                height: 28 * pt
                radius: 14 * pt
                color: root.myOrdersSubTab === 1 ? currTheme.green : currTheme.thirdBackground
                
                Text {
                    id: historyChipText
                    anchors.centerIn: parent
                    text: qsTr("History") + " (" + root.orderHistoryCount + ")"
                    font: mainFont.dapFont.semiBold12
                    color: root.myOrdersSubTab === 1 ? currTheme.white : currTheme.lightGray
                }
                
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.myOrdersSubTab = 1
                }
            }
            
            // Chip: Migration
            Rectangle {
                width: migrationChipText.implicitWidth + 20 * pt
                height: 28 * pt
                radius: 14 * pt
                color: root.myOrdersSubTab === 2 ? currTheme.green : currTheme.thirdBackground
                
                Text {
                    id: migrationChipText
                    anchors.centerIn: parent
                    text: qsTr("Migration") + " (" + root.migrationOrdersCount + ")"
                    font: mainFont.dapFont.semiBold12
                    color: root.myOrdersSubTab === 2 ? currTheme.white : currTheme.lightGray
                }
                
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.myOrdersSubTab = 2
                }
            }
        }

        // Column headers
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32 * pt
            Layout.topMargin: 8 * pt
            Layout.rightMargin: 16 * pt
            spacing: 0

            Text {
                Layout.preferredWidth: root.isMigrationTab ? 100 * pt : 78 * pt
                verticalAlignment: Text.AlignVCenter
                leftPadding: 8 * pt
                rightPadding: 8 * pt
                text: qsTr("Pair")
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 100 * pt
                verticalAlignment: Text.AlignVCenter
                leftPadding: 8 * pt
                rightPadding: 8 * pt
                text: root.isMyOrdersHistory ? qsTr("Amount") : (root.isTradeHistory ? qsTr("Pay") : qsTr("Available"))
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
                visible: !root.isMyOrdersHistory  // Hide for Order History (no data in summary)
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 100 * pt
                verticalAlignment: Text.AlignVCenter
                leftPadding: 8 * pt
                rightPadding: 8 * pt
                text: qsTr("Receive")
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
            }

            Text {
                Layout.preferredWidth: 105 * pt
                verticalAlignment: Text.AlignVCenter
                leftPadding: 8 * pt
                rightPadding: 8 * pt
                text: qsTr("Rate")
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
            }

            Text {
                Layout.preferredWidth: root.isMigrationTab ? 0 : 67 * pt
                verticalAlignment: Text.AlignVCenter
                leftPadding: 8 * pt
                rightPadding: 8 * pt
                text: qsTr("Date")
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
                visible: !root.isMigrationTab
            }

            Text {
                Layout.preferredWidth: root.isTradeHistory ? 0 : 80 * pt
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignRight
                leftPadding: 8 * pt
                rightPadding: 8 * pt
                text: qsTr("Action")
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
                visible: !root.isTradeHistory
            }

            Item {
                Layout.preferredWidth: 30 * pt
            }
        }

        // Orders list
        ListView {
            id: ordersList
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.rightMargin: 8 * pt
            clip: true
            spacing: 0
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }
            
            // Track active popup to close on scroll
            property var activePopup: null
            onContentYChanged: if (activePopup) activePopup.close()

            model: root.currentModel

            delegate: Item {
                width: ordersList.width
                height: 48 * pt

                RowLayout {
                    anchors.fill: parent
                    anchors.rightMargin: 8 * pt
                    spacing: 0

                    // Pair column
                    Item {
                        Layout.preferredWidth: root.isMigrationTab ? 100 * pt : 78 * pt
                        Layout.fillHeight: true
                        
                        property bool isSell: root.isOrderHistory
                            ? (model && model.side === "ask")
                            : (model && model.side === "ASK")

                        // Migration layout (vertical: Migration text + pair)
                        Column {
                            visible: root.isMigrationTab
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8 * pt
                            spacing: 0

                            Text {
                                text: qsTr("Migration")
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                font.weight: Font.Normal
                                color: "#F0DA65"  // status-warning yellow
                            }

                            Text {
                                text: model && model.baseToken && model.quoteToken ? model.baseToken + "/" + model.quoteToken : ""
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                color: currTheme.white
                            }
                        }

                        // Normal layout (horizontal with icons)
                        Row {
                            visible: !root.isMigrationTab
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            Item {
                                width: 40 * pt
                                height: 24 * pt

                                Rectangle {
                                    width: 24 * pt
                                    height: 24 * pt
                                    radius: width / 2
                                    color: currTheme.mainBackground

                                    Text {
                                        anchors.centerIn: parent
                                        text: model && model.baseToken ? model.baseToken.charAt(0) : "?"
                                        font: mainFont.dapFont.regular10
                                        color: currTheme.white
                                    }
                                }

                                Rectangle {
                                    x: 16 * pt
                                    width: 24 * pt
                                    height: 24 * pt
                                    radius: width / 2
                                    color: currTheme.green

                                    Text {
                                        anchors.centerIn: parent
                                        text: model && model.quoteToken ? model.quoteToken.charAt(0) : "?"
                                        font: mainFont.dapFont.regular10
                                        color: currTheme.white
                                    }
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                leftPadding: 5 * pt
                                text: parent.parent.isSell ? qsTr("Sell") : qsTr("Buy")
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                color: parent.parent.isSell ? currTheme.red : currTheme.green
                            }
                        }
                    }

                    // Available/Pay column (hidden for Order History - no data in summary)
                    Item {
                        id: availableColumn
                        Layout.fillWidth: true
                        Layout.minimumWidth: root.isMyOrdersHistory ? 0 : 100 * pt
                        Layout.fillHeight: true
                        visible: !root.isMyOrdersHistory
                        
                        property bool isSell: root.isOrderHistory
                            ? (model && model.side === "ask")
                            : (model && model.side === "ASK")

                        property string fullValue:
                        {
                            if (root.isTradeHistory)
                            {
                                // For trade history (buyer events): Pay = quote (what buyer pays)
                                return model && model.quote ? model.quote : "0.00"
                            }
                            if (root.isOrderHistory)
                            {
                                // For order history, show totalAmount (or base for trade events)
                                return model && (model.totalAmount || model.base) ? (model.totalAmount || model.base) : "0.00"
                            }
                            return model && model.amount ? model.amount : "0.00"
                        }
                        property string availableToken:
                        {
                            if (root.isTradeHistory)
                            {
                                // For trade history (buyer events): Pay token = quoteToken
                                return model && model.quoteToken ? model.quoteToken : ""
                            }
                            return getAvailableToken(
                                model ? model.baseToken : "",
                                model ? model.quoteToken : "",
                                isSell ? "ASK" : "BID"
                            )
                        }

                        // Show progress bar for My Orders Active only
                        property bool showProgressBar: root.currentTab === 1 && root.myOrdersSubTab === 0
                        property double filledPct: model && model.filledPct !== undefined ? model.filledPct : 0

                        Column {
                            id: availableContentColumn
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8 * pt
                            spacing: 4 * pt

                            // Text row with its own MouseArea for tooltip
                            Item {
                                id: availableTextContainer
                                width: availableTextRow.width
                                height: availableTextRow.height

                                Row {
                                    id: availableTextRow
                                    spacing: 0

                                    Text {
                                        text: "-"
                                        font.family: "Roboto Mono"
                                        font.pixelSize: 12 * pt
                                        color: currTheme.red
                                    }

                                    Text {
                                        text: truncateValue(availableColumn.fullValue, availableColumn.availableToken, 15)
                                        font.family: "Roboto Mono"
                                        font.pixelSize: 12 * pt
                                        color: currTheme.red
                                    }

                                    Text {
                                        text: " " + availableColumn.availableToken
                                        font.family: "Roboto Mono"
                                        font.pixelSize: 12 * pt
                                        color: currTheme.lightGray
                                    }
                                }

                                MouseArea {
                                    id: availableMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                }

                                DapCustomToolTip {
                                    visible: availableMouse.containsMouse && (availableColumn.fullValue.length + availableColumn.availableToken.length + 2) > 16
                                    contentText: "-" + availableColumn.fullValue + " " + availableColumn.availableToken
                                    x: availableTextRow.width / 2 - width / 2
                                    onVisibleChanged: updatePos()
                                    bottomRect.visible: false
                                }
                            }

                            // Filled percentage progress bar
                            Item {
                                id: progressBarContainer
                                visible: availableColumn.showProgressBar
                                width: 96 * pt
                                height: 8 * pt  // Larger hit area for hover

                                Row {
                                    anchors.centerIn: parent
                                    width: parent.width
                                    height: 2 * pt
                                    spacing: 0

                                    // Filled area (red)
                                    Rectangle {
                                        width: parent.width * (availableColumn.filledPct / 100)
                                        height: parent.height
                                        color: "#F65A5A"
                                    }

                                    // Remaining area (gray)
                                    Rectangle {
                                        width: parent.width * (1 - availableColumn.filledPct / 100)
                                        height: parent.height
                                        color: "#413F4D"
                                    }
                                }

                                MouseArea {
                                    id: progressMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                }

                                DapCustomToolTip {
                                    visible: progressMouse.containsMouse
                                    contentText: availableColumn.fullValue + " " + availableColumn.availableToken + " " + qsTr("left")
                                    x: parent.width / 2 - width / 2
                                    onVisibleChanged: updatePos()
                                    bottomRect.visible: false
                                }
                            }
                        }
                    }

                    // Receive column
                    Item {
                        id: receiveColumn
                        Layout.fillWidth: true
                        Layout.minimumWidth: 100 * pt
                        Layout.fillHeight: true
                        
                        property bool isSell: root.isOrderHistory
                            ? (model && model.side === "ask")
                            : (model && model.side === "ASK")

                        property string fullValue:
                        {
                            if (root.isTradeHistory)
                            {
                                // For trade history (buyer events): Receive = base (what buyer receives)
                                return model && model.base ? model.base : "0.00"
                            }
                            if (root.isOrderHistory)
                            {
                                // For order history, show filledAmount
                                return model && model.filledAmount ? model.filledAmount : "0.00"
                            }
                            return calculateReceive(
                                model ? model.amount : "",
                                model ? model.price : "",
                                isSell ? "ASK" : "BID"
                            )
                        }
                        property string receiveToken:
                        {
                            if (root.isTradeHistory)
                            {
                                // For trade history (buyer events): Receive token = baseToken
                                return model && model.baseToken ? model.baseToken : ""
                            }
                            return getReceiveToken(
                                model ? model.baseToken : "",
                                model ? model.quoteToken : "",
                                isSell ? "ASK" : "BID"
                            )
                        }

                        Row {
                            id: receiveTextRow
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8 * pt
                            spacing: 0

                            Text {
                                text: "+"
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                color: currTheme.green
                            }

                            Text {
                                text: truncateValue(receiveColumn.fullValue, receiveColumn.receiveToken, 15)
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                color: currTheme.green
                            }

                            Text {
                                text: " " + receiveColumn.receiveToken
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                color: currTheme.lightGray
                            }
                        }

                        MouseArea {
                            id: receiveMouse
                            anchors.fill: parent
                            hoverEnabled: true
                        }

                        DapCustomToolTip {
                            visible: receiveMouse.containsMouse && (receiveColumn.fullValue.length + receiveColumn.receiveToken.length + 2) > 16
                            contentText: "+" + receiveColumn.fullValue + " " + receiveColumn.receiveToken
                            x: receiveTextRow.x + receiveTextRow.width / 2 - width / 2
                            onVisibleChanged: updatePos()
                            bottomRect.visible: false
                        }
                    }

                    // Rate column
                    Item {
                        id: rateColumn
                        Layout.preferredWidth: 105 * pt
                        Layout.fillHeight: true

                        property string fullValue: model && model.price ? model.price : "0.00"
                        property string rateToken: model && model.quoteToken ? model.quoteToken : ""

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 8 * pt
                            anchors.rightMargin: 8 * pt
                            spacing: 2 * pt

                            Text {
                                text: truncateValue(rateColumn.fullValue, rateColumn.rateToken, 14)
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                color: currTheme.white
                            }

                            Text {
                                text: rateColumn.rateToken
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                color: currTheme.lightGray
                            }
                        }

                        MouseArea {
                            id: rateMouse
                            anchors.fill: parent
                            hoverEnabled: true
                        }

                        DapCustomToolTip {
                            visible: rateMouse.containsMouse && (rateColumn.fullValue.length + rateColumn.rateToken.length + 1) > 14
                            contentText: rateColumn.fullValue + " " + rateColumn.rateToken
                            onVisibleChanged: updatePos()
                            bottomRect.visible: false
                        }
                    }

                    // Date column (hidden for Migration tab)
                    Item {
                        id: dateColumn
                        Layout.preferredWidth: root.isMigrationTab ? 0 : 67 * pt
                        Layout.fillHeight: true
                        visible: !root.isMigrationTab

                        property string fullDateValue: root.isOrderHistory
                            ? (model && (model.lastEventDate || model.fullDate) ? (model.lastEventDate || model.fullDate) : "")
                            : (model && model.fullDate ? model.fullDate : "")

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 8 * pt
                            anchors.rightMargin: 8 * pt
                            text: root.isOrderHistory
                                ? (model && (model.lastEventDate || model.date) ? (model.lastEventDate || model.date).substring(0, 10) : "")
                                : (model && model.date ? model.date : "")
                            font.family: "Roboto Mono"
                            font.pixelSize: 12 * pt
                            color: currTheme.white
                        }

                        MouseArea {
                            id: dateMouse
                            anchors.fill: parent
                            hoverEnabled: true
                        }

                        DapCustomToolTip {
                            visible: dateMouse.containsMouse && dateColumn.fullDateValue.length > 0
                            contentText: dateColumn.fullDateValue
                            onVisibleChanged: updatePos()
                            bottomRect.visible: false
                        }
                    }

                    // Action column (hidden for Trade History)
                    Item {
                        Layout.preferredWidth: root.isTradeHistory ? 0 : 80 * pt
                        Layout.fillHeight: true
                        visible: !root.isTradeHistory

                        // Purchase button (All orders tab)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8 * pt
                            text: qsTr("Purchase")
                            font.family: "Roboto Mono"
                            font.weight: Font.Normal
                            font.pixelSize: 12 * pt
                            lineHeight: 16 * pt
                            lineHeightMode: Text.FixedHeight
                            horizontalAlignment: Text.AlignRight
                            color: purchaseArea.containsMouse ? currTheme.white : currTheme.primaryPurple
                            visible: root.currentTab === 0

                            MouseArea {
                                id: purchaseArea
                                hoverEnabled: true
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked:
                                {
                                    if (model && model.hash)
                                    {
                                        console.log("Purchase order:", model.hash)
                                        root.purchaseRequested({
                                            hash: model.hash,
                                            price: model.price,
                                            amount: model.amount,
                                            side: model.side,
                                            baseToken: model.baseToken,
                                            quoteToken: model.quoteToken,
                                            minFillPolicy: model.minFillPolicy || "any",
                                            minFillValue: model.minFillValue || ""
                                        })
                                    }
                                }
                            }
                        }
                        
                        // Close button (My orders -> Active only)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8 * pt
                            text: qsTr("Cancel")
                            font.family: "Roboto Mono"
                            font.weight: Font.Normal
                            font.pixelSize: 12 * pt
                            lineHeight: 16 * pt
                            lineHeightMode: Text.FixedHeight
                            horizontalAlignment: Text.AlignRight
                            color: cancelArea.containsMouse ? currTheme.red : currTheme.primaryPurple
                            visible: root.currentTab === 1 && root.myOrdersSubTab === 0

                            MouseArea {
                                id: cancelArea
                                hoverEnabled: true
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked:
                                {
                                    if (model && model.hash)
                                    {
                                        console.log("Cancel order:", model.hash)
                                        mainWindow.srvDexCancelPopup.show({
                                            orderHash: model.hash,
                                            orderPrice: model.price,
                                            orderAmount: model.amount,
                                            orderSide: model.side,
                                            baseToken: model.baseToken,
                                            quoteToken: model.quoteToken,
                                            fee: "0.05"
                                        })
                                    }
                                }
                            }
                        }
                        
                        // Migration: Cancel button (for cancel_only availability)
                        Text {
                            id: migrationCancelText
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8 * pt
                            text: qsTr("Cancel")
                            font.family: "Roboto Mono"
                            font.weight: Font.Normal
                            font.pixelSize: 12 * pt
                            lineHeight: 16 * pt
                            lineHeightMode: Text.FixedHeight
                            horizontalAlignment: Text.AlignRight
                            color: migrationCancelArea.containsMouse ? currTheme.white : "#B3A3FF"
                            visible: root.isMigrationTab && model && model.status === "cancel_only"

                            MouseArea {
                                id: migrationCancelArea
                                hoverEnabled: true
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked:
                                {
                                    if (model && model.hash)
                                    {
                                        console.log("Open cancel legacy popup for:", model.hash)
                                        mainWindow.srvDexLegacyCancelPopup.show({
                                            orderHash: model.hash,
                                            pair: model.baseToken + "/" + model.quoteToken,
                                            tokenSell: model.baseToken,
                                            tokenBuy: model.quoteToken,
                                            rate: model.price || model.rate || "",
                                            amount: model.amount || "",
                                            fee: "0.05"
                                        })
                                    }
                                }
                            }
                        }
                        
                        // Migration: Action button with popup (for migrate availability)
                        Item {
                            id: migrationActionItem
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8 * pt
                            width: migrationActionText.implicitWidth
                            height: migrationActionText.implicitHeight
                            visible: root.isMigrationTab && model && model.status === "migrate"
                            
                            property bool popupOpen: migrationActionPopup.visible
                            property bool skipNextClick: false
                            
                            Text {
                                id: migrationActionText
                                text: qsTr("Action")
                                font.family: "Roboto Mono"
                                font.weight: Font.Normal
                                font.pixelSize: 12 * pt
                                lineHeight: 16 * pt
                                lineHeightMode: Text.FixedHeight
                                horizontalAlignment: Text.AlignRight
                                color: migrationActionArea.containsMouse || migrationActionItem.popupOpen ? currTheme.white : "#B3A3FF"
                            }
                            
                            MouseArea {
                                id: migrationActionArea
                                hoverEnabled: true
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked:
                                {
                                    if (migrationActionItem.skipNextClick)
                                    {
                                        migrationActionItem.skipNextClick = false
                                        return
                                    }
                                    if (migrationActionPopup.visible)
                                    {
                                        migrationActionPopup.close()
                                    }
                                    else
                                    {
                                        migrationActionPopup.open()
                                    }
                                }
                            }
                            
                            Popup {
                                id: migrationActionPopup
                                x: -width + migrationActionItem.width
                                y: migrationActionItem.height + 4 * pt
                                width: 120 * pt
                                padding: 8 * pt
                                topPadding: 8 * pt
                                bottomPadding: 8 * pt
                                leftPadding: 0
                                rightPadding: 0
                                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
                                
                                onOpened: ordersList.activePopup = migrationActionPopup
                                onClosed:
                                {
                                    if (ordersList.activePopup === migrationActionPopup) ordersList.activePopup = null
                                    if (migrationActionArea.containsMouse) migrationActionItem.skipNextClick = true
                                }
                                
                                background: Rectangle {
                                    color: currTheme.mainBackground
                                    border.color: currTheme.secondaryBackground
                                    border.width: 1 * pt
                                    radius: 12 * pt
                                    
                                    layer.enabled: true
                                    layer.effect: DropShadow {
                                        horizontalOffset: 0
                                        verticalOffset: 4 * pt
                                        radius: 8 * pt
                                        samples: 17
                                        color: "#26000000"
                                    }
                                }
                                
                                contentItem: Column {
                                    spacing: 0
                                    
                                    // Migrate button row
                                    Rectangle {
                                        width: 120 * pt
                                        height: 40 * pt
                                        color: migrateRowArea.containsMouse ? currTheme.secondaryBackground : "transparent"
                                        
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.leftMargin: 12 * pt
                                            text: qsTr("Migrate")
                                            font: mainFont.dapFont.semiBold14
                                            color: migrateRowArea.containsMouse ? currTheme.white : currTheme.lightGray
                                        }
                                        
                                        MouseArea {
                                            id: migrateRowArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked:
                                            {
                                                migrationActionPopup.close()
                                                console.log("Open migrate popup for:", model.hash)
                                                mainWindow.srvDexMigratePopup.show({
                                                    orderHash: model.hash || "",
                                                    pair: model.baseToken + "/" + model.quoteToken,
                                                    tokenSell: model.baseToken,
                                                    tokenBuy: model.quoteToken,
                                                    rate: model.rate || model.price || "",
                                                    amount: model.amount || "",
                                                    fee: "0.05"
                                                })
                                            }
                                        }
                                    }
                                    
                                    // Cancel button row
                                    Rectangle {
                                        width: 120 * pt
                                        height: 40 * pt
                                        color: cancelRowArea.containsMouse ? currTheme.secondaryBackground : "transparent"
                                        
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.leftMargin: 12 * pt
                                            text: qsTr("Cancel")
                                            font: mainFont.dapFont.semiBold14
                                            color: cancelRowArea.containsMouse ? currTheme.white : currTheme.lightGray
                                        }
                                        
                                        MouseArea {
                                            id: cancelRowArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked:
                                            {
                                                migrationActionPopup.close()
                                                console.log("Open cancel legacy popup for:", model.hash)
                                                mainWindow.srvDexLegacyCancelPopup.show({
                                                    orderHash: model.hash || "",
                                                    pair: model.baseToken + "/" + model.quoteToken,
                                                    tokenSell: model.baseToken,
                                                    tokenBuy: model.quoteToken,
                                                    rate: model.rate || model.price || "",
                                                    amount: model.amount || "",
                                                    fee: "0.05"
                                                })
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8 * pt
                            text: {
                                if (!model) return ""
                                switch (model.status) {
                                    case "completed":
                                    case "fully filled": return qsTr("Completed")
                                    case "cancelled": return qsTr("Cancelled")
                                    case "partial":
                                    case "partially filled": return qsTr("Partial")
                                    case "active":
                                    case "open": return qsTr("Active")
                                    default: return model.status || ""
                                }
                            }
                            font.family: "Roboto Mono"
                            font.weight: Font.Normal
                            font.pixelSize: 12 * pt
                            lineHeight: 16 * pt
                            lineHeightMode: Text.FixedHeight
                            horizontalAlignment: Text.AlignRight
                            color: {
                                if (!model || model.status === undefined) return "#94A3B8"
                                switch (model.status) {
                                    case "completed":
                                    case "fully filled": return currTheme.green || "#10B981"
                                    case "cancelled": return currTheme.red || "#EF4444"
                                    case "partial":
                                    case "partially filled": return "#F59E0B"
                                    case "active":
                                    case "open": return currTheme.blue || "#3B82F6"
                                    default: return "#94A3B8"
                                }
                            }
                            visible: root.isMyOrdersHistory
                        }
                    }

                    // Settings icon
                    Item {
                        id: settingsItem
                        Layout.preferredWidth: 28 * pt
                        Layout.fillHeight: true

                        property bool popupOpen: settingsPopup.visible
                        property bool skipNextClick: false
                        
                        signal togglePopup()
                        
                        onTogglePopup:
                        {
                            if (skipNextClick)
                            {
                                skipNextClick = false
                                return
                            }
                            if (settingsPopup.visible)
                            {
                                settingsPopup.close()
                            }
                            else
                            {
                                settingsPopup.open()
                            }
                        }

                        Image {
                            anchors.centerIn: parent
                            width: 20 * pt
                            height: 20 * pt
                            source: (settingsArea.containsMouse || settingsItem.popupOpen)
                                    ? pathResources + pathTheme + "/icons/other/settings_hover_icon.svg"
                                    : pathResources + pathTheme + "/icons/other/settings_icon.svg"
                            sourceSize: Qt.size(20 * pt, 20 * pt)
                            fillMode: Image.PreserveAspectFit

                            MouseArea {
                                id: settingsArea
                                hoverEnabled: true
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: settingsItem.togglePopup()
                            }
                        }

                        // Settings popup
                        Popup {
                            id: settingsPopup
                            x: -width + settingsItem.width
                            width: 200 * pt
                            padding: 0
                            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
                            
                            // Calculate if popup should appear above or below
                            // Base: 56pt (CFScan row), +40 (details btn) +1 (separator) for My Orders, +28 for fill policy
                            property bool isMigrationTab: root.currentTab === 1 && root.myOrdersSubTab === 2
                            property string policyValue: model ? (model.minFillPolicy ? model.minFillPolicy : "any") : "any"
                            property bool hasFillPolicy: !root.isTradeHistory && !isMigrationTab
                            property real popupHeight: (root.isMyOrdersHistory ? 97 * pt : 56 * pt) + (hasFillPolicy ? 28 * pt : 0)
                            property bool showAbove: false
                            
                            y: showAbove ? -popupHeight + 10 * pt : settingsItem.height - 10 * pt
                            
                            onAboutToShow:
                            {
                                // Map to window to get absolute position
                                var posInWindow = settingsItem.mapToItem(null, 0, settingsItem.height)
                                var windowHeight = mainWindow.height || 900
                                var footerHeight = 50 * pt  // Reserve space for footer
                                
                                // Space below popup position to bottom of visible area (above footer)
                                var spaceBelow = windowHeight - footerHeight - posInWindow.y
                                showAbove = spaceBelow < popupHeight
                            }
                            
                            onOpened: ordersList.activePopup = settingsPopup
                            onClosed:
                            {
                                if (ordersList.activePopup === settingsPopup) ordersList.activePopup = null
                                if (settingsArea.containsMouse) settingsItem.skipNextClick = true
                            }
                            
                            background: Rectangle {
                                color: currTheme.mainBackground
                                border.color: currTheme.secondaryBackground
                                border.width: 1 * pt
                                radius: 12 * pt
                                
                                layer.enabled: true
                                layer.effect: DropShadow {
                                    horizontalOffset: 0
                                    verticalOffset: 4 * pt
                                    radius: 8 * pt
                                    samples: 17
                                    color: "#26000000"
                                }
                            }

                            contentItem: Column {
                                padding: 8 * pt
                                spacing: 0

                                // Details button (for My Orders and Order History tabs, but not Migration)
                                Item {
                                    width: 184 * pt
                                    height: 40 * pt
                                    visible: root.currentTab === 1 && !root.isMigrationTab

                                    Text {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 12 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("Order Details")
                                        font: mainFont.dapFont.semiBold14
                                        color: detailsMouseArea.containsMouse ? currTheme.white : currTheme.lightGray
                                    }

                                    Image {
                                        anchors.right: parent.right
                                        anchors.rightMargin: 12 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 16 * pt
                                        height: 16 * pt
                                        source: pathResources + pathTheme + "/icons/other/ic_info.svg"
                                        sourceSize: Qt.size(16 * pt, 16 * pt)
                                    }

                                    MouseArea {
                                        id: detailsMouseArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            settingsPopup.close()
                                            // For My Orders Active use hash, for My Orders History use orderRoot
                                            var orderHash = root.isMyOrdersHistory 
                                                ? (model.orderRoot || "") 
                                                : (model.hash || "")
                                            orderDetailsPopup.orderRoot = orderHash
                                            
                                            var pct = root.isMyOrdersHistory 
                                                ? (parseInt(model.filledPercent) || 0)
                                                : 0
                                            orderDetailsPopup.orderData = {
                                                pair: model.pair || "",
                                                side: root.isMyOrdersHistory ? (model.side || "") : (model.direction || ""),
                                                price: model.price || "",
                                                totalAmount: root.isMyOrdersHistory ? (model.totalAmount || "") : (model.amount || ""),
                                                filledAmount: root.isMyOrdersHistory ? (model.filledAmount || "") : "",
                                                filledPercent: pct,
                                                status: model.status || "",
                                                createdDate: root.isMyOrdersHistory ? (model.createdDate || "") : (model.date || ""),
                                                eventsCount: root.isMyOrdersHistory ? (parseInt(model.eventsCount) || 0) : 0,
                                                baseToken: model.baseToken || "",
                                                quoteToken: model.quoteToken || "",
                                                minFillPolicy: model.minFillPolicy || "any",
                                                minFillValue: model.minFillValue || ""
                                            }
                                            orderDetailsPopup.loadEvents()
                                            orderDetailsPopup.open()
                                        }
                                    }
                                }

                                // Fill Policy row (visible for all orders except trades/migration)
                                Item {
                                    width: 184 * pt
                                    height: 28 * pt
                                    visible: settingsPopup.hasFillPolicy

                                    Text {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 12 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: {
                                            var policy = model ? (model.minFillPolicy || "any") : "any"
                                            var value = model ? (model.minFillValue || "") : ""
                                            var baseToken = model ? (model.baseToken || "") : ""
                                            switch (policy) {
                                                case "aon": return qsTr("Fill policy") + " AON"
                                                case "min": return qsTr("Fill policy") + " Min " + value + " " + baseToken
                                                case "min_percent": return qsTr("Fill policy") + " Min " + value + "%"
                                                case "min_from_origin": return qsTr("Fill policy") + " Min " + value + "% " + qsTr("from origin")
                                                case "any":
                                                default: return qsTr("Fill policy") + " Any"
                                            }
                                        }
                                        font: mainFont.dapFont.regular12
                                        color: currTheme.lightGray
                                    }
                                }

                                // Separator (for My Orders and Order History tabs, but not Migration)
                                Rectangle {
                                    width: 176 * pt
                                    height: 1 * pt
                                    color: currTheme.secondaryBackground
                                    visible: root.currentTab === 1 && !root.isMigrationTab
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }

                                // CFScan row: hash click = copy, browser icon = open in browser
                                Item {
                                    id: cfScanRow
                                    width: 184 * pt
                                    height: 40 * pt

                                    property string hashValue: root.isMyOrdersHistory
                                        ? (model && model.lastTxHash ? model.lastTxHash : "")
                                        : (root.isTradeHistory 
                                            ? (model && model.txHash ? model.txHash : "")
                                            : (model && model.hash ? model.hash : ""))

                                    Text {
                                        id: cfScanLabel
                                        anchors.left: parent.left
                                        anchors.leftMargin: 12 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("CFScan")
                                        font: mainFont.dapFont.semiBold14
                                        color: currTheme.lightGray
                                    }

                                    // Hash text - click to copy
                                    Text {
                                        id: hashText
                                        anchors.left: cfScanLabel.right
                                        anchors.leftMargin: 10 * pt
                                        anchors.right: browserIcon.left
                                        anchors.rightMargin: 8 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        // Shorter hash for popup: 4...4 instead of 6...4
                                        text: cfScanRow.hashValue.length > 10
                                            ? cfScanRow.hashValue.substring(0, 4) + "..." + cfScanRow.hashValue.substring(cfScanRow.hashValue.length - 4)
                                            : cfScanRow.hashValue
                                        font: mainFont.dapFont.semiBold14
                                        color: hashMouseArea.containsMouse ? currTheme.white : currTheme.primaryPurple

                                        MouseArea {
                                            id: hashMouseArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked:
                                            {
                                                if (cfScanRow.hashValue)
                                                {
                                                    clipboard.setText(cfScanRow.hashValue)
                                                    mainWindow.showInfoNotification(qsTr("Hash copied"), "check_icon.png")
                                                }
                                                settingsPopup.close()
                                            }
                                        }
                                    }

                                    // Browser icon - click to open in browser
                                    Image {
                                        id: browserIcon
                                        anchors.right: parent.right
                                        anchors.rightMargin: 12 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 16 * pt
                                        height: 16 * pt
                                        source: browserMouseArea.containsMouse
                                            ? pathResources + pathTheme + "/icons/other/browser_hover.svg"
                                            : pathResources + pathTheme + "/icons/other/browser.svg"
                                        sourceSize: Qt.size(16 * pt, 16 * pt)
                                        fillMode: Image.PreserveAspectFit

                                        MouseArea {
                                            id: browserMouseArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked:
                                            {
                                                if (cfScanRow.hashValue && model && model.network)
                                                {
                                                    Qt.openUrlExternally("https://scan.cellframe.net/datum-details/" + cfScanRow.hashValue + "?net=" + model.network)
                                                }
                                                settingsPopup.close()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Divider
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 16 * pt
                    anchors.rightMargin: 16 * pt
                    height: 1 * pt
                    color: currTheme.thirdBackground
                    visible: index < ordersList.count - 1
                }
            }

            // Empty state
            Text {
                anchors.centerIn: parent
                text:
                {
                    if (root.currentTab === 1)
                    {
                        if (root.myOrdersSubTab === 0) return qsTr("No active orders")
                        if (root.myOrdersSubTab === 1) return qsTr("No order history")
                        if (root.myOrdersSubTab === 2) return qsTr("No migration orders")
                        return qsTr("No orders from your wallet")
                    }
                    else if (root.currentTab === 2)
                    {
                        return qsTr("No trades")
                    }
                    return qsTr("No orders")
                }
                font: mainFont.dapFont.medium14
                color: currTheme.lightGray
                visible: !root.currentModel || root.currentModel.count === 0
            }
        }
    }

    // Order Details Popup with Timeline
    Popup {
        id: orderDetailsPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(700 * pt, mainWindow.width - 80 * pt)
        height: Math.min(600 * pt, mainWindow.height - 120 * pt)
        modal: true
        dim: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        padding: 0

        property string orderRoot: ""
        property var orderData: ({})
        property var events: []
        property bool isLoading: false

        function loadEvents() {
            if (orderRoot && srvDexModule) {
                isLoading = true
                events = []
                srvDexModule.requestOrderDetails(orderRoot)
            } else {
                events = []
            }
        }
        
        Connections {
            target: srvDexModule
            function onOrderDetailsReceived(orderHash, eventsList) {
                if (orderHash === orderDetailsPopup.orderRoot) {
                    orderDetailsPopup.events = eventsList
                    orderDetailsPopup.isLoading = false
                }
            }
        }

        function getEventIcon(type) {
            switch(type) {
                case "order": return "📝"
                case "market": return "✓"
                case "targeted": return "🎯"
                case "update": return "✏️"
                case "cancellation": return "✕"
                default: return "•"
            }
        }

        function getEventLabel(type) {
            switch(type) {
                case "order": return qsTr("Order Created")
                case "market": return qsTr("Market Fill")
                case "targeted": return qsTr("Targeted Fill")
                case "update": return qsTr("Order Updated")
                case "cancellation": return qsTr("Order Cancelled")
                default: return type
            }
        }

        function getEventColor(type) {
            switch(type) {
                case "order": return "#3b82f6"      // blue
                case "market": return "#10b981"     // green
                case "targeted": return "#8b5cf6"   // purple
                case "update": return "#f59e0b"     // yellow
                case "cancellation": return "#ef4444" // red
                default: return currTheme.lightGray
            }
        }

        background: Rectangle {
            color: currTheme.mainBackground
            border.color: currTheme.secondaryBackground
            border.width: 1 * pt
            radius: 16 * pt

            layer.enabled: true
            layer.effect: DropShadow {
                horizontalOffset: 0
                verticalOffset: 8 * pt
                radius: 24 * pt
                samples: 25
                color: "#40000000"
            }
        }

        contentItem: Item {
            // Header
            Rectangle {
                id: popupHeader
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 60 * pt
                color: currTheme.secondaryBackground
                radius: 16 * pt

                // Bottom corners should be square
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 16 * pt
                    color: parent.color
                }

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 20 * pt
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12 * pt

                    // Side badge
                    Rectangle {
                        width: 50 * pt
                        height: 24 * pt
                        radius: 6 * pt
                        color: orderDetailsPopup.orderData.side === "ask"
                            ? Qt.rgba(239/255, 68/255, 68/255, 0.15)
                            : Qt.rgba(16/255, 185/255, 129/255, 0.15)

                        Text {
                            anchors.centerIn: parent
                            text: orderDetailsPopup.orderData.side === "ask" ? "SELL" : "BUY"
                            font: mainFont.dapFont.bold12
                            color: orderDetailsPopup.orderData.side === "ask" ? "#ef4444" : "#10b981"
                        }
                    }

                    Text {
                        text: orderDetailsPopup.orderData.pair || ""
                        font: mainFont.dapFont.bold15
                        color: currTheme.white
                    }
                }

                // Close button
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 16 * pt
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32 * pt
                    height: 32 * pt
                    radius: 8 * pt
                    color: closeMouseArea.containsMouse ? Qt.rgba(239/255, 68/255, 68/255, 0.15) : "transparent"
                    border.color: closeMouseArea.containsMouse ? "#ef4444" : currTheme.secondaryBackground
                    border.width: 1 * pt

                    Text {
                        anchors.centerIn: parent
                        text: "×"
                        font.pixelSize: 20 * pt
                        color: closeMouseArea.containsMouse ? "#ef4444" : currTheme.lightGray
                    }

                    MouseArea {
                        id: closeMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: orderDetailsPopup.close()
                    }
                }
            }

            // Summary section
            Rectangle {
                id: summarySection
                anchors.top: popupHeader.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 16 * pt
                height: 80 * pt
                color: currTheme.secondaryBackground
                radius: 10 * pt

                Row {
                    anchors.fill: parent
                    anchors.margins: 12 * pt

                    // Total Amount
                    Item {
                        width: parent.width / 4
                        height: parent.height

                        Column {
                            anchors.centerIn: parent
                            spacing: 4 * pt

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: orderDetailsPopup.orderData.totalAmount || "0"
                                font: mainFont.dapFont.bold14
                                color: currTheme.white
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: qsTr("Total")
                                font: mainFont.dapFont.regular12
                                color: currTheme.lightGray
                            }
                        }
                    }

                    // Filled Amount
                    Item {
                        width: parent.width / 4
                        height: parent.height

                        Column {
                            anchors.centerIn: parent
                            spacing: 4 * pt

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: orderDetailsPopup.orderData.filledAmount || "0"
                                font: mainFont.dapFont.bold14
                                color: "#10b981"
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: qsTr("Filled")
                                font: mainFont.dapFont.regular12
                                color: currTheme.lightGray
                            }
                        }
                    }

                    // Price
                    Item {
                        width: parent.width / 4
                        height: parent.height

                        Column {
                            anchors.centerIn: parent
                            spacing: 4 * pt

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: orderDetailsPopup.orderData.price || "0"
                                font: mainFont.dapFont.bold14
                                color: currTheme.white
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: qsTr("Price")
                                font: mainFont.dapFont.regular12
                                color: currTheme.lightGray
                            }
                        }
                    }

                    // Events Count
                    Item {
                        width: parent.width / 4
                        height: parent.height

                        Column {
                            anchors.centerIn: parent
                            spacing: 4 * pt

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: orderDetailsPopup.events.length.toString()
                                font: mainFont.dapFont.bold14
                                color: currTheme.white
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: qsTr("Events")
                                font: mainFont.dapFont.regular12
                                color: currTheme.lightGray
                            }
                        }
                    }
                }
            }

            // Progress bar
            Item {
                id: progressSection
                anchors.top: summarySection.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 16 * pt
                height: 40 * pt

                Row {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right

                    Text {
                        text: qsTr("Fill Progress")
                        font: mainFont.dapFont.regular12
                        color: currTheme.lightGray
                    }
                    Item { width: parent.width - 100 * pt; height: 1 }
                    Text {
                        text: (orderDetailsPopup.orderData.filledPercent || 0) + "%"
                        font: mainFont.dapFont.bold12
                        color: "#10b981"
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 8 * pt
                    radius: 4 * pt
                    color: currTheme.secondaryBackground

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * (orderDetailsPopup.orderData.filledPercent || 0) / 100
                        radius: 4 * pt
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#3b82f6" }
                            GradientStop { position: 1.0; color: "#10b981" }
                        }
                    }
                }
            }

            // Fill Policy row (visible for orders, not for trades)
            Row {
                id: fillPolicyRow
                anchors.top: progressSection.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 16 * pt
                anchors.topMargin: 12 * pt
                height: 20 * pt
                visible: !root.isTradeHistory && (root.currentTab !== 1 || root.myOrdersSubTab !== 2)

                Text {
                    text: {
                        var policy = orderDetailsPopup.orderData.minFillPolicy || "any"
                        var value = orderDetailsPopup.orderData.minFillValue || ""
                        var baseToken = orderDetailsPopup.orderData.baseToken || ""
                        switch (policy) {
                            case "aon": return qsTr("Fill policy") + " AON"
                            case "min": return qsTr("Fill policy") + " Min " + value + " " + baseToken
                            case "min_percent": return qsTr("Fill policy") + " Min " + value + "%"
                            case "min_from_origin": return qsTr("Fill policy") + " Min " + value + "% " + qsTr("from origin")
                            default: return qsTr("Fill policy") + " Any"
                        }
                    }
                    font: mainFont.dapFont.regular12
                    color: currTheme.lightGray
                }
            }

            // Timeline title
            Text {
                id: timelineTitle
                anchors.top: fillPolicyRow.visible ? fillPolicyRow.bottom : progressSection.bottom
                anchors.left: parent.left
                anchors.leftMargin: 16 * pt
                anchors.topMargin: 16 * pt
                text: qsTr("Event Timeline")
                font: mainFont.dapFont.semiBold14
                color: currTheme.white
            }

            // Loading indicator
            BusyIndicator {
                anchors.centerIn: parent
                running: orderDetailsPopup.isLoading
                visible: running
                width: 40 * pt
                height: 40 * pt
            }
            
            // Empty state
            Text {
                anchors.centerIn: parent
                text: qsTr("No events found")
                font: mainFont.dapFont.regular14
                color: currTheme.gray
                visible: !orderDetailsPopup.isLoading && orderDetailsPopup.events.length === 0
            }

            // Timeline list
            ListView {
                id: timelineList
                anchors.top: timelineTitle.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 16 * pt
                anchors.topMargin: 8 * pt
                clip: true
                spacing: 0
                visible: !orderDetailsPopup.isLoading && orderDetailsPopup.events.length > 0
                model: orderDetailsPopup.events

                delegate: Item {
                    width: timelineList.width
                    height: 70 * pt

                    // Timeline line
                    Rectangle {
                        id: timelineLine
                        anchors.left: parent.left
                        anchors.leftMargin: 11 * pt
                        anchors.top: timelineDot.bottom
                        anchors.bottom: parent.bottom
                        width: 2 * pt
                        color: index < timelineList.count - 1 ? "#3b82f6" : "transparent"
                        opacity: 0.5
                    }

                    // Timeline dot
                    Rectangle {
                        id: timelineDot
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.topMargin: 8 * pt
                        width: 24 * pt
                        height: 24 * pt
                        radius: 12 * pt
                        color: Qt.rgba(
                            orderDetailsPopup.getEventColor(modelData.type).r || 0.23,
                            orderDetailsPopup.getEventColor(modelData.type).g || 0.51,
                            orderDetailsPopup.getEventColor(modelData.type).b || 0.96,
                            0.15
                        )
                        border.width: 2 * pt
                        border.color: orderDetailsPopup.getEventColor(modelData.type)

                        Text {
                            anchors.centerIn: parent
                            text: orderDetailsPopup.getEventIcon(modelData.type)
                            font.pixelSize: 10 * pt
                        }
                    }

                    // Event card
                    Rectangle {
                        anchors.left: timelineDot.right
                        anchors.leftMargin: 12 * pt
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.topMargin: 4 * pt
                        height: 62 * pt
                        color: currTheme.secondaryBackground
                        radius: 8 * pt

                        Column {
                            anchors.fill: parent
                            anchors.margins: 10 * pt
                            spacing: 4 * pt

                            // Header row
                            Row {
                                width: parent.width

                                Text {
                                    text: orderDetailsPopup.getEventLabel(modelData.type)
                                    font: mainFont.dapFont.semiBold12
                                    color: orderDetailsPopup.getEventColor(modelData.type)
                                }

                                Item { width: parent.width - 200 * pt; height: 1 }

                                Text {
                                    text: modelData.ts_str || modelData.fullDate || modelData.tsStr || ""
                                    font: mainFont.dapFont.regular10
                                    color: currTheme.lightGray
                                }
                            }

                            // Details row
                            Row {
                                width: parent.width
                                spacing: 16 * pt

                                Text {
                                    text: qsTr("Amount: ") + (modelData.base || "0") + " " + (orderDetailsPopup.orderData.baseToken || "")
                                    font: mainFont.dapFont.regular11
                                    color: currTheme.white
                                }

                                Text {
                                    text: qsTr("Price: ") + (modelData.price || "0")
                                    font: mainFont.dapFont.regular11
                                    color: currTheme.lightGray
                                }
                            }

                            // TX Hash row
                            Row {
                                width: parent.width
                                spacing: 4 * pt

                                Text {
                                    text: "TX: "
                                    font: mainFont.dapFont.regular10
                                    color: currTheme.lightGray
                                }

                                Text {
                                    property string hash: modelData.tx_hash || modelData.txHash || ""
                                    text: hash
                                        ? hash.substring(0, 8) + "..." + hash.substring(hash.length - 6)
                                        : ""
                                    font: mainFont.dapFont.regular10
                                    color: txHashMouseArea.containsMouse ? currTheme.white : "#3b82f6"

                                    MouseArea {
                                        id: txHashMouseArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (parent.hash) {
                                                clipboard.setText(parent.hash)
                                                mainWindow.showInfoNotification(qsTr("TX Hash copied"), "check_icon.png")
                                            }
                                        }
                                    }
                                }
                            }

                            // Buyer row (for market/targeted trades)
                            Row {
                                width: parent.width
                                spacing: 4 * pt
                                visible: (modelData.type === "market" || modelData.type === "targeted" || modelData.type === "market trade") && modelData.buyer

                                Text {
                                    text: qsTr("Buyer: ")
                                    font: mainFont.dapFont.regular10
                                    color: currTheme.lightGray
                                }

                                Text {
                                    property string buyerAddr: modelData.buyer || ""
                                    property string currentAddr: {
                                        var walletName = walletModule.getCurrentWalletName()
                                        var network = srvDexModule.network || ""
                                        return walletModule.getAddressWallet(network, walletName) || ""
                                    }
                                    property bool isMe: buyerAddr && currentAddr && buyerAddr === currentAddr

                                    text: isMe ? qsTr("You") : (buyerAddr ? buyerAddr.substring(0, 8) + "..." + buyerAddr.substring(buyerAddr.length - 4) : "")
                                    font: isMe ? mainFont.dapFont.bold10 : mainFont.dapFont.regular10
                                    color: isMe ? "#10b981" : currTheme.lightGray

                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (parent.buyerAddr) {
                                                clipboard.setText(parent.buyerAddr)
                                                mainWindow.showInfoNotification(qsTr("Buyer address copied"), "check_icon.png")
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
