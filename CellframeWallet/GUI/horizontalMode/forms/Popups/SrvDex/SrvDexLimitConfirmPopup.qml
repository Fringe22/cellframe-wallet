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
    property string tokenSell: ""
    property string tokenBuy: ""
    property string amountSell: ""
    property string amountBuy: ""
    property string rate: ""
    property string fee: "0.0"
    property string networkFeeTicker: ""
    
    // Pair info
    property string baseToken: ""
    property string quoteToken: ""

    // Fill policy
    property string fillPolicy: "any"
    property string minFillValue: ""

    // Loading state
    property bool isLoading: false

    // Signals
    signal confirmed(var result)
    signal cancelled()

    // Popup size
    widthFrame: 500 * pt
    heightFrame: 368 * pt

    titleText: qsTr("Limit order")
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
            root.fee = savedData.fee || "0.0"
            root.networkFeeTicker = savedData.networkFeeTicker || ""
            root.baseToken = savedData.baseToken || ""
            root.quoteToken = savedData.quoteToken || ""
            root.fillPolicy = savedData.fillPolicy || "any"
            root.minFillValue = savedData.minFillValue || ""
        }
        root.isLoading = false
    }

    function resetData() {
        root.tokenSell = ""
        root.tokenBuy = ""
        root.amountSell = ""
        root.amountBuy = ""
        root.rate = ""
        root.fee = "0.0"
        root.networkFeeTicker = ""
        root.baseToken = ""
        root.quoteToken = ""
        root.fillPolicy = "any"
        root.minFillValue = ""
        root.isLoading = false
    }

    function getFillPolicyText() {
        switch (root.fillPolicy) {
            case "aon": return qsTr("All or Nothing")
            case "min": return qsTr("Min Amount: %1").arg(root.minFillValue)
            case "min_percent": return qsTr("Min Percent: %1%").arg(root.minFillValue)
            case "min_from_origin": return qsTr("Min from Origin: %1%").arg(root.minFillValue)
            default: return qsTr("Any")
        }
    }

    content: ColumnLayout {
        width: contentWidth
        spacing: 16 * pt

        // Order Summary block
        Rectangle {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            Layout.preferredHeight: 108 * pt
            color: currTheme.thirdBackground
            radius: 4 * pt

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12 * pt
                spacing: 10 * pt

                // Order Type
                Text {
                    text: qsTr("Limit Order")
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

            // Fill Policy row (if not "any")
            RowLayout {
                Layout.fillWidth: true
                spacing: 8 * pt
                visible: root.fillPolicy !== "any"

                Text {
                    text: qsTr("Fill Policy")
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.gray
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.getFillPolicyText()
                    font: mainFont.dapFont.semiBold15
                    color: currTheme.white
                }
            }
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
            console.log("[SrvDexLimitConfirmPopup] Error: modules not set")
            root.isLoading = false
            return
        }

        var walletName = walletRef.currentWalletName
        if (!walletName || walletName === "") {
            console.log("[SrvDexLimitConfirmPopup] Error: No wallet selected")
            root.isLoading = false
            return
        }

        console.log("[SrvDexLimitConfirmPopup] Creating limit order:",
                    "tokenSell:", root.tokenSell,
                    "tokenBuy:", root.tokenBuy,
                    "amountSell:", root.amountSell,
                    "rate:", root.rate)

        dexModule.createOrder(
            walletName,
            root.tokenSell,
            root.tokenBuy,
            root.normalizeValue(root.amountSell),
            root.normalizeValue(root.rate),
            root.normalizeValue(root.fee),
            root.fillPolicy,
            root.minFillValue ? root.normalizeValue(root.minFillValue) : ""
        )
    }

    function normalizeValue(value) {
        if (!value || value === "") return "0.0"
        var str = String(value)
        if (str.indexOf(".") === -1) return str + ".0"
        return str
    }
}

