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

    // Order data
    property string orderHash: ""
    property string pair: ""
    property string tokenSell: ""
    property string tokenBuy: ""
    property string baseToken: ""
    property string quoteToken: ""
    property string rate: ""
    property string amountLocked: ""
    property string amountReceive: ""
    property string networkFee: "0.0"
    property string networkFeeToken: ""
    property string validatorFee: "0.0"
    property string validatorFeeToken: ""
    property string network: ""
    property string side: "ask"  // "ask" or "bid"

    // Loading state
    property bool isLoading: false

    // Smart migration state
    property bool pendingFindMatches: false
    property bool pendingCancelForPurchase: false
    property bool hasMatches: false

    // Signals
    signal confirmed()
    signal cancelled()

    // Popup size (dynamic based on fee expansion)
    widthFrame: 500 * pt
    readonly property int feeExpandedHeight: 48 * pt
    heightFrame: 464 * pt + (totalFeeComponent.expanded ? feeExpandedHeight : 0)

    titleText: qsTr("Migration")
    verticalScrollMode: ScrollBar.AlwaysOff

    readonly property int popupMargin: 16 * pt

    function hasValue(v)
    {
        return v !== undefined && v !== null && v !== "";
    }

    function formatHash(hash)
    {
        if (!hash || hash.length < 20) return hash
        return hash.substring(0, 8) + "..." + hash.substring(hash.length - 8)
    }

    // Get wallet address for current wallet
    function getWalletAddress()
    {
        var walletName = walletRef ? walletRef.currentWalletName : ""
        if (!walletName || !network) return ""
        return walletModule.getAddressWallet(network, walletName) || ""
    }

    // Get unit for purchaseAuto
    // Always "sell" because we pass valueSell (amount in tokenSell)
    function getPurchaseUnit()
    {
        return "sell"
    }

    onShowSignal:
    {
        resetData();
        if (!savedData) return;

        orderHash = hasValue(savedData.orderHash) ? savedData.orderHash : ""
        pair = hasValue(savedData.pair) ? savedData.pair : ""
        tokenSell = hasValue(savedData.tokenSell) ? savedData.tokenSell : ""
        tokenBuy = hasValue(savedData.tokenBuy) ? savedData.tokenBuy : ""
        baseToken = hasValue(savedData.baseToken) ? savedData.baseToken : ""
        quoteToken = hasValue(savedData.quoteToken) ? savedData.quoteToken : ""
        rate = hasValue(savedData.rate) ? savedData.rate : ""
        amountLocked = hasValue(savedData.amountLocked) ? savedData.amountLocked : (hasValue(savedData.amount) ? savedData.amount : "")
        amountReceive = hasValue(savedData.amountReceive) ? savedData.amountReceive : ""
        networkFee = hasValue(savedData.networkFee) ? savedData.networkFee : "0.0"
        networkFeeToken = hasValue(savedData.networkFeeToken) ? savedData.networkFeeToken : ""
        validatorFee = hasValue(savedData.validatorFee) ? savedData.validatorFee : "0.0"
        validatorFeeToken = hasValue(savedData.validatorFeeToken) ? savedData.validatorFeeToken : ""
        network = hasValue(savedData.network) ? savedData.network : ""
        side = hasValue(savedData.side) ? savedData.side : "ask"
    }

    onHideSignal:
    {
        resetData();
    }

    function resetData()
    {
        forceActiveFocus();
        orderHash = ""
        pair = ""
        tokenSell = ""
        tokenBuy = ""
        baseToken = ""
        quoteToken = ""
        rate = ""
        amountLocked = ""
        amountReceive = ""
        networkFee = "0.0"
        networkFeeToken = ""
        validatorFee = "0.0"
        validatorFeeToken = ""
        network = ""
        side = "ask"
        isLoading = false
        pendingFindMatches = false
        pendingCancelForPurchase = false
        hasMatches = false
    }

    // Total fee for transaction
    readonly property string totalFee: {
        var nf = networkFee || "0"
        var vf = validatorFee || "0"
        if (nf.indexOf(".") === -1) nf = nf + ".0"
        if (vf.indexOf(".") === -1) vf = vf + ".0"
        return coinCalculator.add(nf, vf)
    }

    // Start smart migration: first check for matches
    function startSmartMigration()
    {
        var wallet = walletRef ? walletRef.currentWalletName : ""
        var walletAddr = getWalletAddress()

        // Fee balance validation
        var feeNetwork = root.network || srvDexModule.network || ""
        var feeTicker = root.validatorFeeToken || root.networkFeeToken || ""
        if (!checkFeeBalance(feeNetwork, feeTicker, root.networkFee, root.validatorFee, wallet))
        {
            root.isLoading = false
            return
        }

        console.log("[SrvDexMigratePopup] Starting smart migration for order:", orderHash,
                    "wallet:", wallet, "address:", walletAddr)

        if (!walletAddr)
        {
            // Fallback to simple migration if no address
            console.log("[SrvDexMigratePopup] No wallet address, using simple migration")
            srvDexModule.migrateOrder(wallet, orderHash, rate, validatorFee,
                                       tokenSell, tokenBuy, side)
            return
        }

        // Step 1: Check for matches
        pendingFindMatches = true
        srvDexModule.findMatches(orderHash, walletAddr)
    }

    // Execute matched migration: cancel old order + purchaseAuto with leftover
    function executeMatchedMigration()
    {
        var wallet = walletRef ? walletRef.currentWalletName : ""

        console.log("[SrvDexMigratePopup] Executing matched migration - canceling old order")

        // Step 2: Cancel old xchange order
        pendingCancelForPurchase = true
        srvDexModule.cancelXchangeOrder(wallet, orderHash, validatorFee,
                                         tokenSell, tokenBuy, rate, side)
    }

    // Execute purchaseAuto after cancel completed
    function executePurchaseAuto()
    {
        var wallet = walletRef ? walletRef.currentWalletName : ""
        var unit = getPurchaseUnit()

        console.log("[SrvDexMigratePopup] Executing purchaseAuto with leftover:",
                    "tokenSell:", tokenSell, "tokenBuy:", tokenBuy,
                    "amount:", amountLocked, "unit:", unit, "rate:", rate)

        // Step 3: Purchase auto with leftover enabled
        srvDexModule.purchaseAuto(wallet, tokenSell, tokenBuy,
                                   amountLocked, validatorFee, side,
                                   rate, unit,
                                   "", true, rate)
    }

    // Handle responses from srvDexModule
    Connections
    {
        target: srvDexModule

        // Handle find_matches response
        function onFindMatchesCompleted(orderHashResult, matches)
        {
            if (!root.visible || !root.pendingFindMatches) return
            if (orderHashResult !== root.orderHash) return

            root.pendingFindMatches = false
            root.hasMatches = matches && matches.length > 0

            console.log("[SrvDexMigratePopup] findMatches completed, hasMatches:", root.hasMatches,
                        "count:", matches ? matches.length : 0)

            if (root.hasMatches)
            {
                // Has matches - execute complex migration
                root.executeMatchedMigration()
            }
            else
            {
                // No matches - simple migration
                var wallet = walletRef ? walletRef.currentWalletName : ""
                srvDexModule.migrateOrder(wallet, root.orderHash, root.rate, root.validatorFee,
                                           root.tokenSell, root.tokenBuy, root.side)
            }
        }

        // Handle cancel order response (for matched migration)
        function onCancelXchangeOrderCompleted(result)
        {
            if (!root.visible || !root.pendingCancelForPurchase) return

            root.pendingCancelForPurchase = false

            console.log("[SrvDexMigratePopup] Cancel completed, starting purchaseAuto")

            // After cancel, execute purchaseAuto
            root.executePurchaseAuto()
        }

        function onCancelXchangeOrderError(errorMessage)
        {
            if (!root.visible || !root.pendingCancelForPurchase) return

            root.pendingCancelForPurchase = false
            root.isLoading = false
            root.hide()

            console.log("[SrvDexMigratePopup] Cancel failed:", errorMessage)

            mainWindow.srvDexDonePopup.show({
                status: false,
                operationType: "migrate",
                errorMessage: errorMessage
            })
        }

        // Handle purchaseAuto response (final step of matched migration)
        function onPurchaseCompleted(result)
        {
            // Only handle if we were doing matched migration
            if (!root.visible || !root.isLoading || !root.hasMatches) return

            root.isLoading = false
            root.confirmed()
            root.hide()

            console.log("[SrvDexMigratePopup] Purchase completed (matched migration)")

            var inQueue = result.toQueue === true
            mainWindow.srvDexDonePopup.show({
                status: true,
                operationType: "migrate",
                txHash: result.tx_hash || result.hash || result.idQueue || "",
                isQueue: inQueue,
                mainMessage: inQueue ? qsTr("Migration\nQueued!") : qsTr("Migration\nCompleted!"),
                secondMessage: inQueue ? qsTr("Queue ID:\n") : ""
            })
        }

        // Handle simple migration response
        function onMigrateOrderCompleted(result)
        {
            if (!root.visible || !root.isLoading) return
            // Skip if we did matched migration (handled by purchaseCompleted)
            if (root.hasMatches) return

            root.isLoading = false
            root.confirmed()
            root.hide()

            var inQueue = result.toQueue === true
            mainWindow.srvDexDonePopup.show({
                status: true,
                operationType: "migrate",
                txHash: result.tx_hash || result.hash || result.idQueue || "",
                isQueue: inQueue,
                mainMessage: inQueue ? qsTr("Migration\nQueued!") : "",
                secondMessage: inQueue ? qsTr("Queue ID:\n") : ""
            })
        }

        function onMigrateOrderError(errorMessage)
        {
            if (!root.visible || !root.isLoading) return
            // Skip if we did matched migration
            if (root.hasMatches) return

            root.isLoading = false
            root.hide()

            mainWindow.srvDexDonePopup.show({
                status: false,
                operationType: "migrate",
                errorMessage: errorMessage
            })
        }

        function onTransactionError(operation, errorMessage)
        {
            // Handle purchaseAuto error during matched migration
            if (!root.visible || !root.isLoading || !root.hasMatches) return
            if (operation !== "purchaseAuto") return

            root.isLoading = false
            root.hide()

            console.log("[SrvDexMigratePopup] PurchaseAuto failed:", errorMessage)

            mainWindow.srvDexDonePopup.show({
                status: false,
                operationType: "migrate",
                errorMessage: errorMessage
            })
        }
    }

    content: ColumnLayout
    {
        width: contentWidth
        spacing: 20 * pt

        // Order Summary block
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 104 * pt
            color: currTheme.thirdBackground
            radius: 4 * pt

            ColumnLayout
            {
                anchors.fill: parent
                anchors.margins: 12 * pt
                spacing: 8 * pt

                // Order Type
                Text
                {
                    text: qsTr("Migration Order")
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.white
                }

                // Receive row (white)
                RowLayout
                {
                    Layout.fillWidth: true
                    spacing: 4 * pt

                    Text
                    {
                        text: qsTr("Receive")
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.gray
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: root.amountReceive
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.white
                    }

                    Text
                    {
                        text: root.tokenBuy
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.gray
                    }
                }

                // New Rate row (warning yellow)
                RowLayout
                {
                    Layout.fillWidth: true
                    spacing: 4 * pt

                    Text
                    {
                        text: qsTr("New Rate")
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.textColorYellow
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: root.rate
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.textColorYellow
                    }

                    Text
                    {
                        text: root.tokenBuy
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.textColorYellow
                    }
                }
            }
        }

        // Details section
        ColumnLayout
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            spacing: 8 * pt

            // Hash row
            RowLayout
            {
                Layout.fillWidth: true
                spacing: 4 * pt

                Text
                {
                    text: qsTr("Hash")
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }

                Item { Layout.fillWidth: true }

                Text
                {
                    id: hashText
                    text: root.formatHash(root.orderHash)
                    font: mainFont.dapFont.semiBold15
                    color: hashMouseArea.containsMouse ? Qt.lighter(currTheme.mainButtonColorNormal1, 1.2) : currTheme.mainButtonColorNormal1

                    MouseArea
                    {
                        id: hashMouseArea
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
                        source: copyMouseArea.containsMouse 
                            ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg"
                            : pathResources + pathTheme + "/icons/other/copy_small.svg"
                        fillMode: Image.PreserveAspectFit
                    }

                    MouseArea
                    {
                        id: copyMouseArea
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

            // Rate row
            RowLayout {
                Layout.fillWidth: true
                spacing: 4 * pt

                Text {
                    text: qsTr("Rate per %1").arg(root.baseToken)
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.lightGray
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.rate || "0"
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.white
                }

                Text {
                    text: root.tokenBuy
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.lightGray
                }
            }

            // Total fee with expandable details
            DexTotalFee {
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

        // Warning message
        Text
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            text: qsTr("If matches exist your order will be instantly executed.\nYour order will be migrated to the new DEX system. The order parameters will be preserved.")
            font: mainFont.dapFont.semiBold12
            color: currTheme.textColorYellow
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }

        Item { Layout.fillHeight: true }

        // Bottom buttons
        RowLayout
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 36 * pt
            spacing: 10 * pt

            // Cancel button
            Rectangle
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * pt
                color: cancelMouseArea.containsMouse ? currTheme.rowHover : currTheme.thirdBackground
                radius: 4 * pt

                Text
                {
                    anchors.centerIn: parent
                    text: qsTr("Cancel")
                    font: mainFont.dapFont.semiBold14
                    color: currTheme.white
                }

                MouseArea
                {
                    id: cancelMouseArea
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

            // Migrate button
            Rectangle
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * pt
                color: confirmMouseArea.containsMouse ? Qt.darker(currTheme.textColorYellow, 1.1) : currTheme.textColorYellow
                radius: 4 * pt

                DapLoadIndicator
                {
                    anchors.centerIn: parent
                    visible: root.isLoading
                    running: root.isLoading
                    indicatorSize: 20 * pt
                    colorElement: currTheme.mainBackground
                }

                Text
                {
                    anchors.centerIn: parent
                    visible: !root.isLoading
                    text: qsTr("Migrate")
                    font: mainFont.dapFont.semiBold14
                    color: currTheme.mainBackground
                }

                MouseArea
                {
                    id: confirmMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.isLoading
                    onClicked:
                    {
                        root.isLoading = true
                        root.startSmartMigration()
                    }
                }
            }
        }
    }
}
