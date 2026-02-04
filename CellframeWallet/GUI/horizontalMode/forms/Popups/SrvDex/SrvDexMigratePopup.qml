import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import qmlclipboard 1.0
import "qrc:/widgets"
import "../../controls"
import "../Transactions"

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
    property string rate: ""
    property string amountLocked: ""
    property string amountReceive: ""
    property string fee: "0.0"
    property string networkFeeTicker: ""
    property string network: ""

    // Loading state
    property bool isLoading: false

    // Signals
    signal confirmed()
    signal cancelled()

    // Popup size
    widthFrame: 500 * pt
    heightFrame: 432 * pt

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

    onShowSignal:
    {
        resetData();
        if (!savedData) return;

        orderHash = hasValue(savedData.orderHash) ? savedData.orderHash : ""
        pair = hasValue(savedData.pair) ? savedData.pair : ""
        tokenSell = hasValue(savedData.tokenSell) ? savedData.tokenSell : ""
        tokenBuy = hasValue(savedData.tokenBuy) ? savedData.tokenBuy : ""
        rate = hasValue(savedData.rate) ? savedData.rate : ""
        amountLocked = hasValue(savedData.amountLocked) ? savedData.amountLocked : (hasValue(savedData.amount) ? savedData.amount : "")
        amountReceive = hasValue(savedData.amountReceive) ? savedData.amountReceive : ""
        fee = hasValue(savedData.fee) ? savedData.fee : "0.0"
        networkFeeTicker = hasValue(savedData.networkFeeTicker) ? savedData.networkFeeTicker : ""
        network = hasValue(savedData.network) ? savedData.network : ""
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
        rate = ""
        amountLocked = ""
        amountReceive = ""
        fee = "0.0"
        networkFeeTicker = ""
        network = ""
        isLoading = false
    }

    // Handle responses from srvDexModule
    Connections
    {
        target: srvDexModule
        function onMigrateOrderCompleted(result)
        {
            if (root.visible && root.isLoading)
            {
                root.isLoading = false
                root.confirmed()
                root.hide()
                mainWindow.srvDexDonePopup.show({
                    status: true,
                    operationType: "migrate",
                    txHash: result.tx_hash || result.hash || ""
                })
            }
        }
        function onMigrateOrderError(errorMessage)
        {
            if (root.visible && root.isLoading)
            {
                root.isLoading = false
                root.hide()
                mainWindow.srvDexDonePopup.show({
                    status: false,
                    operationType: "migrate",
                    errorMessage: errorMessage
                })
            }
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

            // Network fee row
            RowLayout
            {
                Layout.fillWidth: true
                spacing: 4 * pt

                Text
                {
                    text: qsTr("Network fee")
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }

                Item { Layout.fillWidth: true }

                Text
                {
                    text: root.fee
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.white
                }

                Text
                {
                    text: root.networkFeeTicker
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }
            }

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

            // Total fee row
            RowLayout
            {
                Layout.fillWidth: true
                spacing: 4 * pt

                Text
                {
                    text: qsTr("Total fee")
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }

                Item { Layout.fillWidth: true }

                Text
                {
                    text: root.fee
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.white
                }

                Text
                {
                    text: root.networkFeeTicker
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }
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
                        var wallet = walletRef ? walletRef.currentWalletName : ""
                        srvDexModule.migrateOrder(wallet, root.orderHash, root.rate, root.fee)
                    }
                }
            }
        }
    }
}
