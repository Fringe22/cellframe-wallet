import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import qmlclipboard 1.0
import "qrc:/widgets"
import "../../controls"
import "../Transactions"
import "../../Dex/Components"

BasePopupTransaction
{
    id: root

    property var dexModule: null
    property var walletRef: null

    QMLClipboard
    {
        id: clipboard
    }

    // Transaction data
    property string operationType: ""  // "limit", "market", "byHash"
    property string tokenSell: ""
    property string tokenBuy: ""
    property string amountSell: ""
    property string amountBuy: ""
    property string rate: ""
    property string orderHash: ""
    property string fee: "0.0"
    property string network: ""
    
    // Pair info for coloring
    property string baseToken: ""
    property string quoteToken: ""

    // Loading state
    property bool isLoading: false

    // Signals
    signal confirmed(var result)
    signal cancelled()

    titleText: operationType === "byHash" ? qsTr("Confirm Purchase")
             : operationType === "market" ? qsTr("Confirm Market Order")
             : qsTr("Confirm Limit Order")

    verticalScrollMode: ScrollBar.AlwaysOff

    function hasValue(v)
    {
        return v !== undefined && v !== null && v !== "";
    }

    onShowSignal:
    {
        resetData();

        if (!savedData)
            return;

        operationType = hasValue(savedData.operationType) ? savedData.operationType : ""
        tokenSell     = hasValue(savedData.tokenSell)     ? savedData.tokenSell     : ""
        tokenBuy      = hasValue(savedData.tokenBuy)      ? savedData.tokenBuy      : ""
        amountSell    = hasValue(savedData.amountSell)    ? savedData.amountSell    : ""
        amountBuy     = hasValue(savedData.amountBuy)     ? savedData.amountBuy     : ""
        rate          = hasValue(savedData.rate)          ? savedData.rate          : ""
        orderHash     = hasValue(savedData.orderHash)     ? savedData.orderHash     : ""
        fee           = hasValue(savedData.fee)           ? savedData.fee           : "0.0"
        network       = hasValue(savedData.network)       ? savedData.network       : ""
        networkFee    = hasValue(savedData.networkFee)    ? savedData.networkFee    : "0.0"
        networkFeeTicker = hasValue(savedData.networkFeeTicker) ? savedData.networkFeeTicker : ""
        baseToken     = hasValue(savedData.baseToken)     ? savedData.baseToken     : ""
        quoteToken    = hasValue(savedData.quoteToken)    ? savedData.quoteToken    : ""
        // Advanced order settings
        fillPolicy    = hasValue(savedData.fillPolicy)    ? savedData.fillPolicy    : "any"
        minFillValue  = hasValue(savedData.minFillValue)  ? savedData.minFillValue  : ""
        leftoverEnabled = savedData.leftoverEnabled === true
        leftoverRate  = hasValue(savedData.leftoverRate)  ? savedData.leftoverRate  : ""
    }

    onHideSignal:
    {
        resetData();
    }

    function resetData()
    {
        forceActiveFocus();
        operationType = ""
        tokenSell = ""
        tokenBuy = ""
        amountSell = ""
        amountBuy = ""
        rate = ""
        orderHash = ""
        fee = "0.0"
        network = ""
        networkFee = "0.0"
        networkFeeTicker = ""
        baseToken = ""
        quoteToken = ""
        // Advanced order settings
        fillPolicy = "any"
        minFillValue = ""
        leftoverEnabled = false
        leftoverRate = ""
        isLoading = false
    }

    // Get token color based on token name (quote=green, base=mainBackground)
    function getTokenColor(token)
    {
        if (!token) return currTheme.mainBackground
        if (token === root.quoteToken)
        {
            return currTheme.green
        }
        return currTheme.mainBackground
    }

    // Network fee - passed from caller
    property string networkFee: "0.0"
    property string networkFeeTicker: ""

    // Advanced order settings (for limit orders)
    property string fillPolicy: "any"
    property string minFillValue: ""
    property bool leftoverEnabled: false
    property string leftoverRate: ""

    // Calculate total fees (validator_fee + network_fee)
    property string totalFees: calculateTotalFees()

    function calculateTotalFees()
    {
        var feeVal = (root.fee && root.fee !== "") ? root.fee : "0.0"
        var netFeeVal = (root.networkFee && root.networkFee !== "") ? root.networkFee : "0.0"

        feeVal = feeVal.indexOf(".") === -1 ? feeVal + ".0" : feeVal
        netFeeVal = netFeeVal.indexOf(".") === -1 ? netFeeVal + ".0" : netFeeVal

        if (!coinCalculator.isValid(feeVal)) feeVal = "0.0"
        if (!coinCalculator.isValid(netFeeVal)) netFeeVal = "0.0"

        return coinCalculator.add(feeVal, netFeeVal)
    }

    // Calculate total payment (amountSell + all fees) - only if same token
    property string totalPayment: calculateTotalPayment()

    function calculateTotalPayment()
    {
        var amount = (root.amountSell && root.amountSell !== "") ? root.amountSell : "0.0"
        amount = amount.indexOf(".") === -1 ? amount + ".0" : amount

        if (!coinCalculator.isValid(amount)) return root.amountSell || "0.0"

        // If sell token matches fee token, add fees to amount
        if (root.tokenSell === root.networkFeeTicker)
        {
            return coinCalculator.add(amount, root.totalFees)
        }

        // Otherwise just return amount (fees are in different token)
        return amount
    }

    content: ColumnLayout
    {
        width: contentWidth
        spacing: 16 * guiApp.scaleFactor

        // Token sell block
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 64 * guiApp.scaleFactor
            color: currTheme.thirdBackground
            radius: 8 * guiApp.scaleFactor

            RowLayout
            {
                anchors.fill: parent
                anchors.margins: 12 * guiApp.scaleFactor
                spacing: 12 * guiApp.scaleFactor

                // Token icon
                Rectangle
                {
                    width: 40 * guiApp.scaleFactor
                    height: 40 * guiApp.scaleFactor
                    radius: width / 2
                    color: root.getTokenColor(root.tokenSell)

                    Text
                    {
                        anchors.centerIn: parent
                        text: root.tokenSell.charAt(0)
                        font: mainFont.dapFont.bold14
                        color: currTheme.white
                    }
                }

                ColumnLayout
                {
                    Layout.fillWidth: true
                    spacing: 2 * guiApp.scaleFactor

                    Text
                    {
                        text: qsTr("You pay")
                        font: mainFont.dapFont.medium12
                        color: currTheme.gray
                    }

                    Text
                    {
                        text: root.amountSell + " " + root.tokenSell
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.white
                        elide: Text.ElideMiddle
                        Layout.fillWidth: true
                    }
                }
            }
        }

        // Arrow down
        Image {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 16 * pt
            Layout.preferredHeight: 16 * pt
            sourceSize: Qt.size(16 * pt, 16 * pt)

            source: pathResources + pathTheme + "/icons/other/arrow_down_16.svg"
        }

        // Token buy block
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 64 * guiApp.scaleFactor
            color: currTheme.thirdBackground
            radius: 8 * guiApp.scaleFactor

            RowLayout
            {
                anchors.fill: parent
                anchors.margins: 12 * guiApp.scaleFactor
                spacing: 12 * guiApp.scaleFactor

                // Token icon
                Rectangle
                {
                    width: 40 * guiApp.scaleFactor
                    height: 40 * guiApp.scaleFactor
                    radius: width / 2
                    color: root.getTokenColor(root.tokenBuy)

                    Text
                    {
                        anchors.centerIn: parent
                        text: root.tokenBuy.charAt(0)
                        font: mainFont.dapFont.bold14
                        color: currTheme.white
                    }
                }

                ColumnLayout
                {
                    Layout.fillWidth: true
                    spacing: 2 * guiApp.scaleFactor

                    Text
                    {
                        text: qsTr("You receive")
                        font: mainFont.dapFont.medium12
                        color: currTheme.gray
                    }

                    Text
                    {
                        text: root.amountBuy + " " + root.tokenBuy
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.lime
                        elide: Text.ElideMiddle
                        Layout.fillWidth: true
                    }
                }
            }
        }

        // Rate info (for limit orders)
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 40 * guiApp.scaleFactor
            color: currTheme.thirdBackground
            radius: 8 * guiApp.scaleFactor
            visible: /*root.operationType === "limit" && */root.rate !== ""

            RowLayout
            {
                anchors.fill: parent
                anchors.leftMargin: 12 * guiApp.scaleFactor
                anchors.rightMargin: 12 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor

                Text
                {
                    text: qsTr("Rate:")
                    font: mainFont.dapFont.medium14
                    color: currTheme.gray
                }

                Text
                {
                    text: root.rate + " " + root.tokenSell + "/" + root.tokenBuy
                    font: mainFont.dapFont.semiBold14
                    color: currTheme.white
                    Layout.fillWidth: true
                    elide: Text.ElideMiddle
                }
            }
        }

        // Order hash (for byHash)
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 40 * guiApp.scaleFactor
            color: currTheme.thirdBackground
            radius: 8 * guiApp.scaleFactor
            visible: root.operationType === "byHash" && root.orderHash !== ""

            RowLayout
            {
                anchors.fill: parent
                anchors.leftMargin: 12 * guiApp.scaleFactor
                anchors.rightMargin: 12 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor

                Text
                {
                    text: qsTr("Order:")
                    font: mainFont.dapFont.medium14
                    color: currTheme.gray
                }

                Text
                {
                    text: root.orderHash
                    font: mainFont.dapFont.semiBold12
                    color: confirmHashMouseArea.containsMouse ? Qt.lighter(currTheme.mainButtonColorNormal1, 1.2) : currTheme.mainButtonColorNormal1
                    Layout.fillWidth: true
                    elide: Text.ElideMiddle

                    MouseArea
                    {
                        id: confirmHashMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            if (root.orderHash && root.network)
                            {
                                Qt.openUrlExternally("https://scan.cellframe.net/datum-details/" + root.orderHash + "?net=" + root.network)
                            }
                        }
                    }
                }

                // Copy button
                Rectangle
                {
                    width: 16 * pt
                    height: 16 * pt
                    color: "transparent"

                    Image
                    {
                        anchors.centerIn: parent
                        width: 16 * pt
                        height: 16 * pt
                        source: confirmCopyMouseArea.containsMouse 
                            ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg"
                            : pathResources + pathTheme + "/icons/other/copy_small.svg"
                        fillMode: Image.PreserveAspectFit
                    }

                    MouseArea
                    {
                        id: confirmCopyMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            clipboard.setText(root.orderHash)
                            mainWindow.showInfoNotification(qsTr("Hash copied"), "check_icon.png")
                        }
                    }
                }
            }
        }

        // Fees section
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: feesColumn.implicitHeight + 24 * guiApp.scaleFactor
            color: currTheme.thirdBackground
            radius: 8 * guiApp.scaleFactor

            ColumnLayout
            {
                id: feesColumn
                anchors.fill: parent
                anchors.margins: 12 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor

                // Network fee
                RowLayout
                {
                    Layout.fillWidth: true
                    spacing: 8 * guiApp.scaleFactor

                    Text
                    {
                        text: qsTr("Network fee:")
                        font: mainFont.dapFont.medium14
                        color: currTheme.gray
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: root.networkFee + " " + root.networkFeeTicker
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.white
                    }
                }

                // Transaction fee
                RowLayout
                {
                    Layout.fillWidth: true
                    spacing: 8 * guiApp.scaleFactor

                    Text
                    {
                        text: qsTr("Transaction fee:")
                        font: mainFont.dapFont.medium14
                        color: currTheme.gray
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: root.fee + " " + root.networkFeeTicker
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.white
                    }
                }

                // Separator
                Rectangle
                {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: currTheme.secondaryBackground
                }

                // Total fees
                RowLayout
                {
                    Layout.fillWidth: true
                    spacing: 8 * guiApp.scaleFactor

                    Text
                    {
                        text: qsTr("Total fees:")
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.white
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: root.totalFees + " " + root.networkFeeTicker
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.lime
                    }
                }

                // Total you pay
                RowLayout
                {
                    Layout.fillWidth: true
                    Layout.topMargin: 4 * guiApp.scaleFactor
                    spacing: 8 * guiApp.scaleFactor

                    Text
                    {
                        text: qsTr("Total you pay:")
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.white
                    }

                    Item { Layout.fillWidth: true }

                    // If sell token == fee token, show combined total
                    Text
                    {
                        visible: root.tokenSell === root.networkFeeTicker
                        text: root.totalPayment + " " + root.tokenSell
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.lime
                    }

                    // If different tokens, show amount + fees separately
                    Text
                    {
                        visible: root.tokenSell !== root.networkFeeTicker
                        text: root.amountSell + " " + root.tokenSell + " + " + root.totalFees + " " + root.networkFeeTicker
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.lime
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        // Buttons
        RowLayout
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 40 * guiApp.scaleFactor
            spacing: 12 * guiApp.scaleFactor

            DapButton
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * guiApp.scaleFactor
                textButton: qsTr("Cancel")
                horizontalAligmentText: Text.AlignHCenter
                verticalAligmentText: Text.AlignVCenter
                fontButton: mainFont.dapFont.semiBold15
                colorTextButton: currTheme.white
                selected: false
                defaultColorUnselectedNormal: currTheme.thirdBackground
                defaultColorUnselectedHovered: currTheme.rowHover
                enabled: !root.isLoading

                onClicked:
                {
                    root.cancelled()
                    root.hide()
                }
            }

            DapButton
            {
                id: confirmButton
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * guiApp.scaleFactor
                textButton: ""
                horizontalAligmentText: Text.AlignHCenter
                verticalAligmentText: Text.AlignVCenter
                fontButton: mainFont.dapFont.semiBold15
                colorTextButton: currTheme.primaryBlack
                enabled: !root.isLoading

                onClicked:
                {
                    root.isLoading = true
                    root.executeTransaction()
                }

                DapLoadIndicator
                {
                    anchors.centerIn: parent
                    visible: root.isLoading
                    running: root.isLoading
                    indicatorSize: 20 * guiApp.scaleFactor
                    colorElement: currTheme.primaryBlack
                }

                Text
                {
                    anchors.centerIn: parent
                    visible: !root.isLoading
                    text: qsTr("Confirm")
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.primaryBlack
                }
            }
        }
    }


    // Execute the transaction based on operation type
    function executeTransaction()
    {
        if (!dexModule || !walletRef)
        {
            console.log("[SrvDexConfirmPopup] Error: modules not set")
            root.isLoading = false
            return
        }

        var walletName = walletRef.currentWalletName
        if (!walletName || walletName === "")
        {
            console.log("[SrvDexConfirmPopup] Error: No wallet selected")
            root.isLoading = false
            return
        }

        console.log("[SrvDexConfirmPopup] Executing transaction:",
                    "type:", root.operationType,
                    "tokenSell:", root.tokenSell,
                    "tokenBuy:", root.tokenBuy,
                    "amountSell:", root.amountSell)

        switch (root.operationType)
        {
            case "market":
                dexModule.purchaseAuto(
                    walletName,
                    root.tokenSell,
                    root.tokenBuy,
                    root.normalizeValue(root.amountSell),
                    root.normalizeValue(root.fee),
                    "sell",
                    "",  // minRate
                    root.leftoverEnabled,
                    root.leftoverRate ? root.normalizeValue(root.leftoverRate) : ""
                )
                break

            case "limit":
                // For fillPolicy "min" - normalize value (token amount with decimal)
                // For "min_percent"/"min_from_origin" - pass percentage as-is (integer 0-100)
                var minFillArg = ""
                if (root.minFillValue)
                {
                    minFillArg = root.fillPolicy === "min" 
                        ? root.normalizeValue(root.minFillValue) 
                        : root.minFillValue
                }
                dexModule.createOrder(
                    walletName,
                    root.tokenSell,
                    root.tokenBuy,
                    root.normalizeValue(root.amountSell),
                    root.normalizeValue(root.rate),
                    root.normalizeValue(root.fee),
                    root.fillPolicy,
                    minFillArg
                )
                break

            case "byHash":
                // Pass amountBuy (receive amount) as -value with -unit buy
                // Without -unit buy, node interprets value as sell token (quote), not buy token (base)!
                dexModule.purchaseOrder(
                    walletName,
                    root.orderHash,
                    root.normalizeValue(root.amountBuy),
                    root.normalizeValue(root.fee),
                    "buy",  // unit - MUST specify buy, otherwise node uses sell units!
                    root.leftoverEnabled,
                    root.leftoverRate ? root.normalizeValue(root.leftoverRate) : ""
                )
                break
        }
    }

    // Normalize value - ensure decimal point exists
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
}

