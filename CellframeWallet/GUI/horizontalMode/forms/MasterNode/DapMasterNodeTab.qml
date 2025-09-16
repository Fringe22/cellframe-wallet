import QtQuick 2.4
import QtQml
import QtQuick.Controls
import "qrc:/"
import "../../"
import "../controls"
import "qrc:/widgets"
import "RightPanel"
import "."

DapPage {

    readonly property string startMasterNodePanel:  pathForms + "/MasterNode/RightPanel/DapStartMasterNodeRightPanel.qml"
    readonly property string loaderMasterNodePanel:  pathForms + "/MasterNode/RightPanel/DapLoaderMasterNodeRightPanel.qml"
    readonly property string ordersMasterNodePanel:  pathForms + "/MasterNode/RightPanel/DapOrdersMasterNodeRightPanel.qml"
    readonly property string createMasterNodeDone: pathForms + "/MasterNode/RightPanel/DapCreateMasterNodeDone.qml"
    readonly property string lastActionsMasterNode: pathForms + "/MasterNode/RightPanel/DapLastActionsMasterNode.qml"
    readonly property string baseMasterNodePanel: pathForms + "/MasterNode/RightPanel/DapBaseMasterNodeRightPanel.qml"
    readonly property string orderCreateMasterNodePanel: pathForms + "/MasterNode/RightPanel/DapCreateOrderMasterNode.qml"

    // Track current right panel state to avoid unnecessary switches
    property string currentPanelType: "unknown"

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
        currentPanelType = "unknown"
        updateRightPanelState()
    }

    function updateRightPanelState()
    {
        var targetPanelType = ""
        var targetPanel = ""
        
        if(nodeMasterModule.isMasterNode)
        {
            targetPanelType = "base"
            targetPanel = baseMasterNodePanel
        }
        else if(nodeMasterModule.isSandingDataStage && nodeMasterModule.currentNetwork === nodeMasterModule.getDataRegistration("network"))
        {
            targetPanelType = "done" 
            targetPanel = createMasterNodeDone
        }
        else if(nodeMasterModule.creationStage > 0 && nodeMasterModule.currentNetwork === nodeMasterModule.getDataRegistration("network"))
        {
            targetPanelType = "loader"
            targetPanel = loaderMasterNodePanel
        }
        else if(nodeMasterModule.isRegistrationNode && nodeMasterModule.currentNetwork === nodeMasterModule.getDataRegistration("network"))
        {
            targetPanelType = "loader"
            targetPanel = loaderMasterNodePanel
        }
        else
        {
            targetPanelType = "base"
            targetPanel = baseMasterNodePanel
        }
        
        if(currentPanelType !== targetPanelType)
        {
            currentPanelType = targetPanelType
            dapRightPanel.push(targetPanel)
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
            updateRightPanelState()
        }

        function onCreationStageChanged()
        {
            updateRightPanelState()
        }

        function onMasterNodeModelDataChanged()
        {
            updateRightPanelState()
        }

        function onMasterNodeDataChanged()
        {
            updateRightPanelState()
        }

        function onCurrentNetworkChanged()
        {
            updateRightPanelState()
            nodeMasterModule.clearCertificate();
        }

        function onMasterNodeCreated()
        {
            updateRightPanelState()
        }

        function onFullStageListUpdate()
        {
            updateRightPanelState()
        }

        function onIsStartRegistrationChanged()
        {
            updateRightPanelState()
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
