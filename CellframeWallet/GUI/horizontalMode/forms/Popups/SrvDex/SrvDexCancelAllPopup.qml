import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"
import "../Transactions"
import "../../Dex/Components"

BasePopupTransaction
{
    id: root

    property var dexModule: null
    property var walletRef: null

    // Order data
    property int ordersCount: 0
    property string pairName: ""
    
    // Fee properties
    property string networkFee: ""
    property string networkFeeToken: ""
    property string validatorFee: ""
    property string validatorFeeToken: ""

    // Loading state
    property bool isLoading: false

    // Track pending cancel requests (ask then bid)
    property int pendingResponses: 0
    property bool hasSuccess: false
    property var lastSuccessResult: null
    property string lastErrorMessage: ""
    property bool bidSent: false
    property string _wallet: ""
    property string _seller: ""

    // Signals
    signal confirmed()
    signal cancelled()

    // Expanded height for DexTotalFee
    readonly property int feeExpandedHeight: 48 * pt

    titleText: qsTr("Cancel All Orders")
    widthFrame: 500 * pt
    heightFrame: 440 * pt + (totalFeeComponent.expanded ? feeExpandedHeight : 0)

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

        ordersCount       = hasValue(savedData.ordersCount)       ? savedData.ordersCount       : 0
        pairName          = hasValue(savedData.pairName)          ? savedData.pairName          : ""
        networkFee        = hasValue(savedData.networkFee)        ? savedData.networkFee        : ""
        networkFeeToken   = hasValue(savedData.networkFeeToken)   ? savedData.networkFeeToken   : ""
        validatorFee      = hasValue(savedData.validatorFee)      ? savedData.validatorFee      : ""
        validatorFeeToken = hasValue(savedData.validatorFeeToken) ? savedData.validatorFeeToken : ""
    }

    onHideSignal:
    {
        resetData();
    }

    function resetData()
    {
        forceActiveFocus();
        bidDelayTimer.stop()
        ordersCount = 0
        pairName = ""
        networkFee = ""
        networkFeeToken = ""
        validatorFee = ""
        validatorFeeToken = ""
        isLoading = false
        pendingResponses = 0
        hasSuccess = false
        lastSuccessResult = null
        lastErrorMessage = ""
        bidSent = false
        _wallet = ""
        _seller = ""
    }

    // Finalize when all pending responses received
    function finalizeCancelAll()
    {
        if (pendingResponses > 0)
            return

        // Guard against re-entrant call after hide/resetData
        if (!root.visible || !root.isLoading)
            return

        root.isLoading = false

        if (root.hasSuccess)
        {
            root.confirmed()
            root.hide()
            var result = root.lastSuccessResult || {}
            var inQueue = result.toQueue === true
            mainWindow.srvDexDonePopup.show({
                status: true,
                operationType: "cancelAll",
                txHash: result.tx_hash || result.hash || result.idQueue || "",
                isQueue: inQueue,
                mainMessage: inQueue ? qsTr("Cancel All\nQueued!") : "",
                secondMessage: inQueue ? qsTr("Queue ID:\n") : ""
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
        else
        {
            root.hide()
            mainWindow.srvDexDonePopup.show({
                status: false,
                operationType: "cancelAll",
                errorMessage: root.lastErrorMessage
            })
        }
    }

    // Delay timer for bid request after ask response
    Timer
    {
        id: bidDelayTimer
        interval: 1000
        repeat: false
        onTriggered:
        {
            srvDexModule.cancelAllBySeller(root._wallet, root._seller,
                root.pairName, root.validatorFee, "bid", 100)
        }
    }

    // Send bid after ask response with delay
    function sendBidIfNeeded()
    {
        if (!root.bidSent)
        {
            root.bidSent = true
            bidDelayTimer.start()
        }
    }

    // Handle responses from srvDexModule
    Connections
    {
        target: srvDexModule
        function onCancelAllCompleted(result)
        {
            if (root.visible && root.isLoading)
            {
                root.hasSuccess = true
                root.lastSuccessResult = result
                root.pendingResponses--
                root.sendBidIfNeeded()
                root.finalizeCancelAll()
            }
        }
        function onTransactionError(operation, errorMessage)
        {
            if (root.visible && root.isLoading && (operation === "cancelAll" || operation === "cancelAllBySeller"))
            {
                root.lastErrorMessage = errorMessage
                root.pendingResponses--
                root.sendBidIfNeeded()
                root.finalizeCancelAll()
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

                // Total fee component
                DexTotalFee
                {
                    id: totalFeeComponent
                    Layout.fillWidth: true
                    networkFee: root.networkFee
                    networkFeeToken: root.networkFeeToken
                    validatorFee: root.validatorFee
                    validatorFeeToken: root.validatorFeeToken
                    serviceFee: ""
                    serviceFeeToken: ""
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
                        var wallet = walletModule.getCurrentWalletName() || ""
                        var network = srvDexModule.network || ""
                        var feeTicker = root.validatorFeeToken || root.networkFeeToken || ""
                        if (!checkFeeBalance(network, feeTicker, root.networkFee, root.validatorFee, wallet))
                        {
                            return
                        }

                        root.isLoading = true
                        root.pendingResponses = 2
                        root.hasSuccess = false
                        root.lastSuccessResult = null
                        root.lastErrorMessage = ""
                        root.bidSent = false
                        var seller = walletModule.getAddressWallet(network, wallet) || ""
                        root._wallet = wallet
                        root._seller = seller
                        // Send ask first; bid will be sent from the response handler
                        srvDexModule.cancelAllBySeller(wallet, seller, root.pairName, root.validatorFee, "ask", 100)
                    }
                }
            }
        }
    }
}

