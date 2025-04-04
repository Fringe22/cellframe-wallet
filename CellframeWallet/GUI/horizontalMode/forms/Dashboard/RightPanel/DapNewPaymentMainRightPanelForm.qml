import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "qrc:/widgets"
import "../../../"
import "../../controls"

DapRectangleLitAndShaded
{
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

    Component.onCompleted:
    {
        updateWindow()
    }

    DapFeePopup
    {
        id: walletMessagePopup
        dapButtonCancel.visible: true
        fee2Layout.visible: false
        height: guiApp.scale(258)
    }

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            Layout.fillWidth: true
            height: guiApp.scale(42)

            HeaderButtonForRightPanels{
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: guiApp.scale(16)

                id: itemButtonClose
                height: guiApp.scale(20)
                width: guiApp.scale(20)
                heightImage: guiApp.scale(20)
                widthImage: guiApp.scale(20)

                normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
                hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"
            }

            Text
            {
                id: textHeader
                text: qsTr("New payment")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: guiApp.scale(10)

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        // Sender wallet
        Rectangle
        {
            id: frameSenderWallet
            Layout.fillWidth: true
            color: currTheme.mainBackground
            height: guiApp.scale(30)
            Text
            {
                id: textFrameSenderWallet
                color: currTheme.white
                text: qsTr("From")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: guiApp.scale(16)
            }
        }

        ColumnLayout
        {
            id: frameSenderWalletAddress

            Layout.fillWidth: true
            spacing: guiApp.scale(10)
            Layout.margins: guiApp.scale(10)
            Layout.leftMargin: guiApp.scale(16)

            Rectangle
            {
                id: frameSignatureType
                height: guiApp.scale(42)
                color: "transparent"
                Layout.fillWidth: true

                DapCustomComboBox
                {
                    id: comboboxNetwork

                    anchors.centerIn: parent
                    anchors.fill: parent
                    anchors.leftMargin: guiApp.scale(5)
                    anchors.rightMargin: guiApp.scale(5)
                    backgroundColorShow: currTheme.secondaryBackground
                    mainTextRole: "networkName"
                    font: mainFont.dapFont.regular16
                    model: walletModelInfo
                    defaultText: qsTr("Networks")

                    onCurrentDisplayTextChanged:
                    {
                        walletModule.setWalletTokenModel(dapComboboxNetwork.displayText)
                        frameInputAmountPayment.percentIsSelected = false
                        textInputAmountPayment.text = ""
                        feeController.resetFeeData()
                        updateWindow()
                    }
                }
            }

            RowLayout
            {
                id: chainGroup

                Layout.fillWidth: true
                Layout.minimumHeight: guiApp.scale(40)
                Layout.maximumHeight: guiApp.scale(40)
                visible: false

                Text
                {
                    Layout.fillWidth: true
                    color: currTheme.white
                    text: qsTr("Chain:")
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignLeft
                }

                Rectangle
                {
                    width: guiApp.scale(200)
                    height: guiApp.scale(40)
                    color: "transparent"

                    DapCustomComboBox
                    {
                        id: comboboxChain

                        anchors.centerIn: parent
                        anchors.fill: parent

                        font: mainFont.dapFont.regular16
                    }
                }
            }
        }

        // Amount payment
        Rectangle
        {
            id: frameAmountPayment
            Layout.fillWidth: true
            color: currTheme.mainBackground
            height: guiApp.scale(30)

            RowLayout{
                anchors.fill: parent
                spacing: 0

                Text
                {
                    Layout.alignment:  Qt.AlignLeft | Qt.AlignVCenter
                    Layout.leftMargin: guiApp.scale(16)

                    color: currTheme.white
                    text: qsTr("Amount")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                }

                RowLayout{
                    Layout.alignment:  Qt.AlignRight | Qt.AlignVCenter
                    Layout.maximumWidth: guiApp.scale(150)
                    spacing: 0

                    Text
                    {
                        Layout.alignment:  Qt.AlignRight | Qt.AlignVCenter
                        color: currTheme.gray
                        text: qsTr("Balance: ")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                    }

                    DapBigText
                    {
                        id: balance
                        textElement.horizontalAlignment: Text.AlignRight
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.alignment:  Qt.AlignRight | Qt.AlignVCenter
                        Layout.rightMargin: guiApp.scale(16)
                        textFont: mainFont.dapFont.medium12
                        textColor: currTheme.white

                        Component.onCompleted:
                        {
                            fullText = walletTokensModel.get(dapComboBoxToken.displayText).value + " " + dapComboBoxToken.displayText
                        }
                    }

                }
            }
        }

        ColumnLayout
        {
            property bool percentIsSelected: false

            id: frameInputAmountPayment
            Layout.fillWidth: true
            Layout.margins: guiApp.scale(10)

            Layout.topMargin: guiApp.scale(20)
            Layout.leftMargin: guiApp.scale(36)
            Layout.rightMargin: guiApp.scale(16)

            spacing: guiApp.scale(10)

            RowLayout
            {
                id: frameAmountField
                Layout.fillWidth: true
                Layout.margins: 0

                DapTextField
                {
                    property string realAmount: "0.00"
                    property string abtAmount: "0.00"

                    id: textInputAmountPayment
                    Layout.fillWidth: true
                    width: guiApp.scale(171)
                    Layout.minimumHeight: guiApp.scale(40)
                    Layout.maximumHeight: guiApp.scale(40)
                    placeholderText: "0.0"
                    regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignRight
                    borderWidth: guiApp.scale(1)
                    borderRadius: guiApp.scale(4)
                    selectByMouse: true

                    onTextChanged: {
                        if(frameInputAmountPayment.percentIsSelected)
                            frameInputAmountPayment.percentIsSelected = false
                        else
                        {
                            resetPercent()
                        }
                    }


                    DapContextMenu{}
                }

                Rectangle
                {
                    id: frameSenderWalletToken
                    color: "transparent"
                    height: guiApp.scale(42)
                    width: guiApp.scale(125)
                    Layout.leftMargin: guiApp.scale(5)
                    Layout.rightMargin: 0
                    DapCustomComboBox
                    {
                        id: comboboxToken
                        anchors.fill: parent

                        defaultText: qsTr("Tokens")
                        backgroundColorShow: currTheme.secondaryBackground
                        mainTextRole: "tokenName"
                        model: walletTokensModel
                        font: mainFont.dapFont.regular16

                        onCurrentTextChanged: {
                            frameInputAmountPayment.percentIsSelected = false
                            textInputAmountPayment.text = ""
                        }
                    }
                }

            }

            RowLayout
            {
                Layout.fillWidth: true
                Layout.rightMargin: guiApp.scale(20)

                DapButton
                {
                    id: button25
                    Layout.fillWidth: true
                    implicitHeight: guiApp.scale(26)
                    textButton: qsTr("25%")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium12
                    selected: false
                    onClicked:
                    {
                        if(selected)
                        {
                            textInputAmountPayment.text = ""
                            selected = false
                            return
                        }

                        button25.selected = true
                        button50.selected = false
                        button75.selected = false
                        button100.selected = false

                        var data = {
                        "network"      : dapComboboxNetwork.displayText,
                        "percent"      : "0.25",
                        "send_ticker"  : dapComboBoxToken.displayText,
                        "wallet_name"  : walletInfo.name,
                        "validator_fee" : valueToFloat(dapFeeController.currentValue)}

                        var res = walletModule.calculatePrecentAmount(data);
                        frameInputAmountPayment.percentIsSelected = true
                        textInputAmountPayment.text = res
                        textInputAmountPayment.cursorPosition = 0
                    }
                }

                DapButton
                {
                    id: button50
                    Layout.fillWidth: true
                    implicitHeight: guiApp.scale(26)
                    textButton: qsTr("50%")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium12
                    selected: false
                    onClicked:
                    {
                        if(selected)
                        {
                            textInputAmountPayment.text = ""
                            selected = false
                            return
                        }
                        button25.selected = false
                        button50.selected = true
                        button75.selected = false
                        button100.selected = false

                        var data = {
                        "network"      : dapComboboxNetwork.displayText,
                        "percent"      : "0.5",
                        "send_ticker"   : dapComboBoxToken.displayText,
                        "wallet_name"  : walletInfo.name,
                        "validator_fee" : valueToFloat(dapFeeController.currentValue)}

                        var res = walletModule.calculatePrecentAmount(data);
                        frameInputAmountPayment.percentIsSelected = true
                        textInputAmountPayment.text = res
                        textInputAmountPayment.cursorPosition = 0
                    }
                }

                DapButton
                {
                    id: button75
                    Layout.fillWidth: true
                    implicitHeight: guiApp.scale(26)
                    textButton: qsTr("75%")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium12
                    selected: false
                    onClicked:
                    {
                        if(selected)
                        {
                            textInputAmountPayment.text = ""
                            selected = false
                            return
                        }
                        button25.selected = false
                        button50.selected = false
                        button75.selected = true
                        button100.selected = false

                        var data = {
                        "network"      : dapComboboxNetwork.displayText,
                        "percent"      : "0.75",
                        "send_ticker"   : dapComboBoxToken.displayText,
                        "wallet_name"  : walletInfo.name,
                        "validator_fee" : valueToFloat(dapFeeController.currentValue)}

                        var res = walletModule.calculatePrecentAmount(data);
                        frameInputAmountPayment.percentIsSelected = true
                        textInputAmountPayment.text = res
                        textInputAmountPayment.cursorPosition = 0
                    }
                }

                DapButton
                {
                    id: button100
                    Layout.fillWidth: true
                    implicitHeight: guiApp.scale(26)
                    textButton: qsTr("100%")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium12
                    selected: false
                    onClicked:
                    {
                        if(selected)
                        {
                            textInputAmountPayment.text = ""
                            selected = false
                            return
                        }

                        button25.selected = false
                        button50.selected = false
                        button75.selected = false
                        button100.selected = true

                        var data = {
                        "network"      : dapComboboxNetwork.displayText,
                        "percent"      : "1.0",
                        "send_ticker"   : dapComboBoxToken.displayText,
                        "wallet_name"  : walletInfo.name,
                        "validator_fee" : valueToFloat(dapFeeController.currentValue)}

                        var res = walletModule.calculatePrecentAmount(data);
                        frameInputAmountPayment.percentIsSelected = true
                        textInputAmountPayment.text = res
                        textInputAmountPayment.cursorPosition = 0
                    }
                }
            }

            Text{
                id: warnMtoken
                Layout.fillWidth: true
                height: guiApp.scale(32)
                visible: comboboxToken.currentText[0] === "m"
                text: qsTr("Warning! To unstake you need to have the exact amount of m-tokens in the wallet you staked")
                font: mainFont.dapFont.regular12
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.WordWrap
                color: "#FFCD44"
            }

        }

        // Recipient wallet
        Rectangle
        {
            id: frameRecipientWallet
            Layout.topMargin: guiApp.scale(10)
            Layout.fillWidth: true
            color: currTheme.mainBackground
            height: guiApp.scale(30)
            Text
            {
                id: textRecipientWallet
                color: currTheme.white
                text: qsTr("To")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: guiApp.scale(16)
            }
        }

        Rectangle
        {
            id: frameRecipientWalletAddress
            Layout.fillWidth: true
            Layout.leftMargin: guiApp.scale(28)
            Layout.rightMargin: guiApp.scale(28)
            height: guiApp.scale(53)
            color: "transparent"
            Layout.alignment: Qt.AlignHCenter | Qt.AlignTop

            DapTextField
            {
                id: textInputRecipientWalletAddress
                anchors.verticalCenter: parent.verticalCenter
                anchors.fill: parent
                anchors.topMargin: guiApp.scale(20)

                placeholderText: "nTSTphWddAcMUpSNXEOTztqLUifmLuhbZMycDbGNVZCdQEelLewojIrlyQtRvwZtIFYuLEKOMoulwTEyotCdUjdZnzBEqkLnaGpQxp"
                regExpValidator: /[0-9A-Za-z]+/
                font: mainFont.dapFont.regular16
                horizontalAlignment: Text.AlignLeft

                bottomLineVisible: true
                bottomLineSpacing: guiApp.scale(6)
                bottomLineLeftRightMargins: guiApp.scale(7)

                selectByMouse: true
                DapContextMenu{}
            }
        }

        DapFeeComponent
        {
            property string medianStr: ""

            id: feeController

            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(20)
            Layout.leftMargin: guiApp.scale(16)
            Layout.rightMargin: guiApp.scale(16)
            editable: false

            onValueChange: {

                if(button25.selected ||
                   button50.selected ||
                   button75.selected ||
                   button100.selected)
                {
                    var selectedPercent = button25.selected ? "0.25" :
                                          button50.selected ? "0.5"  :
                                          button75.selected ? "0.75" : "1.0"

                    var data = {
                    "network"       : dapComboboxNetwork.displayText,
                    "percent"       : selectedPercent,
                    "send_ticker"   : dapComboBoxToken.displayText,
                    "wallet_name"   : walletInfo.name,
                    "validator_fee" : valueToFloat(dapFeeController.currentValue)}

                    var res = walletModule.calculatePrecentAmount(data);
                    frameInputAmountPayment.percentIsSelected = true
                    textInputAmountPayment.text = res
                    textInputAmountPayment.cursorPosition = 0
                }
            }

            function resetFeeData()
            {
                valueName = ""
                minimalValue = ""
                maximumValue = ""
                medianStr = ""
            }


            function getFeeData()
            {
                var resFee = walletModule.getFee(dapComboboxNetwork.displayText)
                if(resFee.validator_fee !== "" && resFee.network_fee !== "" && resFee.fee_ticker !== "")
                {
                    valueName = resFee.fee_ticker
                    minimalValue = resFee.min_validator_fee
                    maximumValue = resFee.max_validator_fee
                    var new_median = resFee.validator_fee
                    if(new_median !== feeController.medianStr)
                    {
                        if(feeController.medianStr !== "")
                        {
                            notifyAboutChange(new_median)
                        }
                        else
                        {
                            init(generateRanges(new_median))
                        }
                        feeController.medianStr = new_median
                    }
                    showNetFeePopup = !(resFee.network_fee === "0.0")
                }
            }

            function notifyAboutChange(new_median)
            {
                var new_ranges = generateRanges(new_median)
                feeController.rangeValues = new_ranges
                initStates()
                dapTextNotEnoughTokensWarning.text =
                        qsTr("Validator fee was been changed. New median data: %1")
                .arg(new_median)
            }

            function generateRanges(median_str)
            {
                var median = valueToFloat(median_str);
                return {
                    "veryLow": 0,
                    "low": median/2,
                    "middle": median,
                    "high": median * 1.5,
                    "veryHigh": median * 2
                }
            }
        }

        Text
        {
            id: textNotEnoughTokensWarning

            Layout.fillWidth: true
            Layout.maximumWidth: guiApp.scale(281)
            Layout.alignment: Qt.AlignHCenter | Qt.AlignTop
            Layout.topMargin: guiApp.scale(12)
            Layout.bottomMargin: guiApp.scale(12)

            color: currTheme.neon
            text: qsTr("Not enough available tokens. Enter a lower value.")
            font: mainFont.dapFont.regular12
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            visible: false
        }

        Item{
            Layout.fillHeight: true
        }

        DapLoadIndicator {
            id: loadIndicator
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: guiApp.scale(12)

            indicatorSize: guiApp.scale(32)
            countElements: guiApp.scale(6)
            elementSize: guiApp.scale(5)
            visible: running

            running: true
        }

        // Button "Send"
        DapButton
        {
            id: buttonSend

            implicitHeight: guiApp.scale(36)
            Layout.fillWidth: true
            Layout.leftMargin: guiApp.scale(36)
            Layout.rightMargin: guiApp.scale(36)

            Layout.bottomMargin: guiApp.scale(40)
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            textButton: ""

            Text
            {
                anchors.fill: parent
                anchors.leftMargin: guiApp.scale(6)
                anchors.rightMargin: guiApp.scale(6)

                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font: mainFont.dapFont.medium14
                color: currTheme.white

                text: textInputAmountPayment.text === "" ? qsTr("Send") + " 0 " + comboboxToken.displayText
                                                         : qsTr("Send") + " " + textInputAmountPayment.text + " " + comboboxToken.displayText

                elide: Text.ElideMiddle

            }
        }
    }

    function updateWindow()
    {
        if (walletModelInfo.count <= dapComboboxNetwork.currentIndex)
        {
            console.warn("walletModelInfo.count <= dapComboboxNetwork.currentIndex")
        }
        else
        {
            console.log("dapComboboxNetwork.onCurrentIndexChanged")

            if (walletTokensModel.count === 0)
            {
                frameAmountPayment.visible = false
                frameInputAmountPayment.visible = false
                frameRecipientWallet.visible = false
                frameRecipientWalletAddress.visible = false
                textNotEnoughTokensWarning.visible = false
                buttonSend.visible = false
            }
            else
            {
                frameAmountPayment.visible = true
                frameInputAmountPayment.visible = true
                frameRecipientWallet.visible = true
                frameRecipientWalletAddress.visible = true
                textNotEnoughTokensWarning.visible = true
                buttonSend.visible = true
            }

            if(comboboxNetwork.displayText !== "")
            {
                feeController.getFeeData()
            }

            balance.fullText = walletTokensModel.get(dapComboBoxToken.displayText).value
                                 + " " + dapComboBoxToken.displayText

        }
    }

    function valueToFloat(value)
    {
        let result;
        result = parseFloat(value);

        if (Number.isInteger(value)) {
            result = value.toFixed(1)
        }

        return result
    }

    function resetPercent()
    {
        button25.selected = false
        button50.selected = false
        button75.selected = false
        button100.selected = false
    }
}
