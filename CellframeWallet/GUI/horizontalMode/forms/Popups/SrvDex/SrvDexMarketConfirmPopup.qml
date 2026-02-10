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

    // Transaction data
    property string tokenSell: ""
    property string tokenBuy: ""
    property string amountSell: ""
    property string amountBuy: ""
    property string networkFee: "0.0"
    property string networkFeeToken: ""
    property string validatorFee: "0.0"
    property string validatorFeeToken: ""
    property string serviceFee: "0"
    property string serviceFeeToken: ""
    
    // Pair info
    property string baseToken: ""
    property string quoteToken: ""
    property string rate: ""

    // Leftover settings
    property bool leftoverEnabled: false
    property string leftoverRate: ""

    // Loading state
    property bool isLoading: false

    // Signals
    signal confirmed(var result)
    signal cancelled()

    // Popup size (dynamic based on leftover and fee expansion)
    widthFrame: 500 * pt
    readonly property int feeExpandedHeight: 64 * pt
    heightFrame: (root.leftoverEnabled ? 472 * pt : 372 * pt) + (totalFeeComponent.expanded ? feeExpandedHeight : 0)

    titleText: qsTr("Order confirm")
    verticalScrollMode: ScrollBar.AlwaysOff

    function hasValue(v) {
        return v !== undefined && v !== null && v !== "";
    }

    onShowSignal: {
        resetData();
        if (!savedData) return;

        tokenSell = hasValue(savedData.tokenSell) ? savedData.tokenSell : ""
        tokenBuy = hasValue(savedData.tokenBuy) ? savedData.tokenBuy : ""
        amountSell = hasValue(savedData.amountSell) ? savedData.amountSell : ""
        amountBuy = hasValue(savedData.amountBuy) ? savedData.amountBuy : ""
        networkFee = hasValue(savedData.networkFee) ? savedData.networkFee : "0.0"
        networkFeeToken = hasValue(savedData.networkFeeToken) ? savedData.networkFeeToken : ""
        validatorFee = hasValue(savedData.validatorFee) ? savedData.validatorFee : "0.0"
        validatorFeeToken = hasValue(savedData.validatorFeeToken) ? savedData.validatorFeeToken : ""
        serviceFee = hasValue(savedData.serviceFee) ? savedData.serviceFee : "0"
        serviceFeeToken = hasValue(savedData.serviceFeeToken) ? savedData.serviceFeeToken : ""
        baseToken = hasValue(savedData.baseToken) ? savedData.baseToken : ""
        quoteToken = hasValue(savedData.quoteToken) ? savedData.quoteToken : ""
        rate = hasValue(savedData.rate) ? savedData.rate : ""
        leftoverEnabled = savedData.leftoverEnabled === true
        leftoverRate = hasValue(savedData.leftoverRate) ? savedData.leftoverRate : ""
    }

    onHideSignal: {
        resetData();
    }

    function resetData() {
        forceActiveFocus();
        tokenSell = ""
        tokenBuy = ""
        amountSell = ""
        amountBuy = ""
        networkFee = "0.0"
        networkFeeToken = ""
        validatorFee = "0.0"
        validatorFeeToken = ""
        serviceFee = "0"
        serviceFeeToken = ""
        baseToken = ""
        quoteToken = ""
        rate = ""
        leftoverEnabled = false
        leftoverRate = ""
        isLoading = false
    }

    // Order type text
    function getOrderTypeText() {
        var isBuy = root.tokenBuy === root.baseToken
        return qsTr("Market") + " " + (isBuy ? qsTr("Buy") : qsTr("Sell")) + " " + qsTr("Order")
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
                    text: root.getOrderTypeText()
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
                        color: "#B4B2C2"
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
                        color: "#B4B2C2"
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

        // Order Info section
        ColumnLayout {
            Layout.leftMargin: popupMargin
            Layout.rightMargin: popupMargin
            Layout.fillWidth: true
            spacing: 8 * pt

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
                    text: root.quoteToken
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
                serviceFee: root.serviceFee
                serviceFeeToken: root.serviceFeeToken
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
                    text: root.quoteToken
                    font: mainFont.dapFont.semiBold15
                    color: "#B4B2C2"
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
                    text: qsTr("Cancel")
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
            console.log("[SrvDexMarketConfirmPopup] Error: modules not set")
            root.isLoading = false
            return
        }

        var walletName = walletRef.currentWalletName
        if (!walletName || walletName === "") {
            console.log("[SrvDexMarketConfirmPopup] Error: No wallet selected")
            root.isLoading = false
            return
        }

        // Fee balance validation
        var feeNetwork = dexModule ? (dexModule.networkFilter || dexModule.network || "") : ""
        var feeTicker = root.validatorFeeToken || root.networkFeeToken || ""
        if (!checkFeeBalance(feeNetwork, feeTicker, root.networkFee, root.validatorFee, walletName))
        {
            root.isLoading = false
            return
        }

        console.log("[SrvDexMarketConfirmPopup] Executing market order:",
                    "tokenSell:", root.tokenSell,
                    "tokenBuy:", root.tokenBuy,
                    "amountSell:", root.amountSell)

        var side = (root.tokenSell === root.baseToken) ? "ask" : "bid"
        dexModule.purchaseAuto(
            walletName,
            root.tokenSell,
            root.tokenBuy,
            root.normalizeValue(root.amountSell),
            root.normalizeValue(root.validatorFee),
            side,
            root.rate ? root.normalizeValue(root.rate) : "",  // rate (market estimate)
            "sell",
            "",  // minRate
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


