import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import "qrc:/widgets"
import "../../../"
import "../../controls"
import "../../Settings/NodeSettings"

Rectangle
{
    property bool isMasterNode: nodeMasterModule.isMasterNode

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
            Layout.fillWidth: true
            Layout.topMargin: 4 * guiApp.scaleFactor
            textButton: qsTr("Import an existing wallet")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            onClicked:
            {
                walletDialog.open()
            }
        }

        FileDialog
        {
            id: walletDialog
            currentFolder: shortcuts.home
            nameFilters: ["Wallets (*.dwallet)"]
            onAccepted:
            {
                console.log("Wallet: ", selectedFile)
                nodeMasterModule.moveWallet(selectedFile)
            }
        }

        DapButton
        {
            implicitHeight: 36 * guiApp.scaleFactor
            Layout.fillWidth: true
            textButton: qsTr("Import certificate")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            onClicked:
            {
                certDialog.open()
            }
        }

        FileDialog
        {
            id: certDialog
            currentFolder: shortcuts.home
            nameFilters: ["Certifiacates (*.dcert)"]
            onAccepted:
            {
                console.log("Certifiacate: ", selectedFile)
                nodeMasterModule.moveCertificate(selectedFile)
            }
        }

        DapButton
        {
            implicitHeight: 36 * guiApp.scaleFactor
            Layout.fillWidth: true
            textButton: qsTr("Add service")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            visible: false
            onClicked:
            {
            }
        }

        Text
        {
            Layout.fillWidth: true
            Layout.topMargin: 12 * guiApp.scaleFactor
            font: mainFont.dapFont.medium14
            color: currTheme.white
            text: qsTr("Validator Actions")
            visible: isMasterNode
        }

        DapButton
        {
            implicitHeight: 36 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.topMargin: 4 * guiApp.scaleFactor
            textButton: qsTr("Last Actions")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            visible: isMasterNode
            onClicked:
            {
                dapRightPanel.push(lastActionsMasterNode)
            }
        }

        DapButton
        {
            implicitHeight: 36 * guiApp.scaleFactor
            Layout.fillWidth: true
            textButton: qsTr("Orders")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            visible: isMasterNode
            onClicked:
            {
                dapRightPanel.push(ordersMasterNodePanel)
            }
        }

        DapButton
        {
            implicitHeight: 36 * guiApp.scaleFactor
            Layout.fillWidth: true
            textButton: qsTr("Blocks")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            visible: false//isMasterNode
            onClicked:
            {
            }
        }

        DapButton
        {
            implicitHeight: 36 * guiApp.scaleFactor
            Layout.fillWidth: true
            textButton: qsTr("Config")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            visible: false//isMasterNode
            onClicked:
            {
            }
        }

        /// TODO: The button deletes the data, it is needed only for tests.
        DapButton
        {
            implicitHeight: 36 * guiApp.scaleFactor
            Layout.fillWidth: true
            textButton: qsTr("Delete all data")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            visible: false
            defaultColorNormal0: "red"
            defaultColorNormal1: "red"
            defaultColorHovered0: "gray"
            defaultColorHovered1: "gray"
            onClicked:
            {
                nodeMasterModule.cleareMasterNodeData()
            }
        }

        Item { Layout.fillHeight: true }

    }

    Component.onCompleted:
    {

    }

    Component.onDestruction:
    {

    }
}



