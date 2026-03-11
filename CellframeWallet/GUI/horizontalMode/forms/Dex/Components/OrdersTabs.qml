import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import DapCoinCalculator
import qmlclipboard 1.0

import "qrc:/widgets"
import "../../controls/NewCommon"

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
            
            // Update active state for the NEW wallet (not the old one!)
            root.walletIsActive = checkWalletIsActive()
            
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
    DapCoinCalculator
    {
        id: coinCalculator
    }
    
    // Expose dependencies for child components
    property alias coinCalculator: coinCalculator
    property alias clipboard: clipboard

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
        var model = null
        switch (currentTab)
        {
        case 0:
            model = allOrdersModel
            break
        case 1:
            // My orders subtabs: 0 = Active, 1 = History, 2 = Migration
            if (myOrdersSubTab === 0) model = myOrdersModel
            else if (myOrdersSubTab === 1) model = orderHistoryModel
            else model = srvXchangeMigrationOrdersModel // Migration - legacy xchange orders
            break
        case 2:
            model = tradeHistoryModel
            break
        default:
            model = allOrdersModel
        }
        return model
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

    // Navigate from done popup
    Connections
    {
        target: mainWindow.srvDexDonePopup
        function onGoToMyOrders()
        {
            root.currentTab = 1
            root.myOrdersSubTab = 0
            scrollToOrders()
        }
        function onGoToTradeHistory()
        {
            root.currentTab = 2
            scrollToOrders()
        }
    }

    function scrollToOrders()
    {
        if (parentFlickable)
        {
            var targetY = root.mapToItem(parentFlickable.contentItem, 0, 0).y
            var maxY = Math.max(0, parentFlickable.contentHeight - parentFlickable.height)
            // Clamp contentY to valid range [0, maxY]
            parentFlickable.contentY = Math.min(Math.max(0, targetY), maxY)
        }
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
            Layout.preferredHeight: root.currentTab === 1 ? 24 * pt : 0
            Layout.topMargin: root.currentTab === 1 ? 8 * pt : 0
            visible: root.currentTab === 1
            spacing: 8 * pt
            
            // Chip: Active
            Rectangle {
                width: activeChipText.implicitWidth + 16 * pt
                height: 24 * pt
                radius: 12 * pt
                color: root.myOrdersSubTab === 0 || activeChipMa.containsMouse
                       ? currTheme.chipActive : currTheme.chipDefault

                Text {
                    id: activeChipText
                    anchors.centerIn: parent
                    text: qsTr("Active") + " (" + root.myOrdersCount + ")"
                    font: mainFont.dapFont.semiBold14
                    color: root.myOrdersSubTab === 0 || activeChipMa.containsMouse
                           ? currTheme.white : currTheme.lightGray
                }

                MouseArea {
                    id: activeChipMa
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: root.myOrdersSubTab = 0
                }
            }
            
            // Chip: History
            Rectangle {
                width: historyChipText.implicitWidth + 16 * pt
                height: 24 * pt
                radius: 12 * pt
                color: root.myOrdersSubTab === 1 || historyChipMa.containsMouse
                       ? currTheme.chipActive : currTheme.chipDefault

                Text {
                    id: historyChipText
                    anchors.centerIn: parent
                    text: qsTr("History") + " (" + root.orderHistoryCount + ")"
                    font: mainFont.dapFont.semiBold14
                    color: root.myOrdersSubTab === 1 || historyChipMa.containsMouse
                           ? currTheme.white : currTheme.lightGray
                }

                MouseArea {
                    id: historyChipMa
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: root.myOrdersSubTab = 1
                }
            }
            
            // Chip: Migration
            Rectangle {
                width: migrationChipText.implicitWidth + 16 * pt
                height: 24 * pt
                radius: 12 * pt
                color: root.myOrdersSubTab === 2 || migrationChipMa.containsMouse
                       ? currTheme.chipActive : currTheme.chipDefault

                Text {
                    id: migrationChipText
                    anchors.centerIn: parent
                    text: qsTr("Migration") + " (" + root.migrationOrdersCount + ")"
                    font: mainFont.dapFont.semiBold14
                    color: root.myOrdersSubTab === 2 || migrationChipMa.containsMouse
                           ? currTheme.white : currTheme.lightGray
                }

                MouseArea {
                    id: migrationChipMa
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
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

            // Cancel all orders button
            Item {
                Layout.preferredWidth: 28 * pt
                Layout.preferredHeight: 20 * pt
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    id: cancelAllButton
                    anchors.centerIn: parent
                    width: 20 * pt
                    height: 20 * pt
                    radius: 4 * pt
                    color: cancelAllMouseArea.containsMouse ? currTheme.rowHover : currTheme.thirdBackground
                    visible: root.currentTab === 1 && root.myOrdersSubTab === 0 && root.myOrdersCount > 0

                    Image {
                        id: cancelAllIcon
                        anchors.centerIn: parent
                        width: 16 * pt
                        height: 16 * pt
                        source: "qrc:/otherQrc/otherQrc/gui_icons/trash_icon.svg"
                        sourceSize: Qt.size(16 * pt, 16 * pt)
                        visible: false
                    }

                    ColorOverlay {
                        anchors.fill: cancelAllIcon
                        source: cancelAllIcon
                        color: cancelAllMouseArea.containsMouse ? "#F87A7A" : currTheme.red
                    }

                    MouseArea {
                        id: cancelAllMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var pairName = srvDexModule ? (srvDexModule.baseToken + "/" + srvDexModule.quoteToken) : ""
                            var network = srvDexModule ? (srvDexModule.networkFilter || srvDexModule.network || "") : ""
                            var feeInfo = walletModule.getFee(network)
                            mainWindow.srvDexCancelAllPopup.show({
                                ordersCount: root.myOrdersCount,
                                pairName: pairName,
                                networkFee: feeInfo.network_fee || "0.0",
                                networkFeeToken: feeInfo.fee_ticker || "",
                                validatorFee: feeInfo.validator_fee || "0.0",
                                validatorFeeToken: feeInfo.fee_ticker || ""
                            })
                        }
                    }

                    // Tooltip on hover
                    Rectangle {
                        visible: cancelAllMouseArea.containsMouse
                        width: cancelAllTooltipText.implicitWidth + 16 * pt
                        height: 32 * pt
                        color: currTheme.mainBackground
                        border.color: currTheme.thirdBackground
                        border.width: 1
                        radius: 4 * pt
                        anchors.right: parent.right
                        anchors.bottom: parent.top
                        anchors.bottomMargin: 4 * pt

                        layer.enabled: true
                        layer.effect: DropShadow {
                            horizontalOffset: 0
                            verticalOffset: 4
                            radius: 8
                            samples: 17
                            color: "#4D000000"
                        }

                        Text {
                            id: cancelAllTooltipText
                            anchors.centerIn: parent
                            text: qsTr("Cancel all orders")
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.red
                        }
                    }
                }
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
            ScrollBar.vertical: CFScrollBar {
                policy: ordersList.contentHeight > ordersList.height 
                        ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
            }
            
            // Track active popup to close on scroll
            property var activePopup: null
            onContentYChanged: if (activePopup) activePopup.close()

            model: root.currentModel

            delegate: Item {
                width: ordersList.width
                height: 48 * pt
                
                // Pending order properties
                property bool isPending: model && model.isPending === true
                property string pendingStatus: model && model.pendingStatus ? model.pendingStatus : ""
                property bool isFromMempool: model && model.isFromMempool === true
                
                // Dimmed style for pending orders
                opacity: isPending ? 0.7 : 1.0

                // Mempool-discovered order (another device) — show info message
                Row {
                    visible: isFromMempool
                    anchors.fill: parent
                    anchors.leftMargin: 8 * pt
                    spacing: 8 * pt

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0

                        Text {
                            text: {
                                var base = pendingStatus ? pendingStatus.replace("_queued", "").replace("_done", "") : ""
                                if (base === "creating") return qsTr("Creating")
                                if (base === "removing") return qsTr("Removing")
                                if (base === "migrating") return qsTr("Migrating")
                                return qsTr("Pending")
                            }
                            font.family: "Roboto Mono"
                            font.pixelSize: 12 * pt
                            font.weight: Font.Normal
                            color: currTheme.darkYellow
                        }

                        Text {
                            text: qsTr("in mempool")
                            font.family: "Roboto Mono"
                            font.pixelSize: 10 * pt
                            color: "#545454"
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Operation performed on another device. Insufficient data.")
                        font.family: "Roboto Mono"
                        font.pixelSize: 11 * pt
                        color: currTheme.lightGray
                        elide: Text.ElideRight
                        width: parent.width - 120 * pt
                    }
                }

                RowLayout {
                    visible: !isFromMempool
                    anchors.fill: parent
                    anchors.rightMargin: 8 * pt
                    spacing: 0

                    // Pair column
                    Item {
                        Layout.preferredWidth: root.isMigrationTab ? 100 * pt : 78 * pt
                        Layout.fillHeight: true

                        // side is lowercase in C++ model ("ask" or "bid")
                        property bool isSell: model && (model.side === "ask" || model.side === "ASK")
                        
                        // Pending order layout (vertical: status text + location)
                        Column {
                            visible: isPending && !root.isMigrationTab
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8 * pt
                            spacing: 0
                            
                            // Check if in mempool (no "_queued" suffix) or in queue
                            property bool isInMempool: pendingStatus && !pendingStatus.endsWith("_queued")
                            property string baseStatus: pendingStatus ? pendingStatus.replace("_queued", "").replace("_done", "") : ""

                            Text {
                                text: {
                                    var base = parent.baseStatus
                                    if (base === "creating") return qsTr("Creating")
                                    if (base === "removing") return qsTr("Removing")
                                    if (base === "migrating") return qsTr("Migrating")
                                    return qsTr("Pending")
                                }
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                font.weight: Font.Normal
                                color: currTheme.darkYellow
                            }

                            Text {
                                text: parent.isInMempool ? qsTr("in mempool") : qsTr("in queue")
                                font.family: "Roboto Mono"
                                font.pixelSize: 10 * pt
                                color: "#545454"
                            }
                        }

                        // Migration pending layout (vertical: status text + pair)
                        Column {
                            visible: root.isMigrationTab && isPending
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8 * pt
                            spacing: 0
                            
                            property bool isInMempool: pendingStatus && !pendingStatus.endsWith("_queued")
                            property string baseStatus: pendingStatus ? pendingStatus.replace("_queued", "").replace("_done", "") : ""

                            Text {
                                text: {
                                    var base = parent.baseStatus
                                    if (base === "removing") return qsTr("Removing")
                                    if (base === "migrating") return qsTr("Migrating")
                                    return qsTr("Pending")
                                }
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                font.weight: Font.Normal
                                color: currTheme.darkYellow
                            }

                            Text {
                                text: parent.isInMempool ? qsTr("in mempool") : qsTr("in queue")
                                font.family: "Roboto Mono"
                                font.pixelSize: 10 * pt
                                color: "#545454"
                            }
                        }
                        
                        // Migration layout (vertical: Migration text + pair)
                        Column {
                            visible: root.isMigrationTab && !isPending
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8 * pt
                            spacing: 0

                            Text {
                                text: qsTr("Migration")
                                font.family: "Roboto Mono"
                                font.pixelSize: 12 * pt
                                font.weight: Font.Normal
                                color: currTheme.darkYellow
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
                            visible: !root.isMigrationTab && !isPending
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
                        
                        // side is lowercase in C++ model ("ask" or "bid")
                        property bool isSell: model && (model.side === "ask" || model.side === "ASK")

                        property string fullValue:
                        {
                            if (root.isTradeHistory)
                            {
                                // For trade history: Pay (side already inverted in C++)
                                // Sell: user pays base, Buy: user pays quote
                                if (isSell)
                                {
                                    return model && model.base ? model.base : "0.00"
                                }
                                return model && model.quote ? model.quote : "0.00"
                            }
                            if (root.isOrderHistory)
                            {
                                // For order history, show totalAmount (or base for trade events)
                                return model && (model.totalAmount || model.base) ? (model.totalAmount || model.base) : "0.00"
                            }
                            if (root.isMigrationTab)
                            {
                                // For migration orders: amount is remaining tokens
                                return model && model.amount ? model.amount : "0.00"
                            }
                            // For active orders: valueSell is remaining locked amount
                            // BID: remaining tCELL locked, ASK: remaining CELL locked
                            return model && model.valueSell ? model.valueSell : "0.00"
                        }
                        property string availableToken:
                        {
                            if (root.isTradeHistory)
                            {
                                // For trade history: Pay token (side already inverted in C++)
                                if (isSell)
                                {
                                    return model && model.baseToken ? model.baseToken : ""
                                }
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
                            y: -height - 4 * pt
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
                                        color: currTheme.red
                                    }

                                    // Remaining area (gray)
                                    Rectangle {
                                        width: parent.width * (1 - availableColumn.filledPct / 100)
                                        height: parent.height
                                        color: currTheme.grayDark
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
                                    x: progressBarContainer.width / 2 - width / 2
                                    y: -height - 4 * pt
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

                        // side is lowercase in C++ model ("ask" or "bid")
                        property bool isSell: model && (model.side === "ask" || model.side === "ASK")

                        property string fullValue:
                        {
                            if (root.isTradeHistory)
                            {
                                // For trade history: Receive (side already inverted in C++)
                                // Sell: user receives quote, Buy: user receives base
                                if (isSell)
                                {
                                    return model && model.quote ? model.quote : "0.00"
                                }
                                return model && model.base ? model.base : "0.00"
                            }
                            if (root.isOrderHistory)
                            {
                                // For order history, show filledAmount
                                return model && model.filledAmount ? model.filledAmount : "0.00"
                            }
                            // For active/pending orders: model.amount is receive token amount
                            // Empty amount means market order (rate unknown)
                            if (model && model.amount)
                            {
                                return model.amount
                            }
                            // Pending market orders: receive amount unknown
                            if (isPending)
                            {
                                return "~"
                            }
                            return "0.00"
                        }
                        property string receiveToken:
                        {
                            if (root.isTradeHistory)
                            {
                                // For trade history: Receive token (side already inverted in C++)
                                if (isSell)
                                {
                                    return model && model.quoteToken ? model.quoteToken : ""
                                }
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
                            y: receiveTextRow.y - height - 4 * pt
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
                            id: rateTextRow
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
                            y: rateTextRow.y - height - 4 * pt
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

                        property string fullDateValue: model && model.fullDate ? model.fullDate : ""

                        Text {
                            id: dateText
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 8 * pt
                            anchors.rightMargin: 8 * pt
                            text: root.isMyOrdersHistory
                                ? (model && model.lastEventDate ? model.lastEventDate : "")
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
                            y: dateText.y - height - 4 * pt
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
                        Item {
                            id: purchaseButton
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8 * pt
                            width: purchaseText.width
                            height: purchaseText.height
                            visible: root.currentTab === 0
                            
                            // Check if this is my order
                            property string myAddress: {
                                var walletName = walletModule.getCurrentWalletName()
                                var network = srvDexModule.network || ""
                                return walletModule.getAddressWallet(network, walletName) || ""
                            }
                            property bool isMyOrder: (model && model.seller && myAddress) ? (model.seller === myAddress) : false
                            
                            Text {
                                id: purchaseText
                            text: qsTr("Purchase")
                            font.family: "Roboto Mono"
                            font.weight: Font.Normal
                            font.pixelSize: 12 * pt
                            lineHeight: 16 * pt
                            lineHeightMode: Text.FixedHeight
                            horizontalAlignment: Text.AlignRight
                                color: purchaseButton.isMyOrder 
                                    ? currTheme.gray 
                                    : (purchaseArea.containsMouse ? currTheme.white : currTheme.primaryPurple)
                            }

                            MouseArea {
                                id: purchaseArea
                                hoverEnabled: true
                                anchors.fill: parent
                                cursorShape: purchaseButton.isMyOrder ? Qt.ArrowCursor : Qt.PointingHandCursor
                                onClicked: {
                                    if (purchaseButton.isMyOrder) return
                                    if (model && model.hash) {
                                        console.log("Purchase order:", model.hash)
                                        root.purchaseRequested({
                                            hash: model.hash,
                                            price: model.price,
                                            amount: model.amount,
                                            valueSell: model.valueSell,
                                            filled: model.filled || "0",
                                            side: model.side,
                                            baseToken: model.baseToken,
                                            quoteToken: model.quoteToken,
                                            minFillPolicy: model.minFillPolicy || "any",
                                            minFillValue: model.minFillValue || ""
                                        })
                                    }
                                }
                            }
                            
                            DapCustomToolTip {
                                y: -height - 4 * pt
                                bottomRect.visible: false
                                onVisibleChanged: updatePos()
                                visible: purchaseButton.isMyOrder && purchaseArea.containsMouse
                                contentText: qsTr("This is my order")
                            }
                        }
                        
                        // Pending status text (My orders -> Active only, when order is pending)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8 * pt
                            property bool isInMempool: pendingStatus && !pendingStatus.endsWith("_queued")
                            text: isInMempool ? qsTr("Mempool") : qsTr("Queued")
                            font.family: "Roboto Mono"
                            font.weight: Font.Normal
                            font.pixelSize: 12 * pt
                            lineHeight: 16 * pt
                            lineHeightMode: Text.FixedHeight
                            horizontalAlignment: Text.AlignRight
                            color: currTheme.darkYellow
                            visible: root.currentTab === 1 && root.myOrdersSubTab === 0 && isPending
                        }
                        
                        // Close button (My orders -> Active only, when order is not pending)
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
                            visible: root.currentTab === 1 && root.myOrdersSubTab === 0 && !isPending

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
                                        var network = srvDexModule ? (srvDexModule.networkFilter || srvDexModule.network || "") : ""
                                        var feeInfo = walletModule.getFee(network)
                                        mainWindow.srvDexCancelPopup.show({
                                            orderHash: model.hash,
                                            orderPrice: model.price,
                                            orderAmount: model.amount,
                                            orderSide: model.side,
                                            baseToken: model.baseToken,
                                            quoteToken: model.quoteToken,
                                            networkFee: feeInfo.network_fee || "0.0",
                                            networkFeeToken: feeInfo.fee_ticker || "",
                                            validatorFee: feeInfo.validator_fee || "0.0",
                                            validatorFeeToken: feeInfo.fee_ticker || "",
                                            network: network
                                        })
                                    }
                                }
                            }
                        }
                        
                        // Migration: Pending status text
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8 * pt
                            property bool isInMempool: pendingStatus && !pendingStatus.endsWith("_queued")
                            text: isInMempool ? qsTr("Mempool") : qsTr("Queued")
                            font.family: "Roboto Mono"
                            font.weight: Font.Normal
                            font.pixelSize: 12 * pt
                            lineHeight: 16 * pt
                            lineHeightMode: Text.FixedHeight
                            horizontalAlignment: Text.AlignRight
                            color: currTheme.darkYellow
                            visible: root.isMigrationTab && isPending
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
                            color: migrationCancelArea.containsMouse ? currTheme.white : currTheme.primaryPurple
                            visible: root.isMigrationTab && model && model.status === "cancel_only" && !isPending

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
                                        var network = srvDexModule ? (srvDexModule.networkFilter || srvDexModule.network || "") : ""
                                        var feeInfo = walletModule.getFee(network)
                                        mainWindow.srvDexLegacyCancelPopup.show({
                                            orderHash: model.hash,
                                            pair: model.baseToken + "/" + model.quoteToken,
                                            tokenSell: model.baseToken,
                                            tokenBuy: model.quoteToken,
                                            baseToken: model.baseToken,
                                            rate: model.price || model.rate || "",
                                            amount: model.amount || "",
                                            networkFee: feeInfo.network_fee || "0.0",
                                            networkFeeToken: feeInfo.fee_ticker || "",
                                            validatorFee: feeInfo.validator_fee || "0.0",
                                            validatorFeeToken: feeInfo.fee_ticker || "",
                                            network: network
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
                            visible: root.isMigrationTab && model && model.status === "migrate" && !isPending
                            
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
                                color: migrationActionArea.containsMouse || migrationActionItem.popupOpen ? currTheme.white : currTheme.primaryPurple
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
                                                var network = srvDexModule ? (srvDexModule.networkFilter || srvDexModule.network || "") : ""
                                                var feeInfo = walletModule.getFee(network)
                                                // side determines token direction for migration
                                                // ASK (sell base): tokenSell = base, tokenBuy = quote
                                                // BID (buy base): tokenSell = quote, tokenBuy = base
                                                var isAsk = (model.side === "ask" || model.side === "ASK")
                                                mainWindow.srvDexMigratePopup.show({
                                                    orderHash: model.hash || "",
                                                    pair: model.baseToken + "/" + model.quoteToken,
                                                    tokenSell: isAsk ? model.baseToken : model.quoteToken,
                                                    tokenBuy: isAsk ? model.quoteToken : model.baseToken,
                                                    baseToken: model.baseToken,
                                                    quoteToken: model.quoteToken,
                                                    rate: model.rate || model.price || "",
                                                    amount: model.amount || "",
                                                    amountLocked: model.valueSell || model.amount || "",
                                                    networkFee: feeInfo.network_fee || "0.0",
                                                    networkFeeToken: feeInfo.fee_ticker || "",
                                                    validatorFee: feeInfo.validator_fee || "0.0",
                                                    validatorFeeToken: feeInfo.fee_ticker || "",
                                                    network: network,
                                                    side: model.side || "ask"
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
                                                var network = srvDexModule ? (srvDexModule.networkFilter || srvDexModule.network || "") : ""
                                                var feeInfo = walletModule.getFee(network)
                                                mainWindow.srvDexLegacyCancelPopup.show({
                                                    orderHash: model.hash || "",
                                                    pair: model.baseToken + "/" + model.quoteToken,
                                                    tokenSell: model.baseToken,
                                                    tokenBuy: model.quoteToken,
                                                    baseToken: model.baseToken,
                                                    rate: model.rate || model.price || "",
                                                    amount: model.amount || "",
                                                    networkFee: feeInfo.network_fee || "0.0",
                                                    networkFeeToken: feeInfo.fee_ticker || "",
                                                    validatorFee: feeInfo.validator_fee || "0.0",
                                                    validatorFeeToken: feeInfo.fee_ticker || "",
                                                    network: network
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
                                if (!model || model.status === undefined) return currTheme.gray
                                switch (model.status) {
                                    case "completed":
                                    case "fully filled": return currTheme.green
                                    case "cancelled": return currTheme.red
                                    case "partial":
                                    case "partially filled": return currTheme.orange
                                    case "active":
                                    case "open": return currTheme.crayola
                                    default: return currTheme.gray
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

                        // Disable gear icon for orders in queue (not mempool)
                        property bool isInQueue: isPending && pendingStatus.endsWith("_queued")
                        enabled: !isInQueue
                        opacity: isInQueue ? 0.35 : 1.0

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
                                cursorShape: settingsItem.isInQueue ? Qt.ArrowCursor : Qt.PointingHandCursor
                                onClicked: settingsItem.togglePopup()
                            }
                        }

                        // Settings popup
                        Popup {
                            id: settingsPopup
                            x: -width + settingsItem.width
                            width: 240 * pt
                            padding: 0
                            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
                            
                            // Calculate if popup should appear above or below
                            // Base: 56pt (CFScan row), +40 (details btn) +1 (separator) for My Orders/All Orders, +28 for fill policy
                            property bool isMigrationTab: root.currentTab === 1 && root.myOrdersSubTab === 2
                            property string policyValue: model ? (model.minFillPolicy ? model.minFillPolicy : "any") : "any"
                            property bool hasFillPolicy: !root.isTradeHistory && !isMigrationTab
                            property bool hasDetailsBtn: root.currentTab === 0 || (root.currentTab === 1 && !isMigrationTab)
                            property real popupHeight: 56 * pt + (hasDetailsBtn ? 41 * pt : 0) + (hasFillPolicy ? 40 * pt : 0)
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

                                // Details button (for All Orders, My Orders and Order History tabs, but not Migration)
                                Item {
                                    width: 224 * pt
                                    height: 40 * pt
                                    visible: root.currentTab === 0 || (root.currentTab === 1 && !root.isMigrationTab)

                                    Text {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 12 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("Details")
                                        font: mainFont.dapFont.semiBold14
                                        color: currTheme.lightGray
                                    }

                                    Text {
                                        anchors.right: parent.right
                                        anchors.rightMargin: 12 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("Open")
                                        font: mainFont.dapFont.semiBold14
                                        color: detailsMouseArea.containsMouse ? currTheme.white : currTheme.primaryPurple
                                    }

                                    MouseArea {
                                        id: detailsMouseArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            settingsPopup.close()
                                            // For My Orders Active use hash, for My Orders History use orderRoot
                                            // For pending orders in queue, pass empty hash (queueHash is internal, not for display)
                                            var orderHash = root.isMyOrdersHistory 
                                                ? (model.orderRoot || "") 
                                                : (model.isPending && model.pendingStatus && model.pendingStatus.endsWith("_queued"))
                                                    ? ""
                                                    : (model.hash || "")
                                            
                                            // Open popup immediately with loading state, show real data after events load
                                            orderDetailsPopup.events = []
                                            orderDetailsPopup.isLoading = true
                                            orderDetailsPopup.orderRoot = orderHash
                                            
                                            var pct = root.isMyOrdersHistory 
                                                ? (parseInt(model.filledPercent) || 0)
                                                : (parseInt(model.filledPct) || 0)
                                            orderDetailsPopup.orderData = {
                                                pair: model.pair || "",
                                                side: root.isMyOrdersHistory ? (model.side || "") : (model.side || ""),
                                                price: model.price || "0",
                                                totalAmount: root.isMyOrdersHistory ? (model.totalAmount || "0") : (model.amountTotal || "0"),
                                                currentLockedAmount: root.isMyOrdersHistory
                                                    ? (model.lockedCurrent || "0")
                                                    : (model.valueSell || "0"),
                                                filledAmount: root.isMyOrdersHistory ? (model.filledAmount || "0") : (model.filled || "0"),
                                                remainingAmount: root.isMyOrdersHistory ? (model.remainingAmount || "0") : (model.amount || "0"),
                                                unlockedAmount: root.isMyOrdersHistory ? (model.unlockedAmount || "0") : "0",
                                                filledPercent: pct,
                                                status: model.status || "",
                                                createdDate: root.isMyOrdersHistory ? (model.createdDate || "") : (model.date || ""),
                                                eventsCount: root.isMyOrdersHistory ? (parseInt(model.eventsCount) || 0) : 0,
                                                baseToken: model.baseToken || "",
                                                quoteToken: model.quoteToken || "",
                                                minFillPolicy: model.minFillPolicy || "any",
                                                minFillValue: model.minFillValue || "",
                                                network: model.network || ""
                                            }
                                            orderDetailsPopup.open()
                                            orderDetailsPopup.loadEvents()
                                        }
                                    }
                                }

                                // Fill Policy row (visible for all orders except trades/migration)
                                Item {
                                    width: 224 * pt
                                    height: 40 * pt
                                    visible: settingsPopup.hasFillPolicy

                                    Text {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 12 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("Fill policy")
                                        font: mainFont.dapFont.semiBold14
                                        color: currTheme.lightGray
                                    }

                                    Text {
                                        anchors.right: parent.right
                                        anchors.rightMargin: 12 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        horizontalAlignment: Text.AlignRight
                                        text: {
                                            var policy = model ? (model.minFillPolicy || "any") : "any"
                                            var pct = model ? (model.minFillPct || 0) : 0
                                            switch (policy) {
                                                case "aon": return "AON"
                                                case "min_percent": return "Min " + pct + "%"
                                                case "min_from_origin": return "Min " + pct + "% from origin"
                                                case "any":
                                                default: return "Any"
                                            }
                                        }
                                        font: mainFont.dapFont.semiBold14
                                        color: currTheme.white
                                    }
                                }

                                // Separator (for All Orders, My Orders and Order History tabs, but not Migration)
                                Rectangle {
                                    width: 216 * pt
                                    height: 1 * pt
                                    color: currTheme.secondaryBackground
                                    visible: root.currentTab === 0 || (root.currentTab === 1 && !root.isMigrationTab)
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }

                                // CFScan row: hash click = copy, browser icon = open in browser
                                Item {
                                    id: cfScanRow
                                    width: 224 * pt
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

                                    // Hash text - click to open in browser
                                        Text {
                                            id: hashText
                                        anchors.right: copyIcon.left
                                        anchors.rightMargin: 10 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: cfScanRow.hashValue.length > 12
                                            ? cfScanRow.hashValue.substring(0, 6) + "..." + cfScanRow.hashValue.substring(cfScanRow.hashValue.length - 4)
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
                                                if (cfScanRow.hashValue && model && model.network)
                                                    {
                                                    Qt.openUrlExternally("https://scan.cellframe.net/datum-details/" + cfScanRow.hashValue + "?net=" + model.network)
                                                    }
                                                    settingsPopup.close()
                                                }
                                            }
                                        }

                                    // Copy icon - click to copy hash
                                    CFCopyButton {
                                        id: copyIcon
                                        small: true
                                        textToCopy: cfScanRow.hashValue || ""
                                        notificationText: qsTr("Hash copied")
                                        anchors.right: parent.right
                                        anchors.rightMargin: 12 * pt
                                        anchors.verticalCenter: parent.verticalCenter
                                        onCopied: settingsPopup.close()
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

    // Order Details Popup Component
    OrderDetailsPopup
    {
        id: orderDetailsPopup
        coinCalculator: root.coinCalculator
        clipboard: root.clipboard
    }
}
