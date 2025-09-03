import QtQuick 2.4
import QtQml
import QtQuick.Layouts 1.4

import "../../../controls"

DapRightPanelDone
{
    headerText: qsTr("Shared fund\nCreated successfully!")
    messageText: qsTr("Hash: 0x0000")
    messageTextAreaEnabled: true

    doneButton.onClicked: navigator.openDefaultSharedFundsPanel()

    onMessageTextClicked:
    {
        clipboard.setText(commandResult.tx_hash)
        showInfoNotification("Hash copied", "check_icon.png")
    }

    Component.onCompleted:
    {
        if(commandResult.success)
        {
            messageImage = iconOk
            bodyTextElement.width = 180
            bodyTextElement.wrapMode =  Text.WrapAnywhere
            messageText = "Hash:\n" + commandResult.tx_hash
        }
        else
        {
            messageImage = iconBad
            headerText = qsTr("Shared fund\nCreating error")
            messageText = commandResult.message
        }
    }
}

