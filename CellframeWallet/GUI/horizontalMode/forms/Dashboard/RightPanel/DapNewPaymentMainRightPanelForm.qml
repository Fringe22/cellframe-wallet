import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import DapCoinCalculator
import "qrc:/widgets"
import "../../../"
import "../../controls"

DapRectangleLitAndShaded {
    id: root
    property alias dapButtonClose: itemButtonClose

    /// @param dapButtonSend Send funds button.
    property alias dapButtonSend: buttonSend
    /// @param dapTextInputAmountPayment Input field for transfer amount.
    property alias dapTextInputAmountPayment: textInputAmountPayment
    /// @param dapComboBoxTokenModel Token combobox model.
    property alias dapComboBoxTokenModel: comboboxToken.model

    property alias dapComboboxNetwork: comboboxNetwork
    property alias dapComboboxChain: comboboxChain

    property alias dapWalletMessagePopup: walletMessagePopup

    property alias dapChainGroup: chainGroup
    property alias dapFeeController: feeController

    property alias dapComboBoxToken: comboboxToken

    property alias dapFrameAmountPayment: frameAmountPayment
    property alias dapFrameInputAmountPayment: frameInputAmountPayment
    property alias dapFrameRecipientWallet: frameRecipientWallet
    property alias dapFrameRecipientWalletAddress: frameRecipientWalletAddress

    property alias dapTextNotEnoughTokensWarning: textNotEnoughTokensWarning
    //@param dapSendedToken Name of token to send
    property string dapSendedToken: comboboxToken.displayText

    /// @param dapTextInputRecipientWalletAddress Recipient wallet address input field.
    property alias dapTextInputRecipientWalletAddress: textInputRecipientWalletAddress

    property alias loadIndicator: loadIndicator

    property alias balance: balance

    property bool showNetFeePopup: false

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    Component.onCompleted: {
        updateWindow();
    }

    DapCoinCalculator {
        id: coinCalculator
    }

    DapFeePopup {
        id: walletMessagePopup
        dapButtonCancel.visible: true
        fee2Layout.visible: false
        height: 258 * guiApp.scaleFactor
    }

    contentData: ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels {
                id: itemButtonClose
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"
            }

            Text {
                id: textHeader
                text: qsTr("New payment")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ScrollView {
            id: scrollView

            Layout.fillHeight: true
            Layout.fillWidth: true

            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: walletTokensModel.count ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded
            clip: true

            contentData: ColumnLayout {
                id: column
                width: root.width
                spacing: 0

                // Sender wallet
                Rectangle {
                    id: frameSenderWallet
                    Layout.fillWidth: true
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Text {
                        id: textFrameSenderWallet
                        color: currTheme.white
                        text: qsTr("From")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                ColumnLayout {
                    id: frameSenderWalletAddress

                    Layout.fillWidth: true
                    spacing: 10 * guiApp.scaleFactor
                    Layout.margins: 10 * guiApp.scaleFactor
                    Layout.leftMargin: 16 * guiApp.scaleFactor

                    Rectangle {
                        id: frameSignatureType
                        height: 42 * guiApp.scaleFactor
                        color: "transparent"
                        Layout.fillWidth: true

                        DapCustomComboBox {
                            id: comboboxNetwork

                            anchors.centerIn: parent
                            anchors.fill: parent
                            anchors.leftMargin: 5 * guiApp.scaleFactor
                            anchors.rightMargin: 5 * guiApp.scaleFactor
                            backgroundColorShow: currTheme.secondaryBackground
                            mainTextRole: "networkName"
                            font: mainFont.dapFont.regular16
                            model: walletModelInfo
                            defaultText: qsTr("Networks")

                            onCurrentDisplayTextChanged: {
                                walletModule.setWalletTokenModel(dapComboboxNetwork.displayText);
                                frameInputAmountPayment.percentIsSelected = false;
                                textInputAmountPayment.text = "";
                                feeController.resetFeeData();
                                updateWindow();
                            }
                        }
                    }

                    RowLayout {
                        id: chainGroup

                        Layout.fillWidth: true
                        Layout.minimumHeight: 40 * guiApp.scaleFactor
                        Layout.maximumHeight: 40 * guiApp.scaleFactor
                        visible: false

                        Text {
                            Layout.fillWidth: true
                            color: currTheme.white
                            text: qsTr("Chain:")
                            font: mainFont.dapFont.regular14
                            horizontalAlignment: Text.AlignLeft
                        }

                        Rectangle {
                            width: 200 * guiApp.scaleFactor
                            height: 40 * guiApp.scaleFactor
                            color: "transparent"

                            DapCustomComboBox {
                                id: comboboxChain

                                anchors.centerIn: parent
                                anchors.fill: parent

                                font: mainFont.dapFont.regular16
                            }
                        }
                    }
                }

                // Amount payment
                Rectangle {
                    id: frameAmountPayment
                    Layout.fillWidth: true
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor

                    RowLayout {
                        anchors.fill: parent
                        spacing: 0

                        Text {
                            Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                            Layout.leftMargin: 16 * guiApp.scaleFactor

                            color: currTheme.white
                            text: qsTr("Amount")
                            font: mainFont.dapFont.medium12
                            horizontalAlignment: Text.AlignLeft
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            Layout.maximumWidth: 150 * guiApp.scaleFactor
                            spacing: 0

                            Text {
                                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                                color: currTheme.gray
                                text: qsTr("Balance: ")
                                font: mainFont.dapFont.medium12
                                horizontalAlignment: Text.AlignLeft
                            }

                            DapBigText {
                                id: balance
                                textElement.horizontalAlignment: Text.AlignRight
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                                Layout.rightMargin: 16 * guiApp.scaleFactor
                                textFont: mainFont.dapFont.medium12
                                textColor: currTheme.white

                                Component.onCompleted: {
                                    fullText = walletTokensModel.get(dapComboBoxToken.displayText).value + " " + dapComboBoxToken.displayText;
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    id: frameInputAmountPayment
                    property bool percentIsSelected: false
                    Layout.fillWidth: true
                    Layout.margins: 10 * guiApp.scaleFactor

                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor

                    spacing: 10 * guiApp.scaleFactor

                    RowLayout {
                        id: frameAmountField
                        Layout.fillWidth: true
                        Layout.margins: 0

                        DapTextField {
                            id: textInputAmountPayment
                            property string realAmount: "0.00"
                            property string abtAmount: "0.00"
                            Layout.fillWidth: true
                            width: 171 * guiApp.scaleFactor
                            Layout.minimumHeight: 40 * guiApp.scaleFactor
                            Layout.maximumHeight: 40 * guiApp.scaleFactor
                            defaultPlaceholderText: "0.0"
                            regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                            inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                            font: mainFont.dapFont.regular16
                            horizontalAlignment: Text.AlignRight
                            borderWidth: 1 * guiApp.scaleFactor
                            borderRadius: 4 * guiApp.scaleFactor
                            selectByMouse: true

                            Keys.onReturnPressed: focus = false
                            Keys.onEnterPressed: focus = false

                            onTextChanged: {
                                if (frameInputAmountPayment.percentIsSelected)
                                    frameInputAmountPayment.percentIsSelected = false;
                                else {
                                    resetPercent();
                                }
                            }

                            DapContextMenu {}
                        }

                        Rectangle {
                            id: frameSenderWalletToken
                            color: "transparent"
                            height: 42 * guiApp.scaleFactor
                            width: 125 * guiApp.scaleFactor
                            Layout.leftMargin: 5 * guiApp.scaleFactor
                            Layout.rightMargin: 0
                            DapCustomComboBox {
                                id: comboboxToken
                                anchors.fill: parent

                                defaultText: qsTr("Tokens")
                                backgroundColorShow: currTheme.secondaryBackground
                                mainTextRole: "tokenName"
                                model: walletTokensModel
                                font: mainFont.dapFont.regular16

                                onCurrentTextChanged: {
                                    frameInputAmountPayment.percentIsSelected = false;
                                    textInputAmountPayment.text = "";
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.rightMargin: 20 * guiApp.scaleFactor

                        DapButton {
                            id: button25
                            Layout.fillWidth: true
                            implicitHeight: 26 * guiApp.scaleFactor
                            textButton: qsTr("25%")
                            horizontalAligmentText: Text.AlignHCenter
                            indentTextRight: 0
                            fontButton: mainFont.dapFont.medium12
                            selected: false
                            onClicked: {
                                if (selected) {
                                    textInputAmountPayment.text = "";
                                    selected = false;
                                    return;
                                }

                                button25.selected = true;
                                button50.selected = false;
                                button75.selected = false;
                                button100.selected = false;

                                var data = {
                                    "network": dapComboboxNetwork.displayText,
                                    "percent": "0.25",
                                    "send_ticker": dapComboBoxToken.displayText,
                                    "wallet_name": walletInfo.name,
                                    "validator_fee": dapFeeController.currentValue
                                };

                                var res = walletModule.calculatePrecentAmount(data);
                                frameInputAmountPayment.percentIsSelected = true;
                                textInputAmountPayment.text = res;
                                textInputAmountPayment.cursorPosition = 0;
                            }
                        }

                        DapButton {
                            id: button50
                            Layout.fillWidth: true
                            implicitHeight: 26 * guiApp.scaleFactor
                            textButton: qsTr("50%")
                            horizontalAligmentText: Text.AlignHCenter
                            indentTextRight: 0
                            fontButton: mainFont.dapFont.medium12
                            selected: false
                            onClicked: {
                                if (selected) {
                                    textInputAmountPayment.text = "";
                                    selected = false;
                                    return;
                                }
                                button25.selected = false;
                                button50.selected = true;
                                button75.selected = false;
                                button100.selected = false;

                                var data = {
                                    "network": dapComboboxNetwork.displayText,
                                    "percent": "0.5",
                                    "send_ticker": dapComboBoxToken.displayText,
                                    "wallet_name": walletInfo.name,
                                    "validator_fee": dapFeeController.currentValue
                                };

                                var res = walletModule.calculatePrecentAmount(data);
                                frameInputAmountPayment.percentIsSelected = true;
                                textInputAmountPayment.text = res;
                                textInputAmountPayment.cursorPosition = 0;
                            }
                        }

                        DapButton {
                            id: button75
                            Layout.fillWidth: true
                            implicitHeight: 26 * guiApp.scaleFactor
                            textButton: qsTr("75%")
                            horizontalAligmentText: Text.AlignHCenter
                            indentTextRight: 0
                            fontButton: mainFont.dapFont.medium12
                            selected: false
                            onClicked: {
                                if (selected) {
                                    textInputAmountPayment.text = "";
                                    selected = false;
                                    return;
                                }
                                button25.selected = false;
                                button50.selected = false;
                                button75.selected = true;
                                button100.selected = false;

                                var data = {
                                    "network": dapComboboxNetwork.displayText,
                                    "percent": "0.75",
                                    "send_ticker": dapComboBoxToken.displayText,
                                    "wallet_name": walletInfo.name,
                                    "validator_fee": dapFeeController.currentValue
                                };

                                var res = walletModule.calculatePrecentAmount(data);
                                frameInputAmountPayment.percentIsSelected = true;
                                textInputAmountPayment.text = res;
                                textInputAmountPayment.cursorPosition = 0;
                            }
                        }

                        DapButton {
                            id: button100
                            Layout.fillWidth: true
                            implicitHeight: 26 * guiApp.scaleFactor
                            textButton: qsTr("100%")
                            horizontalAligmentText: Text.AlignHCenter
                            indentTextRight: 0
                            fontButton: mainFont.dapFont.medium12
                            selected: false
                            onClicked: {
                                if (selected) {
                                    textInputAmountPayment.text = "";
                                    selected = false;
                                    return;
                                }

                                button25.selected = false;
                                button50.selected = false;
                                button75.selected = false;
                                button100.selected = true;

                                var data = {
                                    "network": dapComboboxNetwork.displayText,
                                    "percent": "1.0",
                                    "send_ticker": dapComboBoxToken.displayText,
                                    "wallet_name": walletInfo.name,
                                    "validator_fee": dapFeeController.currentValue
                                };

                                var res = walletModule.calculatePrecentAmount(data);
                                frameInputAmountPayment.percentIsSelected = true;
                                textInputAmountPayment.text = res;
                                textInputAmountPayment.cursorPosition = 0;
                            }
                        }
                    }

                    Text {
                        id: warnMtoken
                        Layout.fillWidth: true
                        height: 32 * guiApp.scaleFactor
                        visible: comboboxToken.currentText[0] === "m"
                        text: qsTr("Warning! To unstake you need to have the exact amount of m-tokens in the wallet you staked")
                        font: mainFont.dapFont.regular12
                        horizontalAlignment: Text.AlignLeft
                        wrapMode: Text.WordWrap
                        color: "#FFCD44"
                    }
                }

                // Recipient wallet
                Rectangle {
                    id: frameRecipientWallet
                    Layout.topMargin: 10 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Text {
                        id: textRecipientWallet
                        color: currTheme.white
                        text: qsTr("To")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                Rectangle {
                    id: frameRecipientWalletAddress
                    Layout.fillWidth: true
                    Layout.leftMargin: 28 * guiApp.scaleFactor
                    Layout.rightMargin: 28 * guiApp.scaleFactor
                    height: 53 * guiApp.scaleFactor
                    color: "transparent"
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignTop

                    DapTextField {
                        id: textInputRecipientWalletAddress
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.fill: parent
                        anchors.topMargin: 20 * guiApp.scaleFactor

                        defaultPlaceholderText: "nTSTphWddAcMUpSNXEOTztqLUifmLuhbZMycDbGNVZCdQEelLewojIrlyQtRvwZtIFYuLEKOMoulwTEyotCdUjdZnzBEqkLnaGpQxp"
                        regExpValidator: /[0-9A-Za-z]+/
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft

                        bottomLineVisible: true
                        bottomLineSpacing: 6 * guiApp.scaleFactor
                        bottomLineLeftRightMargins: 7 * guiApp.scaleFactor

                        selectByMouse: true
                        DapContextMenu {}
                    }
                }

                // Recipient wallet
                Rectangle {
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Text {
                        color: currTheme.white
                        text: qsTr("Validators fee")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                DapFeeComponent {
                    id: feeController
                    property string medianStr: ""

                    Layout.fillWidth: true
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor

                    onValueChange: {
                        if (button25.selected || button50.selected || button75.selected || button100.selected) {
                            var selectedPercent = button25.selected ? "0.25" : button50.selected ? "0.5" : button75.selected ? "0.75" : "1.0";

                            var data = {
                                "network": dapComboboxNetwork.displayText,
                                "percent": selectedPercent,
                                "send_ticker": dapComboBoxToken.displayText,
                                "wallet_name": walletInfo.name,
                                "validator_fee": dapFeeController.currentValue
                            };

                            var res = walletModule.calculatePrecentAmount(data);
                            frameInputAmountPayment.percentIsSelected = true;
                            textInputAmountPayment.text = res;
                            textInputAmountPayment.cursorPosition = 0;

                        }
                        textNotEnoughTokensWarning.text = ""
                    }

                    onCannotSetValue: function(isBigValue)
                    {
                        if(isBigValue)
                            textNotEnoughTokensWarning.text = qsTr("Fee cannot be set above maximum: %1").arg(maximumValue);
                        else
                            textNotEnoughTokensWarning.text = qsTr("Fee cannot be set below minimum: %1").arg(minimalValue);

                        textNotEnoughTokensWarning.visible = true
                    }

                    function getFeeData() {
                        var resFee = walletModule.getFee(dapComboboxNetwork.displayText);
                        if (resFee.validator_fee !== "" && resFee.network_fee !== "" && resFee.fee_ticker !== "" && resFee.min_validator_fee !== "" && resFee.max_validator_fee !== "") {
                            valueName = resFee.fee_ticker;
                            minimalValue = resFee.min_validator_fee;
                            maximumValue = resFee.max_validator_fee;
                            updateMedian(resFee.validator_fee)
                            showNetFeePopup = !(resFee.network_fee === "0.0");
                        }
                    }

                    Connections
                    {
                        target: walletModule
                        function onSigFeeUpdated()
                        {
                            feeController.getFeeData()
                        }
                    }
                }

                Text {
                    id: textNotEnoughTokensWarning

                    Layout.fillWidth: true
                    Layout.maximumWidth: 281 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignTop
                    Layout.topMargin: 14 * guiApp.scaleFactor
                    Layout.bottomMargin: 12 * guiApp.scaleFactor

                    color: currTheme.neon
                    text: qsTr("Not enough available tokens. Enter a lower value.")
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    visible: false
                }

                Item {
                    Layout.fillHeight: true
                }



                // Button "Send"
                DapButton {
                    id: buttonSend

                    implicitHeight: 36 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor

                    Layout.bottomMargin: 40 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14
                    textButton: ""
                    
                    property bool isHovered: false

                    Text {
                        id: sendButtonText
                        anchors.fill: parent
                        anchors.leftMargin: 6 * guiApp.scaleFactor
                        anchors.rightMargin: 6 * guiApp.scaleFactor

                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font: mainFont.dapFont.medium14
                        color: currTheme.white

                        visible: !loadIndicator.running

                        text: textInputAmountPayment.text === "" ? qsTr("Send") + " 0 " + comboboxToken.displayText : qsTr("Send") + " " + textInputAmountPayment.text + " " + comboboxToken.displayText

                        elide: Text.ElideMiddle
                    }

                    DapLoadIndicator {
                        id: loadIndicator

                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                        indicatorSize: 24 * guiApp.scaleFactor

                        countElements: 5
                        elementSize: 6 * guiApp.scaleFactor
                        visible: running
                        
                        colorElement: currTheme.green

                        running: true
                        
                        // Forward mouse events to parent button
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: parent.visible
                            onEntered: buttonSend.isHovered = true
                            onExited: buttonSend.isHovered = false
                        }
                    }

                    DapCustomToolTip{
                        visible: (buttonSend.containsMouse || buttonSend.isHovered) && loadIndicator.running && textInputAmountPayment.text !== ""
                        contentText: qsTr("Sending") + " " + textInputAmountPayment.text + " " + comboboxToken.displayText
                        onVisibleChanged: updatePos()
                    }
                }
            }
        }
    }

    function updateWindow() {
        if (walletModelInfo.count <= dapComboboxNetwork.currentIndex) {
            console.warn("walletModelInfo.count <= dapComboboxNetwork.currentIndex");
        } else {
            console.log("dapComboboxNetwork.onCurrentIndexChanged");

            if (walletTokensModel.count === 0) {
                frameAmountPayment.visible = false;
                frameInputAmountPayment.visible = false;
                frameRecipientWallet.visible = false;
                frameRecipientWalletAddress.visible = false;
                textNotEnoughTokensWarning.visible = false;
                buttonSend.visible = false;
            } else {
                frameAmountPayment.visible = true;
                frameInputAmountPayment.visible = true;
                frameRecipientWallet.visible = true;
                frameRecipientWalletAddress.visible = true;
                textNotEnoughTokensWarning.visible = true;
                buttonSend.visible = true;
            }

            if (comboboxNetwork.displayText !== "") {
                walletModule.updateFee(dapComboboxNetwork.displayText)
                feeController.getFeeData();
            }

            balance.fullText = walletTokensModel.get(dapComboBoxToken.displayText).value + " " + dapComboBoxToken.displayText;
        }
    }

    function resetPercent() {
        button25.selected = false;
        button50.selected = false;
        button75.selected = false;
        button100.selected = false;
    }
}
