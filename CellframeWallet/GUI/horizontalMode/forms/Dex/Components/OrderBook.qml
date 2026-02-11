import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"

Rectangle {
    id: root

    color: currTheme.secondaryBackground
    radius: 12 * pt

    // Filter mode: 0 = both, 1 = bids only, 2 = asks only
    property int filterMode: 0

    // Models from srvDexModule
    property var asksModel: srvDexAsksModel
    property var bidsModel: srvDexBidsModel

    // Current spread price from chartWorker
    property real currentPrice: parseFloat(srvDexModule.chartWorker.currentPrice) || 0

    // Display limits
    readonly property int maxItemsBoth: 9
    readonly property int maxItemsSingle: 18
    readonly property int rowHeight: 24
    readonly property int columnSpacing: 8 * pt

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * pt
        spacing: 0

        // Header row
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 24 * pt
            spacing: 4 * pt

            Text {
                text: qsTr("Order book")
                font: mainFont.dapFont.bold14
                color: currTheme.white
            }

            Item { Layout.fillWidth: true }

            // Filter buttons
            Repeater {
                model: 3

                Rectangle {
                    Layout.preferredWidth: 24 * pt
                    Layout.preferredHeight: 24 * pt
                    color: root.filterMode === index ? currTheme.thirdBackground : "transparent"
                    radius: 4 * pt

                    Canvas {
                        id: filterCanvas
                        anchors.centerIn: parent
                        width: 20 * pt
                        height: 20 * pt

                        property color greenColor: currTheme.green
                        property color redColor: currTheme.red

                        onGreenColorChanged: requestPaint()
                        onRedColorChanged: requestPaint()

                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()

                            if (index === 0)
                            {
                                ctx.fillStyle = greenColor
                                ctx.fillRect(2 * pt, 3 * pt, 16 * pt, 2 * pt)
                                ctx.fillRect(2 * pt, 7 * pt, 12 * pt, 2 * pt)
                                ctx.fillStyle = redColor
                                ctx.fillRect(2 * pt, 11 * pt, 12 * pt, 2 * pt)
                                ctx.fillRect(2 * pt, 15 * pt, 16 * pt, 2 * pt)
                            }
                            else if (index === 1)
                            {
                                ctx.fillStyle = greenColor
                                ctx.fillRect(2 * pt, 3 * pt, 16 * pt, 2 * pt)
                                ctx.fillRect(2 * pt, 7 * pt, 13 * pt, 2 * pt)
                                ctx.fillRect(2 * pt, 11 * pt, 13 * pt, 2 * pt)
                                ctx.fillRect(2 * pt, 15 * pt, 16 * pt, 2 * pt)
                            }
                            else
                            {
                                ctx.fillStyle = redColor
                                ctx.fillRect(2 * pt, 3 * pt, 16 * pt, 2 * pt)
                                ctx.fillRect(2 * pt, 7 * pt, 13 * pt, 2 * pt)
                                ctx.fillRect(2 * pt, 11 * pt, 13 * pt, 2 * pt)
                                ctx.fillRect(2 * pt, 15 * pt, 16 * pt, 2 * pt)
                            }
                        }

                        Component.onCompleted: requestPaint()
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.filterMode = index
                    }
                }
            }

            // Precision filter ComboBox
            ComboBox {
                id: precisionCombo
                Layout.preferredWidth: 85 * pt
                Layout.preferredHeight: 24 * pt
                model: srvDexModule.orderBookWorker ? srvDexModule.orderBookWorker.precisionSteps : []
                // Don't use binding for currentIndex - it breaks when model changes
                // Instead, set it explicitly via Connections below
                
                onActivated: function(index) {
                    if (srvDexModule.orderBookWorker && index >= 0)
                    {
                        srvDexModule.orderBookWorker.setCurrentPrecision(currentText)
                    }
                }
                
                Component.onCompleted: {
                    if (srvDexModule.orderBookWorker)
                    {
                        currentIndex = srvDexModule.orderBookWorker.currentPrecisionIndex
                    }
                }
                
                background: Rectangle {
                    color: currTheme.thirdBackground
                    radius: 4 * pt
                }
                
                contentItem: Text {
                    leftPadding: 8 * pt
                    text: precisionCombo.displayText
                    font: mainFont.dapFont.medium12
                    color: currTheme.white
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                
                indicator: Canvas {
                    id: dropdownArrow
                    x: precisionCombo.width - width - 6 * pt
                    y: (precisionCombo.height - height) / 2
                    width: 12 * pt
                    height: 12 * pt
                    
                    property color arrowColor: currTheme.lightGray
                    
                    onArrowColorChanged: requestPaint()
                    
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        ctx.fillStyle = arrowColor
                        ctx.beginPath()
                        ctx.moveTo(1 * pt, 3 * pt)
                        ctx.lineTo(6 * pt, 8 * pt)
                        ctx.lineTo(11 * pt, 3 * pt)
                        ctx.closePath()
                        ctx.fill()
                    }
                    
                    Component.onCompleted: requestPaint()
                }
                
                delegate: ItemDelegate {
                    width: precisionCombo.width
                    height: 28 * pt
                    
                    contentItem: Text {
                        text: modelData
                        font: mainFont.dapFont.medium12
                        color: currTheme.white
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: 8 * pt
                    }
                    
                    background: Rectangle {
                        color: highlighted ? currTheme.thirdBackground : currTheme.secondaryBackground
                    }
                    
                    highlighted: precisionCombo.highlightedIndex === index
                }
                
                popup: Popup {
                    y: precisionCombo.height
                    width: precisionCombo.width
                    implicitHeight: contentItem.implicitHeight
                    padding: 0
                    
                    contentItem: ListView {
                        clip: true
                        implicitHeight: contentHeight
                        model: precisionCombo.popup.visible ? precisionCombo.delegateModel : null
                        currentIndex: precisionCombo.highlightedIndex
                    }
                    
                    background: Rectangle {
                        color: currTheme.secondaryBackground
                        radius: 4 * pt
                        border.color: currTheme.thirdBackground
                        border.width: 1
                    }
                }
                
                Connections {
                    target: srvDexModule.orderBookWorker
                    
                    function onPrecisionStepsChanged() {
                        // Model changed - restore index after model updates
                        Qt.callLater(function() {
                            if (srvDexModule.orderBookWorker)
                            {
                                precisionCombo.currentIndex = srvDexModule.orderBookWorker.currentPrecisionIndex
                            }
                        })
                    }
                    
                    function onCurrentPrecisionChanged() {
                        if (srvDexModule.orderBookWorker)
                        {
                            precisionCombo.currentIndex = srvDexModule.orderBookWorker.currentPrecisionIndex
                        }
                    }
                }
            }
        }

        // Volume ratio bar
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 18 * pt
            Layout.topMargin: 12 * pt

            property real buyRatio: srvDexModule.orderBookWorker ? srvDexModule.orderBookWorker.buyRatio : 0.5
            property real sellRatio: srvDexModule.orderBookWorker ? srvDexModule.orderBookWorker.sellRatio : 0.5

            // Progress bar
            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 4 * pt

                Rectangle {
                    width: parent.width * parent.parent.buyRatio
                    height: parent.height
                    color: currTheme.green
                }

                Rectangle {
                    width: parent.width * parent.parent.sellRatio
                    height: parent.height
                    color: currTheme.red
                }
            }

            // Labels
            Text {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                text: qsTr("Buy %1%").arg((parent.buyRatio * 100).toFixed(2))
                font: mainFont.dapFont.regular10
                color: currTheme.green
            }

            Text {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                text: qsTr("Sell %1%").arg((parent.sellRatio * 100).toFixed(2))
                font: mainFont.dapFont.regular10
                color: currTheme.red
            }
        }

        // Column headers
        Row {
            Layout.fillWidth: true
            Layout.preferredHeight: 16 * pt
            Layout.topMargin: 8 * pt
            spacing: root.columnSpacing

            Text {
                width: (parent.width - 2 * root.columnSpacing) / 3
                text: qsTr("Price(%1)").arg(srvDexModule.quoteToken || "USDT")
                font: mainFont.dapFont.medium12
                color: currTheme.lightGray
            }

            Text {
                width: (parent.width - 2 * root.columnSpacing) / 3
                text: qsTr("Amount(%1)").arg(srvDexModule.baseToken || "CELL")
                font: mainFont.dapFont.medium12
                color: currTheme.lightGray
                horizontalAlignment: Text.AlignRight
            }

            Text {
                width: (parent.width - 2 * root.columnSpacing) / 3
                text: qsTr("Total(%1)").arg(srvDexModule.quoteToken || "USDT")
                font: mainFont.dapFont.medium12
                color: currTheme.lightGray
                horizontalAlignment: Text.AlignRight
            }
        }

        // Lists container - uses ColumnLayout for proper flow
        ColumnLayout {
            id: listsContainer
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 8 * pt
            spacing: 0

            readonly property int itemLimit: root.filterMode === 0 ? root.maxItemsBoth : root.maxItemsSingle
            readonly property real spreadHeight: 32 * pt

            // Asks (sells) - reversed order using Column + Repeater for stability
            Item {
                id: asksContainer
                Layout.fillWidth: true
                Layout.preferredHeight: root.filterMode === 1 ? 0 : (listsContainer.itemLimit * root.rowHeight * pt)
                visible: root.filterMode !== 1
                clip: true
                
                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    
                    Repeater {
                        id: asksRepeater
                        model: root.asksModel
                        
                        delegate: Item {
                            // Show last N items (closest to spread), not first N
                            readonly property int startIndex: Math.max(0, root.asksModel.count - listsContainer.itemLimit)
                            width: asksContainer.width
                            height: index >= startIndex ? root.rowHeight * pt : 0
                            visible: index >= startIndex

                            Rectangle {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: parent.width * (model.depth || 0)
                                color: Qt.rgba(currTheme.red.r, currTheme.red.g, currTheme.red.b, 0.24)
                            }

                            Row {
                                anchors.fill: parent
                                spacing: root.columnSpacing

                                DapBigText {
                                    width: (parent.width - 2 * root.columnSpacing) / 3
                                    height: parent.height
                                    fullText: model && model.price !== undefined ? model.price : ""
                                    textFont: mainFont.dapFont.regular12
                                    textColor: currTheme.red
                                }

                                DapBigText {
                                    width: (parent.width - 2 * root.columnSpacing) / 3
                                    height: parent.height
                                    fullText: model && model.amount !== undefined ? model.amount : ""
                                    textFont: mainFont.dapFont.regular12
                                    textColor: currTheme.white
                                    horizontalAlign: Text.AlignRight
                                }

                                DapBigText {
                                    width: (parent.width - 2 * root.columnSpacing) / 3
                                    height: parent.height
                                    fullText: model && model.total !== undefined ? model.total : ""
                                    textFont: mainFont.dapFont.regular12
                                    textColor: currTheme.white
                                    horizontalAlign: Text.AlignRight
                                }
                            }
                        }
                    }
                }
            }

            // Spread (current price)
            Row {
                id: spreadRow
                Layout.fillWidth: true
                Layout.preferredHeight: listsContainer.spreadHeight
                Layout.topMargin: 4 * pt
                Layout.bottomMargin: 4 * pt
                spacing: 4 * pt

                Text {
                    text: root.currentPrice > 0 
                        ? root.currentPrice.toFixed(4) 
                        : (srvDexModule.orderBookWorker && srvDexModule.orderBookWorker.midPrice 
                            ? srvDexModule.orderBookWorker.midPrice 
                            : "—")
                    font: mainFont.dapFont.bold18
                    color: srvDexModule.chartWorker.isPriceUp ? currTheme.green : currTheme.red
                    anchors.verticalCenter: parent.verticalCenter
                }

                Canvas {
                    id: priceArrow
                    width: 16 * pt
                    height: 16 * pt
                    visible: root.currentPrice > 0
                    anchors.verticalCenter: parent.verticalCenter
                    rotation: srvDexModule.chartWorker.isPriceUp ? 0 : 180

                    property color arrowColor: srvDexModule.chartWorker.isPriceUp ? currTheme.green : currTheme.red

                    onArrowColorChanged: requestPaint()

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        ctx.strokeStyle = arrowColor
                        ctx.lineWidth = 1.6 * pt
                        ctx.lineCap = "round"
                        ctx.lineJoin = "round"
                        ctx.beginPath()
                        ctx.moveTo(4 * pt, 10 * pt)
                        ctx.lineTo(8 * pt, 4 * pt)
                        ctx.lineTo(12 * pt, 10 * pt)
                        ctx.stroke()
                    }

                    Component.onCompleted: requestPaint()

                    Connections {
                        target: srvDexModule.chartWorker
                        function onStatsUpdated() { priceArrow.requestPaint() }
                    }
                }
            }

            // Bids (buys) - using Column + Repeater for stability
            Item {
                id: bidsContainer
                Layout.fillWidth: true
                Layout.preferredHeight: root.filterMode === 2 ? 0 : (listsContainer.itemLimit * root.rowHeight * pt)
                visible: root.filterMode !== 2
                clip: true
                
                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    
                    Repeater {
                        id: bidsRepeater
                        model: root.bidsModel
                        
                        delegate: Item {
                            width: bidsContainer.width
                            height: index < listsContainer.itemLimit ? root.rowHeight * pt : 0
                            visible: index < listsContainer.itemLimit

                            Rectangle {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: parent.width * (model.depth || 0)
                                color: Qt.rgba(currTheme.green.r, currTheme.green.g, currTheme.green.b, 0.12)
                            }

                            Row {
                                anchors.fill: parent
                                spacing: root.columnSpacing

                                DapBigText {
                                    width: (parent.width - 2 * root.columnSpacing) / 3
                                    height: parent.height
                                    fullText: model && model.price !== undefined ? model.price : ""
                                    textFont: mainFont.dapFont.regular12
                                    textColor: currTheme.green
                                }

                                DapBigText {
                                    width: (parent.width - 2 * root.columnSpacing) / 3
                                    height: parent.height
                                    fullText: model && model.amount !== undefined ? model.amount : ""
                                    textFont: mainFont.dapFont.regular12
                                    textColor: currTheme.white
                                    horizontalAlign: Text.AlignRight
                                }

                                DapBigText {
                                    width: (parent.width - 2 * root.columnSpacing) / 3
                                    height: parent.height
                                    fullText: model && model.total !== undefined ? model.total : ""
                                    textFont: mainFont.dapFont.regular12
                                    textColor: currTheme.white
                                    horizontalAlign: Text.AlignRight
                                }
                            }
                        }
                    }
                }
            }

            // Spacer
            Item { Layout.fillHeight: true }

            // Empty state
            Text {
                Layout.alignment: Qt.AlignCenter
                text: qsTr("No orders available")
                font: mainFont.dapFont.medium14
                color: currTheme.lightGray
                visible: (!asksModel || asksModel.count === 0) && (!bidsModel || bidsModel.count === 0)
            }
        }
    }

    Connections {
        target: srvDexModule

        function onOrderBookUpdated() {
            // Models auto-update
        }

        function onCurrentPairChanged() {
            srvDexModule.requestOrderBook()
        }
    }
}
