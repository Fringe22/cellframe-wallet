import QtQuick 2.15
import QtQuick.Controls 2.15
import Qt5Compat.GraphicalEffects

import "qrc:/widgets"
import "../../controls/NewCommon"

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

    // Same overlay dimming as confirmation popups
    Overlay.modal: Rectangle
    {
        color: currTheme.mainBackground
        opacity: 0.4
        
        // Block wheel events from propagating to background
        MouseArea
        {
            anchors.fill: parent
            onWheel: function(wheel) { wheel.accepted = true }
        }
    }

    // External dependencies (coinCalculator and clipboard passed from parent)
    required property var coinCalculator
    required property var clipboard

    // Public properties
    property string orderRoot: ""
    property var orderData: ({})
    property var events: []
    property bool isLoading: false
    
    // Check if order was cancelled (has cancel event in history)
    property bool isCancelledOrder: {
        if (!events || events.length === 0) return false
        for (var i = 0; i < events.length; i++) {
            var t = (events[i].type || "").toLowerCase()
            if (t.indexOf("cancel") !== -1) return true
        }
        return false
    }
    
    // Check if order is still open (not cancelled and not fully filled)
    property bool isOrderOpen: !isCancelledOrder && (orderData.filledPercent || 0) < 100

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

                // Update amounts from events data (direct from node, no recalculation)
                // Event fields from CLI:
                //   amount    = current remaining locked in order
                //   remaining = remaining to receive
                // First event (new order): amount = initial locked, remaining = total expected to receive
                // Last event: amount = current locked, remaining = still to receive
                if (eventsList && eventsList.length > 0)
                {
                    var firstEvent = eventsList[0]
                    var lastEvent = eventsList[eventsList.length - 1]
                    var firstType = (firstEvent.type || "").toLowerCase()

                    if (firstType === "new order" || firstType === "order")
                    {
                        // Initial locked amount from first event
                        var initialLocked = firstEvent.amount || "0"
                        // Initial expected to receive from first event
                        var initialRemaining = firstEvent.remaining || "0"

                        // Current values from last event
                        var currentLocked = lastEvent.amount || "0"
                        var currentRemaining = lastEvent.remaining || "0"

                        // Check if order was cancelled
                        var hasCancelEvent = false
                        for (var i = 0; i < eventsList.length; i++)
                        {
                            var evtType = (eventsList[i].type || "").toLowerCase()
                            if (evtType.indexOf("cancel") !== -1)
                            {
                                hasCancelEvent = true
                                break
                            }
                        }

                        // Filled (received) = initial expected - current remaining
                        var received = coinCalculator.subtract(initialRemaining, currentRemaining)

                        // If cancelled, remaining to receive = 0
                        if (hasCancelEvent)
                        {
                            currentRemaining = "0"
                            currentLocked = "0"
                        }

                        // Update orderData with direct node values
                        var updatedData = root.orderData
                        updatedData.totalAmount = initialLocked
                        updatedData.currentLockedAmount = currentLocked
                        if (!updatedData.filledAmount || updatedData.filledAmount === "0" || updatedData.filledAmount === "")
                        {
                            updatedData.filledAmount = received
                        }
                        updatedData.remainingAmount = currentRemaining
                        root.orderData = updatedData
                    }
                }

                // Show data after 800ms delay
                showDataTimer.start()
            }
        }
    }

    // Get event color based on type
    // Priority: new order > cancel > update > market > targeted
    function getEventColor(type)
    {
        if (!type) return currTheme.lightGray
        
        var t = type.toLowerCase()
        
        // Priority for "new order" - always show as Order Created (blue)
        if (t.indexOf("new order") !== -1 || t === "order")
            return currTheme.neon
        if (t.indexOf("cancel") !== -1)
            return currTheme.primaryPurple
        if (t.indexOf("update") !== -1)
            return currTheme.darkYellow
        if (t.indexOf("market") !== -1)
            return currTheme.lightGreen
        if (t.indexOf("targeted") !== -1)
            return currTheme.lightGreen
        
        return currTheme.lightGray
    }

    // Get event label based on type
    // Priority: new order > cancel > update > market > targeted
    function getEventLabel(type)
    {
        if (!type) return qsTr("Event")
        
        var t = type.toLowerCase()
        
        // Priority for "new order" - always show as Order Created
        if (t.indexOf("new order") !== -1 || t === "order")
            return qsTr("Order Created")
        if (t.indexOf("cancel") !== -1)
            return qsTr("Order Closed")
        if (t.indexOf("update") !== -1)
            return qsTr("Order Updated")
        if (t.indexOf("market") !== -1)
            return qsTr("Market Fill")
        if (t.indexOf("targeted") !== -1)
            return qsTr("Partial Fill")
        
        return type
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

        // Header
        Item
        {
            id: popupHeader
            anchors.top: parent.top
            anchors.topMargin: 16 * pt
            anchors.left: parent.left
            anchors.leftMargin: 16 * pt
            anchors.right: parent.right
            anchors.rightMargin: 16 * pt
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
            anchors.bottomMargin: 16 * pt
            contentHeight: contentColumn.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: CFScrollBar
            {
                policy: contentFlickable.contentHeight > contentFlickable.height
                    ? ScrollBar.AlwaysOn
                    : ScrollBar.AlwaysOff
                anchors.right: parent.right
                anchors.rightMargin: 2 * pt
            }

            Column
            {
                id: contentColumn
                anchors.left: parent.left
                anchors.leftMargin: 16 * pt
                width: contentFlickable.width - 32 * pt  // 16px left + 16px right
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
                                    id: orderHashText
                                    property string fullHash: root.orderRoot || ""
                                    property bool isValidHash: fullHash.length > 0 && fullHash.startsWith("0x")
                                    text: isValidHash
                                        ? fullHash.substring(0, 8) + "..." + fullHash.substring(fullHash.length - 6)
                                        : qsTr("Queued")
                                    font: mainFont.dapFont.semiBold15
                                    color: isValidHash
                                        ? (orderHashMouseArea.containsMouse ? currTheme.white : currTheme.primaryPurple)
                                        : currTheme.darkYellow

                                    MouseArea
                                    {
                                        id: orderHashMouseArea
                                        anchors.fill: parent
                                        hoverEnabled: orderHashText.isValidHash
                                        cursorShape: orderHashText.isValidHash ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked:
                                        {
                                            if (orderHashText.isValidHash && root.orderData.network)
                                            {
                                                Qt.openUrlExternally("https://scan.cellframe.net/datum-details/" + orderHashText.fullHash + "?net=" + root.orderData.network)
                                            }
                                        }
                                    }
                                }

                                CFCopyButton
                                {
                                    small: true
                                    visible: orderHashText.isValidHash
                                    anchors.verticalCenter: parent.verticalCenter
                                    textToCopy: root.orderRoot
                                    notificationText: qsTr("Hash copied")
                                }
                            }
                        }

                        // Initial Amount row (total locked at creation)
                        // BID: locked quote (tCELL), ASK: locked base (CELL)
                        Item
                        {
                            id: initialAmountItem
                            width: parent.width
                            height: 24 * pt

                            property bool isBid: (root.orderData.side || "").toLowerCase() === "bid"
                            property string lockedToken: isBid ? (root.orderData.quoteToken || "") : (root.orderData.baseToken || "")

                            Text
                            {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Initial Amount")
                                font: mainFont.dapFont.semiBold15
                                color: currTheme.lightGray
                            }

                            Row
                            {
                                id: initialAmountRow
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4 * pt

                                property string initialAmount: root.orderData.totalAmount || "0"

                                Text
                                {
                                    text: root.isLoading ? "-" : initialAmountRow.initialAmount
                                    font: mainFont.dapFont.semiBold15
                                    color: root.isLoading ? currTheme.gray : currTheme.white
                                }

                                Text
                                {
                                    text: root.isLoading ? "" : initialAmountItem.lockedToken
                                    font: mainFont.dapFont.semiBold15
                                    color: root.isLoading ? currTheme.gray : currTheme.lightGray
                                }
                            }
                        }

                        // Amount row (current remaining locked amount)
                        // BID: locked quote (tCELL), ASK: locked base (CELL)
                        Item
                        {
                            id: currentAmountItem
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

                                property string currentAmount: root.orderData.currentLockedAmount || "0"

                                Text
                                {
                                    text: root.isLoading ? "-" : amountRow.currentAmount
                                    font: mainFont.dapFont.semiBold15
                                    color: root.isLoading ? currTheme.gray : currTheme.white
                                }

                                Text
                                {
                                    text: root.isLoading ? "" : currentAmountItem.lockedToken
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

                // Transaction cards with roadmap
                Repeater
                {
                    model: root.isLoading ? 0 : root.events

                    Row
                    {
                        width: contentColumn.width
                        spacing: 16 * pt

                        property int eventIndex: index
                        property bool isFirstEvent: index === 0
                        property bool isLastEvent: index === root.events.length - 1
                        // Show line down: always except last event of closed order
                        property bool showLineDown: !isLastEvent || root.isOrderOpen

                        // Roadmap column (dot + line)
                        Item
                        {
                            width: 16 * pt
                            height: eventCard.height
                            clip: false

                            // Connecting line up (from previous event through spacing gap)
                            Rectangle
                            {
                                z: 0
                                width: 3 * pt
                                anchors.horizontalCenter: roadmapDot.horizontalCenter
                                y: -(16 + 18) * pt  // extend up through spacing gap + bottom margin
                                height: roadmapDot.y - y  // stop exactly at icon top edge
                                color: "#5B5576"  // accent-action-light
                                visible: !isFirstEvent
                            }

                            // Step icon (always visible, rendered above lines)
                            Image
                            {
                                id: roadmapDot
                                z: 1
                                width: 16 * pt
                                height: 16 * pt
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 16 * pt
                                source: "qrc:/otherQrc/otherQrc/gui_icons/order_step_icon.svg"
                                sourceSize: Qt.size(16 * pt, 16 * pt)
                            }

                            // Connecting line down (not shown on last event of closed order)
                            Rectangle
                            {
                                z: 0
                                width: 3 * pt
                                anchors.horizontalCenter: roadmapDot.horizontalCenter
                                anchors.top: roadmapDot.bottom
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 18 * pt
                                color: "#5B5576"  // accent-action-light
                                visible: showLineDown
                            }
                        }

                        // Event card
                        Rectangle
                        {
                            id: eventCard
                            width: contentColumn.width - 16 * pt - 16 * pt  // minus roadmap width and spacing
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
                                property string eventType: (modelData.type || "").toLowerCase()
                                // Priority: if "new order" is present, treat as order event
                                property bool isOrderEvent: eventType.indexOf("new order") !== -1 || eventType === "order" || (eventType.indexOf("update") !== -1 && eventType.indexOf("new order") === -1)
                                property bool isTradeEvent: !isOrderEvent && !isCancelEvent && (eventType.indexOf("market") !== -1 || eventType.indexOf("targeted") !== -1)
                                property bool isCancelEvent: eventType.indexOf("cancel") !== -1

                                // Event title
                                Text
                                {
                                    text: root.getEventLabel(modelData.type)
                                    font: mainFont.dapFont.semiBold18
                                    color: root.getEventColor(modelData.type)
                                }

                                // Initial Amount row (for order events) / Filled row (for trade events) / Final Amount (for cancel events)
                                Item
                                {
                                    width: parent.width
                                    height: 24 * pt

                                    Text
                                    {
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        // Order events: "Initial Amount" (locked), Trade events: "Filled" (received), Cancel: "Final Amount"
                                        text: transactionContent.isCancelEvent
                                            ? qsTr("Final Amount")
                                            : (transactionContent.isOrderEvent ? qsTr("Initial Amount") : qsTr("Filled"))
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
                                            // Cancel events: unlocked amount (from summary - real return value)
                                            // BID order: locked=quote, received=base
                                            // ASK order: locked=base, received=quote
                                            text: transactionContent.isCancelEvent
                                                ? (root.orderData.unlockedAmount || "0")
                                                : (transactionContent.isOrderEvent
                                                    ? (parent.isBid ? (modelData.quote || "0") : (modelData.base || "0"))
                                                    : (parent.isBid ? (modelData.base || "0") : (modelData.quote || "0")))
                                            font: mainFont.dapFont.semiBold15
                                            color: transactionContent.isTradeEvent ? currTheme.lightGreen : currTheme.white
                                        }

                                        Text
                                        {
                                            // Token matches the amount
                                            // Cancel: shows locked token (what's being returned)
                                            text: transactionContent.isCancelEvent
                                                ? (parent.isBid ? (root.orderData.quoteToken || "") : (root.orderData.baseToken || ""))
                                                : (transactionContent.isOrderEvent
                                                    ? (parent.isBid ? (root.orderData.quoteToken || "") : (root.orderData.baseToken || ""))
                                                    : (parent.isBid ? (root.orderData.baseToken || "") : (root.orderData.quoteToken || "")))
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
                                            // Direct from node event data
                                            text: modelData.remaining || "0"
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
                                            color: txHashMouseArea.containsMouse ? currTheme.white : currTheme.primaryPurple

                                            MouseArea
                                            {
                                                id: txHashMouseArea
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked:
                                                {
                                                    if (txHashText.fullHash && root.orderData.network)
                                                    {
                                                        Qt.openUrlExternally("https://scan.cellframe.net/datum-details/" + txHashText.fullHash + "?net=" + root.orderData.network)
                                                    }
                                                }
                                            }
                                        }

                                        CFCopyButton
                                        {
                                            small: true
                                            anchors.verticalCenter: parent.verticalCenter
                                            textToCopy: txHashText.fullHash
                                            notificationText: qsTr("Hash copied")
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


