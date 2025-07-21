import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtCore
import "qrc:/widgets"
import "../../../"
import "../../controls"
import "../../Settings/NodeSettings"

Rectangle
{
    property bool isMasterNode: nodeMasterModule.isMasterNode

    id: root

    color: currTheme.mainBackground

    // Handle model updates from DapModuleMasterNode
    Connections
    {
        target: nodeMasterModule
        
        function onMasterNodeModelDataChanged()
        {
            updateMasterNodeStatus()
        }
        
        function onCurrentNetworkChanged()
        {
            updateMasterNodeStatus()
        }
        
        function onMasterNodeDataChanged()
        {
            updateMasterNodeStatus()
        }
        
        function onCurrentIndexModelChanged()
        {
            updateMasterNodeStatus()
        }
        
        function onRegistrationNodeChanged()
        {
            updateMasterNodeStatus()
        }
        
        function onMasterNodeChanged()
        {
            updateMasterNodeStatus()
        }
    }

    function updateMasterNodeStatus()
    {
        // Force update of isMasterNode property
        isMasterNode = nodeMasterModule.isMasterNode
    }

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
            currentFolder: StandardPaths.writableLocation(StandardPaths.HomeLocation)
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
            currentFolder: StandardPaths.writableLocation(StandardPaths.HomeLocation)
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
            textButton: qsTr("Delete Master node")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            visible: isMasterNode
            defaultColorNormal0: currTheme.red
            defaultColorNormal1: currTheme.red
            defaultColorHovered0: currTheme.redHover
            defaultColorHovered1: currTheme.redHover
            onClicked:
            {
                mainWindow.removeMasterNodePopup.show(modelMasterNode.getObject(nodeMasterModule.currentIndexModel));
            }
        }

        Item { Layout.fillHeight: true }

    }

    Component.onCompleted:
    {
        updateMasterNodeStatus()
    }

    Component.onDestruction:
    {

    }
}
