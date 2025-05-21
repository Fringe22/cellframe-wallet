import QtQuick 2.4
import QtQml
import QtQuick.Controls
import "qrc:/"
import "../../"
import "../controls"
import "qrc:/widgets"
import "RightPanel"

DapPage {

    readonly property string startMasterNodePanel:  pathForms + "/MasterNode/RightPanel/DapStartMasterNodeRightPanel.qml"
    readonly property string loaderMasterNodePanel:  pathForms + "/MasterNode/RightPanel/DapLoaderMasterNodeRightPanel.qml"
    readonly property string ordersMasterNodePanel:  pathForms + "/MasterNode/RightPanel/DapOrdersMasterNodeRightPanel.qml"
    readonly property string createMasterNodeDone: pathForms + "/MasterNode/RightPanel/DapCreateMasterNodeDone.qml"
    readonly property string lastActionsMasterNode: pathForms + "/MasterNode/RightPanel/DapLastActionsMasterNode.qml"
    readonly property string baseMasterNodePanel: pathForms + "/MasterNode/RightPanel/DapBaseMasterNodeRightPanel.qml"
    readonly property string orderCreateMasterNodePanel: pathForms + "/MasterNode/RightPanel/DapCreateOrderMasterNode.qml"

    Component{id: emptyRightPanel; Item{}}

    dapHeader.initialItem: DapSearchTopPanel{

        isVisibleSearch: false
    }

    dapScreen.initialItem:
        DapMasterNodeScreen
        {

        }

    dapRightPanelFrame.visible: true
    //dapRightPanel.initialItem: emptyRightPanel
    dapRightPanel.initialItem:
        DapCreateMasterNodeDone
    {

    }

    Component.onCompleted:
    {
        if(nodeMasterModule.isSandingDataStage && nodeMasterModule.currentNetwork === nodeMasterModule.getDataRegistration("network"))
        {
            dapRightPanel.push(createMasterNodeDone)
        }
        else if(nodeMasterModule.creationStage > 0 && nodeMasterModule.currentNetwork === nodeMasterModule.getDataRegistration("network"))
        {
            dapRightPanel.push(loaderMasterNodePanel)
        }
        else
        {
            dapRightPanel.push(baseMasterNodePanel)
        }
    }

    Component.onDestruction:
    {

    }

    Connections
    {
        target: nodeMasterModule

        function onRegistrationNodeChanged()
        {
            dapRightPanel.push(loaderMasterNodePanel)
        }

        function onCreationStageChanged()
        {
            if(nodeMasterModule.isSandingDataStage && nodeMasterModule.currentNetwork === nodeMasterModule.getDataRegistration("network"))
            {
                dapRightPanel.push(createMasterNodeDone)
            }
        }

        function onCurrentNetworkChanged()
        {
            if(nodeMasterModule.isRegistrationNode && nodeMasterModule.currentNetwork === nodeMasterModule.getDataRegistration("network"))
            {
                dapRightPanel.push(loaderMasterNodePanel)
            }
            else
            {
                dapRightPanel.push(baseMasterNodePanel)
            }

            nodeMasterModule.clearCertificate();
        }

        function onMasterNodeCreated()
        {
            if(nodeMasterModule.isRegistrationNode && nodeMasterModule.currentNetwork === nodeMasterModule.getDataRegistration("network"))
            {
                dapRightPanel.push(loaderMasterNodePanel)
            }
            else
            {
                dapRightPanel.push(baseMasterNodePanel)
            }
        }

        function onCertMovedSignal(numberMessage)
        {
            if(numberMessage === 1)
            {
                mainWindow.infoItem.showInfo(
                            120 * guiApp.scaleFactor,0,
                            mainWindow.width*0.5,
                            8 * guiApp.scaleFactor,
                            qsTr("Success"),
                            pathResources + pathTheme + "/icons/other/check_icon.png")
            }
            else
            {
                mainWindow.infoItem.showInfo(
                            160 * guiApp.scaleFactor,0,
                            mainWindow.width*0.5,
                            8 * guiApp.scaleFactor,
                            qsTr("Not a success"),
                            pathResources + pathTheme + "/icons/other/no_icon.png")
            }
        }

        function onWalletMovedSignal(numberMessage)
        {
            if(numberMessage === 1)
            {
                mainWindow.infoItem.showInfo(
                            120 * guiApp.scaleFactor,0,
                            mainWindow.width*0.5,
                            8 * guiApp.scaleFactor,
                            qsTr("Success"),
                            pathResources + pathTheme + "/icons/other/check_icon.png")
            }
            else
            {
                mainWindow.infoItem.showInfo(
                            160 * guiApp.scaleFactor,0,
                            mainWindow.width*0.5,
                            8 * guiApp.scaleFactor,
                            qsTr("Not a success"),
                            pathResources + pathTheme + "/icons/other/no_icon.png")
            }
        }
    }

}
