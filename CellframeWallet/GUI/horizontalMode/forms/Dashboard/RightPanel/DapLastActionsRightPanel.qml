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
            height: 30 * guiApp.scaleFactor
            width: parent.width
            color: currTheme.mainBackground

            Text
            {
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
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

