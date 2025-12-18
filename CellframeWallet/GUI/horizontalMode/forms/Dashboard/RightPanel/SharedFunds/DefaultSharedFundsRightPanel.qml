import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"

Rectangle
{
    id: root

    color: currTheme.mainBackground

    ColumnLayout
    {
        anchors.fill: parent
        anchors.margins: 12 * guiApp.scaleFactor
        spacing: 12 * guiApp.scaleFactor

        Text
        {
            Layout.fillWidth: true
            font: mainFont.dapFont.medium14
            color: currTheme.white
            text: qsTr("Actions")
        }

        DapButton
        {
            implicitHeight: 36 * guiApp.scaleFactor
            enabled: modulesController.nodeIsConnected && modulesController.isNodeWorking && walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active"
            Layout.fillWidth: true
            Layout.topMargin: 4 * guiApp.scaleFactor
            textButton: qsTr("Create shared fund")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            onClicked:
            {
                navigator.openCreateSharedFundsPanel()
            }
        }

        DapButton
        {
            implicitHeight: 36 * guiApp.scaleFactor
            enabled: modulesController.nodeIsConnected && sharedFundsProxyModel.count
            visible: false
            Layout.fillWidth: true
            textButton: qsTr("Manage shared funds")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            onClicked:
            {

            }
        }
        Item { Layout.fillHeight: true }
    }
}
