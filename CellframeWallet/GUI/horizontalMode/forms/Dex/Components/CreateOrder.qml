import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import DapCoinCalculator
import "qrc:/widgets"

Rectangle {
    id: root

    color: currTheme.secondaryBackground
    radius: 12 * pt

    // Dynamic height based on order type
    // Market: top(16) + tabs(24) + spacing(12) + payReceive(160) + spacing(12) + rate(40) + bottomSafe(68) = 332
    // Limit:  top(16) + tabs(24) + spacing(12) + payReceive(160) + spacing(12) + price(76) + bottomSafe(68) = 368
    // ByHash: top(16) + tabs(24) + spacing(12) + hash(76) + spacing(12) + info(120) + bottomSafe(68) = 328
    implicitHeight: {
        switch (orderType)
        {
            case 0: return 352 * pt  // Market
            case 1: return 388 * pt  // Limit
            case 2: return 348 * pt  // By hash
            default: return 332 * pt
        }
    }

    // Coin calculator for price math
    DapCoinCalculator {
        id: coinCalculator
    }

    // Order type: 0 = Market, 1 = Limit, 2 = By hash
    property int orderType: 0

    // Order side: true = Buy, false = Sell
    property bool isBuy: true

    // Input values
    property string payAmount: ""
    property string receiveAmount: ""
    property string priceValue: ""
    property string orderHash: ""

    // Token info from DEX module
    property string payToken: srvDexModule.quoteToken || "USDT"
    property string receiveToken: srvDexModule.baseToken || "CELL"
    property string payBalance: "0.0"
    property string receiveBalance: "0.0"

    // Base and quote tokens from DEX module
    property string baseToken: srvDexModule.baseToken || "CELL"
    property string quoteToken: srvDexModule.quoteToken || "USDT"

    // Current network from DEX module
    property string currentNetwork: srvDexModule.networkFilter || srvDexModule.network || ""

    // Original market rate from module
    property string originalRate: srvDexModule.chartWorker ? srvDexModule.chartWorker.currentPrice : "1.0"

    // Display rate (converts when swapped)
    property string marketRate: root.originalRate

    // Initialize on component load
    Component.onCompleted:
    {
        updateTokenModel()
    }

    // Update token model for current network (same as in DapNewPaymentMainRightPanelForm)
    function updateTokenModel()
    {
        var network = srvDexModule.networkFilter || srvDexModule.network || ""
        if (network !== "")
        {
            walletModule.setWalletTokenModel(network)
            root.currentNetwork = network
            updateBalances()
        }
    }

    // Get balance from walletTokensModel (same approach as wallet transaction form)
    function getTokenBalance(tokenName)
    {
        if (!tokenName || tokenName === "") return "0.0"
        var tokenData = walletTokensModel.get(tokenName)
        if (tokenData && tokenData.value !== undefined)
        {
            return tokenData.value
        }
        return "0.0"
    }

    // Function to update balances from model
    function updateBalances()
    {
        root.payBalance = getTokenBalance(root.payToken)
        root.receiveBalance = getTokenBalance(root.receiveToken)
    }

    // Update when wallet changes
    Connections {
        target: walletModule
        function onCurrentWalletChanged()
        {
            root.updateTokenModel()
        }
    }

    // Update when network filter changes in DEX
    Connections {
        target: srvDexModule
        function onNetworkFilterChanged()
        {
            root.updateTokenModel()
        }
        function onCurrentPairChanged()
        {
            root.baseToken = srvDexModule.baseToken || "CELL"
            root.quoteToken = srvDexModule.quoteToken || "USDT"
            root.payToken = root.quoteToken
            root.receiveToken = root.baseToken
            root.updateBalances()
        }
    }

    // Listen to walletTokensModel changes for reactive updates
    Connections {
        target: walletTokensModel
        function onDataChanged()
        {
            root.updateBalances()
        }
        function onRowsInserted()
        {
            root.updateBalances()
        }
        function onModelReset()
        {
            root.updateBalances()
        }
    }

    // Function to invert rate
    function invertRate(rate)
    {
        if (!rate || rate === "0" || rate === "0.0") return "0.0"
        return coinCalculator.divide("1.0", rate)
    }

    // Function to truncate rate string for display (max 20 chars)
    function truncateRate(rate)
    {
        if (!rate || rate === "0" || rate === "0.0") return "0.0"
        if (rate.length <= 25) return rate
        return rate.substring(0, 25)
    }

    // Function to get token icon color (base=dark, quote=green)
    function getTokenColor(tokenName)
    {
        if (tokenName === root.quoteToken)
        {
            return currTheme.green
        }
        return currTheme.mainBackground
    }

    // Function to swap tokens
    function swapTokens()
    {
        var temp = root.payToken
        root.payToken = root.receiveToken
        root.receiveToken = temp
        root.isBuy = !root.isBuy
        root.marketRate = root.invertRate(root.marketRate)
        root.updateBalances()
    }

    // ========== MARKET ORDER COMPONENT ==========
    Component {
        id: marketOrderComponent

        ColumnLayout {
            spacing: 12 * pt

            // Pay/Receive container with swap button overlay
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 76 * pt + 8 * pt + 76 * pt

                // You pay input
                Rectangle {
                    id: youPayBlock
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 76 * pt
                    color: currTheme.thirdBackground
                    radius: 4 * pt

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        text: qsTr("You pay")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        spacing: 4 * pt

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Balance:")
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.lightGray
                        }

                        DapBigNumberText {
                            width: 100 * pt
                            height: 16 * pt
                            fullNumber: root.payBalance
                            outSymbols: 10
                            textFont: mainFont.dapFont.semiBold12
                            textColor: currTheme.lightGray
                            copyButtonVisible: false
                        }

                        Rectangle {
                            width: 34 * pt
                            height: 16 * pt
                            radius: 4 * pt
                            color: "#464355"

                            Text {
                                anchors.centerIn: parent
                                text: "MAX"
                                font: mainFont.dapFont.semiBold12
                                color: currTheme.primaryPurple
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: payAmountInput.text = root.payBalance
                            }
                        }
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        spacing: 4 * pt

                        Rectangle {
                            width: 24 * pt
                            height: 24 * pt
                            radius: width / 2
                            color: getTokenColor(root.payToken)

                            Text {
                                anchors.centerIn: parent
                                text: root.payToken.charAt(0)
                                font: mainFont.dapFont.bold12
                                color: currTheme.white
                            }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2 * pt

                            Text {
                                text: root.payToken
                                font: mainFont.dapFont.semiBold18
                                color: currTheme.white
                            }

                            Canvas {
                                width: 12 * pt
                                height: 12 * pt
                                anchors.verticalCenter: parent.verticalCenter
                                onPaint:
                                {
                                    var ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.fillStyle = currTheme.gray
                                    ctx.beginPath()
                                    ctx.moveTo(1, 3)
                                    ctx.lineTo(width - 1, 3)
                                    ctx.lineTo(width / 2, height - 3)
                                    ctx.closePath()
                                    ctx.fill()
                                }
                            }
                        }
                    }

                    DapTextField {
                        id: payAmountInput
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        width: 150 * pt
                        height: 24 * pt
                        horizontalAlignment: Text.AlignRight
                        font: mainFont.dapFont.semiBold18
                        backgroundColor: "transparent"
                        defaultPlaceholderText: "0.00"
                        regExpValidator: /^\d*\.?\d*$/
                        onTextChanged: root.payAmount = text
                    }
                }

                // You receive input
                Rectangle {
                    id: youReceiveBlock
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 76 * pt
                    color: currTheme.thirdBackground
                    radius: 4 * pt

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        text: qsTr("You receive")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        spacing: 4 * pt

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Balance:")
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.lightGray
                        }

                        DapBigNumberText {
                            width: 100 * pt
                            height: 16 * pt
                            fullNumber: root.receiveBalance
                            outSymbols: 10
                            textFont: mainFont.dapFont.semiBold12
                            textColor: currTheme.lightGray
                            copyButtonVisible: false
                        }
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        spacing: 4 * pt

                        Rectangle {
                            width: 24 * pt
                            height: 24 * pt
                            radius: width / 2
                            color: getTokenColor(root.receiveToken)

                            Text {
                                anchors.centerIn: parent
                                text: root.receiveToken.charAt(0)
                                font: mainFont.dapFont.bold12
                                color: currTheme.white
                            }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2 * pt

                            Text {
                                text: root.receiveToken
                                font: mainFont.dapFont.semiBold18
                                color: currTheme.white
                            }

                            Canvas {
                                width: 12 * pt
                                height: 12 * pt
                                anchors.verticalCenter: parent.verticalCenter
                                onPaint:
                                {
                                    var ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.fillStyle = currTheme.gray
                                    ctx.beginPath()
                                    ctx.moveTo(1, 3)
                                    ctx.lineTo(width - 1, 3)
                                    ctx.lineTo(width / 2, height - 3)
                                    ctx.closePath()
                                    ctx.fill()
                                }
                            }
                        }
                    }

                    DapTextField {
                        id: receiveAmountInput
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        width: 150 * pt
                        height: 24 * pt
                        horizontalAlignment: Text.AlignRight
                        font: mainFont.dapFont.semiBold18
                        backgroundColor: "transparent"
                        defaultPlaceholderText: "0.00"
                        regExpValidator: /^\d*\.?\d*$/
                        onTextChanged: root.receiveAmount = text
                    }
                }

                // Swap button
                Rectangle {
                    id: swapButton
                    anchors.centerIn: parent
                    width: 24 * pt
                    height: 24 * pt
                    radius: width / 2
                    color: currTheme.thirdBackground
                    z: 10

                    layer.enabled: true
                    layer.effect: DropShadow {
                        horizontalOffset: 0
                        verticalOffset: 1 * pt
                        radius: 4 * pt
                        samples: 9
                        color: "#4D000000"
                    }

                    Canvas {
                        id: swapArrow
                        anchors.centerIn: parent
                        width: 16 * pt
                        height: 16 * pt
                        rotation: 0

                        Behavior on rotation {
                            NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
                        }

                        onPaint:
                        {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.strokeStyle = currTheme.white
                            ctx.lineWidth = 1.6 * pt
                            ctx.lineCap = "round"
                            ctx.lineJoin = "round"
                            ctx.beginPath()
                            ctx.moveTo(width / 2, height * 0.17)
                            ctx.lineTo(width / 2, height * 0.83)
                            ctx.stroke()
                            ctx.beginPath()
                            ctx.moveTo(width * 0.25, height * 0.55)
                            ctx.lineTo(width / 2, height * 0.83)
                            ctx.lineTo(width * 0.75, height * 0.55)
                            ctx.stroke()
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            swapArrow.rotation = (swapArrow.rotation === 0) ? 180 : 0
                            root.swapTokens()
                        }
                    }
                }
            }

            // Exchange rate display
            Rectangle {
                id: exchangeRateBlock
                Layout.fillWidth: true
                Layout.preferredHeight: 40 * pt
                color: currTheme.mainBackground
                radius: 4 * pt

                property string fullRateText: "1 " + root.payToken + " = " + root.marketRate + " " + root.receiveToken
                property string displayRateText: "1 " + root.payToken + " = " + truncateRate(root.marketRate) + " " + root.receiveToken
                property bool needsTooltip: root.marketRate.length > 25

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 12 * pt
                    anchors.verticalCenter: parent.verticalCenter
                    text: exchangeRateBlock.displayRateText
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                }

                MouseArea {
                    id: rateMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                }

                DapCustomToolTip {
                    visible: rateMouseArea.containsMouse && exchangeRateBlock.needsTooltip
                    contentText: root.marketRate + " " + root.receiveToken
                    onVisibleChanged: updatePos()
                }
            }
        }
    }

    // ========== LIMIT ORDER COMPONENT ==========
    Component {
        id: limitOrderComponent

        ColumnLayout {
            spacing: 12 * pt

            // Pay/Receive container with swap button overlay
Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 76 * pt + 8 * pt + 76 * pt

                // You pay input
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 76 * pt
                    color: currTheme.thirdBackground
                    radius: 4 * pt

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        text: qsTr("You pay")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        spacing: 4 * pt

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Balance:")
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.lightGray
                        }

                        DapBigNumberText {
                            width: 100 * pt
                            height: 16 * pt
                            fullNumber: root.payBalance
                            outSymbols: 10
                            textFont: mainFont.dapFont.semiBold12
                            textColor: currTheme.lightGray
                            copyButtonVisible: false
                        }

                        Rectangle {
                            width: 34 * pt
                            height: 16 * pt
                            radius: 4 * pt
                            color: "#464355"

                            Text {
                                anchors.centerIn: parent
                                text: "MAX"
                                font: mainFont.dapFont.semiBold12
                                color: currTheme.primaryPurple
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: limitPayInput.text = root.payBalance
                            }
                        }
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        spacing: 4 * pt

                        Rectangle {
                            width: 24 * pt
                            height: 24 * pt
                            radius: width / 2
                            color: getTokenColor(root.payToken)

                            Text {
                                anchors.centerIn: parent
                                text: root.payToken.charAt(0)
                                font: mainFont.dapFont.bold12
                                color: currTheme.white
                            }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2 * pt

                            Text {
                                text: root.payToken
                                font: mainFont.dapFont.semiBold18
                                color: currTheme.white
                            }

                            Canvas {
                                width: 12 * pt
                                height: 12 * pt
                                anchors.verticalCenter: parent.verticalCenter
                                onPaint:
                                {
                                    var ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.fillStyle = currTheme.gray
                                    ctx.beginPath()
                                    ctx.moveTo(1, 3)
                                    ctx.lineTo(width - 1, 3)
                                    ctx.lineTo(width / 2, height - 3)
                                    ctx.closePath()
                                    ctx.fill()
                                }
                            }
                        }
                    }

                    DapTextField {
                        id: limitPayInput
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        width: 150 * pt
                        height: 24 * pt
                        horizontalAlignment: Text.AlignRight
                        font: mainFont.dapFont.semiBold18
                        backgroundColor: "transparent"
                        defaultPlaceholderText: "0.00"
                        regExpValidator: /^\d*\.?\d*$/
                        onTextChanged: root.payAmount = text
                    }
                }

                // You receive input
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 76 * pt
                    color: currTheme.thirdBackground
                    radius: 4 * pt

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        text: qsTr("You receive")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        spacing: 4 * pt

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Balance:")
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.lightGray
                        }

                        DapBigNumberText {
                            width: 100 * pt
                            height: 16 * pt
                            fullNumber: root.receiveBalance
                            outSymbols: 10
                            textFont: mainFont.dapFont.semiBold12
                            textColor: currTheme.lightGray
                            copyButtonVisible: false
                        }
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        spacing: 4 * pt

                        Rectangle {
                            width: 24 * pt
                            height: 24 * pt
                            radius: width / 2
                            color: getTokenColor(root.receiveToken)

                            Text {
                                anchors.centerIn: parent
                                text: root.receiveToken.charAt(0)
                                font: mainFont.dapFont.bold12
                                color: currTheme.white
                            }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2 * pt

                            Text {
                                text: root.receiveToken
                                font: mainFont.dapFont.semiBold18
                                color: currTheme.white
                            }

                            Canvas {
                                width: 12 * pt
                                height: 12 * pt
                                anchors.verticalCenter: parent.verticalCenter
                                onPaint:
                                {
                                    var ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.fillStyle = currTheme.gray
                                    ctx.beginPath()
                                    ctx.moveTo(1, 3)
                                    ctx.lineTo(width - 1, 3)
                                    ctx.lineTo(width / 2, height - 3)
                                    ctx.closePath()
                                    ctx.fill()
                                }
                            }
                        }
                    }

                    DapTextField {
                        id: limitReceiveInput
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        width: 150 * pt
                        height: 24 * pt
                        horizontalAlignment: Text.AlignRight
                        font: mainFont.dapFont.semiBold18
                        backgroundColor: "transparent"
                        defaultPlaceholderText: "0.00"
                        regExpValidator: /^\d*\.?\d*$/
                        onTextChanged: root.receiveAmount = text
                    }
                }

                // Swap button
                Rectangle {
                    id: limitSwapButton
                    anchors.centerIn: parent
                    width: 24 * pt
                    height: 24 * pt
                    radius: width / 2
                    color: currTheme.thirdBackground
                    z: 10

                    layer.enabled: true
                    layer.effect: DropShadow {
                        horizontalOffset: 0
                        verticalOffset: 1 * pt
                        radius: 4 * pt
                        samples: 9
                        color: "#4D000000"
                    }

                    Canvas {
                        id: limitSwapArrow
                        anchors.centerIn: parent
                        width: 16 * pt
                        height: 16 * pt
                        rotation: 0

                        Behavior on rotation {
                            NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
                        }

                        onPaint:
                        {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.strokeStyle = currTheme.white
                            ctx.lineWidth = 1.6 * pt
                            ctx.lineCap = "round"
                            ctx.lineJoin = "round"
                            ctx.beginPath()
                            ctx.moveTo(width / 2, height * 0.17)
                            ctx.lineTo(width / 2, height * 0.83)
                            ctx.stroke()
                            ctx.beginPath()
                            ctx.moveTo(width * 0.25, height * 0.55)
                            ctx.lineTo(width / 2, height * 0.83)
                            ctx.lineTo(width * 0.75, height * 0.55)
                            ctx.stroke()
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            limitSwapArrow.rotation = (limitSwapArrow.rotation === 0) ? 180 : 0
                            root.swapTokens()
                        }
                    }
                }
            }

            // Price input
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 76 * pt
                color: currTheme.thirdBackground
                radius: 4 * pt

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 12 * pt
                    anchors.top: parent.top
                    anchors.topMargin: 12 * pt
                    text: qsTr("Price per %1").arg(root.receiveToken)
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.lightGray
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 12 * pt
                    anchors.top: parent.top
                    anchors.topMargin: 12 * pt
                    text: qsTr("Set to market")
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.primaryPurple

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: limitPriceInput.text = root.marketRate
                    }
                }

                DapTextField {
                    id: limitPriceInput
                    anchors.left: parent.left
                    anchors.leftMargin: 12 * pt
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 12 * pt
                    width: 200 * pt
                    height: 24 * pt
                    font: mainFont.dapFont.semiBold18
                    backgroundColor: "transparent"
                    defaultPlaceholderText: root.marketRate
                    regExpValidator: /^\d*\.?\d*$/
                    onTextChanged: root.priceValue = text
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 12 * pt
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 12 * pt
                    spacing: 4 * pt

                    Rectangle {
                        width: 24 * pt
                        height: 24 * pt
                        radius: 4 * pt
                        color: "#464355"

                        Text {
                            anchors.centerIn: parent
                            text: "−"
                            font: mainFont.dapFont.semiBold14
                            color: currTheme.primaryPurple
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked:
                            {
                                var currentVal = limitPriceInput.text || root.marketRate || "0"
                                var result = coinCalculator.subtract(currentVal, "0.0001")
                                if (coinCalculator.compare(result, "0") < 0) result = "0"
                                limitPriceInput.text = result
                            }
                        }
                    }

                    Rectangle {
                        width: 24 * pt
                        height: 24 * pt
                        radius: 4 * pt
                        color: "#464355"

                        Text {
                            anchors.centerIn: parent
                            text: "+"
                            font: mainFont.dapFont.semiBold14
                            color: currTheme.primaryPurple
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked:
                            {
                                var currentVal = limitPriceInput.text || root.marketRate || "0"
                                limitPriceInput.text = coinCalculator.add(currentVal, "0.0001")
                            }
                        }
                    }
                }
            }
        }
    }

    // ========== BY HASH ORDER COMPONENT ==========
    Component {
        id: byHashOrderComponent

        ColumnLayout {
            spacing: 12 * pt

            // Hash input
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 76 * pt
                color: currTheme.thirdBackground
                radius: 4 * pt

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 12 * pt
                    anchors.top: parent.top
                    anchors.topMargin: 12 * pt
                    text: qsTr("Order hash")
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.lightGray
                }

                DapTextField {
                    id: hashInput
                    anchors.left: parent.left
                    anchors.right: loadHashBtn.left
                    anchors.leftMargin: 12 * pt
                    anchors.rightMargin: 8 * pt
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 12 * pt
                    height: 24 * pt
                    font: mainFont.dapFont.semiBold18
                    backgroundColor: "transparent"
                    defaultPlaceholderText: "0x..."
                    onTextChanged: root.orderHash = text
                }

                Rectangle {
                    id: loadHashBtn
                    anchors.right: parent.right
                    anchors.rightMargin: 12 * pt
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 12 * pt
                    width: 60 * pt
                    height: 24 * pt
                    radius: 4 * pt
                    color: currTheme.primaryPurple

                    Text {
                        anchors.centerIn: parent
                        text: qsTr("Load")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.secondaryBackground
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            if (root.orderHash)
                            {
                                var order = srvDexModule.ordersWorker.getOrder(root.orderHash)
                                if (order && order.hash)
                                {
                                    console.log("[CreateOrder] Loaded order:", JSON.stringify(order))
                                }
                                else
                                {
                                    console.log("[CreateOrder] Order not found:", root.orderHash)
                                }
                            }
                        }
                    }
                }
            }

            // Order info (placeholder)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 120 * pt
                color: currTheme.thirdBackground
                radius: 4 * pt

                Text {
                    anchors.centerIn: parent
                    text: qsTr("Enter order hash and click Load")
                    font: mainFont.dapFont.semiBold14
                    color: currTheme.lightGray
                }
            }
        }
    }

    // ========== MAIN LAYOUT ==========
    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 16 * pt
        anchors.leftMargin: 16 * pt
        anchors.rightMargin: 16 * pt
        anchors.bottomMargin: 0
        spacing: 12 * pt

        // Order type tabs
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 24 * pt
            spacing: 4 * pt

            Repeater {
                model: [
                    { text: qsTr("Market"), type: 0 },
                    { text: qsTr("Limit"), type: 1 },
                    { text: qsTr("By hash"), type: 2 }
                ]

                Rectangle {
                    Layout.preferredWidth: tabText.implicitWidth + 12 * pt
                    Layout.preferredHeight: 24 * pt
                    radius: 4 * pt
                    color: root.orderType === modelData.type ? currTheme.thirdBackground : "transparent"

                    Text {
                        id: tabText
                        anchors.centerIn: parent
                        text: modelData.text
                        font: mainFont.dapFont.semiBold14
                        color: root.orderType === modelData.type ? currTheme.white : currTheme.lightGray
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.orderType = modelData.type
                    }
                }
            }
        }

        // Content loader
        Loader {
            id: contentLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: {
                switch (root.orderType)
                {
                    case 0: return marketOrderComponent
                    case 1: return limitOrderComponent
                    case 2: return byHashOrderComponent
                    default: return marketOrderComponent
                }
            }
        }

        // Bottom safe area with button
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 68 * pt
            Layout.leftMargin: -16 * pt
            Layout.rightMargin: -16 * pt
            Layout.bottomMargin: 0
            color: currTheme.secondaryBackground
            radius: 12 * pt

            // Cover top radius
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 12 * pt
                color: currTheme.secondaryBackground
            }

            // Top border line
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1 * pt
                color: currTheme.thirdBackground
            }

            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 32 * pt
                height: 36 * pt
                radius: 4 * pt
                color: currTheme.primaryPurple

                Text {
                    anchors.centerIn: parent
                    text: root.orderType === 2 ? qsTr("Purchase order") : qsTr("Create order")
                    font: mainFont.dapFont.semiBold14
                    color: currTheme.secondaryBackground
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked:
                    {
                        console.log("[CreateOrder] Place order:",
                                    "type:", root.orderType,
                                    "side:", root.isBuy ? "BUY" : "SELL",
                                    "pay:", root.payAmount, root.payToken,
                                    "receive:", root.receiveAmount, root.receiveToken,
                                    "price:", root.priceValue,
                                    "hash:", root.orderHash)
                    }
                }
            }
        }
    }
}