import QtQuick 2.4
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2
import Qt5Compat.GraphicalEffects
import "../controls"
import "../../"
import "qrc:/widgets"
import "parts"

Page
{
    property alias currentIndex: tabsView.currentIndex

    property string currentStakeToken: "-"
    property string currentMainToken: "-"

    id: dapMasterNodeScreen

    background: Rectangle
    {
        color: currTheme.mainBackground
    }

    DapRectangleLitAndShaded
    {
        anchors.fill: parent
        color: currTheme.secondaryBackground
        radius: currTheme.frameRadius
        shadowColor: currTheme.shadowColor
        lightColor: currTheme.reflectionLight

        contentData:
            Item
        {
            anchors.fill: parent
            visible: modelMasterNode.count > 0

            Rectangle
            {
                height: 42 * guiApp.scaleFactor
                width: parent.width
                color: "transparent"
                ListView
                {
                    id: tabsView
                    height: parent.height
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: updateButton.left
                    orientation: ListView.Horizontal
                    model: modelMasterNode
                    interactive: false

                    delegate:
                    Item
                    {
                        property int textWidth: tabName.implicitWidth
                        property int spacing: 24 * guiApp.scaleFactor
                        property int iconWidth: isMaster ? masterNodeIcon.width + 4 * guiApp.scaleFactor : 0

                        width: textWidth + iconWidth + spacing * 2
                        height: 42 * guiApp.scaleFactor

                        MouseArea
                        {
                            anchors.fill: parent
                            onClicked:
                            {
                                nodeMasterModule.currentNetwork = network
                                nodeMasterModule.currentIndexModel = index
                                currentIndex = index
                                updateTokens()
                                updateMasterNodeData()
                                updateScreenVisibility()
                            }
                        }

                        Text
                        {
                            id: tabName
                            height: parent.height
                            anchors.right: parent.right
                            anchors.rightMargin: spacing
                            anchors.verticalCenter: parent.verticalCenter

                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter

                            color: nodeMasterModule.currentNetwork === network ? currTheme.white : currTheme.gray
                            font: mainFont.dapFont.medium14
                            text: network

                            Behavior on color {ColorAnimation{duration: 200}}
                        }

                        Image
                        {
                            id: masterNodeIcon
                            width: 18 * guiApp.scaleFactor
                            height: 18 * guiApp.scaleFactor
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: spacing
                            source: {
                                if (nodeNotFound) {
                                    return pathResources + pathTheme + "/icons/other/no_icon.svg"
                                } else {
                                    return pathResources + pathTheme + "/icons/navigation/icon_master_node.svg"
                                }
                            }
                            mipmap: true
                            visible: isMaster
                        }
                    }

                    Rectangle
                    {
                        anchors.top: parent.bottom
                        anchors.topMargin: -3 * guiApp.scaleFactor
                        width: modelMasterNode.count > 0 && tabsView.currentItem ? tabsView.currentItem.width : 0
                        height: 2 * guiApp.scaleFactor

                        radius: 8
                        x: modelMasterNode.count > 0 && tabsView.currentItem ? tabsView.currentItem.x : 0
                        z: parent.z + 1
                        color: currTheme.lime

                        Behavior on x {NumberAnimation{duration: 200}}
                        Behavior on width {NumberAnimation{duration: 200}}
                    }
                }

                Text
                {
                    id: progressText
                    anchors.right: updateButton.left
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.rightMargin: 8 * guiApp.scaleFactor
                    color: currTheme.gray
                    font: mainFont.dapFont.medium12
                    text: checkInfoNode.isUpdating ? qsTr("Checking %1... %2/%3").arg(nodeMasterModule.currentNetwork).arg(checkInfoNode.currentStage).arg(checkInfoNode.totalStages) : ""
                    visible: checkInfoNode.isUpdating 
                }

                DapUpdateButton
                {
                    id: updateButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.rightMargin: 8 * guiApp.scaleFactor
                    autoStart: checkInfoNode.isUpdating 
                    visible: modelMasterNode.getObject(nodeMasterModule.currentIndexModel).isMaster || checkInfoNode.isUpdating 
                    onClickUpdate: {
                        nodeMasterModule.updateCurrentNetworkInfo();
                        console.log("Update master node info for current network:", nodeMasterModule.currentNetwork);
                    }
                }

                Rectangle
                {
                    id: tabsBottomline
                    width: parent.width
                    height: 1 * guiApp.scaleFactor
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    color: currTheme.grid
                }
            }

            DapMainMasterNodeScreen
            {
                id: baseScreen
                anchors.fill: parent
                anchors.topMargin: tabsView.height + (16 * guiApp.scaleFactor)
                visible: !modelMasterNode.getObject(nodeMasterModule.currentIndexModel).isMaster
            }

            ScrollView
            {
                id: masterScrollView
                anchors.fill: parent
                anchors.topMargin: tabsView.height
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                // ScrollBar.vertical.policy: ScrollBar.AlwaysOn
                clip: true
                visible: modelMasterNode.getObject(nodeMasterModule.currentIndexModel).isMaster

                contentData:
                    ColumnLayout
                {
                    id: screensContent
                    width: parent.width
                    spacing: 0

                    DapIsMasterNodeScreen
                    {
                        id: masterNodeScreen
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        masterNodeData: modelMasterNode.getObject(nodeMasterModule.currentIndexModel)
                        masterNodeNotFoundPopup: mainWindow.masterNodeNotFoundPopup
                    }
                }
            }
        }
    }

    Component.onCompleted:
    {
        tabsView.currentIndex = nodeMasterModule.currentIndexModel
        updateTokens()
        updateMasterNodeData()
        updateScreenVisibility()
        nodeMasterModule.statusProcessing = true
    }

    Component.onDestruction: 
    {
        nodeMasterModule.statusProcessing = false
    }

    function updateTokens()
    {
        currentMainToken = nodeMasterModule.mainTokenName
        currentStakeToken = nodeMasterModule.stakeTokenName

        baseScreen.updateText()
    }

    function updateScreenVisibility()
    {
        var currentModelObject = modelMasterNode.getObject(nodeMasterModule.currentIndexModel)
        var isMasterNode = currentModelObject ? currentModelObject.isMaster : false
        
        baseScreen.visible = !isMasterNode
        masterScrollView.visible = isMasterNode
        
        if (updateButton) {
            updateButton.visible = isMasterNode || (checkInfoNode && checkInfoNode.isUpdating)
        }
    }

    function updateMasterNodeData()
    {
        if(masterNodeScreen)
        {
            var newData = modelMasterNode.getObject(nodeMasterModule.currentIndexModel)
            // Only update if data actually changed
            if(masterNodeScreen.masterNodeData !== newData)
            {
                masterNodeScreen.masterNodeData = newData
            }
        }
    }

    function changeCurrentWallet(wallet)
    {
        if(wallet !== "") {
            walletModule.setCurrentWallet(wallet)
            walletModule.updateWalletList()
        }
    }
    property int lastModelCount: 0


    Connections
    {
        target: nodeMasterModule

        function onCurrentIndexModelChanged()
        {
            tabsView.currentIndex = nodeMasterModule.currentIndexModel
            updateMasterNodeData()
            updateScreenVisibility()
        }

        function onCurrentNetworkChanged()
        {
            updateTokens()
            changeCurrentWallet(nodeMasterModule.currentWalletName)
            updateMasterNodeData()
            updateScreenVisibility()
        }

        function onMasterNodeModelDataChanged()
        {
            updateTokens()
            updateMasterNodeData()
            updateScreenVisibility()
        }

        function onMasterNodeDataChanged()
        {
            updateTokens()
            updateMasterNodeData()
            updateScreenVisibility()
        }

        function onRegistrationNodeChanged()
        {
            updateTokens()
            updateMasterNodeData()
            updateScreenVisibility()
        }

        function onMasterNodeChanged()
        {
            updateTokens()
            updateMasterNodeData()
            updateScreenVisibility()
        }
    }
}
