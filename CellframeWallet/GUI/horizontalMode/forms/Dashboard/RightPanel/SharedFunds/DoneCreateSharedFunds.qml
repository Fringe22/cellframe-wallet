import QtQuick 2.4
import QtQml
import QtQuick.Layouts 1.4

import "../../../controls"

DapRightPanelDone
{
    headerText: qsTr("Shared fund\nCreated successfully!")
    messageText: qsTr("Hash: 0xNEW454h5e53546hf456754w3y6hg45asdasdxc")

    doneButton.onClicked: navigator.openDefaultSharedFundsPanel()

    Component.onCompleted:
    {
        if(commandResult.success)
        {
            messageImage = iconOk
            gearIcon.visible = true
        }
        else
        {
            messageImage = iconBad
            headerText = qsTr("Shared fund\nCreating  error")
            messageText = commandResult.message
            gearIcon.visible = false
        }
    }
}

