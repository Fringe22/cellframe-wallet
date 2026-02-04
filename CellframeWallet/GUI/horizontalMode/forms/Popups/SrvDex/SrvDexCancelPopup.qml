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
    property string fee: "0.0"
    property string network: ""

    // Loading state
    property bool isLoading: false

    // Signals
    signal confirmed()
    signal cancelled()

    titleText: qsTr("Cancel order")
    widthFrame: 500 * pt
    heightFrame: 440 * pt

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
        fee         = hasValue(savedData.fee)         ? savedData.fee         : "0.0"
        network     = hasValue(savedData.network)     ? savedData.network     : ""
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
        fee = "0.0"
        network = ""
        isLoading = false
    }

    // Network fee ticker (passed via parameters or from module as fallback)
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
        spacing: 16 * pt

        // Order details section
        ColumnLayout
        {
            Layout.leftMargin: 16 * pt
            Layout.rightMargin: 16 * pt
            Layout.fillWidth: true
            spacing: 16 * pt

            // Order container block
            Rectangle
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 74 * pt
                color: currTheme.thirdBackground
                radius: 4 * pt

                ColumnLayout
                {
                    anchors.fill: parent
                    anchors.margins: 12 * pt
                    spacing: 10 * pt

                    // Order label
                    Text
                    {
                        text: qsTr("Order to Cancel")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    // Order info row
                    RowLayout
                    {
                        Layout.fillWidth: true
                        spacing: 0

                        // Token icon + Amount
                        RowLayout
                        {
                            spacing: 12 * pt

                            // Token icon
                            Rectangle
                            {
                                width: 24 * pt
                                height: 24 * pt
                                radius: width / 2
                                color: currTheme.green

                                Text
                                {
                                    anchors.centerIn: parent
                                    text: root.displayToken ? root.displayToken.charAt(0) : ""
                                    font: mainFont.dapFont.bold12
                                    color: currTheme.white
                                }
                            }

                            // Amount + Token
                            RowLayout
                            {
                                spacing: 4 * pt

                                Text
                                {
                                    text: root.orderAmount || "0"
                                    font: mainFont.dapFont.semiBold18
                                    color: currTheme.white
                                }

                                Text
                                {
                                    text: root.displayToken || ""
                                    font: mainFont.dapFont.semiBold18
                                    color: currTheme.lightGray
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Order type (Buy/Sell)
                        Text
                        {
                            text: root.orderSide === "ASK" ? qsTr("Sell") : qsTr("Buy")
                            font: mainFont.dapFont.semiBold18
                            color: currTheme.lightGreen
                        }
                    }
                }
            }

            // Additional details
            ColumnLayout
            {
                Layout.fillWidth: true
                spacing: 8 * pt

                // Hash row
                RowLayout
                {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt

                    Text
                    {
                        text: qsTr("Hash")
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    RowLayout
                    {
                        spacing: 4 * pt

                        Text
                        {
                            property string fullHash: root.orderHash || ""
                            text: fullHash.length > 16 
                                ? fullHash.substring(0, 8) + "..." + fullHash.substring(fullHash.length - 6)
                                : fullHash
                            font: mainFont.dapFont.semiBold15
                            color: hashClickArea.containsMouse ? Qt.lighter(currTheme.mainButtonColorNormal1, 1.2) : currTheme.mainButtonColorNormal1

                            MouseArea
                            {
                                id: hashClickArea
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
                                    clipboard.setText(root.orderHash)
                                    mainWindow.showInfoNotification(qsTr("Hash copied"), "check_icon.png")
                                }
                            }
                        }
                    }
                }

                // Rate row
                RowLayout
                {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt
                    visible: root.orderPrice !== ""

                    Text
                    {
                        text: qsTr("Rate per %1").arg(root.baseToken)
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    RowLayout
                    {
                        spacing: 4 * pt

                        Text
                        {
                            text: root.orderPrice || "0"
                            font: mainFont.dapFont.semiBold15
                            color: currTheme.white
                        }

                        Text
                        {
                            text: root.quoteToken || ""
                            font: mainFont.dapFont.semiBold15
                            color: currTheme.lightGray
                        }
                    }
                }

                // Fee row
                RowLayout
                {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt

                    Text
                    {
                        text: qsTr("Cancellation fee")
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    RowLayout
                    {
                        spacing: 4 * pt

                        Text
                        {
                            text: root.fee || "0"
                            font: mainFont.dapFont.semiBold15
                            color: currTheme.white
                        }

                        Text
                        {
                            text: root.networkFeeTicker || ""
                            font: mainFont.dapFont.semiBold15
                            color: currTheme.lightGray
                        }
                    }
                }

                // Availability row
                RowLayout
                {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt

                    Text
                    {
                        text: qsTr("Availability")
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: "1"
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.white
                    }
                }
            }
        }

        // Warning message
        Text
        {
            Layout.leftMargin: 16 * pt
            Layout.rightMargin: 16 * pt
            Layout.fillWidth: true
            Layout.topMargin: 4 * pt  // 16px spacing + 4px = 20px gap
            text: qsTr("This action cannot be undone. The order will be permanently removed from the order book.")
            font: mainFont.dapFont.semiBold12
            color: currTheme.darkYellow
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            lineHeight: 16 * pt
            lineHeightMode: Text.FixedHeight
        }

        // Separator
        Rectangle
        {
            Layout.fillWidth: true
            Layout.leftMargin: 16 * pt
            Layout.rightMargin: 16 * pt
            Layout.topMargin: 4 * pt  // 16px spacing + 4px = 20px gap
            Layout.preferredHeight: 1 * pt
            color: currTheme.thirdBackground
        }

        // Buttons row
        RowLayout
        {
            Layout.fillWidth: true
            Layout.leftMargin: 16 * pt
            Layout.rightMargin: 16 * pt
            Layout.topMargin: 15 * pt  // padding
            spacing: 10 * pt

            // Close button
            Rectangle
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * pt
                color: closeArea.containsMouse ? currTheme.rowHover : currTheme.thirdBackground
                radius: 4 * pt

                Text
                {
                    anchors.centerIn: parent
                    text: qsTr("Back")
                    font: mainFont.dapFont.semiBold14
                    color: currTheme.white
                }

                MouseArea
                {
                    id: closeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.isLoading
                    onClicked:
                    {
                        root.cancelled()
                        root.hide()
                    }
                }
            }

            // Cancel Order button
            Rectangle
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * pt
                color: cancelArea.containsMouse ? currTheme.redHover : currTheme.red
                radius: 4 * pt

                Text
                {
                    anchors.centerIn: parent
                    text: qsTr("Cancel Order")
                    font: mainFont.dapFont.semiBold14
                    color: currTheme.mainBackground
                    visible: !root.isLoading
                }

                DapLoadIndicator
                {
                    anchors.centerIn: parent
                    visible: root.isLoading
                    running: root.isLoading
                    indicatorSize: 20 * pt
                    colorElement: currTheme.mainBackground
                }

                MouseArea
                {
                    id: cancelArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.isLoading
                    onClicked:
                    {
                        root.isLoading = true
                        var wallet = walletModule.currentWalletName || ""
                        srvDexModule.removeOrder(wallet, root.orderHash, root.fee)
                    }
                }
            }
        }
    }
}
