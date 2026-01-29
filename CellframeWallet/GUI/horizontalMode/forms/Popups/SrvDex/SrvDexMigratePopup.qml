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
    property string pair: ""
    property string tokenSell: ""
    property string tokenBuy: ""
    property string rate: ""
    property string amount: ""
    property string fee: "0.05"

    // Loading state
    property bool isLoading: false

    // Signals
    signal confirmed()
    signal cancelled()

    titleText: qsTr("Migrate Order")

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

        orderHash  = hasValue(savedData.orderHash)  ? savedData.orderHash  : ""
        pair       = hasValue(savedData.pair)       ? savedData.pair       : ""
        tokenSell  = hasValue(savedData.tokenSell)  ? savedData.tokenSell  : ""
        tokenBuy   = hasValue(savedData.tokenBuy)   ? savedData.tokenBuy   : ""
        rate       = hasValue(savedData.rate)       ? savedData.rate       : ""
        amount     = hasValue(savedData.amount)     ? savedData.amount     : ""
        fee        = hasValue(savedData.fee)        ? savedData.fee        : "0.05"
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
        amount = ""
        fee = "0.05"
        isLoading = false
    }

    // Network fee from module
    property string networkFeeTicker:
    {
        if (dexModule && dexModule.pairsWorker)
            return dexModule.pairsWorker.feeTicker || ""
        return ""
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
        spacing: 16 * guiApp.scaleFactor

        // Migration info header
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 48 * guiApp.scaleFactor
            color: "#2A2520"
            radius: 8 * guiApp.scaleFactor
            border.width: 1
            border.color: "#F0DA65"

            RowLayout
            {
                anchors.fill: parent
                anchors.margins: 12 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor

                Image
                {
                    source: pathResources + pathTheme + "/icons/other/ic_info.svg"
                    sourceSize: Qt.size(20 * guiApp.scaleFactor, 20 * guiApp.scaleFactor)
                    Layout.preferredWidth: 20 * guiApp.scaleFactor
                    Layout.preferredHeight: 20 * guiApp.scaleFactor
                }

                Text
                {
                    text: qsTr("Migration to new DEX")
                    font: mainFont.dapFont.semiBold14
                    color: "#F0DA65"
                }
            }
        }

        // Order info block
        Rectangle
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 100 * guiApp.scaleFactor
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
                        text: qsTr("Order")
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

                    Text
                    {
                        text: qsTr("Pair")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: root.pair || (root.tokenSell + "/" + root.tokenBuy)
                        font: mainFont.dapFont.bold14
                        color: currTheme.white
                    }
                }

                RowLayout
                {
                    Layout.fillWidth: true
                    spacing: 8 * guiApp.scaleFactor

                    Text
                    {
                        text: qsTr("Amount")
                        font: mainFont.dapFont.semiBold12
                        color: currTheme.lightGray
                    }

                    Item { Layout.fillWidth: true }

                    Text
                    {
                        text: root.amount + " " + root.tokenSell
                        font: mainFont.dapFont.bold14
                        color: currTheme.white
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
            visible: root.rate !== ""

            RowLayout
            {
                anchors.fill: parent
                anchors.margins: 12 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor

                Text
                {
                    text: qsTr("Rate")
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.lightGray
                }

                Item { Layout.fillWidth: true }

                Text
                {
                    text: root.rate + " " + root.tokenBuy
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
                    text: qsTr("Migration fee")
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

        // Info text
        Text
        {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            text: qsTr("Your order will be migrated to the new DEX system. The order parameters will be preserved.")
            font: mainFont.dapFont.semiBold12
            color: currTheme.lightGray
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
                textButton: root.isLoading ? "" : qsTr("Migrate")
                horizontalAligmentText: Text.AlignHCenter
                verticalAligmentText: Text.AlignVCenter
                selected: true
                defaultColorNormal0: "#F0DA65"
                defaultColorNormal1: "#F0DA65"
                defaultColorHovered0: "#D9C45A"
                defaultColorHovered1: "#D9C45A"
                colorTextButton: currTheme.mainBackground
                fontButton: mainFont.dapFont.semiBold15
                enabled: !root.isLoading
                onClicked:
                {
                    root.isLoading = true
                    var wallet = walletModule.currentWalletName || ""
                    srvDexModule.migrateOrder(wallet, root.orderHash, root.rate, root.fee)
                }

                DapLoadIndicator
                {
                    anchors.centerIn: parent
                    visible: root.isLoading
                    running: root.isLoading
                    indicatorSize: 20 * guiApp.scaleFactor
                    colorElement: currTheme.mainBackground
                }
            }
        }
    }
}

