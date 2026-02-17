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

        onSignalAccept: function(accept)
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
                "validator_fee"     : feeStruct.validator_fee}

                console.info(dataTx)
                walletModule.sendTx(dataTx)
            }
        }
    }

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0


        RowLayout{
            Layout.topMargin: 4 * guiApp.scaleFactor
            width: 15 * guiApp.scaleFactor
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
                height: 15 * guiApp.scaleFactor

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
                    width: 120 * guiApp.scaleFactor
                    height: 15 * guiApp.scaleFactor
                    textColor: currTheme.white
                    horizontalAlign: Qt.AlignRight
                    fullText: tokenData.value + " " + tokenData.tokenName
                    textFont: mainFont.dapFont.medium12
                }
            }
        }

        Rectangle{
            Layout.fillWidth: true
            Layout.topMargin: 6 * guiApp.scaleFactor
            height: 40 * guiApp.scaleFactor
            radius: 4
            color: currTheme.secondaryBackground

            RowLayout
            {
                anchors.fill: parent
                spacing: 0

                DapTextField
                {
                    id: textInputAmountPayment
                    Layout.fillWidth: true
                    Layout.minimumHeight: 40 * guiApp.scaleFactor
                    Layout.maximumHeight: 40 * guiApp.scaleFactor
                    defaultPlaceholderText: qsTr("0.0")
                    regExpValidator: /[0-9]*\.*\,?[0-9]{0,18}/
                    inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignLeft
                    placeholderColor: currTheme.gray

                    borderWidth: 0
                    borderRadius: 4
                    backgroundColor: currTheme.secondaryBackground

                    selectByMouse: true
                    contextMenuEnabled: true
                    
                    Keys.onReturnPressed: focus = false
                    Keys.onEnterPressed: focus = false

                    onTextChanged: {
                        if (text.charAt(text.length - 1) === ',') {
                            text = text.slice(0, text.length - 1) + ".";
                        }
                    }
                    // onUpdateFeild:
                    // {
                    //     if(textInputAmountPayment.activeFocus)
                    //     {
                    //         var delta = textInputAmountPayment.getDelta()
                    //         if(delta)
                    //         {
                    //             form.y = root.parent.height - (heightForm + delta)
                    //         }
                    //     }
                    //     else
                    //     {
                    //         form.y = root.parent.height - heightForm
                    //     }
                    // }
                    // inputMethodHints:
                }

                Text
                {
                    id: textToken
                    Layout.fillHeight: true
                    verticalAlignment: Qt.AlignVCenter
                    Layout.rightMargin: 12 * guiApp.scaleFactor
                    color: currTheme.white
                    font: mainFont.dapFont.regular16
                    text: tokenData.tokenName
                }
            }
        }

        Text
        {
            Layout.topMargin: 20 * guiApp.scaleFactor
            text: qsTr("To")
            font: mainFont.dapFont.medium12
            color: currTheme.gray
        }

        DapTextField
        {
            id: textInputRecipientWalletAddress
            Layout.fillWidth: true
            Layout.topMargin: 6 * guiApp.scaleFactor
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor

            defaultPlaceholderText: qsTr("Paste here")
            regExpValidator: /[0-9A-Za-z]+/
            font: mainFont.dapFont.regular16
            horizontalAlignment: Text.AlignLeft
            borderWidth: 0
            borderRadius: 4
            placeholderColor: currTheme.gray
            backgroundColor: currTheme.secondaryBackground
            selectByMouse: true
            contextMenuEnabled: true
        }

        Item{
            Layout.fillHeight: true
        }

        Text
        {
            id: textNotEnoughTokensWarning

            Layout.fillWidth: true
            Layout.bottomMargin: 12 * guiApp.scaleFactor
            Layout.maximumWidth: 281 * guiApp.scaleFactor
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
            Layout.bottomMargin: 48 * guiApp.scaleFactor

            Layout.minimumHeight: 36 * guiApp.scaleFactor
            Layout.maximumHeight: 36 * guiApp.scaleFactor
            Layout.maximumWidth: 132 * guiApp.scaleFactor
            Layout.minimumWidth: 132 * guiApp.scaleFactor

            textButton: qsTr("Send")

            implicitHeight: 36 * guiApp.scaleFactor
            implicitWidth: 132 * guiApp.scaleFactor
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onClicked:
            {
                // Remove focus from all text inputs
                textInputAmountPayment.focus = false
                textInputRecipientWalletAddress.focus = false
                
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
                else if (textInputRecipientWalletAddress.text.length !== 104 && textInputRecipientWalletAddress.text !== "null")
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

                            var dataTx = {
                            "network"           : walletModule.currentNetworkName,
                            "amount"            : textInputAmountPayment.text,
                            "send_ticker"       : tokenData.tokenName,
                            "wallet_from"       : walletModule.currentWalletName,
                            "wallet_to"         : textInputRecipientWalletAddress.text,
                            "validator_fee"     : feeStruct.validator_fee}

                            console.info(dataTx)
                            walletModule.sendTx(dataTx)

                            // var feeMsg = "\r\n" + qsTr("Network: ") + feeStruct.network_fee + " " + feeStruct.fee_ticker +
                            //         "\r\n" + qsTr("Validator: ") + feeStruct.validator_fee + " " + feeStruct.fee_ticker;
                            // walletMessagePopup.smartOpen(
                            //             qsTr("Confirming the transaction"),
                            //             qsTr("Attention, the transaction fee will be") + feeMsg)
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
        target: walletModule
        function onSigTxCreate(aResult)
        {
            console.log("[TokenSend] onSigTxCreate received:", JSON.stringify(aResult))
            
            // Check if transaction was added to queue
            if (aResult.toQueue) {
                console.log("[TokenSend] Transaction added to queue")
                if (typeof showInfoNotification === "function") {
                    showInfoNotification(qsTr("Transaction added to queue"), "check_icon.png")
                }
                // Close the send form
                if (typeof dapBottomPopup !== "undefined" && dapBottomPopup) {
                    dapBottomPopup.pop()
                }
                return
            }
            
            // Check for errors
            if (aResult.error || !aResult.success) {
                var errorMsg = aResult.error || aResult.message || qsTr("Transaction failed")
                console.warn("[TokenSend] Transaction error:", errorMsg)
                if (typeof showInfoNotification === "function") {
                    showInfoNotification(errorMsg, "no_icon.png")
                }
                return
            }
            
            // Transaction success
            console.log("[TokenSend] Transaction success, hash:", aResult.tx_hash)
            logicMainApp.commandResult = aResult
            dapBottomPopup.push(pathForms + "/Wallets/Parts/TokenSendDone.qml")
        }
    }

    // Connections
    // {
    //     target:root
    //     function onAnimationStopped()
    //     {
    //         if(textInputAmountPayment.activeFocus)
    //         {
    //             var delta = textInputAmountPayment.getDelta()
    //             if(delta)
    //             {
    //                 form.y = root.parent.height - (heightForm + delta)
    //             }
    //         }
    //     }
    // }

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
