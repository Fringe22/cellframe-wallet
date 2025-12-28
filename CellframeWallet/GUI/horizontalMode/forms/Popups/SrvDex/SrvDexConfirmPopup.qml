import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"
import "../Transactions"

BasePopupTransaction
{
    id: root

    property var dexModule: null
    property var walletRef: null

    // Transaction data
    property string operationType: ""  // "limit", "market", "byHash"
    property string tokenSell: ""
    property string tokenBuy: ""
    property string amountSell: ""
    property string amountBuy: ""
    property string rate: ""
    property string orderHash: ""
    property string fee: "0.05"
    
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
        fee           = hasValue(savedData.fee)           ? savedData.fee           : "0.05"
        baseToken     = hasValue(savedData.baseToken)     ? savedData.baseToken     : ""
        quoteToken    = hasValue(savedData.quoteToken)    ? savedData.quoteToken    : ""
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
        fee = "0.05"
        baseToken = ""
        quoteToken = ""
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

    // Network fee from module
    property string networkFee:
    {
        if (dexModule && dexModule.pairsWorker)
            return dexModule.pairsWorker.feeAmount || "0.0"
        return "0.0"
    }

    property string networkFeeTicker:
    {
        if (dexModule && dexModule.pairsWorker)
            return dexModule.pairsWorker.feeTicker || ""
        return ""
    }

    // Calculate total payment (amountSell + fee)
    property string totalPayment: calculateTotal()

    function calculateTotal()
    {
        if (!root.amountSell || root.amountSell === "") return "0.0"
        if (!root.fee || root.fee === "") return root.amountSell

        var amount = root.amountSell.indexOf(".") === -1 ? root.amountSell + ".0" : root.amountSell
        var feeVal = root.fee.indexOf(".") === -1 ? root.fee + ".0" : root.fee

        if (!coinCalculator.isValid(amount) || !coinCalculator.isValid(feeVal)) return root.amountSell

        return coinCalculator.add(amount, feeVal)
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
                    color: currTheme.white
                    Layout.fillWidth: true
                    elide: Text.ElideMiddle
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

                // Total
                RowLayout
                {
                    Layout.fillWidth: true
                    spacing: 8 * guiApp.scaleFactor

                    Text
                    {
                        text: qsTr("Total you pay:")
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.white
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: root.totalPayment + " " + root.tokenSell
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
                    "sell"
                )
                break

            case "limit":
                dexModule.createOrder(
                    walletName,
                    root.tokenSell,
                    root.tokenBuy,
                    root.normalizeValue(root.amountSell),
                    root.normalizeValue(root.rate),
                    root.normalizeValue(root.fee)
                )
                break

            case "byHash":
                dexModule.purchaseOrder(
                    walletName,
                    root.orderHash,
                    root.normalizeValue(root.amountSell),
                    root.normalizeValue(root.fee)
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

