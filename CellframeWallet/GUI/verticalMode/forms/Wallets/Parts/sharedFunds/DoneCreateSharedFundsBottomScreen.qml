import QtQuick
import QtQml

import "../../../controls"

DapDoneScreen
{
    headerText: qsTr("Shared fund\nCreated successfully!")
    messageText: qsTr("Hash: 0x0000")
    messageTextNormalColor: currTheme.gray
    messageTextAreaEnabled: logicMainApp.commandResult.success

    pageHeight: 450 * guiApp.scaleFactor

    doneButton.onClicked: dapBottomPopup.hide()

    onMessageTextClicked:
    {
        clipboard.setText(logicMainApp.commandResult.idQueue ? logicMainApp.commandResult.idQueue : logicMainApp.commandResult.tx_hash)
        mainWindow.showInfoNotification("Hash copied", "Verified.svg")
    }

    Component.onCompleted:
    {
        if(logicMainApp.commandResult.success)
        {
            bodyTextElement.width = 180
            bodyTextElement.wrapMode =  Text.WrapAnywhere

            if (logicMainApp.commandResult.idQueue) {
                headerText = qsTr("Shared Fund\nPlaced to queue");
                messageText = qsTr("Id queue:\n") + logicMainApp.commandResult.idQueue;
                messageImage = iconQueue
            } else {
                headerText = qsTr("Shared fund\nCreated successfully!")
                messageText = qsTr("Hash:\n") + logicMainApp.commandResult.tx_hash
                messageImage = iconOk
            }
        }
        else
        {
            messageImage = iconBad
            headerText = qsTr("Shared fund\nCreating error")
            messageText = logicMainApp.commandResult.message
        }
    }
}

