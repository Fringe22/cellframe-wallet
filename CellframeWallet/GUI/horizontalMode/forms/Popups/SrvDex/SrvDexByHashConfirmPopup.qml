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

    QMLClipboard {
        id: clipboard
    }

    // Transaction data
    property string tokenSell: ""
    property string tokenBuy: ""
    property string amountSell: ""
    property string amountBuy: ""
    property string rate: ""
    property string orderHash: ""
    property string fee: "0.0"
    property string networkFeeTicker: ""
    property string network: ""
    
    // Pair info
    property string baseToken: ""
    property string quoteToken: ""

    // Leftover settings
    property bool leftoverEnabled: false
    property string leftoverRate: ""

    // Loading state
    property bool isLoading: false

    // Signals
    signal confirmed(var result)
    signal cancelled()

    // Popup size (dynamic based on leftover)
    widthFrame: 500 * pt
    heightFrame: root.leftoverEnabled ? 510 * pt : 460 * pt

    titleText: qsTr("Buy by hash")
    verticalScrollMode: ScrollBar.AlwaysOff

    readonly property int popupMargin: 16 * pt

    function hasValue(v) {
        return v !== undefined && v !== null && v !== "";
    }

    onShowSignal: {
        if (savedData) {
            root.tokenSell = savedData.tokenSell || ""
            root.tokenBuy = savedData.tokenBuy || ""
            root.amountSell = savedData.amountSell || ""
            root.amountBuy = savedData.amountBuy || ""
            root.rate = savedData.rate || ""
            root.orderHash = savedData.orderHash || ""
            root.fee = savedData.fee || "0.0"
            root.networkFeeTicker = savedData.networkFeeTicker || ""
            root.network = savedData.network || ""
            root.baseToken = savedData.baseToken || ""
            root.quoteToken = savedData.quoteToken || ""
            root.leftoverEnabled = savedData.leftoverEnabled || false
            root.leftoverRate = savedData.leftoverRate || ""
        }
        root.isLoading = false
    }

    function resetData() {
        root.tokenSell = ""
        root.tokenBuy = ""
        root.amountSell = ""
        root.amountBuy = ""
        root.rate = ""
        root.orderHash = ""
        root.fee = "0.0"
        root.networkFeeTicker = ""
        root.network = ""
        root.baseToken = ""
        root.quoteToken = ""
        root.leftoverEnabled = false
        root.leftoverRate = ""
        root.isLoading = false
    }

    function formatHash(hash) {
        if (!hash || hash.length < 20) return hash
        return hash.substring(0, 8) + "..." + hash.substring(hash.length - 8)
    }

    content: ColumnLayout {
        width: contentWidth
        spacing: 16 * pt

        // Order Summary block
        Rectangle {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 104 * pt
            color: currTheme.thirdBackground
            radius: 4 * pt

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12 * pt
                spacing: 8 * pt

                // Order Type
                Text {
                    text: qsTr("By Hash")
                    font: mainFont.dapFont.semiBold12
                    color: currTheme.white
                }

                // Pay row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4 * pt

                    Text {
                        text: qsTr("Pay")
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.gray
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: root.amountSell
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.white
                    }

                    Text {
                        text: root.tokenSell
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.gray
                    }
                }

                // Receive row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4 * pt

                    Text {
                        text: qsTr("Receive")
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.lightGreen
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: root.amountBuy
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.lightGreen
                    }

                    Text {
                        text: root.tokenBuy
                        font: mainFont.dapFont.semiBold18
                        color: currTheme.lightGreen
                    }
                }
            }
        }

        // Details section
        ColumnLayout {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            spacing: 8 * pt

            // Rate row
            RowLayout {
                Layout.fillWidth: true
                spacing: 8 * pt

                Text {
                    text: qsTr("Rate")
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.rate
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.white
                }

                Text {
                    text: root.quoteToken + "/" + root.baseToken
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }
            }

            // Fee row
            RowLayout {
                Layout.fillWidth: true
                spacing: 8 * pt

                Text {
                    text: qsTr("Fee")
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.fee
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.white
                }

                Text {
                    text: root.networkFeeTicker
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }
            }

            // Hash row
            RowLayout {
                Layout.fillWidth: true
                spacing: 8 * pt

                Text {
                    text: qsTr("Hash")
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.formatHash(root.orderHash)
                    font: mainFont.dapFont.semiBold15
                    color: hashMouseArea.containsMouse ? Qt.lighter(currTheme.mainButtonColorNormal1, 1.2) : currTheme.mainButtonColorNormal1

                    MouseArea {
                        id: hashMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.orderHash && root.network) {
                                Qt.openUrlExternally("https://scan.cellframe.net/datum-details/" + root.orderHash + "?net=" + root.network)
                            }
                        }
                    }
                }

                // Copy button
                Rectangle {
                    id: copyBtn
                    width: 16 * pt
                    height: 16 * pt
                    color: "transparent"

                    Image {
                        anchors.centerIn: parent
                        width: 16 * pt
                        height: 16 * pt
                        source: copyMouseArea.containsMouse 
                            ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg"
                            : pathResources + pathTheme + "/icons/other/copy_small.svg"
                        fillMode: Image.PreserveAspectFit
                    }

                    MouseArea {
                        id: copyMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            clipboard.setText(root.orderHash)
                            mainWindow.showInfoNotification(qsTr("Hash copied"), "check_icon.png")
                        }
                    }
                }
            }
        }

        // Leftover info block
        Rectangle {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 48 * pt
            color: currTheme.thirdBackground
            radius: 4 * pt
            visible: root.leftoverEnabled

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12 * pt
                spacing: 4 * pt

                Text {
                    text: qsTr("Leftover")
                    font: mainFont.dapFont.semiBold15
                    color: "#B3A3FF"
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.leftoverRate
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.white
                }

                Text {
                    text: root.networkFeeTicker
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }
            }
        }

        // Leftover warning
        Text {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            visible: root.leftoverEnabled
            text: qsTr("If there are no matching orders on the market, a new order will be created at the specified rate")
            font: mainFont.dapFont.regular12
            color: currTheme.gray
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignLeft
        }

        Item { Layout.fillHeight: true }

        // Bottom buttons
        RowLayout {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 36 * pt
            spacing: 10 * pt

            // Cancel button
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * pt
                color: cancelMouseArea.containsMouse ? currTheme.rowHover : currTheme.thirdBackground
                radius: 4 * pt

                Text {
                    anchors.centerIn: parent
                    text: qsTr("Back")
                    font: mainFont.dapFont.semiBold14
                    color: currTheme.white
                }

                MouseArea {
                    id: cancelMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.isLoading
                    onClicked: {
                        root.cancelled()
                        root.hide()
                    }
                }
            }

            // Confirm button
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * pt
                color: confirmMouseArea.containsMouse ? Qt.darker("#B3A3FF", 1.1) : "#B3A3FF"
                radius: 4 * pt

                DapLoadIndicator {
                    anchors.centerIn: parent
                    visible: root.isLoading
                    running: root.isLoading
                    indicatorSize: 20 * pt
                    colorElement: "#1E1E1E"
                }

                Text {
                    anchors.centerIn: parent
                    visible: !root.isLoading
                    text: qsTr("Confirm")
                    font: mainFont.dapFont.semiBold14
                    color: "#1E1E1E"
                }

                MouseArea {
                    id: confirmMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.isLoading
                    onClicked: {
                        root.isLoading = true
                        root.executeTransaction()
                    }
                }
            }
        }
    }

    function executeTransaction() {
        if (!dexModule || !walletRef) {
            console.log("[SrvDexByHashConfirmPopup] Error: modules not set")
            root.isLoading = false
            return
        }

        var walletName = walletRef.currentWalletName
        if (!walletName || walletName === "") {
            console.log("[SrvDexByHashConfirmPopup] Error: No wallet selected")
            root.isLoading = false
            return
        }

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
    }

    function normalizeValue(value) {
        if (!value || value === "") return "0.0"
        var str = String(value)
        if (str.indexOf(".") === -1) return str + ".0"
        return str
    }
}

