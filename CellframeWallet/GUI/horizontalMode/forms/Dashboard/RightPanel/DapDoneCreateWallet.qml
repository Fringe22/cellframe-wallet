import QtQuick 2.4
import QtQml
import QtQuick.Layouts 1.4

import "../../controls"

DapRightPanelDone
{
    headerText: qsTr("Wallet created\nsuccessfully!")
    messageText: qsTr("You can now manage your wallets\nin 'Wallet controls' menu")

    doneButton.onClicked: navigator.popPage()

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
            headerText = qsTr("Creating wallet error")
            messageText = commandResult.message
            gearIcon.visible = false
        }
    }
}

