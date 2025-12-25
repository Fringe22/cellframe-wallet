import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import DapCoinCalculator
import "qrc:/widgets"
import "../../controls/NewCommon"

Rectangle {
    id: root

    color: currTheme.secondaryBackground
    radius: 12 * pt
    
    // Simple MouseArea to clear focus when clicking empty areas
    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: forceActiveFocus()
    }

    // Dynamic height based on order type
    // Market: top(16) + tabs(24) + spacing(12) + payReceive(160) + spacing(12) + rate(40) + spacing(12) + invertRate(40) + bottomSafe(68) = 384
    // Limit:  top(16) + tabs(24) + spacing(12) + payReceive(160) + spacing(12) + price(76) + bottomSafe(68) = 368
    // ByHash: top(16) + tabs(24) + spacing(12) + hash(76) + spacing(12) + info(120) + bottomSafe(68) = 328
    implicitHeight: {
        switch (orderType)
        {
            case 0: return 404 * pt  // Market
            case 1: return 388 * pt  // Limit
            case 2: return 348 * pt  // By hash
            default: return 404 * pt
        }
    }

    // Coin calculator for price math
    DapCoinCalculator {
        id: coinCalculator
    }

    // Max digits: 60 integer + 18 decimal = 78 total
    readonly property int maxDigits: 78

    // Calculate with validation: multiply if true, divide if false
    function calculate(value, rate, multiply)
    {
        if (!value || value === "") return ""
        
        // Normalize: "1" -> "1.0"
        var v = value.indexOf(".") === -1 ? value + ".0" : value
        var r = rate.indexOf(".") === -1 ? rate + ".0" : rate
        
        if (r === "0" || r === "0.0") return ""
        
        // Check length
        if (v.replace(".", "").length > maxDigits) return ""
        if (r.replace(".", "").length > maxDigits) return ""
        
        if (!coinCalculator.isValid(v) || !coinCalculator.isValid(r)) return ""
        
        return multiply ? coinCalculator.multiply(v, r) : coinCalculator.divide(v, r)
    }

    // ========== REUSABLE COMPONENTS ==========

    // Token badge component (colored circle with first letter)
    component TokenBadge: Rectangle {
        property string token: ""
        width: 24 * pt
        height: 24 * pt
        radius: width / 2
        color: getTokenColor(token)

        Text {
            anchors.centerIn: parent
            text: token.charAt(0)
            font: mainFont.dapFont.bold12
            color: currTheme.white
        }
    }

    // Dropdown arrow component
    component DropdownArrow: Canvas {
        width: 12 * pt
        height: 12 * pt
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

    // Token selector component (badge + name + arrow)
    component TokenSelector: Row {
        property string token: ""
        spacing: 4 * pt

        TokenBadge {
            token: parent.token
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: token
            font: mainFont.dapFont.semiBold18
            color: currTheme.white
        }

        DropdownArrow {
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // Swap button component
    component SwapButton: Rectangle {
        id: swapBtn
        property alias arrowRotation: swapArrowImg.rotation
        signal clicked()

        width: 24 * pt
        height: 24 * pt
        radius: width / 2
        color: currTheme.thirdBackground

        layer.enabled: true
        layer.effect: DropShadow {
            horizontalOffset: 0
            verticalOffset: 1 * pt
            radius: 4 * pt
            samples: 9
            color: "#4D000000"
        }

        Image {
            id: swapArrowImg
            anchors.centerIn: parent
            width: 16 * pt
            height: 16 * pt
            source: pathResources + pathTheme + "/icons/other/arrow_down_16.svg"
            rotation: 0

            Behavior on rotation {
                NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked:
            {
                root.forceActiveFocus()
                swapArrowImg.rotation = (swapArrowImg.rotation === 0) ? 180 : 0
                swapBtn.clicked()
            }
        }
    }

    // Token input block component
    component TokenInputBlock: Rectangle {
        id: inputBlock
        property string label: "You pay"
        property string token: ""
        property string balance: "0.0"
        property bool showMaxButton: false
        property alias text: amountInput.text
        property alias input: amountInput

        signal maxClicked()
        signal textEdited(string value)

        height: 76 * pt
        color: currTheme.thirdBackground
        radius: 4 * pt

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 12 * pt
            anchors.top: parent.top
            anchors.topMargin: 12 * pt
            text: inputBlock.label
            font: mainFont.dapFont.semiBold12
            color: currTheme.lightGray
        }

        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: showMaxButton ? 80 * pt : 100 * pt
            anchors.rightMargin: 12 * pt
            anchors.top: parent.top
            anchors.topMargin: 12 * pt
            spacing: 4 * pt

            DapBigText {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                textElement.horizontalAlignment: Text.AlignRight
                fullText: qsTr("Balance: ") + inputBlock.balance
                textFont: mainFont.dapFont.semiBold12
                textColor: currTheme.lightGray
            }

            CFMaxButton {
                visible: inputBlock.showMaxButton
                Layout.preferredWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                onClicked:
                {
                    root.forceActiveFocus()
                    inputBlock.maxClicked()
                }
            }
        }

        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12 * pt
            anchors.rightMargin: 12 * pt
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12 * pt
            spacing: 12 * pt

            TokenSelector {
                Layout.alignment: Qt.AlignVCenter
                token: inputBlock.token
            }

            DapTextField {
                id: amountInput
                Layout.fillWidth: true
                Layout.preferredHeight: 32 * pt
                topPadding: 0
                bottomPadding: 0
                leftPadding: 0
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: Text.AlignRight
                font: mainFont.dapFont.semiBold18
                backgroundColor: "transparent"
                defaultPlaceholderText: "0.00"
                regExpValidator: /^[0-9]{0,38}\.?[0-9]{0,18}$/
                selectByMouse: true
                onTextEdited: inputBlock.textEdited(text)
                onActiveFocusChanged:
                {
                    if (!activeFocus && text === "")
                        placeholderText = defaultPlaceholderText
                }
            }
        }
    }

    // ========== END REUSABLE COMPONENTS ==========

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

    // Signal to notify components about rate update from module
    signal rateUpdatedFromModule()

    // Update marketRate when originalRate changes from module
    onOriginalRateChanged:
    {
        // Recalculate marketRate based on swap state
        root.marketRate = root.isBuy ? root.originalRate : root.invertRate(root.originalRate)
        // Notify components to recalculate
        root.rateUpdatedFromModule()
    }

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

        // Clear inputs by reloading component
        root.payAmount = ""
        root.receiveAmount = ""
        root.priceValue = ""
        contentLoader.active = false
        contentLoader.active = true
    }

    // ========== MARKET ORDER COMPONENT ==========
    Component {
        id: marketOrderComponent

        ColumnLayout {
            spacing: 12 * pt

            // Recalculate when rate updates from module
            Connections {
                target: root
                function onRateUpdatedFromModule()
                {
                    if (marketPayBlock.text && marketPayBlock.text !== "0" && marketPayBlock.text !== "0.")
                    {
                        marketReceiveBlock.text = root.calculate(marketPayBlock.text, root.marketRate, false)
                        marketReceiveBlock.input.cursorPosition = 0
                    }
                }
            }

            // Pay/Receive container with swap button overlay
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 76 * pt + 8 * pt + 76 * pt

                // You pay input
                TokenInputBlock {
                    id: marketPayBlock
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    label: qsTr("You pay")
                    token: root.payToken
                    balance: root.payBalance
                    showMaxButton: true
                    onMaxClicked:
                    {
                        text = root.payBalance
                        input.cursorPosition = 0
                        marketReceiveBlock.text = root.calculate(root.payBalance, root.marketRate, false)
                        marketReceiveBlock.input.cursorPosition = 0
                    }
                    onTextEdited:
                    {
                        if (!value || value === "0" || value === "0.")
                            marketReceiveBlock.text = ""
                        else
                            marketReceiveBlock.text = root.calculate(value, root.marketRate, false)
                        marketReceiveBlock.input.cursorPosition = 0
                    }
                }

                // You receive input
                TokenInputBlock {
                    id: marketReceiveBlock
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    label: qsTr("You receive")
                    token: root.receiveToken
                    balance: root.receiveBalance
                    onTextEdited:
                    {
                        if (!value || value === "0" || value === "0.")
                            marketPayBlock.text = ""
                        else
                            marketPayBlock.text = root.calculate(value, root.marketRate, true)
                        marketPayBlock.input.cursorPosition = 0
                    }
                }

                // Swap button
                SwapButton {
                    anchors.centerIn: parent
                    z: 10
                    onClicked: root.swapTokens()
                }
            }

            // Exchange rate display: 1 base = X quote
            Rectangle {
                id: exchangeRateBlock
                Layout.fillWidth: true
                Layout.preferredHeight: 40 * pt
                color: currTheme.mainBackground
                radius: 4 * pt

                property string displayRateText: "1 " + root.baseToken + " = " + truncateRate(root.originalRate) + " " + root.quoteToken
                property bool needsTooltip: root.originalRate.length > 25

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
                    onClicked: forceActiveFocus()
                }

                DapCustomToolTip {
                    visible: rateMouseArea.containsMouse && exchangeRateBlock.needsTooltip
                    contentText: root.originalRate + " " + root.quoteToken
                    onVisibleChanged: updatePos()
                }
            }

            // Inverted exchange rate display: 1 quote = X base
            Rectangle {
                id: exchangeInvertRateBlock
                Layout.fillWidth: true
                Layout.preferredHeight: 40 * pt
                color: currTheme.mainBackground
                radius: 4 * pt

                property string invertedRate: root.invertRate(root.originalRate)
                property string displayRateText: "1 " + root.quoteToken + " = " + truncateRate(invertedRate) + " " + root.baseToken
                property bool needsTooltip: invertedRate.length > 25

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 12 * pt
                    anchors.verticalCenter: parent.verticalCenter
                    text: exchangeInvertRateBlock.displayRateText
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                }

                MouseArea {
                    id: invertRateMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: forceActiveFocus()
                }

                DapCustomToolTip {
                    visible: invertRateMouseArea.containsMouse && exchangeInvertRateBlock.needsTooltip
                    contentText: exchangeInvertRateBlock.invertedRate + " " + root.baseToken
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

            // Recalculate when rate updates from module (only if using market rate)
            Connections {
                target: root
                function onRateUpdatedFromModule()
                {
                    // Only recalculate if no custom price is set
                    if (limitPriceInput.text !== "") return
                    
                    if (limitPayBlock.text && limitPayBlock.text !== "0" && limitPayBlock.text !== "0.")
                    {
                        limitReceiveBlock.text = root.calculate(limitPayBlock.text, root.marketRate, false)
                        limitReceiveBlock.input.cursorPosition = 0
                    }
                }
            }

            // Pay/Receive container with swap button overlay
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 76 * pt + 8 * pt + 76 * pt

                // You pay input
                TokenInputBlock {
                    id: limitPayBlock
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    label: qsTr("You pay")
                    token: root.payToken
                    balance: root.payBalance
                    showMaxButton: true
                    onMaxClicked:
                    {
                        text = root.payBalance
                        input.cursorPosition = 0
                        var rate = limitPriceInput.text || root.marketRate
                        limitReceiveBlock.text = root.calculate(root.payBalance, rate, false)
                        limitReceiveBlock.input.cursorPosition = 0
                    }
                    onTextEdited:
                    {
                        if (!value || value === "0" || value === "0.")
                            limitReceiveBlock.text = ""
                        else
                            limitReceiveBlock.text = root.calculate(value, limitPriceInput.text || root.marketRate, false)
                        limitReceiveBlock.input.cursorPosition = 0
                    }
                }

                // You receive input
                TokenInputBlock {
                    id: limitReceiveBlock
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    label: qsTr("You receive")
                    token: root.receiveToken
                    balance: root.receiveBalance
                    onTextEdited:
                    {
                        if (!value || value === "0" || value === "0.")
                            limitPayBlock.text = ""
                        else
                            limitPayBlock.text = root.calculate(value, limitPriceInput.text || root.marketRate, true)
                        limitPayBlock.input.cursorPosition = 0
                    }
                }

                // Swap button
                SwapButton {
                    anchors.centerIn: parent
                    z: 10
                    onClicked: root.swapTokens()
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
                        onClicked:
                        {
                            root.forceActiveFocus()
                            limitPriceInput.text = root.marketRate
                            limitPriceInput.cursorPosition = 0
                        }
                    }
                }

                DapTextField {
                    id: limitPriceInput
                    anchors.left: parent.left
                    anchors.leftMargin: 12 * pt
                    anchors.right: parent.right
                    anchors.rightMargin: 100 * pt
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 8 * pt
                    height: 32 * pt
                    topPadding: 0
                    bottomPadding: 0
                    leftPadding: 0
                    verticalAlignment: TextInput.AlignVCenter
                    font: mainFont.dapFont.semiBold18
                    backgroundColor: "transparent"
                    defaultPlaceholderText: root.marketRate
                    regExpValidator: /^\d*\.?\d*$/
                    selectByMouse: true
                    onTextChanged:
                    {
                        if (!activeFocus) return
                        root.priceValue = text
                        // Recalculate receive when price changes
                        var payValue = limitPayBlock.text
                        if (!payValue || payValue === "0" || payValue === "0.")
                            limitReceiveBlock.text = ""
                        else
                        {
                            var rate = text || root.marketRate
                            limitReceiveBlock.text = root.calculate(payValue, rate, false)
                        }
                    }
                    onActiveFocusChanged:
                    {
                        if (!activeFocus && text === "")
                            placeholderText = defaultPlaceholderText
                    }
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
                                root.forceActiveFocus()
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
                                root.forceActiveFocus()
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
                    onActiveFocusChanged:
                    {
                        if (!activeFocus && text === "")
                        {
                            placeholderText = defaultPlaceholderText
                        }
                    }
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
                            root.forceActiveFocus()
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
                        onClicked:
                        {
                            root.forceActiveFocus()
                            root.orderType = modelData.type
                        }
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

            DapButton {
                id: createOrderButton
                anchors.centerIn: parent
                width: parent.width - 32 * pt
                implicitHeight: 36 * pt
                radius: 4 * pt
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                textButton: ""

                onClicked:
                {
                    root.forceActiveFocus()
                    console.log("[CreateOrder] Place order:",
                                "type:", root.orderType,
                                "side:", root.isBuy ? "BUY" : "SELL",
                                "pay:", root.payAmount, root.payToken,
                                "receive:", root.receiveAmount, root.receiveToken,
                                "price:", root.priceValue,
                                "hash:", root.orderHash)
                }

                Text {
                    anchors.centerIn: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font: mainFont.dapFont.semiBold14
                    color: currTheme.primaryBlack
                    text: root.orderType === 2 ? qsTr("Purchase order") : qsTr("Create order")
                }
            }
        }
    }
}
