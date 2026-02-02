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
    property int ordersCount: 0
    property string pairName: ""
    property string fee: "0.0"
    property string feeTicker: ""

    // Loading state
    property bool isLoading: false

    // Signals
    signal confirmed()
    signal cancelled()

    titleText: qsTr("Cancel All Orders")
    widthFrame: 500 * pt
    heightFrame: 440 * pt

    verticalScrollMode: ScrollBar.AlwaysOff

    // Total fee calculation
    property string totalFee: (parseFloat(fee) * ordersCount).toFixed(9)

    function hasValue(v)
    {
        return v !== undefined && v !== null && v !== "";
    }

    onShowSignal:
    {
        resetData();

        if (!savedData)
            return;

        ordersCount = hasValue(savedData.ordersCount) ? savedData.ordersCount : 0
        pairName    = hasValue(savedData.pairName)    ? savedData.pairName    : ""
        fee         = hasValue(savedData.fee)         ? savedData.fee         : "0.0"
        feeTicker   = hasValue(savedData.feeTicker)   ? savedData.feeTicker   : ""
    }

    onHideSignal:
    {
        resetData();
    }

    function resetData()
    {
        forceActiveFocus();
        ordersCount = 0
        pairName = ""
        fee = "0.0"
        feeTicker = ""
        isLoading = false
    }

    // Handle responses from srvDexModule
    Connections
    {
        target: srvDexModule
        function onCancelAllCompleted(result)
        {
            if (root.visible && root.isLoading)
            {
                root.isLoading = false
                root.confirmed()
                root.hide()
                mainWindow.srvDexDonePopup.show({
                    status: true,
                    operationType: "cancelAll",
                    txHash: result.tx_hash || result.hash || ""
                })
                // Refresh my orders
                if (srvDexModule)
                {
                    var walletName = walletModule.getCurrentWalletName() || ""
                var network = srvDexModule.network || ""
                var myAddress = walletModule.getAddressWallet(network, walletName) || ""
                srvDexModule.requestMyOrders(myAddress)
                }
            }
        }
        function onTransactionError(operation, errorMessage)
        {
            if (root.visible && root.isLoading && (operation === "cancelAll" || operation === "cancelAllBySeller"))
            {
                root.isLoading = false
                root.hide()
                mainWindow.srvDexDonePopup.show({
                    status: false,
                    operationType: "cancelAll",
                    errorMessage: errorMessage
                })
            }
        }
    }

    content: ColumnLayout
    {
        width: contentWidth
        spacing: 16 * pt

        // Order summary section
        ColumnLayout
        {
            Layout.leftMargin: 16 * pt
            Layout.rightMargin: 16 * pt
            Layout.fillWidth: true
            spacing: 16 * pt

            // Order summary block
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

                    // Label
                    Text
                    {
                        text: qsTr("Orders to Cancel")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    // Info row
                    RowLayout
                    {
                        Layout.fillWidth: true
                        spacing: 0

                        // Pair info
                        RowLayout
                        {
                            spacing: 12 * pt

                            // Count icon
                            Rectangle
                            {
                                width: 24 * pt
                                height: 24 * pt
                                radius: width / 2
                                color: currTheme.red

                                Text
                                {
                                    anchors.centerIn: parent
                                    text: root.ordersCount.toString()
                                    font: mainFont.dapFont.bold12
                                    color: currTheme.white
                                }
                            }

                            // Pair name
                            Text
                            {
                                text: root.pairName
                                font: mainFont.dapFont.semiBold18
                                color: currTheme.white
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Order count text
                        Text
                        {
                            text: qsTr("%1 orders").arg(root.ordersCount)
                            font: mainFont.dapFont.semiBold18
                            color: currTheme.red
                        }
                    }
                }
            }

            // Details section
            ColumnLayout
            {
                Layout.fillWidth: true
                spacing: 8 * pt

                // Orders count row
                RowLayout
                {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt

                    Text
                    {
                        text: qsTr("Number of orders")
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: root.ordersCount.toString()
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.white
                    }
                }

                // Fee per order row
                RowLayout
                {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt

                    Text
                    {
                        text: qsTr("Fee per order")
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    RowLayout
                    {
                        spacing: 4 * pt

                        Text
                        {
                            text: root.fee
                            font: mainFont.dapFont.semiBold15
                            color: currTheme.white
                        }

                        Text
                        {
                            text: root.feeTicker
                            font: mainFont.dapFont.semiBold15
                            color: currTheme.lightGray
                        }
                    }
                }

                // Total fee row
                RowLayout
                {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24 * pt

                    Text
                    {
                        text: qsTr("Total fee")
                        font: mainFont.dapFont.semiBold15
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    RowLayout
                    {
                        spacing: 4 * pt

                        Text
                        {
                            text: root.totalFee
                            font: mainFont.dapFont.semiBold15
                            color: currTheme.white
                        }

                        Text
                        {
                            text: root.feeTicker
                            font: mainFont.dapFont.semiBold15
                            color: currTheme.lightGray
                        }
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
            Layout.topMargin: 4 * pt
            text: qsTr("This action cannot be undone. All orders will be permanently removed from the order book.")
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
            Layout.topMargin: 4 * pt
            Layout.preferredHeight: 1 * pt
            color: currTheme.thirdBackground
        }

        // Buttons row
        RowLayout
        {
            Layout.fillWidth: true
            Layout.leftMargin: 16 * pt
            Layout.rightMargin: 16 * pt
            Layout.topMargin: 15 * pt
            spacing: 10 * pt

            // Back button
            Rectangle
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * pt
                color: backArea.containsMouse ? currTheme.rowHover : currTheme.thirdBackground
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
                    id: backArea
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

            // Cancel All Orders button
            Rectangle
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * pt
                color: cancelAllArea.containsMouse ? currTheme.redHover : currTheme.red
                radius: 4 * pt

                Text
                {
                    anchors.centerIn: parent
                    text: qsTr("Cancel All Orders")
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
                    id: cancelAllArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.isLoading
                    onClicked:
                    {
                        root.isLoading = true
                        var wallet = walletModule.getCurrentWalletName() || ""
                        var network = srvDexModule.network || ""
                        var seller = walletModule.getAddressWallet(network, wallet) || ""
                        srvDexModule.cancelAllBySeller(wallet, seller, root.pairName, root.fee, 100)
                    }
                }
            }
        }
    }
}

