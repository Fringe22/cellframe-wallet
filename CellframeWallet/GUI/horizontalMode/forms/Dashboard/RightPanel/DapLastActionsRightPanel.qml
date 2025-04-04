import QtQuick
import QtQml
import QtQuick.Layouts
import QtQuick.Controls
import "qrc:/widgets"
import "../../../"
import "../../History/logic"

DapLastActionsRightPanelForm
{
    property int lastHistoryLength: 0
//    ListModel{id: modelLastActions}
    ListModel{id: newModelLastActions}
    ListModel{id: temporaryModel}
    ListModel{id: previousModel}

    Component
    {
        id: delegateSection
        Rectangle
        {
            height: guiApp.scale(30)
            width: parent.width
            color: currTheme.mainBackground

            Text
            {
                anchors.fill: parent
                anchors.leftMargin: guiApp.scale(16)
                anchors.rightMargin: guiApp.scale(16)
                verticalAlignment: Qt.AlignVCenter
                horizontalAlignment: Qt.AlignLeft
                color: currTheme.white
                text: dateWorker.getDateString(section)
                font: mainFont.dapFont.medium12
            }
        }
    }

    Connections
    {
        target: dashboardTab
        function onWalletsUpdated()
        {
            lastHistoryLength = 0

            console.log(walletModule.currentWalletName)

            // txExplorerModule.updateHistory(true)
        }
    }

    Component.onCompleted:
    {
//        console.log(walletModule.currentWalletName, txExplorerModule.walletName)

        modelHistory.setLastActions(true)
        lastHistoryLength = 0
        // txExplorerModule.updateHistory(true)
    }

    Component.onDestruction:
    {
        modelHistory.setLastActions(false)
    }
}

