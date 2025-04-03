import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import Qt.labs.settings 1.0
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../../controls"
import "../Logic"

DapBottomScreen{
    id:root
    property var tokenData: selectedToken.get(0)
    LogicWallet{id: logicWallet}

    property var feeStruct: {
        "error": 1,
        "fee_ticker": "UNKNOWN",
        "network_fee": "0.00",
        "validator_fee": "0.00"
    }

    heightForm: 401
    header.text: qsTr("Send ") + tokenData.tokenName
    backButton.visible: true

    DapMessagePopup
    {
        id: walletMessagePopup
        dapButtonCancel.visible: true

        onSignalAccept:
        {
            console.log("dapWalletMessagePopup.onSignalAccept", accept)

            if (accept)
            {
                textNotEnoughTokensWarning.text = ""
                //create tx

                var dataTx = {
                "network"           : walletModule.currentNetworkName,
                "amount"            : textInputAmountPayment.text,
                "send_ticker"       : tokenData.tokenName,
                "wallet_from"       : walletModule.currentWalletName,
                "wallet_to"         : textInputRecipientWalletAddress.text,
                "validator_fee"     : valueToFloat(feeStruct.validator_fee)}

                console.info(dataTx)
                walletModule.sendTx(dataTx)
            }
        }
    }

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        anchors.margins: guiApp.scale(16)
        anchors.bottomMargin: 0
        spacing: 0


        RowLayout{
            Layout.topMargin: guiApp.scale(4)
            width: guiApp.scale(15)
            spacing: 0

            Text
            {
                Layout.alignment: Qt.AlignLeft
                text: qsTr("Amount")
                font: mainFont.dapFont.medium12
                color: currTheme.gray
            }

            Item{Layout.fillWidth: true}


            Item{
                Layout.fillWidth: true
                height: guiApp.scale(15)

                Text
                {
                    id: balanceText
                    anchors.right: balanceValue.left
                    text: qsTr("Balance:")
                    font: mainFont.dapFont.medium12
                    color: currTheme.gray
                }

                DapBigText
                {
                    id: balanceValue
                    anchors.right: parent.right
                    width: guiApp.scale(120)
                    height: guiApp.scale(15)
                    textColor: currTheme.white
                    horizontalAlign: Qt.AlignRight
                    fullText: tokenData.value + " " + tokenData.tokenName
                    textFont: mainFont.dapFont.medium12
                }
            }
        }

        Rectangle{
            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(6)
            height: guiApp.scale(40)
            radius: 4
            color: currTheme.secondaryBackground

            RowLayout
            {
                anchors.fill: parent
                spacing: 0

                DapWalletTextField
                {
                    id: textInputAmountPayment
                    Layout.fillWidth: true
                    Layout.minimumHeight: guiApp.scale(40)
                    Layout.maximumHeight: guiApp.scale(40)
                    placeholderText: qsTr("0.0")
                    regExpValidator: /[0-9]*\.*\,?[0-9]{0,18}/
                    inputMethodHints: Qt.ImhDigitsOnly
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignLeft
                    placeholderColor: currTheme.gray

                    borderWidth: 0
                    borderRadius: 4
                    backgroundColor: currTheme.secondaryBackground

                    selectByMouse: true

                    onTextChanged: {
                        if (text.charAt(text.length - 1) === ',') {
                            text = text.slice(0, text.length - 1) + ".";
                        }
                    }
                    onUpdateFeild:
                    {
                        if(textInputAmountPayment.activeFocus)
                        {
                            var delta = textInputAmountPayment.getDelta()
                            if(delta)
                            {
                                form.y = root.parent.height - (heightForm + delta)
                            }
                        }
                        else
                        {
                            form.y = root.parent.height - heightForm
                        }
                    }
                    // inputMethodHints:
                }

                Text
                {
                    id: textToken
                    Layout.fillHeight: true
                    verticalAlignment: Qt.AlignVCenter
                    Layout.rightMargin: guiApp.scale(12)
                    color: currTheme.white
                    font: mainFont.dapFont.regular16
                    text: tokenData.tokenName
                }
            }
        }

        Text
        {
            Layout.topMargin: guiApp.scale(20)
            text: qsTr("To")
            font: mainFont.dapFont.medium12
            color: currTheme.gray
        }

        DapWalletTextField
        {
            id: textInputRecipientWalletAddress
            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(6)
            Layout.minimumHeight: guiApp.scale(40)
            Layout.maximumHeight: guiApp.scale(40)

            placeholderText: qsTr("Paste here")
            regExpValidator: /[0-9A-Za-z]+/
            font: mainFont.dapFont.regular16
            horizontalAlignment: Text.AlignLeft
            borderWidth: 0
            borderRadius: 4
            placeholderColor: currTheme.gray
            backgroundColor: currTheme.secondaryBackground
            selectByMouse: true

            onUpdateFeild:
            {
                if(activeFocus)
                {
                    var delta = textInputRecipientWalletAddress.getDelta()
                    if(delta)
                    {
                        form.y = root.parent.height - (heightForm + delta)
                    }
                }
                else
                {
                    form.y = root.parent.height - heightForm
                }
            }
        }

        Item{
            Layout.fillHeight: true
        }

        Text
        {
            id: textNotEnoughTokensWarning

            Layout.fillWidth: true
            Layout.bottomMargin: guiApp.scale(12)
            Layout.maximumWidth: guiApp.scale(281)
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom

            color: currTheme.neon
            text: qsTr("Not enough available tokens. Enter a lower value.")
            font: mainFont.dapFont.regular14
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            visible: false
        }

        Item {
            Layout.fillHeight: true
        }


        DapButton{
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            Layout.bottomMargin: guiApp.scale(48)

            Layout.minimumHeight: guiApp.scale(36)
            Layout.maximumHeight: guiApp.scale(36)
            Layout.maximumWidth: guiApp.scale(132)
            Layout.minimumWidth: guiApp.scale(132)

            textButton: qsTr("Send")

            implicitHeight: guiApp.scale(36)
            implicitWidth: guiApp.scale(132)
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onClicked:
            {
                console.log("balance:", tokenData.datoshi)
                console.log("amount:", textInputAmountPayment.text)
                console.log("wallet address:", textInputRecipientWalletAddress.text.length)
                console.log("full_balance", tokenData.value)

                if (textInputAmountPayment.text === "" ||
                    logicWallet.testAmount("0.0", textInputAmountPayment.text))
                {
                    console.log("Zero value")
                    textNotEnoughTokensWarning.visible = true
                    textNotEnoughTokensWarning.text = qsTr("Zero value.")
                }
                else if (walletModule.getCurrentAddressWallet() === textInputRecipientWalletAddress.text)
                {
                    console.warn("An attempt to transfer tokens to your address.")
                    textNotEnoughTokensWarning.visible = true
                    textNotEnoughTokensWarning.text = qsTr("Error. An attempt to transfer tokens to your address.")
                }
                else
                if (textInputRecipientWalletAddress.text.length !== 104 && textInputRecipientWalletAddress.text !== "null")
                {
                    console.log("Wrong address length")
                    textNotEnoughTokensWarning.visible = true
                    textNotEnoughTokensWarning.text = qsTr("Enter a valid wallet address.")
                }
                else
                {
                    textNotEnoughTokensWarning.visible = false
                    textNotEnoughTokensWarning.text = ""
                    var data = {
                        "network"      : walletModule.currentNetworkName,
                        "amount"       : textInputAmountPayment.text,
                        "send_ticker"  : tokenData.tokenName,
                        "wallet_name"  : walletModule.currentWalletName,
                        "validator_fee" : valueToFloat(feeStruct.validator_fee)}

                    var res = walletModule.approveTx(data);

                    switch(res.error) {
                    case 0:
                        console.log("Correct tx data")
                        feeStruct = walletModule.getFee(walletModule.currentNetworkName);
                        console.log("Validator fee:", feeStruct.validator_fee)

                        if(feeStruct.error === 0)
                        {
                            textNotEnoughTokensWarning.visible = false
                            textNotEnoughTokensWarning.text = ""
                            var feeMsg = "\r\n" + qsTr("Network: ") + feeStruct.network_fee + " " + feeStruct.fee_ticker +
                                    "\r\n" + qsTr("Validator: ") + feeStruct.validator_fee + " " + feeStruct.fee_ticker;
                            walletMessagePopup.smartOpen(
                                        qsTr("Confirming the transaction"),
                                        qsTr("Attention, the transaction fee will be") + feeMsg)
                        }
                        else
                        {
                            textNotEnoughTokensWarning.visible = true
                            textNotEnoughTokensWarning.text = qsTr("Error processing network information")
                        }
                        break;
                    case 1:
                        console.warn("Rcv fee error")
                        textNotEnoughTokensWarning.visible = true
                        textNotEnoughTokensWarning.text = qsTr("Error processing network information")
                        break;
                    case 2:
                        console.warn("Not enough tokens")
                        textNotEnoughTokensWarning.visible = true
                        textNotEnoughTokensWarning.text =
                                qsTr("Not enough available tokens. Maximum value with fee = %1. Enter a lower value. Current value = %2")
                        .arg(res.availBalance).arg(textInputAmountPayment.text)
                        break;
                    case 3:
                        console.warn("Not enough tokens for pay fee")
                        textNotEnoughTokensWarning.visible = true
                        textNotEnoughTokensWarning.text =
                                qsTr("Not enough available tokens for fee. Balance = %1. Current fee value = %2")
                        .arg(res.availBalance).arg(res.feeSum)
                        break;
                    case 4:
                        console.warn("No tokens for create transaction")
                        textNotEnoughTokensWarning.visible = true
                        textNotEnoughTokensWarning.text =
                                qsTr("No tokens for create transaction")
                        break;
                    default:
                        console.warn("Unknown error")
                        textNotEnoughTokensWarning.visible = true
                        textNotEnoughTokensWarning.text =
                                qsTr("Unknown error")
                        break;
                    }
                }
            }
        }
    }
    
    Connections
    {
        target: dapServiceController
        function onTransactionCreated(aResult)
        {
            var jsonDoc = JSON.parse(aResult)
            if(jsonDoc) {
                logicMainApp.commandResult = jsonDoc.result
                dapBottomPopup.push("qrc:/verticalMode/forms/Wallets/Parts/TokenSendDone.qml")
            }
            else
            {
                console.log("Transaction create error")
            }
        }
    }

    Connections
    {
        target:root
        function onAnimationStopped()
        {
            if(textInputAmountPayment.activeFocus)
            {
                var delta = textInputAmountPayment.getDelta()
                if(delta)
                {
                    form.y = root.parent.height - (heightForm + delta)
                }
            }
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
}
