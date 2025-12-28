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

    // Order data
    property string orderHash: ""
    property string orderPrice: ""
    property string orderAmount: ""
    property string orderSide: ""
    property string baseToken: ""
    property string quoteToken: ""
    property string fee: "0.05"

    // Loading state
    property bool isLoading: false

    // Signals
    signal confirmed()
    signal cancelled()

    titleText: qsTr("Cancel Order")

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

        orderHash   = hasValue(savedData.orderHash)   ? savedData.orderHash   : ""
        orderPrice  = hasValue(savedData.orderPrice)  ? savedData.orderPrice  : ""
        orderAmount = hasValue(savedData.orderAmount) ? savedData.orderAmount : ""
        orderSide   = hasValue(savedData.orderSide)   ? savedData.orderSide   : ""
        baseToken   = hasValue(savedData.baseToken)   ? savedData.baseToken   : ""
        quoteToken  = hasValue(savedData.quoteToken)  ? savedData.quoteToken  : ""
        fee         = hasValue(savedData.fee)         ? savedData.fee         : "0.05"
    }

    onHideSignal:
    {
        resetData();
    }

    function resetData()
    {
        forceActiveFocus();
        orderHash = ""
        orderPrice = ""
        orderAmount = ""
        orderSide = ""
        baseToken = ""
        quoteToken = ""
        fee = "0.05"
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

    // Display token based on side
    property string displayToken: orderSide === "ASK" ? baseToken : quoteToken

    // Handle responses from srvDexModule
    Connections
    {
        target: srvDexModule
        function onOrderRemoved(result)
        {
            if (root.visible && root.isLoading)
            {
                root.isLoading = false
                root.confirmed()
                root.hide()
                mainWindow.srvDexDonePopup.show({
                    status: true,
                    operationType: "cancel",
                    txHash: result.tx_hash || result.hash || ""
                })
            }
        }
        function onTransactionError(operation, errorMessage)
        {
            if (root.visible && root.isLoading && operation === "removeOrder")
            {
                root.isLoading = false
                root.hide()
                mainWindow.srvDexDonePopup.show({
                    status: false,
                    operationType: "cancel",
                    errorMessage: errorMessage
                })
            }
        }
    }

    content: ColumnLayout
    {
        width: contentWidth
        spacing: 16 * guiApp.scaleFactor

        // Order info block
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 80 * guiApp.scaleFactor
            color: currTheme.thirdBackground
            radius: 8 * guiApp.scaleFactor

            ColumnLayout
            {
                anchors.fill: parent
                anchors.margins: 12 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor

                RowLayout
                {
                    Layout.fillWidth: true
                    spacing: 8 * guiApp.scaleFactor

                    Text
                    {
                        text: qsTr("Order to cancel")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: root.orderHash.length > 16 
                            ? root.orderHash.substring(0, 8) + "..." + root.orderHash.substring(root.orderHash.length - 6)
                            : root.orderHash
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.gray
                    }
                }

                RowLayout
                {
                    Layout.fillWidth: true
                    spacing: 8 * guiApp.scaleFactor

                    // Token badge
                    Rectangle
                    {
                        width: 24 * guiApp.scaleFactor
                        height: 24 * guiApp.scaleFactor
                        radius: width / 2
                        color: getTokenColor(displayToken)

                        Text
                        {
                            anchors.centerIn: parent
                            text: displayToken.charAt(0)
                            font: mainFont.dapFont.bold12
                            color: currTheme.white
                        }
                    }

                    Text
                    {
                        text: root.orderAmount + " " + displayToken
                        font: mainFont.dapFont.bold14
                        color: currTheme.white
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: (root.orderSide === "ASK" ? qsTr("Sell") : qsTr("Buy"))
                        font: mainFont.dapFont.semiBold14
                        color: root.orderSide === "ASK" ? currTheme.red : currTheme.green
                    }
                }
            }
        }

        // Rate info block
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 56 * guiApp.scaleFactor
            color: currTheme.thirdBackground
            radius: 8 * guiApp.scaleFactor
            visible: root.orderPrice !== ""

            RowLayout
            {
                anchors.fill: parent
                anchors.margins: 12 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor

                Text
                {
                    text: qsTr("Rate per %1").arg(root.baseToken)
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.lightGray
                }

                Item { Layout.fillWidth: true }

                Text
                {
                    text: root.orderPrice + " " + root.quoteToken
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                }
            }
        }

        // Fee info block
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 56 * guiApp.scaleFactor
            color: currTheme.thirdBackground
            radius: 8 * guiApp.scaleFactor

            RowLayout
            {
                anchors.fill: parent
                anchors.margins: 12 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor

                Text
                {
                    text: qsTr("Cancellation fee")
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.lightGray
                }

                Item { Layout.fillWidth: true }

                Text
                {
                    text: root.fee + " " + root.networkFeeTicker
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                }
            }
        }

        // Warning text
        Text
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            text: qsTr("This action cannot be undone. The order will be permanently removed from the order book.")
            font: mainFont.dapFont.semiBold12
            color: currTheme.orange
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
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

            // Cancel button
            DapButton
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * guiApp.scaleFactor
                textButton: qsTr("Back")
                horizontalAligmentText: Text.AlignHCenter
                verticalAligmentText: Text.AlignVCenter
                selected: false
                defaultColorUnselectedNormal: currTheme.thirdBackground
                defaultColorUnselectedHovered: currTheme.rowHover
                colorTextButton: currTheme.white
                fontButton: mainFont.dapFont.semiBold15
                enabled: !root.isLoading
                onClicked:
                {
                    root.cancelled()
                    root.hide()
                }
            }

            // Confirm button
            DapButton
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * guiApp.scaleFactor
                textButton: root.isLoading ? "" : qsTr("Cancel Order")
                horizontalAligmentText: Text.AlignHCenter
                verticalAligmentText: Text.AlignVCenter
                selected: true
                defaultColorNormal0: currTheme.red
                defaultColorNormal1: currTheme.red
                defaultColorHovered0: currTheme.redHover
                defaultColorHovered1: currTheme.redHover
                fontButton: mainFont.dapFont.semiBold15
                enabled: !root.isLoading
                onClicked:
                {
                    root.isLoading = true
                    var wallet = walletModule.currentWalletName || ""
                    srvDexModule.removeOrder(wallet, root.orderHash, root.fee)
                }

                DapLoadIndicator
                {
                    anchors.centerIn: parent
                    visible: root.isLoading
                    running: root.isLoading
                    indicatorSize: 20 * guiApp.scaleFactor
                    colorElement: currTheme.white
                }
            }
        }
    }
}

