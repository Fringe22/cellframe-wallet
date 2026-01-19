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
        if (walletModule.currentWalletIndex < 0 || walletModule.currentWalletIndex >= walletModelList.count)
            return false
        var status = walletModelList.get(walletModule.currentWalletIndex).statusProtected || ""
        return status !== "" && status !== "non-Active"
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

    // Current tab: 0 = All orders, 1 = My orders, 2 = Order history
    property int currentTab: 0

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
    property var tradeHistoryModel: srvDexTradeHistoryModel

    // Current active model based on tab
    property var currentModel:
    {
        switch (currentTab)
        {
        case 0:
            return allOrdersModel
        case 1:
            return myOrdersModel
        case 2:
            return tradeHistoryModel
        default:
            return allOrdersModel
        }
    }

    // Order counts for tabs
    property int allOrdersCount: srvDexModule.ordersWorker ? srvDexModule.ordersWorker.allOrdersCount : 0
    property int myOrdersCount: srvDexModule.ordersWorker ? srvDexModule.ordersWorker.myOrdersCount : 0
    property int tradeHistoryCount: srvDexModule.ordersWorker ? srvDexModule.ordersWorker.tradeHistoryCount : 0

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
                srvDexModule.requestMyOrders(myAddress)
            }
        }
        else if (currentTab === 2)
        {
            // Don't request order history if wallet is not active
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

            // Tab: Order history
            Text {
                text: qsTr("Order history") + " (" + root.tradeHistoryCount + ")"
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

        // Column headers
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32 * pt
            Layout.topMargin: 8 * pt
            Layout.rightMargin: 16 * pt
            spacing: 0

            Text {
                Layout.preferredWidth: 78 * pt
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
                text: qsTr("Available")
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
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
                Layout.preferredWidth: 67 * pt
                verticalAlignment: Text.AlignVCenter
                leftPadding: 8 * pt
                rightPadding: 8 * pt
                text: qsTr("Date")
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
            }

            Text {
                Layout.preferredWidth: 80 * pt
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignRight
                leftPadding: 8 * pt
                rightPadding: 8 * pt
                text: qsTr("Action")
                font: mainFont.dapFont.semiBold12
                color: currTheme.lightGray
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
                        Layout.preferredWidth: 78 * pt
                        Layout.fillHeight: true
                        
                        property bool isTradeHistory: root.currentTab === 2
                        property bool isSell: isTradeHistory
                            ? (model && model.role === "seller")
                            : (model && model.side === "ASK")

                        Row {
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

                    // Available column
                    Item {
                        id: availableColumn
                        Layout.fillWidth: true
                        Layout.minimumWidth: 100 * pt
                        Layout.fillHeight: true
                        
                        property bool isTradeHistory: root.currentTab === 2
                        property bool isSell: isTradeHistory
                            ? (model && model.role === "seller")
                            : (model && model.side === "ASK")

                        property string fullValue:
                        {
                            if (isTradeHistory)
                            {
                                return isSell
                                    ? (model && model.base ? model.base : "0.00")
                                    : (model && model.quote ? model.quote : "0.00")
                            }
                            return model && model.amount ? model.amount : "0.00"
                        }
                        property string availableToken: getAvailableToken(
                            model ? model.baseToken : "",
                            model ? model.quoteToken : "",
                            isSell ? "ASK" : "BID"
                        )

                        Row {
                            id: availableTextRow
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8 * pt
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
                            x: availableTextRow.x + availableTextRow.width / 2 - width / 2
                            onVisibleChanged: updatePos()
                            bottomRect.visible: false
                        }
                    }

                    // Receive column
                    Item {
                        id: receiveColumn
                        Layout.fillWidth: true
                        Layout.minimumWidth: 100 * pt
                        Layout.fillHeight: true
                        
                        property bool isTradeHistory: root.currentTab === 2
                        property bool isSell: isTradeHistory
                            ? (model && model.role === "seller")
                            : (model && model.side === "ASK")

                        property string fullValue:
                        {
                            if (isTradeHistory)
                            {
                                return isSell
                                    ? (model && model.quote ? model.quote : "0.00")
                                    : (model && model.base ? model.base : "0.00")
                            }
                            return calculateReceive(
                                model ? model.amount : "",
                                model ? model.price : "",
                                isSell ? "ASK" : "BID"
                            )
                        }
                        property string receiveToken: getReceiveToken(
                            model ? model.baseToken : "",
                            model ? model.quoteToken : "",
                            isSell ? "ASK" : "BID"
                        )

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

                    // Date column
                    Item {
                        id: dateColumn
                        Layout.preferredWidth: 67 * pt
                        Layout.fillHeight: true

                        property string fullDateValue: model && model.fullDate ? model.fullDate : ""

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 8 * pt
                            anchors.rightMargin: 8 * pt
                            text: model && model.date ? model.date : ""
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

                    // Action column
                    Item {
                        Layout.preferredWidth: 80 * pt
                        Layout.fillHeight: true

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
                        
                        // Close button (My orders tab)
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
                            visible: root.currentTab === 1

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
                        
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 8 * pt
                            text: model && model.status === "closed" ? qsTr("Closed") : qsTr("Open")
                            font.family: "Roboto Mono"
                            font.weight: Font.Normal
                            font.pixelSize: 12 * pt
                            lineHeight: 16 * pt
                            lineHeightMode: Text.FixedHeight
                            horizontalAlignment: Text.AlignRight
                            color: model && model.status === "closed" ? currTheme.lightGray : currTheme.green
                            visible: root.currentTab === 2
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
                            property real popupHeight: 56 * pt  // padding(8*2) + row height(40)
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

                                // CFScan row: hash click = copy, browser icon = open in browser
                                Item {
                                    id: cfScanRow
                                    width: 184 * pt
                                    height: 40 * pt

                                    property string hashValue: root.currentTab === 2
                                        ? (model && model.txHash ? model.txHash : "")
                                        : (model && model.hash ? model.hash : "")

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
                    color: "#292929"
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
                        return qsTr("No orders from your wallet")
                    }
                    else if (root.currentTab === 2)
                    {
                        return qsTr("No history")
                    }
                    return qsTr("No orders")
                }
                font: mainFont.dapFont.medium14
                color: currTheme.lightGray
                visible: !root.currentModel || root.currentModel.count === 0
            }
        }
    }
}
