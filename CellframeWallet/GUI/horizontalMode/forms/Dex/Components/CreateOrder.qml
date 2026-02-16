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

    // Use natural height from internal ColumnLayout
    // topMargin(16) + content + bottomMargin(0) 
    implicitHeight: mainLayout.implicitHeight + 16 * pt
    
    clip: true
    
    // Coin calculator for price math
    DapCoinCalculator {
        id: coinCalculator
    }

    // Max digits: 60 integer + 18 decimal = 78 total
    readonly property int maxDigits: 78

    // Get step for +/- buttons based on value
    // If integer part > 0, step = 1
    // If integer part = 0, step = position of first significant digit in decimal part
    function getRateStep(value)
    {
        if (!value || value === "") return "1.0"
        var str = String(value)
        var dotIndex = str.indexOf(".")
        
        // No decimal point - integer, step is 1
        if (dotIndex === -1) return "1.0"
        
        var intPart = str.substring(0, dotIndex)
        var intVal = parseInt(intPart, 10)
        
        // Integer part > 0, step is 1
        if (intVal > 0) return "1.0"
        
        // Integer part is 0, find first significant digit in decimal
        var decPart = str.substring(dotIndex + 1)
        for (var i = 0; i < decPart.length; i++)
        {
            if (decPart[i] !== '0')
            {
                // Found first significant digit at position i
                // Step is 0.0...01 with i zeros after decimal
                var step = "0."
                for (var j = 0; j < i; j++) step += "0"
                step += "1"
                return step
            }
        }
        return "0.1"  // Default if all zeros
    }

    // Remove trailing zeros: "50.79745110" -> "50.7974511", "1.0" stays "1.0"
    function normalizeNumber(str)
    {
        if (!str || str.indexOf(".") === -1) return str
        // Remove trailing zeros after decimal, but keep at least one digit after dot
        var result = str.replace(/(\.\d*?)0+$/, "$1")
        // If ends with just ".", add "0"
        if (result.endsWith(".")) result += "0"
        return result
    }
    
    // String-based divide by 100 (shift decimal point 2 places left)
    // "0.05" -> "0.0005", "1.0" -> "0.01", "10.5" -> "0.105"
    function stringDivideBy100(numStr)
    {
        if (!numStr || numStr === "0" || numStr === "0.0") return "0.0"
        
        var str = String(numStr)
        var negative = str.charAt(0) === '-'
        if (negative) str = str.substring(1)
        
        // Ensure decimal point exists
        if (str.indexOf(".") === -1) str += ".0"
        
        var parts = str.split(".")
        var intPart = parts[0]
        var decPart = parts[1] || ""
        
        // Combine into single string of digits
        var allDigits = intPart + decPart
        var decimalPos = intPart.length // position from left where decimal was
        
        // New decimal position is 2 places to the left
        var newDecimalPos = decimalPos - 2
        
        // Pad with leading zeros if needed
        while (newDecimalPos < 1) {
            allDigits = "0" + allDigits
            newDecimalPos++
        }
        
        // Insert decimal point
        var result = allDigits.substring(0, newDecimalPos) + "." + allDigits.substring(newDecimalPos)
        
        // Clean up: remove leading zeros except one before decimal
        result = result.replace(/^0+(\d)/, "$1")
        if (result.charAt(0) === '.') result = "0" + result
        
        return (negative ? "-" : "") + normalizeNumber(result)
    }

    // Calculate with validation: multiply if true, divide if false
    function calculate(value, rate, multiply)
    {
        if (!value || value === "") return ""
        if (!rate || rate === "") return ""
        
        // Normalize: "1" -> "1.0", remove trailing zeros
        var v = String(value).indexOf(".") === -1 ? value + ".0" : value
        var r = String(rate).indexOf(".") === -1 ? rate + ".0" : rate
        v = normalizeNumber(v)
        r = normalizeNumber(r)
        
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
        // Normalize rate: "1" -> "1.0"
        if (String(r).indexOf(".") === -1) r = r + ".0"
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
        // Clear input fields in components
        root.clearInputFields()
        // Reset advanced settings
        root.fillPolicy = "any"
        root.minFillValue = ""
        root.leftoverEnabled = false
        root.leftoverRate = ""
        if (advancedSettingsWidget) {
            advancedSettingsWidget.reset()
        }
    }

    // Load order by hash and fill form
    function loadOrderByHash(hash)
    {
        var order = srvDexModule.ordersWorker.getOrder(hash)
        if (order && order.hash)
        {
            fillOrderData(order)
            return true
        }
        console.log("[CreateOrder] Order not found:", hash)
        return false
    }

    // Fill form with order data
    function fillOrderData(order)
    {
        root.loadedOrder = order
        root.orderHash = order.hash || ""
        root.loadedOrderRate = order.price || ""
        
        // Determine pay/receive amounts based on order side:
        // ASK: seller sells base, buyer pays quote (valueSell * price), receives base (valueSell)
        // BID: seller sells quote, buyer pays base (amount), receives quote (valueSell)
        var side = (order.side || "").toLowerCase()
        if (side === "ask")
        {
            // ASK: buyer pays quote, receives base
            root.loadedOrderAmount = order.valueSell  // receive base
            // Pay amount = valueSell * price (calculated, as it's not stored directly)
            var payCalc = coinCalculator.multiply(order.valueSell || "0", order.price || "1")
            root.loadedOrderPayAmount = payCalc
        }
        else
        {
            // BID: buyer pays base, receives quote
            root.loadedOrderAmount = order.valueSell  // receive quote (what seller sells)
            root.loadedOrderPayAmount = order.amount  // pay base (amount = valueSell/price)
        }
        
        root.loadedOrderFilled = order.filled || "0"  // Already received for min_from_origin calculation
        root.loadedOrderMinFillPolicy = order.minFillPolicy || "any"
        root.loadedOrderMinFillValue = order.minFillValue || ""
        root.loadedOrderSide = side  // Store side for later use
        
        // Determine pay/receive tokens based on order side
        // ask: seller sells base token, buyer pays quote token to receive base
        // bid: seller sells quote token, buyer pays base token to receive quote
        if (side === "ask")
        {
            root.loadedOrderPayToken = order.quoteToken || ""
            root.loadedOrderReceiveToken = order.baseToken || ""
        }
        else
        {
            root.loadedOrderPayToken = order.baseToken || ""
            root.loadedOrderReceiveToken = order.quoteToken || ""
        }
        
        console.log("[CreateOrder] Order loaded:", JSON.stringify(order))
        root.updateBalances()
        root.orderDataLoaded()
    }

    // Signal when order data is loaded
    signal orderDataLoaded()

    // Clear loaded order data
    function clearLoadedOrder()
    {
        root.loadedOrder = null
        root.loadedOrderRate = ""
        root.loadedOrderAmount = ""
        root.loadedOrderPayAmount = ""
        root.loadedOrderFilled = ""
        root.loadedOrderPayToken = ""
        root.loadedOrderReceiveToken = ""
        root.loadedOrderSide = ""
        root.loadedOrderMinFillPolicy = "any"
        root.loadedOrderMinFillValue = ""
        root.fillPolicyError = ""
        // Clear amounts for Total reset
        root.payAmount = ""
        root.receiveAmount = ""
        root.clearInputFields()
    }
    
    // Validate fill policy for By Hash orders
    function validateFillPolicy()
    {
        root.fillPolicyError = ""
        
        if (root.orderType !== 2 || !root.loadedOrder) return true
        
        // Normalize values: add ".0" if no decimal point (required for Dap::Coin comparison)
        var rawReceive = root.receiveAmount || "0"
        var rawOrder = root.loadedOrderAmount || "0"
        var receiveAmount = String(rawReceive).indexOf(".") === -1 ? rawReceive + ".0" : rawReceive
        var orderAmount = String(rawOrder).indexOf(".") === -1 ? rawOrder + ".0" : rawOrder
        var policy = root.loadedOrderMinFillPolicy
        var token = root.loadedOrderReceiveToken || ""
        
        // min_fill_value from node is absolute amount in sell token
        var minFillAbs = root.loadedOrderMinFillValue || "0"
        if (String(minFillAbs).indexOf(".") === -1) minFillAbs = minFillAbs + ".0"
        
        // Check maximum available (skip if leftover is enabled - allows buying more than available)
        if (!root.leftoverEnabled && coinCalculator.isGreater(receiveAmount, orderAmount))
        {
            root.fillPolicyError = qsTr("Maximum available: ") + orderAmount + " " + token
            console.log("[validateFillPolicy] ERROR set:", root.fillPolicyError)
            return false
        }
        
        // AON - must buy entire order (no partial fills allowed)
        if (policy === "aon")
        {
            // AON is fixed - amount must equal order amount exactly
            if (receiveAmount !== orderAmount && coinCalculator.isLess(receiveAmount, orderAmount))
            {
                root.fillPolicyError = qsTr("AoN policy: You must buy the entire order (") + orderAmount + " " + token + ")"
                return false
            }
        }
        // Min from origin or min percent: use absolute value from node directly
        else if (policy === "min_from_origin" || policy === "min_percent")
        {
            if (coinCalculator.isLess(receiveAmount, minFillAbs))
            {
                root.fillPolicyError = qsTr("Minimum required: ") + minFillAbs + " " + token
                return false
            }
        }
        
        return true
    }

    // Set order for purchase from external source (e.g. OrdersTabs)
    function setOrderForPurchase(orderData)
    {
        // Switch to By Hash tab
        root.orderType = 2
        
        // Clear previous order data first
        root.clearLoadedOrder()
        
        // Fill order data
        root.loadedOrder = orderData
        root.orderHash = orderData.hash || ""
        root.loadedOrderRate = orderData.price || ""
        
        // Determine pay/receive amounts based on order side:
        // ASK: seller sells base, buyer pays quote (valueSell * price), receives base (valueSell)
        // BID: seller sells quote, buyer pays base (amount), receives quote (valueSell)
        var side = (orderData.side || "").toLowerCase()
        if (side === "ask")
        {
            // ASK: buyer pays quote, receives base
            root.loadedOrderAmount = orderData.valueSell  // receive base
            // Pay amount = valueSell * price
            var payCalc = coinCalculator.multiply(orderData.valueSell || "0", orderData.price || "1")
            root.loadedOrderPayAmount = payCalc
        }
        else
        {
            // BID: buyer pays base, receives quote
            root.loadedOrderAmount = orderData.valueSell  // receive quote (what seller sells)
            root.loadedOrderPayAmount = orderData.amount  // pay base
        }
        
        root.loadedOrderFilled = orderData.filled || "0"  // Already received for min_from_origin calculation
        root.loadedOrderMinFillPolicy = orderData.minFillPolicy || "any"
        root.loadedOrderMinFillValue = orderData.minFillValue || ""
        root.loadedOrderSide = side  // Store side for later use
        
        // Determine pay/receive tokens based on order side
        // ask: seller sells base token, buyer pays quote token to receive base
        // bid: seller sells quote token, buyer pays base token to receive quote
        if (side === "ask")
        {
            root.loadedOrderPayToken = orderData.quoteToken || ""
            root.loadedOrderReceiveToken = orderData.baseToken || ""
        }
        else
        {
            root.loadedOrderPayToken = orderData.baseToken || ""
            root.loadedOrderReceiveToken = orderData.quoteToken || ""
        }
        
        console.log("[CreateOrder] Order set for purchase:", JSON.stringify(orderData))
        root.updateBalances()
        root.orderDataLoaded()
    }

    // ========== REUSABLE COMPONENTS ==========

    // Token badge component (colored circle with first letter)
    component TokenBadge: Rectangle {
        property string token: ""
        width: 24 * pt
        height: 24 * pt
        radius: width / 2
        color: token ? getTokenColor(token) : currTheme.gray
        visible: token !== ""

        Text {
            anchors.centerIn: parent
            text: token ? token.charAt(0) : ""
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
    component TokenSelector: Item {
        id: tokenSelectorRow
        property string token: ""
        property bool showArrow: true
        property bool clickable: showArrow
        signal clicked()
        
        // Fixed width: badge(24) + spacing(4) + text(max 60) + spacing(4) + arrow(12) = ~104
        implicitWidth: 110 * pt
        implicitHeight: 32 * pt

        Row {
            id: selectorContent
            anchors.fill: parent
            spacing: 4 * pt

            TokenBadge {
                token: tokenSelectorRow.token
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: 60 * pt
                text: tokenSelectorRow.token || qsTr("Select")
                font: mainFont.dapFont.semiBold14
                color: tokenSelectorRow.token ? currTheme.white : currTheme.gray
                elide: Text.ElideRight
            }

            DropdownArrow {
                anchors.verticalCenter: parent.verticalCenter
                visible: tokenSelectorRow.showArrow
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: tokenSelectorRow.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
            enabled: tokenSelectorRow.clickable
            onClicked: tokenSelectorRow.clicked()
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
            source: "qrc:/otherQrc/otherQrc/gui_icons/narrow_up_icon.svg"
            rotation: 180

            Behavior on rotation {
                NumberAnimation { duration: 150; easing.type: Easing.InOutQuad }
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
        property bool showTokenArrow: true
        property bool tokenClickable: showTokenArrow
        property alias text: amountInput.text
        property alias input: amountInput

        signal maxClicked()
        signal textEdited(string value)
        signal tokenClicked()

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
                showArrow: inputBlock.showTokenArrow
                clickable: inputBlock.tokenClickable
                onClicked: inputBlock.tokenClicked()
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
    
    // Reset widgets when order type changes
    onOrderTypeChanged: {
        // Reset Advanced settings
        if (advancedSettingsWidget) {
            advancedSettingsWidget.expanded = false
            advancedSettingsWidget.reset()
        }
        // Reset Fee widget
        if (feeWidget) {
            feeWidget.expanded = false
        }
        // Reset Total pay value
        if (totalPayValue) {
            totalPayValue.expanded = false
        }
    }

    // Order side: true = Buy, false = Sell
    property bool isBuy: true

    // Input values
    property string payAmount: ""
    property string receiveAmount: ""
    property string priceValue: ""
    property string orderHash: ""
    
    // Loaded order data for by-hash purchase
    property var loadedOrder: null
    property string loadedOrderRate: ""
    property string loadedOrderAmount: ""          // Remaining receive amount (what buyer gets)
    property string loadedOrderPayAmount: ""       // Pay amount (what buyer pays)
    property string loadedOrderFilled: ""          // Already received amount
    property string loadedOrderPayToken: ""
    property string loadedOrderReceiveToken: ""
    property string loadedOrderSide: ""  // "ask" or "bid"
    property string loadedOrderMinFillPolicy: "any"
    property string loadedOrderMinFillValue: ""
    // Original receive amount = remaining + filled (for min_from_origin calculation)
    readonly property string loadedOrderAmountTotal: {
        if (!loadedOrderAmount || !loadedOrderFilled) return loadedOrderAmount || "0"
        return coinCalculator.add(loadedOrderAmount, loadedOrderFilled)
    }
    
    // Validation error for fill policy
    property string fillPolicyError: ""
    property bool hasValidationError: fillPolicyError !== ""
    
    // Loading state for transaction
    property bool isLoading: false

    // Fee and Advanced Settings
    property string selectedFee: "0.05"
    property string fillPolicy: "any"  // any, aon, min, min_percent, min_from_origin
    property string minFillValue: ""
    property bool leftoverEnabled: false
    property string leftoverRate: ""

    // Token info - NOT bound to module to allow user selection
    property string payToken: ""
    property string receiveToken: ""
    property string payBalance: "0.0"
    property string receiveBalance: "0.0"
    property bool isSwapped: false  // Track if tokens are swapped

    // Flag to prevent onCurrentPairChanged from overwriting tokens during selection
    property bool isSelectingToken: false
    
    // True when both tokens form a valid pair
    property bool isPairComplete: true

    // Signal to clear all DEX components when token changes
    signal tokenChanged()

    // Base and quote tokens from DEX module (read-only reference)
    property string baseToken: srvDexModule.baseToken || ""
    property string quoteToken: srvDexModule.quoteToken || ""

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

    // Update fee and reset form when network changes
    onCurrentNetworkChanged:
    {
        if (currentNetwork !== "")
        {
            walletModule.updateFee(currentNetwork)
            // Full reset on network change
            root.clearForm(true)
            root.clearLoadedOrder()
        }
    }

    // Initialize on component load
    Component.onCompleted:
    {
        updateTokenModel()
        initializeTokens()
    }
    
    // Initialize pay/receive tokens from current pair (once on load)
    function initializeTokens()
    {
        var base = srvDexModule.baseToken || ""
        var quote = srvDexModule.quoteToken || ""
        
        if (base !== "" && quote !== "")
        {
            // Default: pay = quote, receive = base (normal direction)
            root.payToken = quote
            root.receiveToken = base
            root.isSwapped = false
            root.isPairComplete = true
            
            // Update balances immediately after setting tokens
            root.updateBalances()
        }
    }

    // Update token model for current network (same as in DapNewPaymentMainRightPanelForm)
    function updateTokenModel()
    {
        var network = srvDexModule.networkFilter || srvDexModule.network || ""
        if (network !== "")
        {
            walletModule.setWalletTokenModel(network)
            walletModule.updateFee(network)
            root.currentNetwork = network
            updateBalances()
        }
    }

    // Get balance directly from wallet data for DEX network (not from global model)
    function getTokenBalance(tokenName)
    {
        if (!tokenName || tokenName === "") return "0.0"
        
        // Search in walletTokensModel directly - it uses DapInfoWalletModel which syncs faster
        // than DapWalletsManager used by walletModule.getTokenBalance()
        // Roles: tokenName=256 (Qt::UserRole), value=257, valueDatoshi=258, tiker=259
        var result = "0.0"
        for (var i = 0; i < walletTokensModel.rowCount(); i++)
        {
            var ticker = walletTokensModel.data(walletTokensModel.index(i, 0), 259) // tiker role = 259
            if (ticker === tokenName)
            {
                result = walletTokensModel.data(walletTokensModel.index(i, 0), 257) || "0.0" // value role = 257
                break
            }
        }
        return result
    }

    // Function to update balances from model
    function updateBalances()
    {
        // For by-hash mode, use loaded order tokens
        if (root.orderType === 2 && root.loadedOrder !== null)
        {
            root.payBalance = getTokenBalance(root.loadedOrderPayToken)
            root.receiveBalance = getTokenBalance(root.loadedOrderReceiveToken)
        }
        else
        {
            root.payBalance = getTokenBalance(root.payToken)
            root.receiveBalance = getTokenBalance(root.receiveToken)
        }
    }
    
    // Ensure walletTokensModel is set to correct DEX network
    function ensureCorrectNetwork()
    {
        var dexNetwork = srvDexModule.networkFilter || srvDexModule.network || ""
        if (dexNetwork !== "" && walletModule.getCurrentNetworkName() !== dexNetwork)
        {
            // Set global network to match DEX network
            walletModule.setCurrentNetworkName(dexNetwork)
            return true // Network was corrected
        }
        return false // Network is correct
    }

    // Update when wallet changes
    Connections {
        target: walletModule
        function onCurrentWalletChanged()
        {
            root.updateTokenModel()
        }
        function onTokenModelChanged()
        {
            // Auto-update balances when token model changes
            root.updateBalances()
        }
        function onWalletsModelChanged(walletName)
        {
            // Update balances when wallet data changes (regardless of global network)
            if (walletName === walletModule.getCurrentWalletName())
            {
                root.updateBalances()
            }
        }
    }

    // Update when network filter changes in DEX
    Connections {
        target: srvDexModule
        function onNetworkFilterChanged()
        {
            // Clear token pair and form when network changes
            root.payToken = ""
            root.receiveToken = ""
            root.payAmount = ""
            root.receiveAmount = ""
            root.payBalance = "0.0"
            root.receiveBalance = "0.0"
            root.baseToken = ""
            root.quoteToken = ""
            root.isPairComplete = false
            root.clearInputFields()
            root.updateTokenModel()
        }
        function onCurrentPairChanged()
        {
            root.baseToken = srvDexModule.baseToken || ""
            root.quoteToken = srvDexModule.quoteToken || ""
            
            // Initialize tokens only if empty (first load or network change)
            // Don't overwrite if user is selecting tokens manually
            if (!root.isSelectingToken && root.payToken === "" && root.receiveToken === "")
            {
                root.payToken = root.quoteToken
                root.receiveToken = root.baseToken
                root.isSwapped = false
                root.isPairComplete = (root.baseToken !== "" && root.quoteToken !== "")
            }
            root.updateBalances()
        }
        // Transaction success handlers
        function onOrderCreated(result)
        {
            console.log("[CreateOrder] Order created successfully:", JSON.stringify(result))
            root.isLoading = false
            mainWindow.srvDexLimitConfirmPopup.hide()
            var inQueue = result.toQueue === true
            // Use new popup for DEX
            mainWindow.srvDexDonePopup.show({
                scenario: "orderCreated",
                txHash: result.tx_hash || result.hash || result.idQueue || "",
                isQueue: inQueue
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
            // Hide all popups (only one is visible at a time)
            mainWindow.srvDexMarketConfirmPopup.hide()
            mainWindow.srvDexByHashConfirmPopup.hide()
            var inQueue = result.toQueue === true
            // Use new popup for DEX - trade executed
            mainWindow.srvDexDonePopup.show({
                scenario: "tradeExecuted",
                txHash: result.tx_hash || result.hash || result.idQueue || "",
                isQueue: inQueue
            })
            // For by hash mode - keep order data, only clear amounts
            if (root.orderType === 2)
            {
                root.payAmount = ""
                root.receiveAmount = ""
                root.clearInputFields()
            }
            else
            {
                root.clearForm(false) // clear all for market orders
            }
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
            // Hide all popups (only one is visible at a time)
            mainWindow.srvDexMarketConfirmPopup.hide()
            mainWindow.srvDexLimitConfirmPopup.hide()
            mainWindow.srvDexByHashConfirmPopup.hide()
            var opType = root.orderType === 0 ? "market" : (root.orderType === 1 ? "limit" : "byHash")
            mainWindow.srvDexDonePopup.show({
                status: false,
                operationType: opType,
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
            // Check if model switched to wrong network and restore if needed
            if (!root.ensureCorrectNetwork()) {
                root.updateBalances()
            }
        }
        function onRowsInserted()
        {
            // Check if model switched to wrong network and restore if needed
            if (!root.ensureCorrectNetwork()) {
                root.updateBalances()
            }
        }
        function onModelReset()
        {
            // Check if model switched to wrong network and restore if needed
            if (!root.ensureCorrectNetwork()) {
                root.updateBalances()
            }
        }
    }

    // Function to invert rate
    function invertRate(rate)
    {
        if (!rate || rate === "0" || rate === "0.0") return "0.0"
        // Normalize rate: "1" -> "1.0"
        var normalizedRate = String(rate).indexOf(".") === -1 ? rate + ".0" : rate
        return coinCalculator.divide("1.0", normalizedRate)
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

    // Function to calculate max pay amount considering all fees for native token
    // tokenOverride - optional, used for by hash mode where pay token differs
    function getMaxPayAmount(tokenOverride)
    {
        var network = srvDexModule.networkFilter || srvDexModule.network || ""
        var feeInfo = walletModule.getFee(network)
        var feeTicker = feeInfo.fee_ticker || ""
        var checkToken = tokenOverride || root.payToken
        
        // Get service fee info
        var serviceFee = srvDexModule.pairsWorker ? srvDexModule.pairsWorker.feeAmount : "0"
        var serviceFeeType = srvDexModule.pairsWorker ? srvDexModule.pairsWorker.feeType : "native"
        var serviceFeeTicker = srvDexModule.pairsWorker ? srvDexModule.pairsWorker.feeTicker : ""
        
        var maxAmount = root.payBalance
        
        // Check if pay token is native (same as fee ticker)
        if (checkToken === feeTicker && feeTicker !== "")
        {
            var networkFee = feeInfo.network_fee || "0"
            var validatorFee = feeInfo.validator_fee || "0.05"
            
            // Subtract network fee
            maxAmount = coinCalculator.subtract(maxAmount, networkFee)
            // Subtract validator fee
            maxAmount = coinCalculator.subtract(maxAmount, validatorFee)
            
            // Subtract service fee if it's native type and in the same token (not for limit orders)
            if (root.orderType !== 1 && serviceFeeType === "native" && serviceFeeTicker === feeTicker)
            {
                maxAmount = coinCalculator.subtract(maxAmount, serviceFee || "0")
            }
        }
        
        // For input_pct service fee type, we need to account for percentage (not for limit orders)
        // maxAmount * (1 + pct/100) must fit in balance, so maxAmount = balance / (1 + pct/100)
        if (root.orderType !== 1 && serviceFeeType === "input_pct" && checkToken === root.payToken)
        {
            var pct = parseFloat(serviceFee) || 0
            if (pct > 0)
            {
                var divisor = coinCalculator.add("1.0", coinCalculator.divide(String(pct), "100"))
                maxAmount = coinCalculator.divide(maxAmount, divisor)
            }
        }
        
        // Ensure non-negative
        if (coinCalculator.isLess(maxAmount, "0"))
        {
            maxAmount = "0"
        }
        
        console.log("[CreateOrder] MAX: checkToken:", checkToken, "balance:", root.payBalance, 
                    "maxAmount:", maxAmount)
        
        return maxAmount
    }
    
    // Alias for by hash mode
    function getMaxPayAmountForToken(token)
    {
        return getMaxPayAmount(token)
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

    // Signal for limit order recalculation when rate changes
    signal recalculateLimitWithRate(string newRate)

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
                    tokenClickable: true
                    onTokenClicked: root.openPayTokenSelector()
                    onMaxClicked:
                    {
                        var maxPay = root.getMaxPayAmount()
                        text = maxPay
                        input.cursorPosition = 0
                        root.payAmount = maxPay
                        var calcReceive = root.calculate(maxPay, root.getMathRate(root.effectiveRate), false)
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
                    tokenClickable: true
                    onTokenClicked: root.openReceiveTokenSelector()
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

            // Rate info row (8pt from pay/receive, 12pt to fee via main spacing)
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                Layout.topMargin: -4 * pt  // 12 (spacing) - 4 = 8pt total
                spacing: 12 * pt

                Text {
                    text: qsTr("Rate")
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.lightGray
                }

                DapBigText {
                    id: marketRateValue
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16 * pt
                    // Not swapped: 1 BASE = rate QUOTE (original rate)
                    // Swapped: 1 QUOTE = 1/rate BASE (inverted rate)
                    fullText: "1 " + root.receiveToken + " = " + truncateRate(root.isSwapped ? root.invertRate(root.originalRate) : root.originalRate) + " " + root.payToken
                    textFont: mainFont.dapFont.semiBold12
                    textColor: currTheme.white
                    horizontalAlign: Qt.AlignRight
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
                    // Always update placeholder to follow market rate (binding gets broken by DapTextField)
                    limitPriceInput.defaultPlaceholderText = root.effectiveRate
                    if (limitPriceInput.text === "" && !limitPriceInput.activeFocus)
                    {
                        limitPriceInput.placeholderText = root.effectiveRate
                    }
                    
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
                    else
                    {
                        // Pay is focused or nothing - recalculate receive
                        recalculateReceive(root.effectiveRate)
                    }
                }
                function onClearInputFields()
                {
                    limitPayBlock.text = ""
                    limitReceiveBlock.text = ""
                    // Keep price for limit orders - don't clear limitPriceInput
                }
                function onRecalculateLimitWithRate(newRate)
                {
                    root.priceValue = newRate
                    recalculateReceive(newRate)
                }
                // Common recalculate receive based on pay
                function recalculateReceive(rate)
                {
                    var payValue = limitPayBlock.text
                    if (payValue && payValue !== "0" && payValue !== "0.")
                    {
                        var calcReceive = root.calculate(payValue, root.getMathRate(rate), false)
                        limitReceiveBlock.text = calcReceive
                        root.receiveAmount = calcReceive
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
                    tokenClickable: true
                    onTokenClicked: root.openPayTokenSelector()
                    onMaxClicked:
                    {
                        var maxPay = root.getMaxPayAmount()
                        text = maxPay
                        input.cursorPosition = 0
                        root.payAmount = maxPay
                        var rate = limitPriceInput.text || root.effectiveRate
                        var calcReceive = root.calculate(maxPay, root.getMathRate(rate), false)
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
                    tokenClickable: true
                    onTokenClicked: root.openReceiveTokenSelector()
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
                            // Clear custom price to follow market rate again
                            limitPriceInput.text = ""
                            limitPriceInput.focus = false
                            // Explicitly restore placeholder (focus change may not trigger if already unfocused)
                            limitPriceInput.placeholderText = root.effectiveRate
                            root.priceValue = ""
                            root.recalculateLimitWithRate(root.effectiveRate)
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
                            limitReceiveBlock.input.cursorPosition = 0
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 12 * pt
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 12 * pt
                    spacing: 4 * pt

                    Rectangle {
                        id: minusBtn
                        width: 24 * pt
                        height: 20 * pt
                        radius: 4 * pt
                        color: minusArea.containsMouse ? currTheme.thirdBackground : currTheme.primaryDark
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: "−"
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.primaryPurple
                        }

                        MouseArea {
                            id: minusArea
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onClicked:
                            {
                                root.forceActiveFocus()
                                var currentVal = limitPriceInput.text || root.effectiveRate || "0"
                                var step = root.getRateStep(currentVal)
                                var result = coinCalculator.subtract(currentVal, step)
                                if (coinCalculator.isLess(result, "0.0")) result = "0.0"
                                limitPriceInput.text = result
                                limitPriceInput.cursorPosition = 0
                                root.recalculateLimitWithRate(result)
                            }
                        }
                    }

                    Rectangle {
                        id: plusBtn
                        width: 24 * pt
                        height: 20 * pt
                        radius: 4 * pt
                        color: plusArea.containsMouse ? currTheme.thirdBackground : currTheme.primaryDark
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: "+"
                            font: mainFont.dapFont.semiBold12
                            color: currTheme.primaryPurple
                        }

                        MouseArea {
                            id: plusArea
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onClicked:
                            {
                                root.forceActiveFocus()
                                var currentVal = limitPriceInput.text || root.effectiveRate || "0"
                                var step = root.getRateStep(currentVal)
                                var result = coinCalculator.add(currentVal, step)
                                limitPriceInput.text = result
                                limitPriceInput.cursorPosition = 0
                                root.recalculateLimitWithRate(result)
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

            // Disabled state colors from theme
            readonly property color disabledBg: currTheme.mainBackground
            readonly property color disabledText: currTheme.grayDark
            readonly property bool isLoaded: root.loadedOrder !== null
            readonly property bool isAon: root.loadedOrderMinFillPolicy === "aon"
            // For input fields: disabled when not loaded OR when AON without leftover
            // AON with leftover enabled = fields are active (can specify more than order amount)
            readonly property bool isInputDisabled: !isLoaded || (isAon && !root.leftoverEnabled)

            // Handle order data loaded signal
            Connections {
                target: root
                function onOrderDataLoaded()
                {
                    hashInput.text = root.orderHash
                    hashInput.cursorPosition = 0
                    
                    // For AON - auto-fill with full order amount from loaded data
                    if (root.loadedOrderMinFillPolicy === "aon")
                    {
                        byHashPayBlock.text = root.loadedOrderPayAmount
                        root.payAmount = root.loadedOrderPayAmount
                        byHashReceiveBlock.text = root.loadedOrderAmount
                        root.receiveAmount = root.loadedOrderAmount
                    }
                    else
                    {
                        byHashPayBlock.text = ""
                        byHashReceiveBlock.text = ""
                    }
                    root.validateFillPolicy()
                }
                function onClearInputFields()
                {
                    byHashPayBlock.text = ""
                    byHashReceiveBlock.text = ""
                }
                function onLeftoverEnabledChanged()
                {
                    // When leftover is disabled for AON, reset to fixed order amount from loaded data
                    if (!root.leftoverEnabled && root.loadedOrderMinFillPolicy === "aon" && root.loadedOrder)
                    {
                        byHashPayBlock.text = root.loadedOrderPayAmount
                        root.payAmount = root.loadedOrderPayAmount
                        byHashReceiveBlock.text = root.loadedOrderAmount
                        root.receiveAmount = root.loadedOrderAmount
                    }
                    // Always revalidate when leftover changes (enables/disables different limits)
                    root.validateFillPolicy()
                }
            }

            // Hash input (48pt height, no label)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 48 * pt
                color: currTheme.thirdBackground
                radius: 4 * pt

                DapTextField {
                    id: hashInput
                    anchors.fill: parent
                    anchors.leftMargin: 12 * pt
                    anchors.rightMargin: 12 * pt
                    topPadding: 0
                    bottomPadding: 0
                    verticalAlignment: TextInput.AlignVCenter
                    font: mainFont.dapFont.semiBold15
                    backgroundColor: "transparent"
                    defaultPlaceholderText: qsTr("Type or paste order hash")
                    validator: RegularExpressionValidator { regularExpression: /[0-9A-Za-zx]*/ }
                    onTextChanged:
                    {
                        root.orderHash = text
                        if (text === "") root.clearLoadedOrder()
                    }
                    onActiveFocusChanged:
                    {
                        if (!activeFocus && text === "")
                            placeholderText = defaultPlaceholderText
                    }

                    DapContextMenu {}
                }
            }

            // Find button (36pt)
            DapButton {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * pt
                radius: 4 * pt
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                textButton: ""

                onClicked:
                {
                    root.forceActiveFocus()
                    hashInput.cursorPosition = 0
                    if (!root.orderHash || root.orderHash === "")
                    {
                        showInfoNotification(qsTr("Enter order hash"), "no_icon.svg")
                        return
                    }
                    if (root.loadOrderByHash(root.orderHash))
                    {
                        showInfoNotification(qsTr("Order loaded"), "check_icon.svg")
                    }
                    else
                    {
                        // Clear form and reset to disabled state
                        root.clearLoadedOrder()
                        showInfoNotification(qsTr("Order not found"), "no_icon.svg")
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: qsTr("Find order")
                    font: mainFont.dapFont.semiBold14
                    color: currTheme.primaryBlack
                }
            }

            // Amount info row (16pt like Rate) - always visible
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                spacing: 12 * pt

                Text {
                    text: qsTr("Available to buy")
                    font: mainFont.dapFont.semiBold12
                    color: isLoaded ? currTheme.lightGray : disabledText
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: isLoaded ? (root.loadedOrderAmount + " " + root.loadedOrderReceiveToken) : "-"
                    font: mainFont.dapFont.semiBold12
                    color: isLoaded ? currTheme.white : disabledText
                }
            }

            // Fill Policy info row (16pt, value is yellow) - always visible
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                spacing: 12 * pt

                Text {
                    text: qsTr("Fill policy")
                    font: mainFont.dapFont.semiBold12
                    color: isLoaded ? currTheme.lightGray : disabledText
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: {
                        if (!isLoaded) return "-"
                        var policy = root.loadedOrderMinFillPolicy || "any"
                        var pct = root.loadedOrder ? (root.loadedOrder.minFillPct || 0) : 0
                        var token = root.loadedOrderReceiveToken || ""
                        switch (policy) {
                            case "aon": return "AON"
                            case "min": return qsTr("Min") + " " + root.loadedOrderMinFillValue + " " + token
                            case "min_percent": return qsTr("Min") + " " + pct + "%"
                            case "min_from_origin": return qsTr("Min") + " " + pct + "% " + qsTr("from origin")
                            case "any":
                            default: return qsTr("Any")
                        }
                    }
                    font: mainFont.dapFont.semiBold12
                    color: isLoaded ? "#F0DA65" : disabledText
                }
            }

            // Pay/Receive container - always visible
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 76 * pt + 8 * pt + 76 * pt

                // You pay input block
                Rectangle {
                    id: byHashPayBlockBg
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 76 * pt
                    color: isInputDisabled ? disabledBg : currTheme.thirdBackground
                    radius: 4 * pt
                    // Red border on validation error
                    border.width: root.hasValidationError ? 1 * pt : 0
                    border.color: root.hasValidationError ? currTheme.red : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        text: qsTr("You pay")
                        font: mainFont.dapFont.semiBold12
                        color: isInputDisabled ? disabledText : currTheme.lightGray
                    }

                    // Balance + MIN/MAX buttons row
                    Row {
                        id: balanceButtonsRow
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        spacing: 4 * pt
                        
                        // Calculate available width for balance text
                        // Parent width - left margin (12) - "You pay" width (~50) - spacing - right margin (12) - buttons width
                        readonly property bool hasMinButton: isLoaded && (root.loadedOrderMinFillPolicy === "min_percent" || root.loadedOrderMinFillPolicy === "min_from_origin")
                        readonly property bool hasMaxButton: isLoaded && root.loadedOrderMinFillPolicy !== "aon"
                        readonly property int buttonsWidth: (hasMinButton ? 34 : 0) + (hasMaxButton ? 38 : 0)  // 30+4 and 34+4
                        readonly property int maxBalanceWidth: byHashPayBlockBg.width - 60 * pt - 24 * pt - buttonsWidth

                        Text {
                            text: isLoaded ? (qsTr("Balance: ") + root.payBalance) : qsTr("Balance: -")
                            font: mainFont.dapFont.semiBold12
                            color: isInputDisabled ? disabledText : currTheme.lightGray
                            width: Math.min(implicitWidth, balanceButtonsRow.maxBalanceWidth)
                            elide: Text.ElideRight
                        }

                        // MIN button - visible for min_percent and min_from_origin policies
                        Rectangle {
                            width: 30 * pt
                            height: 16 * pt
                            radius: 4 * pt
                            color: isLoaded ? currTheme.primaryDark : disabledText
                            visible: isLoaded && (root.loadedOrderMinFillPolicy === "min_percent" || root.loadedOrderMinFillPolicy === "min_from_origin")

                            Text {
                                anchors.centerIn: parent
                                text: "MIN"
                                font: mainFont.dapFont.semiBold12
                                color: isLoaded ? currTheme.primaryPurple : disabledBg
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: isLoaded
                                cursorShape: Qt.PointingHandCursor
                                onClicked:
                                {
                                    if (!isLoaded) return
                                    var rate = root.loadedOrderRate
                                    var orderSide = root.loadedOrder ? (root.loadedOrder.side || "").toLowerCase() : ""
                                    var isAsk = (orderSide === "ask")
                                    
                                    // min_fill_value from node is absolute amount in sell token (= receive for buyer)
                                    var minReceive = root.loadedOrderMinFillValue || "0"
                                    
                                    var minPay = root.calculate(minReceive, rate, isAsk)
                                    byHashPayBlock.text = minPay
                                    root.payAmount = minPay
                                    byHashPayBlock.cursorPosition = 0
                                    byHashReceiveBlock.text = minReceive
                                    root.receiveAmount = minReceive
                                    byHashReceiveBlock.cursorPosition = 0
                                    root.validateFillPolicy()
                                }
                            }
                        }

                        // MAX button
                        Rectangle {
                            width: 34 * pt
                            height: 16 * pt
                            radius: 4 * pt
                            color: isLoaded ? currTheme.primaryDark : disabledText
                            // Hide MAX for AON - amount is fixed
                            visible: isLoaded && root.loadedOrderMinFillPolicy !== "aon"

                            Text {
                                anchors.centerIn: parent
                                text: "MAX"
                                font: mainFont.dapFont.semiBold12
                                color: isLoaded ? currTheme.primaryPurple : disabledBg
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: isLoaded
                                cursorShape: isLoaded ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked:
                                {
                                    if (!isLoaded) return
                                    var rate = root.loadedOrderRate
                                    var maxReceive = root.loadedOrderAmount
                                    var orderSide = root.loadedOrder ? (root.loadedOrder.side || "").toLowerCase() : ""
                                    var isAsk = (orderSide === "ask")
                                    var maxPay = root.calculate(maxReceive, rate, isAsk)
                                    var maxPayWithFees = root.getMaxPayAmountForToken(root.loadedOrderPayToken)
                                    if (coinCalculator.isLess(maxPayWithFees, maxPay))
                                    {
                                        maxPay = maxPayWithFees
                                        maxReceive = root.calculate(maxPay, rate, !isAsk)
                                    }
                                    byHashPayBlock.text = maxPay
                                    root.payAmount = maxPay
                                    byHashPayBlock.cursorPosition = 0
                                    byHashReceiveBlock.text = maxReceive
                                    root.receiveAmount = maxReceive
                                    byHashReceiveBlock.cursorPosition = 0
                                    root.validateFillPolicy()
                                }
                            }
                        }
                    }

                    // Token badge
                    Rectangle {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        width: 24 * pt
                        height: 24 * pt
                        radius: 12 * pt
                        color: isLoaded ? root.getTokenColor(root.loadedOrderPayToken) : disabledText
                        opacity: isLoaded ? 1.0 : 0.5

                        Text {
                            anchors.centerIn: parent
                            text: isLoaded && root.loadedOrderPayToken ? root.loadedOrderPayToken.charAt(0) : "-"
                            font: mainFont.dapFont.bold12
                            color: currTheme.white
                        }
                    }

                    // Token name
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 40 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 14 * pt
                        text: isLoaded ? root.loadedOrderPayToken : "---"
                        font: mainFont.dapFont.semiBold18
                        color: isInputDisabled ? disabledText : currTheme.white
                    }

                    // Amount input - fill available width
                    DapTextField {
                        id: byHashPayBlock
                        anchors.left: parent.left
                        anchors.leftMargin: 100 * pt  // After token badge and name
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        height: 32 * pt
                        topPadding: 0
                        bottomPadding: 0
                        leftPadding: 0
                        verticalAlignment: TextInput.AlignVCenter
                        horizontalAlignment: Text.AlignRight
                        font: mainFont.dapFont.semiBold18
                        backgroundColor: "transparent"
                        defaultPlaceholderText: "0.00"
                        placeholderTextColor: isInputDisabled ? disabledText : currTheme.lightGray
                        textColor: isInputDisabled ? disabledText : currTheme.white
                        regExpValidator: /^[0-9]{0,38}\.?[0-9]{0,18}$/
                        // Disable for AON - amount is fixed
                        enabled: !isInputDisabled
                        selectByMouse: true
                        onTextChanged: showPlaceholder()
                        onActiveFocusChanged: showPlaceholder()
                        function showPlaceholder() {
                            if (!activeFocus && text === "")
                                placeholderText = defaultPlaceholderText
                        }
                        onTextEdited:
                        {
                            root.payAmount = text
                            if (!text || text === "0" || text === "0.")
                            {
                                byHashReceiveBlock.text = ""
                                byHashReceiveBlock.showPlaceholder()
                                root.receiveAmount = ""
                            }
                            else
                            {
                                var rate = root.loadedOrderRate
                                var orderSide = root.loadedOrder ? (root.loadedOrder.side || "").toLowerCase() : ""
                                var isAsk = (orderSide === "ask")
                                var calcReceive = root.calculate(text, rate, !isAsk)
                                byHashReceiveBlock.text = calcReceive
                                root.receiveAmount = calcReceive
                            }
                            byHashReceiveBlock.cursorPosition = 0
                            root.validateFillPolicy()
                        }
                    }
                }

                // You receive input block
                Rectangle {
                    id: byHashReceiveBlockBg
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 76 * pt
                    color: isInputDisabled ? disabledBg : currTheme.thirdBackground
                    radius: 4 * pt

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        text: qsTr("You receive")
                        font: mainFont.dapFont.semiBold12
                        color: isInputDisabled ? disabledText : currTheme.lightGray
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.top: parent.top
                        anchors.topMargin: 12 * pt
                        text: isLoaded ? (qsTr("Balance: ") + root.receiveBalance) : qsTr("Balance: -")
                        font: mainFont.dapFont.semiBold12
                        color: isInputDisabled ? disabledText : currTheme.lightGray
                    }

                    // Token badge
                    Rectangle {
                        anchors.left: parent.left
                        anchors.leftMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        width: 24 * pt
                        height: 24 * pt
                        radius: 12 * pt
                        color: isLoaded ? root.getTokenColor(root.loadedOrderReceiveToken) : disabledText
                        opacity: isLoaded ? 1.0 : 0.5

                        Text {
                            anchors.centerIn: parent
                            text: isLoaded && root.loadedOrderReceiveToken ? root.loadedOrderReceiveToken.charAt(0) : "-"
                            font: mainFont.dapFont.bold12
                            color: currTheme.white
                        }
                    }

                    // Token name
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 40 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 14 * pt
                        text: isLoaded ? root.loadedOrderReceiveToken : "---"
                        font: mainFont.dapFont.semiBold18
                        color: isInputDisabled ? disabledText : currTheme.white
                    }

                    // Amount input - fill available width
                    DapTextField {
                        id: byHashReceiveBlock
                        anchors.left: parent.left
                        anchors.leftMargin: 100 * pt  // After token badge and name
                        anchors.right: parent.right
                        anchors.rightMargin: 12 * pt
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12 * pt
                        height: 32 * pt
                        topPadding: 0
                        bottomPadding: 0
                        leftPadding: 0
                        verticalAlignment: TextInput.AlignVCenter
                        horizontalAlignment: Text.AlignRight
                        font: mainFont.dapFont.semiBold18
                        backgroundColor: "transparent"
                        defaultPlaceholderText: "0.00"
                        placeholderTextColor: isInputDisabled ? disabledText : currTheme.lightGray
                        textColor: isInputDisabled ? disabledText : currTheme.white
                        regExpValidator: /^[0-9]{0,38}\.?[0-9]{0,18}$/
                        // Disable for AON - amount is fixed
                        enabled: !isInputDisabled
                        selectByMouse: true
                        onTextChanged: showPlaceholder()
                        onActiveFocusChanged: showPlaceholder()
                        function showPlaceholder() {
                            if (!activeFocus && text === "")
                                placeholderText = defaultPlaceholderText
                        }
                        onTextEdited:
                        {
                            root.receiveAmount = text
                            if (!text || text === "0" || text === "0.")
                            {
                                byHashPayBlock.text = ""
                                byHashPayBlock.showPlaceholder()
                                root.payAmount = ""
                            }
                            else
                            {
                                var rate = root.loadedOrderRate
                                var orderSide = root.loadedOrder ? (root.loadedOrder.side || "").toLowerCase() : ""
                                var isAsk = (orderSide === "ask")
                                var calcPay = root.calculate(text, rate, isAsk)
                                byHashPayBlock.text = calcPay
                                root.payAmount = calcPay
                            }
                            byHashPayBlock.cursorPosition = 0
                            root.validateFillPolicy()
                        }
                    }
                }
            }

            // Fill policy error message
            RowLayout {
                id: fillPolicyErrorRow
                Layout.fillWidth: true
                Layout.preferredHeight: root.hasValidationError ? 16 * pt : 0
                visible: root.hasValidationError
                spacing: 0

                Item { Layout.preferredWidth: 12 * pt }
                
                Text {
                    Layout.fillWidth: true
                    text: root.fillPolicyError
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.red
                    elide: Text.ElideRight
                }
                
                Item { Layout.preferredWidth: 12 * pt }
            }

            // Rate info row - always visible
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                spacing: 12 * pt

                Text {
                    text: qsTr("Rate")
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.lightGray
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: isLoaded 
                        ? ("1 " + root.loadedOrderReceiveToken + " = " + truncateRate(
                            root.loadedOrderReceiveToken === root.baseToken 
                                ? root.loadedOrderRate 
                                : root.invertRate(root.loadedOrderRate)
                          ) + " " + root.loadedOrderPayToken)
                        : "-"
                    font: mainFont.dapFont.semiBold12
                    color: isLoaded ? currTheme.white : disabledText
                }
            }
        }
    }

    // ========== MAIN LAYOUT ==========
    ColumnLayout {
        id: mainLayout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 16 * pt
        anchors.leftMargin: 16 * pt
        anchors.rightMargin: 16 * pt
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
                            // Clear loaded order and hash when switching away from By Hash
                            if (root.orderType === 2 && modelData.type !== 2)
                            {
                                root.orderHash = ""
                                root.clearLoadedOrder()
                            }
                            // Clear amounts when switching modes
                            if (root.orderType !== modelData.type)
                            {
                                root.payAmount = ""
                                root.receiveAmount = ""
                                root.clearInputFields()
                            }
                            root.orderType = modelData.type
                            root.updateBalances()
                        }
                    }
                }
            }
        }

        // Content loader
        Loader {
            id: contentLoader
            Layout.fillWidth: true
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

        // Fee widget (expandable)
        // For byHash: always visible but disabled until order loaded
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: feeWidget.implicitHeight
            
            ExpandableFeeWidget {
                id: feeWidget
                anchors.fill: parent
                network: root.currentNetwork
                enabled: root.orderType !== 2 || root.loadedOrder !== null
                onValueChanged: function(value) {
                    root.selectedFee = value
                }
            }
            
            // Disabled overlay for byHash without loaded order
            Rectangle {
                anchors.fill: parent
                radius: 4 * pt
                color: currTheme.mainBackground
                visible: root.orderType === 2 && root.loadedOrder === null
                
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16 * pt
                    anchors.rightMargin: 16 * pt
                    
                    Text {
                        text: qsTr("Fee")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.grayDark
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "-"
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.grayDark
                    }
                    Text {
                        text: "CELL"
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.grayDark
                    }
                    Canvas {
                        width: 12 * pt
                        height: 12 * pt
                        rotation: 180
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.fillStyle = currTheme.grayDark
                            ctx.beginPath()
                            ctx.moveTo(1, 3)
                            ctx.lineTo(6, 8)
                            ctx.lineTo(11, 3)
                            ctx.lineTo(11, 5)
                            ctx.lineTo(6, 10)
                            ctx.lineTo(1, 5)
                            ctx.closePath()
                            ctx.fill()
                        }
                    }
                }
            }
        }

        // Advanced settings widget (expandable)
        // For byHash: always visible but disabled until order loaded
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: advancedSettingsWidget.implicitHeight
            
            ExpandableAdvancedSettings {
                id: advancedSettingsWidget
                anchors.fill: parent
                marketRate: root.effectiveRate
                orderMode: root.orderType === 0 ? "market" : (root.orderType === 1 ? "limit" : "byHash")
                enabled: root.orderType !== 2 || root.loadedOrder !== null
                onSettingsChanged: {
                    root.fillPolicy = advancedSettingsWidget.fillPolicy
                    root.minFillValue = advancedSettingsWidget.minFillValue
                    root.leftoverEnabled = advancedSettingsWidget.leftoverEnabled
                    root.leftoverRate = advancedSettingsWidget.leftoverRate
                }
            }
            
            // Disabled overlay for byHash without loaded order
            Rectangle {
                anchors.fill: parent
                radius: 4 * pt
                color: currTheme.mainBackground
                visible: root.orderType === 2 && root.loadedOrder === null
                
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16 * pt
                    anchors.rightMargin: 16 * pt
                    
                    Text {
                        text: qsTr("Advanced")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.grayDark
                    }
                    Item { Layout.fillWidth: true }
                    Canvas {
                        width: 12 * pt
                        height: 12 * pt
                        rotation: 180
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.fillStyle = currTheme.grayDark
                            ctx.beginPath()
                            ctx.moveTo(1, 3)
                            ctx.lineTo(6, 8)
                            ctx.lineTo(11, 3)
                            ctx.lineTo(11, 5)
                            ctx.lineTo(6, 10)
                            ctx.lineTo(1, 5)
                            ctx.closePath()
                            ctx.fill()
                        }
                    }
                }
            }
        }

        // Total row with expandable fee details
        DexTotalPayValue {
            id: totalPayValue
            Layout.fillWidth: true
            
            // Show data only if: not byHash OR (byHash AND has payAmount)
            readonly property bool showData: (root.orderType !== 2 && root.payAmount && root.payAmount !== "") || 
                                             (root.orderType === 2 && root.loadedOrder !== null && root.payAmount && root.payAmount !== "")
            
            visible: showData
            
            // Amount
            amount: root.payAmount || "0"
            amountToken: root.payToken || ""
            
            // Get fee info from wallet module
            readonly property var feeInfo: root.currentNetwork ? walletModule.getFee(root.currentNetwork) : ({})
            
            // Fee ticker (same for network and validator fees)
            feeToken: feeInfo.fee_ticker || "CELL"
            
            // Total fee (sum of network + validator)
            totalFee: {
                var netFee = feeInfo.network_fee || "0"
                var valFee = root.selectedFee || feeInfo.validator_fee || "0.05"
                return coinCalculator.add(netFee, valFee)
            }
            
            // Individual fees
            networkFee: feeInfo.network_fee || "0"
            networkFeeToken: feeToken
            
            validatorFee: root.selectedFee || feeInfo.validator_fee || "0.05"
            validatorFeeToken: feeToken
            
            // Service fee from pairs worker (not for limit orders - type 1)
            serviceFee: root.orderType !== 1 && srvDexModule.pairsWorker ? srvDexModule.pairsWorker.feeAmount : "0"
            serviceFeeToken: root.orderType !== 1 && srvDexModule.pairsWorker ? srvDexModule.pairsWorker.feeTicker : ""
            serviceFeeType: root.orderType !== 1 && srvDexModule.pairsWorker ? srvDexModule.pairsWorker.feeType : "native"
        }
        
        // Placeholder for empty state
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 24 * pt
            visible: !totalPayValue.showData
            
            Text {
                text: qsTr("Total")
                font: mainFont.dapFont.semiBold15
                color: currTheme.lightGray
            }
            
            Item { Layout.fillWidth: true }
            
            Text {
                text: "-"
                font: mainFont.dapFont.semiBold18
                color: currTheme.lightGray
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
                // Require non-zero amounts for all types; By Hash also needs loaded order and valid fill policy
                enabled: !root.isLoading
                    && root.payAmount !== "" && root.receiveAmount !== ""
                    && parseFloat(root.payAmount) > 0 && parseFloat(root.receiveAmount) > 0
                    && (root.orderType !== 2 || (root.loadedOrder !== null && !root.hasValidationError))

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

                    // Check if token pair is selected
                    if (!root.payToken || root.payToken === "" || !root.receiveToken || root.receiveToken === "")
                    {
                        console.log("[CreateOrder] Error: Token pair not selected")
                        showInfoNotification(qsTr("Select token pair"), "no_icon.png")
                        return
                    }

                    // Check DEX ready status using global properties from dexScreen
                    if (dexScreen.isLocalNodeMode)
                    {
                        if (!dexScreen.isNodeInstalled)
                        {
                            console.log("[CreateOrder] Error: Node is not installed")
                            showInfoNotification(qsTr("Node is not installed"), "no_icon.png")
                            return
                        }
                        if (!dexScreen.isNodeServiceLoaded)
                        {
                            console.log("[CreateOrder] Error: Node services are disabled")
                            showInfoNotification(qsTr("Node services are disabled"), "no_icon.png")
                            return
                        }
                    }
                    if (!dexScreen.isNodeConnected)
                    {
                        console.log("[CreateOrder] Error: Node is not connected")
                        showInfoNotification(qsTr("Node is not connected"), "no_icon.png")
                        return
                    }
                    if (!dexScreen.isNetworkDexReady)
                    {
                        console.log("[CreateOrder] Error: Network not ready for DEX, state:", dexScreen.networkState)
                        if (dexScreen.isNetworkOffline)
                            showInfoNotification(qsTr("Network is offline"), "no_icon.png")
                        else
                            showInfoNotification(qsTr("Network is syncing"), "no_icon.png")
                        return
                    }

                    if (!root.payAmount || root.payAmount === "" || !coinCalculator.isGreater(root.payAmount, "0") || !coinCalculator.isGreater(root.payAmount, "0.0"))
                    {
                        showInfoNotification(qsTr("Enter pay amount"), "no_icon.png")
                        return
                    }
                    
                    if (!root.receiveAmount || root.receiveAmount === "" || !coinCalculator.isGreater(root.receiveAmount, "0") || !coinCalculator.isGreater(root.payAmount, "0.0"))
                    {
                        showInfoNotification(qsTr("Enter receive amount"), "no_icon.png")
                        return
                    }

                    // Check if user has enough balance (considering fees)
                    var currentPayToken = root.orderType === 2 ? root.loadedOrderPayToken : root.payToken
                    var network = srvDexModule.networkFilter || srvDexModule.network || ""
                    var feeInfo = walletModule.getFee(network)
                    var feeTicker = feeInfo.fee_ticker || ""
                    var validatorFee = root.selectedFee || feeInfo.validator_fee || "0.05"
                    var networkFee = feeInfo.network_fee || "0"
                    
                    // Get service fee info
                    var serviceFee = srvDexModule.pairsWorker ? srvDexModule.pairsWorker.feeAmount : "0"
                    var serviceFeeType = srvDexModule.pairsWorker ? srvDexModule.pairsWorker.feeType : "native"
                    var serviceFeeTicker = srvDexModule.pairsWorker ? srvDexModule.pairsWorker.feeTicker : ""
                    
                    // Normalize values for proper comparison (add decimal point if missing)
                    var normalizedPayAmount = root.normalizeNumber(String(root.payAmount))
                    var normalizedPayBalance = root.normalizeNumber(String(root.payBalance))
                    if (normalizedPayAmount.indexOf(".") === -1) normalizedPayAmount += ".0"
                    if (normalizedPayBalance.indexOf(".") === -1) normalizedPayBalance += ".0"
                    
                    
                    // Calculate required amount for pay token
                    var requiredAmount = normalizedPayAmount
                    
                    // Add network/validator fees if pay token is fee token
                    if (currentPayToken === feeTicker && feeTicker !== "")
                    {
                        var totalFee = coinCalculator.add(validatorFee, networkFee)
                        requiredAmount = coinCalculator.add(requiredAmount, totalFee)
                    }
                    
                    // Add service fee if it's in pay token (not for limit orders - type 1)
                    if (root.orderType !== 1)
                    {
                        if (serviceFeeType === "native" && serviceFeeTicker === currentPayToken)
                        {
                            requiredAmount = coinCalculator.add(requiredAmount, serviceFee || "0")
                        }
                        else if (serviceFeeType === "input_pct")
                        {
                            // For percentage type, service fee is calculated from payAmount
                            // serviceFee is percentage (0.05 = 0.05%, 10.0 = 10%)
                            // pctFee = payAmount * serviceFee / 100
                            var sfNormalized = serviceFee || "0"
                            if (sfNormalized.indexOf(".") === -1) sfNormalized += ".0"
                            
                            if (coinCalculator.isGreater(sfNormalized, "0"))
                            {
                                // Multiply first, then divide by 100 using string manipulation
                                var multiplied = coinCalculator.multiply(normalizedPayAmount, sfNormalized)
                                var pctFee = root.stringDivideBy100(multiplied)
                                
                                requiredAmount = coinCalculator.add(requiredAmount, pctFee)
                            }
                        }
                    }
                    
                    // Check pay token balance
                    if (coinCalculator.isGreater(requiredAmount, normalizedPayBalance))
                    {
                        showInfoNotification(qsTr("Insufficient balance"), "no_icon.png")
                        return
                    }

                    // Check fee token balance separately when pay token is different from fee token
                    if (currentPayToken !== feeTicker && feeTicker !== "")
                    {
                        var walletName = walletModule.currentWalletName || ""
                        var feeBalance = walletModule.getTokenBalance(network, feeTicker, walletName)
                        if (!feeBalance || feeBalance === "") feeBalance = "0.0"
                        if (feeBalance.indexOf(".") === -1) feeBalance += ".0"

                        var nf = networkFee
                        var vf = validatorFee
                        if (nf.indexOf(".") === -1) nf += ".0"
                        if (vf.indexOf(".") === -1) vf += ".0"

                        var totalFeeNeeded = coinCalculator.add(nf, vf)
                        
                        // Add service fee if it's in fee token (native type, not for limit orders)
                        if (root.orderType !== 1 && serviceFeeType === "native" && serviceFeeTicker === feeTicker)
                        {
                            totalFeeNeeded = coinCalculator.add(totalFeeNeeded, serviceFee || "0")
                        }

                        if (coinCalculator.isGreater(totalFeeNeeded, feeBalance))
                        {
                            showInfoNotification(
                                qsTr("Insufficient %1 balance to pay commission").arg(feeTicker),
                                "no_icon.png")
                            return
                        }
                    }
                    
                    // Check service fee token balance if it's different from both pay and fee tokens (not for limit orders)
                    if (root.orderType !== 1 && serviceFeeType === "native" && serviceFeeTicker !== "" && 
                        serviceFeeTicker !== currentPayToken && serviceFeeTicker !== feeTicker)
                    {
                        var walletNameSvc = walletModule.currentWalletName || ""
                        var svcFeeBalance = walletModule.getTokenBalance(network, serviceFeeTicker, walletNameSvc)
                        if (!svcFeeBalance || svcFeeBalance === "") svcFeeBalance = "0.0"
                        if (svcFeeBalance.indexOf(".") === -1) svcFeeBalance += ".0"
                        
                        var sf = serviceFee || "0"
                        if (sf.indexOf(".") === -1) sf += ".0"
                        
                        if (coinCalculator.isGreater(sf, svcFeeBalance))
                        {
                            showInfoNotification(
                                qsTr("Insufficient %1 balance to pay service fee").arg(serviceFeeTicker),
                                "no_icon.png")
                            return
                        }
                    }

                    // Prepare data for confirmation popup
                    var opType = ""
                    var cliRate = ""
                    var fee = validatorFee

                    // Use selected fee from widget (or default)
                    fee = root.selectedFee || validatorFee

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
                            if (!root.loadedOrder)
                            {
                                console.log("[CreateOrder] Error: Order not loaded")
                                showInfoNotification(qsTr("Load order first"), "no_icon.png")
                                return
                            }
                            // Validate that receive amount doesn't exceed available amount
                            // Skip this check if leftover is enabled - excess will create counter-order
                            if (!root.leftoverEnabled && root.receiveAmount && root.loadedOrderAmount)
                            {
                                // Normalize values for comparison
                                var userReceive = root.normalizeNumber(String(root.receiveAmount))
                                var available = root.normalizeNumber(String(root.loadedOrderAmount))
                                // Ensure decimal point for comparison
                                if (userReceive.indexOf(".") === -1) userReceive += ".0"
                                if (available.indexOf(".") === -1) available += ".0"
                                
                                if (coinCalculator.isGreater(userReceive, available))
                                {
                                    console.log("[CreateOrder] Error: Amount exceeds available:",
                                                userReceive, ">", available)
                                    showInfoNotification(qsTr("Amount exceeds available in order"), "no_icon.png")
                                    return
                                }
                            }
                            opType = "byHash"
                            cliRate = root.loadedOrderRate
                            break
                    }

                    // Validate minFillValue for limit orders
                    if (root.orderType === 1 && root.minFillValue)
                    {
                        if (root.fillPolicy === "min")
                        {
                            // For token amount: cannot exceed receive amount
                            var minVal = root.normalizeNumber(String(root.minFillValue))
                            var receiveVal = root.normalizeNumber(String(root.receiveAmount))
                            if (minVal.indexOf(".") === -1) minVal += ".0"
                            if (receiveVal.indexOf(".") === -1) receiveVal += ".0"
                            
                            if (coinCalculator.isGreater(minVal, receiveVal))
                            {
                                console.log("[CreateOrder] Error: Min fill value exceeds receive amount:",
                                            minVal, ">", receiveVal)
                                showInfoNotification(qsTr("Min fill value cannot exceed receive amount"), "no_icon.png")
                                return
                            }
                        }
                        else if (root.fillPolicy === "min_percent" || root.fillPolicy === "min_from_origin")
                        {
                            // For percentage: cannot exceed 100
                            var pctVal = parseInt(root.minFillValue, 10)
                            if (isNaN(pctVal) || pctVal < 0 || pctVal > 100)
                            {
                                console.log("[CreateOrder] Error: Invalid percentage value:", root.minFillValue)
                                showInfoNotification(qsTr("Percentage must be between 0 and 100"), "no_icon.png")
                                return
                            }
                        }
                    }

                    // For by hash mode, use loaded order tokens
                    var sellToken = root.orderType === 2 ? root.loadedOrderPayToken : root.payToken
                    var buyToken = root.orderType === 2 ? root.loadedOrderReceiveToken : root.receiveToken

                    // Get fee values from totalPayValue component (already calculated)
                    var networkFee = totalPayValue.networkFee
                    var networkFeeToken = totalPayValue.networkFeeToken
                    var validatorFee = totalPayValue.validatorFee
                    var validatorFeeToken = totalPayValue.validatorFeeToken
                    var serviceFee = totalPayValue.calculatedServiceFee
                    var serviceFeeToken = totalPayValue.effectiveServiceFeeToken

                    // Show confirmation popup based on order type
                    if (root.orderType === 0) {
                        // Market order
                        mainWindow.srvDexMarketConfirmPopup.show({
                            tokenSell: sellToken,
                            tokenBuy: buyToken,
                            amountSell: root.payAmount,
                            amountBuy: root.receiveAmount,
                            rate: root.normalizeValue(root.effectiveRate),
                            networkFee: networkFee,
                            networkFeeToken: networkFeeToken,
                            validatorFee: validatorFee,
                            validatorFeeToken: validatorFeeToken,
                            serviceFee: serviceFee,
                            serviceFeeToken: serviceFeeToken,
                            baseToken: root.baseToken,
                            quoteToken: root.quoteToken,
                            leftoverEnabled: root.leftoverEnabled,
                            leftoverRate: root.leftoverRate ? root.normalizeValue(root.leftoverRate) : ""
                        })
                    } else if (root.orderType === 1) {
                        // Limit order
                        mainWindow.srvDexLimitConfirmPopup.show({
                            tokenSell: sellToken,
                            tokenBuy: buyToken,
                            amountSell: root.payAmount,
                            amountBuy: root.receiveAmount,
                            rate: root.normalizeValue(cliRate),
                            networkFee: networkFee,
                            networkFeeToken: networkFeeToken,
                            validatorFee: validatorFee,
                            validatorFeeToken: validatorFeeToken,
                            serviceFee: serviceFee,
                            serviceFeeToken: serviceFeeToken,
                            baseToken: root.baseToken,
                            quoteToken: root.quoteToken,
                            fillPolicy: root.fillPolicy,
                            minFillValue: root.minFillValue ? root.normalizeValue(root.minFillValue) : ""
                        })
                    } else {
                        // ByHash (2)
                        mainWindow.srvDexByHashConfirmPopup.show({
                            tokenSell: sellToken,
                            tokenBuy: buyToken,
                            amountSell: root.payAmount,
                            amountBuy: root.receiveAmount,
                            rate: root.normalizeValue(cliRate),
                            orderHash: root.orderHash,
                            networkFee: networkFee,
                            networkFeeToken: networkFeeToken,
                            validatorFee: validatorFee,
                            validatorFeeToken: validatorFeeToken,
                            serviceFee: serviceFee,
                            serviceFeeToken: serviceFeeToken,
                            baseToken: root.baseToken,
                            quoteToken: root.quoteToken,
                            leftoverEnabled: root.leftoverEnabled,
                            leftoverRate: root.leftoverRate ? root.normalizeValue(root.leftoverRate) : ""
                        })
                    }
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
                    text: root.orderType === 2 ? qsTr("Buy by hash") : qsTr("Create order")
                }
            }
        }
    }

    // ========== TOKEN SELECTOR POPUP ==========
    TokenSelectorPopup {
        id: tokenSelectorPopup
        pairsWorker: srvDexModule.pairsWorker
        tokensModel: walletTokensModel

        onTokenSelected: function(token, filterWasCleared)
        {
            root.handleTokenSelection(token, filterWasCleared)
        }
    }

    // Track which token field opened the popup: "pay" or "receive"
    property string tokenSelectionTarget: ""

    // Open token selector for pay token
    function openPayTokenSelector()
    {
        tokenSelectionTarget = "pay"
        // Pass the receive token as paired token for filtering
        var pairedToken = root.orderType === 2 ? "" : root.receiveToken
        tokenSelectorPopup.show(pairedToken)
    }

    // Open token selector for receive token
    function openReceiveTokenSelector()
    {
        tokenSelectionTarget = "receive"
        // Pass the pay token as paired token for filtering
        var pairedToken = root.orderType === 2 ? "" : root.payToken
        tokenSelectorPopup.show(pairedToken)
    }

    // Handle token selection from popup
    function handleTokenSelection(token, filterWasCleared)
    {
        console.log("[CreateOrder] Token selected:", token, "target:", tokenSelectionTarget, 
                    "filterCleared:", filterWasCleared)

        // Set flag to prevent onCurrentPairChanged from overwriting our tokens
        root.isSelectingToken = true

        // Clear all DEX data immediately via C++ module
        srvDexModule.clearAllData()

        // Emit signal for local listeners
        root.tokenChanged()

        // Clear form data
        root.payAmount = ""
        root.receiveAmount = ""
        root.clearInputFields()

        if (tokenSelectionTarget === "pay")
        {
            root.payToken = token
            // If filter was cleared, reset the other token
            if (filterWasCleared)
            {
                root.receiveToken = ""
            }
        }
        else if (tokenSelectionTarget === "receive")
        {
            root.receiveToken = token
            // If filter was cleared, reset the other token
            if (filterWasCleared)
            {
                root.payToken = ""
            }
        }

        // Check if we have a complete pair
        var hasPay = root.payToken && root.payToken !== ""
        var hasReceive = root.receiveToken && root.receiveToken !== ""

        if (hasPay && hasReceive)
        {
            // Try multiple sources for network
            var network = srvDexModule.networkFilter || srvDexModule.network || walletModule.getCurrentNetworkName() || ""
            
            // Resume updates and set pair
            srvDexModule.resumeUpdates()
            
            // setCurrentPair will try both directions and trigger onCurrentPairChanged
            // which requests orderbook, orders, trades, spread automatically
            srvDexModule.setCurrentPair(root.receiveToken, root.payToken, network)
            
            // Update swap state based on actual pair direction
            root.isSwapped = (srvDexModule.baseToken === root.payToken)
            root.isPairComplete = true
        }
        else
        {
            // Pause updates until pair is complete
            srvDexModule.pauseUpdates()
            root.isPairComplete = false
            console.log("[CreateOrder] Incomplete pair - updates paused")
        }

        root.updateBalances()
        
        // Reset flag
        root.isSelectingToken = false
    }

}
