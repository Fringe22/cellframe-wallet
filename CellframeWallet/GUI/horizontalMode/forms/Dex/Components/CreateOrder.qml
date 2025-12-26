import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import DapCoinCalculator
import "qrc:/widgets"
import "../../controls/NewCommon"
import "../../controls"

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
        if (!rate || rate === "") return ""
        
        // Normalize: "1" -> "1.0"
        var v = String(value).indexOf(".") === -1 ? value + ".0" : value
        var r = String(rate).indexOf(".") === -1 ? rate + ".0" : rate
        
        console.log("[CreateOrder] calculate: v=", v, "r=", r, "multiply=", multiply)
        
        if (r === "0" || r === "0.0") return ""
        
        // Check length
        if (v.replace(".", "").length > maxDigits) return ""
        if (r.replace(".", "").length > maxDigits) return ""
        
        var validV = coinCalculator.isValid(v)
        var validR = coinCalculator.isValid(r)
        console.log("[CreateOrder] isValid: v=", validV, "r=", validR)
        
        if (!validV || !validR) return ""
        
        var result = multiply ? coinCalculator.multiply(v, r) : coinCalculator.divide(v, r)
        console.log("[CreateOrder] result=", result)
        return result
    }

    // Get rate for math calculations (inverted when swapped)
    function getMathRate(rate)
    {
        var r = rate || "1.0"
        return root.isSwapped ? root.invertRate(r) : r
    }

    // Clear form after successful transaction
    function clearForm(keepPrice)
    {
        root.payAmount = ""
        root.receiveAmount = ""
        root.orderHash = ""
        if (!keepPrice)
        {
            root.priceValue = ""
        }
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
            sourceSize: Qt.size(16 * pt, 16 * pt)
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
                enabled: inputBlock.balance !== "" && inputBlock.balance !== "0" && inputBlock.balance !== "0.0"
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
                    showPlaceholder()
                }
                onTextChanged:
                {
                    showPlaceholder()
                }

                function showPlaceholder()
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
    
    // Loading state for transaction
    property bool isLoading: false

    // Token info from DEX module
    property string payToken: srvDexModule.quoteToken || "USDT"
    property string receiveToken: srvDexModule.baseToken || "CELL"
    property string payBalance: "0.0"
    property string receiveBalance: "0.0"
    property bool isSwapped: false  // Track if tokens are swapped

    // Base and quote tokens from DEX module
    property string baseToken: srvDexModule.baseToken || "CELL"
    property string quoteToken: srvDexModule.quoteToken || "USDT"

    // Current network from DEX module
    property string currentNetwork: srvDexModule.networkFilter || srvDexModule.network || ""

    // Original market rate from module (quote per base, e.g. tCELL per CELL)
    property string originalRate: srvDexModule.chartWorker ? (srvDexModule.chartWorker.currentPrice || "") : ""

    // Effective rate for calculations - originalRate or fallback to "1.0"
    readonly property string effectiveRate: (root.originalRate && root.originalRate !== "") ? root.originalRate : "1.0"

    // Signal to notify components about rate update from module
    signal rateUpdatedFromModule()
    
    // Signal to clear input fields
    signal clearInputFields()

    // Emit signal when rate changes
    onEffectiveRateChanged:
    {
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
        if (tokenData && tokenData.value !== undefined && tokenData.value !== "")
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
            // Respect swap state when pair changes
            if (root.isSwapped)
            {
                root.payToken = root.baseToken
                root.receiveToken = root.quoteToken
            }
            else
            {
                root.payToken = root.quoteToken
                root.receiveToken = root.baseToken
            }
            root.updateBalances()
        }
        // Transaction success handlers
        function onOrderCreated(result)
        {
            console.log("[CreateOrder] Order created successfully:", JSON.stringify(result))
            root.isLoading = false
            mainWindow.srvDexConfirmPopup.hide()
            mainWindow.srvDexDonePopup.show({
                status: true,
                operationType: "limit",
                tokenSell: root.payToken,
                tokenBuy: root.receiveToken,
                amountSell: root.payAmount,
                amountBuy: root.receiveAmount,
                txHash: result.tx_hash || result.hash || ""
            })
            root.clearForm(true) // keep price for limit orders
        }
        function onOrderRemoved(result)
        {
            console.log("[CreateOrder] Order removed successfully:", JSON.stringify(result))
            root.isLoading = false
            showInfoNotification(qsTr("Order removed"), "check_icon.png")
        }
        function onOrderUpdated(result)
        {
            console.log("[CreateOrder] Order updated successfully:", JSON.stringify(result))
            root.isLoading = false
            showInfoNotification(qsTr("Order updated"), "check_icon.png")
        }
        function onPurchaseCompleted(result)
        {
            console.log("[CreateOrder] Purchase completed:", JSON.stringify(result))
            root.isLoading = false
            mainWindow.srvDexConfirmPopup.hide()
            var opType = root.orderType === 2 ? "byHash" : "market"
            mainWindow.srvDexDonePopup.show({
                status: true,
                operationType: opType,
                tokenSell: root.payToken,
                tokenBuy: root.receiveToken,
                amountSell: root.payAmount,
                amountBuy: root.receiveAmount,
                txHash: result.tx_hash || result.hash || ""
            })
            root.clearForm(false) // clear all for market orders
        }
        function onCancelAllCompleted(result)
        {
            console.log("[CreateOrder] Cancel all completed:", JSON.stringify(result))
            root.isLoading = false
            showInfoNotification(qsTr("All orders cancelled"), "check_icon.png")
        }
        // Transaction error handler
        function onTransactionError(operation, error)
        {
            console.log("[CreateOrder] Transaction error:", operation, error)
            root.isLoading = false
            mainWindow.srvDexConfirmPopup.hide()
            mainWindow.srvDexDonePopup.show({
                status: false,
                operationType: mainWindow.srvDexConfirmPopup.operationType,
                tokenSell: root.payToken,
                tokenBuy: root.receiveToken,
                errorMessage: error
            })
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

    // Function to normalize value - ensure decimal point exists
    // Examples: "1" -> "1.0", "0.1" -> "0.1", "1.0" -> "1.0"
    function normalizeValue(value)
    {
        if (!value || value === "") return "0.0"
        var str = String(value)
        if (str.indexOf(".") === -1)
        {
            return str + ".0"
        }
        return str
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
        root.isSwapped = !root.isSwapped  // Toggle swap state
        // effectiveRate stays the same (always quote/base)
        // Inversion for math is done in calculate based on isSwapped
        root.updateBalances()

        // Clear pay/receive amounts but keep price for limit orders
        root.payAmount = ""
        root.receiveAmount = ""
        // Don't reset priceValue - user's rate should persist
        
        // Notify components to clear their input fields
        root.clearInputFields()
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
                    // Don't update the focused field, recalculate the other one
                    if (marketReceiveBlock.input.activeFocus && marketReceiveBlock.text)
                    {
                        // Receive is focused - recalculate pay
                        var calcPay = root.calculate(marketReceiveBlock.text, root.getMathRate(root.effectiveRate), true)
                        marketPayBlock.text = calcPay
                        root.payAmount = calcPay
                        marketPayBlock.input.cursorPosition = 0
                    }
                    else if (marketPayBlock.text && marketPayBlock.text !== "0" && marketPayBlock.text !== "0.")
                    {
                        // Pay is focused or nothing - recalculate receive
                        var calcReceive = root.calculate(marketPayBlock.text, root.getMathRate(root.effectiveRate), false)
                        marketReceiveBlock.text = calcReceive
                        root.receiveAmount = calcReceive
                        marketReceiveBlock.input.cursorPosition = 0
                    }
                }
                function onClearInputFields()
                {
                    marketPayBlock.text = ""
                    marketReceiveBlock.text = ""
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
                        root.payAmount = root.payBalance
                        var calcReceive = root.calculate(root.payBalance, root.getMathRate(root.effectiveRate), false)
                        marketReceiveBlock.text = calcReceive
                        root.receiveAmount = calcReceive
                        marketReceiveBlock.input.cursorPosition = 0
                    }
                    onTextEdited: function(value)
                    {
                        root.payAmount = value
                        console.log("[CreateOrder] onTextEdited value:", value, "effectiveRate:", root.effectiveRate, "originalRate:", root.originalRate)
                        if (!value || value === "0" || value === "0.")
                        {
                            marketReceiveBlock.text = ""
                            root.receiveAmount = ""
                        }
                        else
                        {
                            var mathRate = root.getMathRate(root.effectiveRate)
                            console.log("[CreateOrder] mathRate:", mathRate, "isSwapped:", root.isSwapped)
                            var calcReceive = root.calculate(value, mathRate, false)
                            console.log("[CreateOrder] calcReceive:", calcReceive)
                            marketReceiveBlock.text = calcReceive
                            root.receiveAmount = calcReceive
                        }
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
                    onTextEdited: function(value)
                    {
                        root.receiveAmount = value
                        if (!value || value === "0" || value === "0.")
                        {
                            marketPayBlock.text = ""
                            root.payAmount = ""
                        }
                        else
                        {
                            var calcPay = root.calculate(value, root.getMathRate(root.effectiveRate), true)
                            marketPayBlock.text = calcPay
                            root.payAmount = calcPay
                        }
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
                    
                    // Don't update the focused field, recalculate the other one
                    if (limitReceiveBlock.input.activeFocus && limitReceiveBlock.text)
                    {
                        // Receive is focused - recalculate pay
                        var calcPay = root.calculate(limitReceiveBlock.text, root.getMathRate(root.effectiveRate), true)
                        limitPayBlock.text = calcPay
                        root.payAmount = calcPay
                        limitPayBlock.input.cursorPosition = 0
                    }
                    else if (limitPayBlock.text && limitPayBlock.text !== "0" && limitPayBlock.text !== "0.")
                    {
                        // Pay is focused or nothing - recalculate receive
                        var calcReceive = root.calculate(limitPayBlock.text, root.getMathRate(root.effectiveRate), false)
                        limitReceiveBlock.text = calcReceive
                        root.receiveAmount = calcReceive
                        limitReceiveBlock.input.cursorPosition = 0
                    }
                }
                function onClearInputFields()
                {
                    limitPayBlock.text = ""
                    limitReceiveBlock.text = ""
                    // Keep price for limit orders - don't clear limitPriceInput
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
                        root.payAmount = root.payBalance
                        var rate = limitPriceInput.text || root.effectiveRate
                        var calcReceive = root.calculate(root.payBalance, root.getMathRate(rate), false)
                        limitReceiveBlock.text = calcReceive
                        root.receiveAmount = calcReceive
                        limitReceiveBlock.input.cursorPosition = 0
                    }
                    onTextEdited: function(value)
                    {
                        root.payAmount = value
                        if (!value || value === "0" || value === "0.")
                        {
                            limitReceiveBlock.text = ""
                            root.receiveAmount = ""
                        }
                        else
                        {
                            var calcReceive = root.calculate(value, root.getMathRate(limitPriceInput.text || root.effectiveRate), false)
                            limitReceiveBlock.text = calcReceive
                            root.receiveAmount = calcReceive
                        }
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
                    onTextEdited: function(value)
                    {
                        root.receiveAmount = value
                        if (!value || value === "0" || value === "0.")
                        {
                            limitPayBlock.text = ""
                            root.payAmount = ""
                        }
                        else
                        {
                            var calcPay = root.calculate(value, root.getMathRate(limitPriceInput.text || root.effectiveRate), true)
                            limitPayBlock.text = calcPay
                            root.payAmount = calcPay
                        }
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
                    text: qsTr("Price per %1").arg(root.baseToken)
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
                            limitPriceInput.text = root.effectiveRate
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
                    defaultPlaceholderText: root.effectiveRate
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
                            var rate = text || root.effectiveRate
                            limitReceiveBlock.text = root.calculate(payValue, root.getMathRate(rate), false)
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
                                var currentVal = limitPriceInput.text || root.effectiveRate || "0"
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
                                var currentVal = limitPriceInput.text || root.effectiveRate || "0"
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

            // Purchase amount input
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
                    text: qsTr("Amount to purchase")
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.lightGray
                }

                DapTextField {
                    id: hashAmountInput
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 12 * pt
                    anchors.rightMargin: 12 * pt
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 12 * pt
                    height: 24 * pt
                    font: mainFont.dapFont.semiBold18
                    backgroundColor: "transparent"
                    defaultPlaceholderText: "0.0"
                    regExpValidator: /^[0-9]{0,38}\.?[0-9]{0,18}$/
                    onTextChanged: root.payAmount = text
                    onActiveFocusChanged:
                    {
                        if (!activeFocus && text === "")
                            placeholderText = defaultPlaceholderText
                    }
                }
            }

            // Order info (placeholder)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 80 * pt
                color: currTheme.thirdBackground
                radius: 4 * pt

                Text {
                    anchors.centerIn: parent
                    text: qsTr("Enter order hash and click Load to see details")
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
                enabled: !root.isLoading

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

                    var walletName = walletModule.currentWalletName
                    if (!walletName || walletName === "")
                    {
                        console.log("[CreateOrder] Error: No wallet selected")
                        showInfoNotification(qsTr("No wallet selected"), "no_icon.png")
                        return
                    }

                    if (!root.payAmount || root.payAmount === "" || root.payAmount === "0")
                    {
                        showInfoNotification(qsTr("Enter amount"), "no_icon.png")
                        return
                    }

                    // Prepare data for confirmation popup
                    var opType = ""
                    var cliRate = ""
                    var fee = "0.05" // TODO: Get from network fee settings

                    switch (root.orderType)
                    {
                        case 0: // Market order
                            opType = "market"
                            cliRate = root.effectiveRate
                            break

                        case 1: // Limit order
                            opType = "limit"
                            cliRate = root.priceValue || root.originalRate
                            break

                        case 2: // By hash
                            if (!root.orderHash || root.orderHash === "")
                            {
                                console.log("[CreateOrder] Error: Order hash is empty")
                                showInfoNotification(qsTr("Enter order hash"), "no_icon.png")
                                return
                            }
                            opType = "byHash"
                            break
                    }

                    // Show confirmation popup
                    mainWindow.srvDexConfirmPopup.show({
                        operationType: opType,
                        tokenSell: root.payToken,
                        tokenBuy: root.receiveToken,
                        amountSell: root.payAmount,
                        amountBuy: root.receiveAmount,
                        rate: cliRate,
                        orderHash: root.orderHash,
                        fee: fee
                    })
                }

                DapLoadIndicator {
                    id: buttonSpinner
                    anchors.centerIn: parent
                    visible: root.isLoading
                    running: root.isLoading
                    indicatorSize: 20 * pt
                    colorElement: currTheme.primaryBlack
                }

                Text {
                    anchors.centerIn: parent
                    visible: !root.isLoading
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
