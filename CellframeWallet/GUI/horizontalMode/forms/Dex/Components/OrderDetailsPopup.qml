import QtQuick 2.15
import QtQuick.Controls 2.15
import Qt5Compat.GraphicalEffects

import "qrc:/widgets"

Popup
{
    id: root
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: 500 * pt
    height: Math.min(876 * pt, mainWindow.height - 40 * pt)
    modal: true
    dim: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0

    // External dependencies (coinCalculator and clipboard passed from parent)
    required property var coinCalculator
    required property var clipboard

    // Public properties
    property string orderRoot: ""
    property var orderData: ({})
    property var events: []
    property bool isLoading: false

    Timer
    {
        id: showDataTimer
        interval: 800
        onTriggered:
        {
            root.isLoading = false
        }
    }

    function loadEvents()
    {
        if (orderRoot && srvDexModule)
        {
            isLoading = true
            events = []
            srvDexModule.requestOrderDetails(orderRoot)
        }
        else
        {
            events = []
        }
    }

    Connections
    {
        target: srvDexModule
        function onOrderDetailsReceived(orderHash, eventsList)
        {
            if (orderHash === root.orderRoot)
            {
                root.events = eventsList

                // Update Amount, Receive, Remaining from first event for accuracy
                if (eventsList && eventsList.length > 0)
                {
                    var firstEvent = eventsList[0]
                    var eventType = (firstEvent.type || "").toLowerCase()

                    // Check if this is order creation event
                    if (eventType === "new order" || eventType === "order")
                    {
                        var side = (root.orderData.side || "").toLowerCase()
                        var isBid = side === "bid"
                        var price = root.orderData.price || "0"
                        var pct = root.orderData.filledPercent || 0

                        // Skip if price is invalid
                        if (price === "0" || price === "")
                        {
                            console.warn("OrderDetails: invalid price, skipping recalculation")
                            return
                        }

                        // Initial locked amount:
                        // BID: user locks quote (tCELL) to buy base (CELL)
                        // ASK: user locks base (CELL) to sell for quote (tCELL)
                        var initialLocked = isBid 
                            ? (firstEvent.quote || "0") 
                            : (firstEvent.base || "0")

                        // Total expected to receive:
                        // BID: locked_quote / price = expected_base (CELL)
                        // ASK: locked_base * price = expected_quote (tCELL)
                        var totalExpected = isBid 
                            ? coinCalculator.divide(initialLocked, price)
                            : coinCalculator.multiply(initialLocked, price)

                        // Receive = totalExpected * (pct / 100)
                        var received = "0"
                        if (pct > 0)
                        {
                            if (pct >= 100)
                            {
                                // 100% filled - received = totalExpected
                                received = totalExpected
                            }
                            else
                            {
                                var pctFraction = String(pct / 100.0)
                                received = coinCalculator.multiply(totalExpected, pctFraction)
                            }
                        }

                        // Remaining = totalExpected * ((100 - pct) / 100)
                        var remaining = totalExpected
                        if (pct > 0 && pct < 100)
                        {
                            var remainFraction = String((100 - pct) / 100.0)
                            remaining = coinCalculator.multiply(totalExpected, remainFraction)
                        }
                        else if (pct >= 100)
                        {
                            remaining = "0"
                        }

                        // Update orderData
                        var updatedData = root.orderData
                        updatedData.totalAmount = initialLocked
                        updatedData.filledAmount = received
                        updatedData.remainingAmount = remaining
                        root.orderData = updatedData
                    }
                }

                // Show data after 800ms delay
                showDataTimer.start()
            }
        }
    }

    // Get event color based on type
    function getEventColor(type)
    {
        switch(type)
        {
            case "new order":
            case "order":
                return currTheme.neon  // blue for order creation
            case "market":
            case "market trade":
                return currTheme.lightGreen  // green for market fills
            case "targeted":
            case "targeted trade":
                return currTheme.lightGreen  // green for partial fills (same as receive)
            case "update":
                return currTheme.darkYellow  // yellow for updates
            case "cancel":
            case "cancellation":
                return currTheme.red  // red for cancellations
            default:
                return currTheme.lightGray
        }
    }

    // Get event label based on type
    function getEventLabel(type)
    {
        switch(type)
        {
            case "new order":
            case "order":
                return qsTr("Order Created")
            case "market":
            case "market trade":
                return qsTr("Market Fill")
            case "targeted":
            case "targeted trade":
                return qsTr("Partial Fill")
            case "update":
                return qsTr("Order Updated")
            case "cancel":
            case "cancellation":
                return qsTr("Order Cancelled")
            default:
                return type || qsTr("Event")
        }
    }

    background: Rectangle
    {
        color: currTheme.mainBackground
        radius: 12 * pt
        border.width: 1 * pt
        border.color: currTheme.primaryPurple

        layer.enabled: true
        layer.effect: DropShadow
        {
            horizontalOffset: 0
            verticalOffset: 8 * pt
            radius: 24 * pt
            samples: 25
            color: "#40000000"
        }
    }

    contentItem: Item
    {
        anchors.fill: parent
        anchors.margins: 16 * pt

        // Header
        Item
        {
            id: popupHeader
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 32 * pt

            // Title centered
            Text
            {
                anchors.centerIn: parent
                // Show "Buy/Sell PAIR" based on side
                property bool isBid: (root.orderData.side || "").toLowerCase() === "bid"
                text: (isBid ? qsTr("Buy") : qsTr("Sell")) + " " + (root.orderData.pair || "")
                font: mainFont.dapFont.semiBold18
                color: currTheme.white
            }

            // Header buttons row
            Row
            {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8 * pt

                // Refresh button
                Rectangle
                {
                    width: 32 * pt
                    height: 32 * pt
                    radius: 4 * pt
                    color: refreshMouseArea.containsMouse ? currTheme.secondaryBackground : currTheme.thirdBackground

                    Image
                    {
                        anchors.centerIn: parent
                        width: 20 * pt
                        height: 20 * pt
                        source: refreshMouseArea.containsMouse
                            ? pathResources + pathTheme + "/icons/other/icon_reload_hover.svg"
                            : pathResources + pathTheme + "/icons/other/icon_reload.svg"
                        sourceSize: Qt.size(20 * pt, 20 * pt)
                    }

                    MouseArea
                    {
                        id: refreshMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.loadEvents()
                    }
                }

                // Close button
                Rectangle
                {
                    width: 32 * pt
                    height: 32 * pt
                    radius: 4 * pt
                    color: closeMouseArea.containsMouse ? currTheme.secondaryBackground : currTheme.thirdBackground

                    Text
                    {
                        anchors.centerIn: parent
                        text: "×"
                        font.pixelSize: 20 * pt
                        font.weight: Font.Medium
                        color: currTheme.white
                    }

                    MouseArea
                    {
                        id: closeMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }
            }
        }

        // Scrollable content
        Flickable
        {
            id: contentFlickable
            anchors.top: popupHeader.bottom
            anchors.topMargin: 20 * pt
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            contentHeight: contentColumn.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar
            {
                policy: contentFlickable.contentHeight > contentFlickable.height
                    ? ScrollBar.AlwaysOn
                    : ScrollBar.AlwaysOff
                width: 6 * pt
            }

            Column
            {
                id: contentColumn
                width: contentFlickable.width - 12 * pt
                spacing: 16 * pt

                // Order Summary block
                Rectangle
                {
                    width: parent.width
                    height: summaryColumn.height + 24 * pt
                    color: currTheme.thirdBackground
                    radius: 4 * pt

                    Column
                    {
                        id: summaryColumn
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12 * pt
                        spacing: 4 * pt

                        // Hash row
                        Item
                        {
                            width: parent.width
                            height: 24 * pt

                            Text
                            {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Hash")
                                font: mainFont.dapFont.semiBold15
                                color: currTheme.lightGray
                            }

                            Row
                            {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4 * pt

                                Text
                                {
                                    property string fullHash: root.orderRoot || ""
                                    text: fullHash
                                        ? fullHash.substring(0, 8) + "..." + fullHash.substring(fullHash.length - 6)
                                        : "-"
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.white
                                }

                                Image
                                {
                                    width: 16 * pt
                                    height: 16 * pt
                                    source: hashCopyArea.containsMouse
                                        ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg"
                                        : pathResources + pathTheme + "/icons/other/copy_small.svg"
                                    sourceSize: Qt.size(16 * pt, 16 * pt)

                                    MouseArea
                                    {
                                        id: hashCopyArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked:
                                        {
                                            root.clipboard.setText(root.orderRoot)
                                            mainWindow.showInfoNotification(qsTr("Hash copied"), "check_icon.png")
                                        }
                                    }
                                }
                            }
                        }

                        // Amount row (initial locked amount)
                        // BID: locked quote (tCELL), ASK: locked base (CELL)
                        Item
                        {
                            width: parent.width
                            height: 24 * pt

                            property bool isBid: (root.orderData.side || "").toLowerCase() === "bid"
                            property string lockedToken: isBid ? (root.orderData.quoteToken || "") : (root.orderData.baseToken || "")

                            Text
                            {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Amount")
                                font: mainFont.dapFont.semiBold15
                                color: currTheme.lightGray
                            }

                            Row
                            {
                                id: amountRow
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4 * pt

                                // totalAmount = initial locked amount
                                property string initialAmount: root.orderData.totalAmount || "0"

                                Text
                                {
                                    text: root.isLoading ? "-" : amountRow.initialAmount
                                    font: mainFont.dapFont.semiBold15
                                    color: root.isLoading ? currTheme.gray : currTheme.white
                                }

                                Text
                                {
                                    text: root.isLoading ? "" : parent.parent.lockedToken
                                    font: mainFont.dapFont.semiBold15
                                    color: root.isLoading ? currTheme.gray : currTheme.lightGray
                                }
                            }
                        }

                        // Receive row = filledAmount (what user already received)
                        // BID: receives base (CELL), ASK: receives quote (tCELL)
                        Item
                        {
                            width: parent.width
                            height: 24 * pt

                            property bool isBid: (root.orderData.side || "").toLowerCase() === "bid"
                            property string receiveToken: isBid ? (root.orderData.baseToken || "") : (root.orderData.quoteToken || "")

                            Text
                            {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Receive")
                                font: mainFont.dapFont.semiBold15
                                color: currTheme.lightGray
                            }

                            Row
                            {
                                id: receiveRow
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4 * pt

                                property string receiveValue: root.orderData.filledAmount || "0"

                                Text
                                {
                                    text: root.isLoading ? "-" : receiveRow.receiveValue
                                    font: mainFont.dapFont.semiBold15
                                    color: root.isLoading ? currTheme.gray : currTheme.lightGreen
                                }

                                Text
                                {
                                    text: root.isLoading ? "" : parent.parent.receiveToken
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.lightGreen
                                }
                            }
                        }

                        // Remaining row = what user still expects to receive
                        // BID: expects base (CELL), ASK: expects quote (tCELL)
                        Item
                        {
                            width: parent.width
                            height: 24 * pt

                            property bool isBid: (root.orderData.side || "").toLowerCase() === "bid"
                            property string receiveToken: isBid ? (root.orderData.baseToken || "") : (root.orderData.quoteToken || "")

                            Text
                            {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Remaining")
                                font: mainFont.dapFont.semiBold15
                                color: currTheme.lightGray
                            }

                            Row
                            {
                                id: remainingRow
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4 * pt

                                property string remainingValue: root.orderData.remainingAmount || "0"

                                Text
                                {
                                    text: root.isLoading ? "-" : remainingRow.remainingValue
                                    font: mainFont.dapFont.semiBold15
                                    color: root.isLoading ? currTheme.gray : currTheme.darkYellow
                                }

                                Text
                                {
                                    text: root.isLoading ? "" : parent.parent.receiveToken
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.darkYellow
                                }
                            }
                        }

                        // Rate row
                        Item
                        {
                            width: parent.width
                            height: 24 * pt

                            Text
                            {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Rate")
                                font: mainFont.dapFont.semiBold15
                                color: currTheme.lightGray
                            }

                            Row
                            {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4 * pt

                                Text
                                {
                                    text: root.orderData.price || "0"
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.white
                                }

                                Text
                                {
                                    text: root.orderData.quoteToken || ""
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.lightGray
                                }
                            }
                        }

                        // Events count row
                        Item
                        {
                            width: parent.width
                            height: 24 * pt

                            Text
                            {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Operations")
                                font: mainFont.dapFont.semiBold15
                                color: currTheme.lightGray
                            }

                            Text
                            {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.events.length.toString()
                                font: mainFont.dapFont.semiBold15
                                color: currTheme.white
                            }
                        }
                    }
                }

                // Filled progress block
                Column
                {
                    width: parent.width
                    spacing: 4 * pt

                    // Filled label row
                    Item
                    {
                        width: parent.width
                        height: 16 * pt

                        Text
                        {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Filled")
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.white
                        }

                        Text
                        {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: (root.orderData.filledPercent || 0) + "%"
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.white
                        }
                    }

                    // Progress bar with tooltip
                    Item
                    {
                        id: progressBarItem
                        width: parent.width
                        height: 16 * pt

                        // remainingAmount from orderData (in base token)
                        property string remainingAmount: root.orderData.remainingAmount || "0"

                        Row
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 4 * pt
                            spacing: 0

                            Rectangle
                            {
                                width: parent.width * (root.orderData.filledPercent || 0) / 100
                                height: 4 * pt
                                color: currTheme.lightGreen
                                radius: width > 0 ? 2 * pt : 0

                                Rectangle
                                {
                                    anchors.right: parent.right
                                    width: Math.min(2 * pt, parent.width)
                                    height: parent.height
                                    color: parent.color
                                    visible: (root.orderData.filledPercent || 0) < 100 && (root.orderData.filledPercent || 0) > 0
                                }
                            }

                            Rectangle
                            {
                                width: parent.width * (100 - (root.orderData.filledPercent || 0)) / 100
                                height: 4 * pt
                                color: currTheme.grayDark
                                radius: width > 0 ? 2 * pt : 0

                                Rectangle
                                {
                                    anchors.left: parent.left
                                    width: Math.min(2 * pt, parent.width)
                                    height: parent.height
                                    color: parent.color
                                    visible: (root.orderData.filledPercent || 0) > 0 && (root.orderData.filledPercent || 0) < 100
                                }
                            }
                        }

                        MouseArea
                        {
                            id: progressMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                        }

                        DapCustomToolTip
                        {
                            visible: progressMouseArea.containsMouse
                            property bool isBid: (root.orderData.side || "").toLowerCase() === "bid"
                            property string receiveToken: isBid ? (root.orderData.baseToken || "") : (root.orderData.quoteToken || "")
                            contentText: qsTr("Remaining: %1 %2").arg(root.orderData.remainingAmount || "0").arg(receiveToken)
                            x: (parent.width - width) / 2
                            y: -height - 4 * pt
                            onVisibleChanged: updatePos()
                        }
                    }
                }

                // Loading indicator
                Item
                {
                    width: parent.width
                    height: 100 * pt
                    visible: root.isLoading

                    BusyIndicator
                    {
                        anchors.centerIn: parent
                        running: root.isLoading
                        width: 40 * pt
                        height: 40 * pt
                    }
                }

                // Empty state
                Item
                {
                    width: parent.width
                    height: 100 * pt
                    visible: !root.isLoading && root.events.length === 0

                    Text
                    {
                        anchors.centerIn: parent
                        text: qsTr("No transactions found")
                        font: mainFont.dapFont.regular14
                        color: currTheme.gray
                    }
                }

                // Transaction cards
                Repeater
                {
                    model: root.isLoading ? 0 : root.events

                    Rectangle
                    {
                        width: contentColumn.width
                        height: transactionContent.height + 24 * pt
                        color: currTheme.thirdBackground
                        radius: 4 * pt

                        Column
                        {
                            id: transactionContent
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12 * pt
                            spacing: 8 * pt

                            // Determine event type
                            property bool isOrderEvent: modelData.type === "new order" || modelData.type === "order" || modelData.type === "update"
                            property bool isTradeEvent: modelData.type === "market" || modelData.type === "market trade" || modelData.type === "targeted" || modelData.type === "targeted trade"

                            // Event title
                            Text
                            {
                                text: root.getEventLabel(modelData.type)
                                font: mainFont.dapFont.semiBold18
                                color: root.getEventColor(modelData.type)
                            }

                            // Initial Amount row (for order events) / Filled row (for trade events)
                            Item
                            {
                                width: parent.width
                                height: 24 * pt

                                Text
                                {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    // Order events: "Initial Amount" (locked), Trade events: "Filled" (received)
                                    text: transactionContent.isOrderEvent ? qsTr("Initial Amount") : qsTr("Filled")
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.lightGray
                                }

                                Row
                                {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4 * pt

                                    // BID: locked quote, receives base
                                    // ASK: locked base, receives quote
                                    property bool isBid: (root.orderData.side || "").toLowerCase() === "bid"

                                    Text
                                    {
                                        // Order events: locked amount, Trade events: received amount
                                        // BID order: locked=quote, received=base
                                        // ASK order: locked=base, received=quote
                                        text: transactionContent.isOrderEvent 
                                            ? (parent.isBid ? (modelData.quote || "0") : (modelData.base || "0"))
                                            : (parent.isBid ? (modelData.base || "0") : (modelData.quote || "0"))
                                        font: mainFont.dapFont.semiBold15
                                        color: transactionContent.isTradeEvent ? currTheme.lightGreen : currTheme.white
                                    }

                                    Text
                                    {
                                        // Token matches the amount
                                        text: transactionContent.isOrderEvent 
                                            ? (parent.isBid ? (root.orderData.quoteToken || "") : (root.orderData.baseToken || ""))
                                            : (parent.isBid ? (root.orderData.baseToken || "") : (root.orderData.quoteToken || ""))
                                        font: mainFont.dapFont.semiBold15
                                        color: transactionContent.isTradeEvent ? currTheme.lightGreen : currTheme.lightGray
                                    }
                                }
                            }

                            // Remaining row (for trade events only)
                            // Shows how much user still expects to RECEIVE
                            Item
                            {
                                width: parent.width
                                height: 24 * pt
                                visible: transactionContent.isTradeEvent

                                property bool isBid: (root.orderData.side || "").toLowerCase() === "bid"
                                // BID: receive base, ASK: receive quote
                                property string receiveToken: isBid ? (root.orderData.baseToken || "") : (root.orderData.quoteToken || "")

                                Text
                                {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("Remaining")
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.lightGray
                                }

                                Row
                                {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4 * pt

                                    Text
                                    {
                                        // Remaining = totalExpected * (100 - filled_pct) / 100
                                        // totalExpected = totalAmount / price (BID) or * price (ASK)
                                        property string orderTotal: root.orderData.totalAmount || "0"
                                        property string price: root.orderData.price || "1"
                                        property int filledPct: parseInt(modelData.filled_pct) || 0
                                        property bool isBid: (root.orderData.side || "").toLowerCase() === "bid"

                                        property string totalExpected: isBid 
                                            ? root.coinCalculator.divide(orderTotal, price)
                                            : root.coinCalculator.multiply(orderTotal, price)

                                        text: filledPct < 100 
                                            ? root.coinCalculator.multiply(totalExpected, String((100 - filledPct) / 100.0)) 
                                            : "0"
                                        font: mainFont.dapFont.semiBold15
                                        color: currTheme.darkYellow
                                    }

                                    Text
                                    {
                                        text: parent.parent.receiveToken
                                        font: mainFont.dapFont.semiBold15
                                        color: currTheme.darkYellow
                                    }
                                }
                            }

                            // Rate row
                            Item
                            {
                                width: parent.width
                                height: 24 * pt

                                Text
                                {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("Rate")
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.lightGray
                                }

                                Row
                                {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4 * pt

                                    Text
                                    {
                                        text: modelData.price || "0"
                                        font: mainFont.dapFont.semiBold15
                                        color: currTheme.white
                                    }

                                    Text
                                    {
                                        text: root.orderData.quoteToken || ""
                                        font: mainFont.dapFont.semiBold15
                                        color: currTheme.lightGray
                                    }
                                }
                            }

                            // Hash row
                            Item
                            {
                                width: parent.width
                                height: 24 * pt

                                Text
                                {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("Hash")
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.lightGray
                                }

                                Row
                                {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4 * pt

                                    Text
                                    {
                                        id: txHashText
                                        property string fullHash: modelData.tx_hash || modelData.txHash || ""
                                        text: fullHash
                                            ? fullHash.substring(0, 8) + "..." + fullHash.substring(fullHash.length - 6)
                                            : "-"
                                        font: mainFont.dapFont.semiBold15
                                        color: currTheme.white
                                    }

                                    Image
                                    {
                                        width: 16 * pt
                                        height: 16 * pt
                                        source: txCopyArea.containsMouse
                                            ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg"
                                            : pathResources + pathTheme + "/icons/other/copy_small.svg"
                                        sourceSize: Qt.size(16 * pt, 16 * pt)

                                        MouseArea
                                        {
                                            id: txCopyArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked:
                                            {
                                                root.clipboard.setText(txHashText.fullHash)
                                                mainWindow.showInfoNotification(qsTr("Hash copied"), "check_icon.png")
                                            }
                                        }
                                    }
                                }
                            }

                            // Date row (if available)
                            Item
                            {
                                width: parent.width
                                height: 24 * pt
                                visible: (modelData.ts_str || modelData.fullDate || modelData.tsStr || "") !== ""

                                Text
                                {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("Date")
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.lightGray
                                }

                                Text
                                {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.ts_str || modelData.fullDate || modelData.tsStr || ""
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.white
                                }
                            }

                            // Buyer row (for market/targeted trades)
                            Item
                            {
                                width: parent.width
                                height: 24 * pt
                                visible: (modelData.type === "market" || modelData.type === "targeted" || modelData.type === "market trade" || modelData.type === "targeted trade") && modelData.buyer

                                Text
                                {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("Buyer")
                                    font: mainFont.dapFont.semiBold15
                                    color: currTheme.lightGray
                                }

                                Row
                                {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4 * pt

                                    Text
                                    {
                                        id: buyerText
                                        property string buyerAddr: modelData.buyer || ""
                                        property string currentAddr:
                                        {
                                            var walletName = walletModule.getCurrentWalletName()
                                            var network = srvDexModule.network || ""
                                            return walletModule.getAddressWallet(network, walletName) || ""
                                        }
                                        property bool isMe: buyerAddr && currentAddr && buyerAddr === currentAddr

                                        text: isMe
                                            ? qsTr("You")
                                            : (buyerAddr ? buyerAddr.substring(0, 8) + "..." + buyerAddr.substring(buyerAddr.length - 4) : "")
                                        font: isMe ? mainFont.dapFont.bold15 : mainFont.dapFont.semiBold15
                                        color: isMe ? currTheme.lightGreen : currTheme.white
                                    }

                                    Image
                                    {
                                        width: 16 * pt
                                        height: 16 * pt
                                        source: buyerCopyArea.containsMouse
                                            ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg"
                                            : pathResources + pathTheme + "/icons/other/copy_small.svg"
                                        sourceSize: Qt.size(16 * pt, 16 * pt)
                                        visible: !buyerText.isMe

                                        MouseArea
                                        {
                                            id: buyerCopyArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked:
                                            {
                                                root.clipboard.setText(buyerText.buyerAddr)
                                                mainWindow.showInfoNotification(qsTr("Buyer address copied"), "check_icon.png")
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Bottom padding
                Item
                {
                    width: parent.width
                    height: 8 * pt
                }
            }
        }
    }
}


