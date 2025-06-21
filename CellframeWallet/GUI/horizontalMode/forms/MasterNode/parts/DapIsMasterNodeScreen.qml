import QtQuick 2.4
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.0
import Qt5Compat.GraphicalEffects
import qmlclipboard 1.0
import "qrc:/widgets"
import "../../"
import "qrc:/"

Item
{
    property int textMargins: 16 * guiApp.scaleFactor
    property bool baseInfoShow: true
    property bool secondInfoShow: true
    
    // Property to receive master node data from parent
    property var masterNodeData: ({})

    id: root
    height: baseInfoHeader.height + baseInfoBody.height + (secondInfoShow ? (secondInfoHeader.height + secondInfoBody.height + textMargins*2) : 0) + textMargins*4

    QMLClipboard{
        id: clipboard
    }

    ListModel
    {
        id: nodeInfoModel
    }

    function populateNodeInfoModel()
    {
        nodeInfoModel.clear()
        
        nodeInfoModel.append({
            key: "certHash",
            displayKey: qsTr("Public key:"),
            value: masterNodeData.publicKey || "",
            copy: true
        })
        
        nodeInfoModel.append({
            key: "nodeAddress",
            displayKey: qsTr("Node address:"),
            value: masterNodeData.nodeAddress || "",
            copy: false
        })
        
        nodeInfoModel.append({
            key: "nodeIP",
            displayKey: qsTr("Node IP:"),
            value: masterNodeData.nodeIP || "",
            copy: false
        })
        
        nodeInfoModel.append({
            key: "port",
            displayKey: qsTr("Node port:"),
            value: masterNodeData.nodePort || "",
            copy: false
        })
        
        nodeInfoModel.append({
            key: "stakeValue",
            addKey: "stakeToken",
            displayKey: qsTr("Stake amount:"),
            value: masterNodeData.stakeAmount || "",
            copy: false
        })
        
        nodeInfoModel.append({
            key: "stakeHash",
            displayKey: qsTr("Transaction hash of stake:"),
            value: masterNodeData.stakeHash || "",
            copy: true
        })
        
        nodeInfoModel.append({
            key: "walletName",
            displayKey: qsTr("Wallet name:"),
            value: masterNodeData.walletName || "",
            copy: false
        })
        
        nodeInfoModel.append({
            key: "walletAddress",
            displayKey: qsTr("Wallet address:"),
            value: masterNodeData.walletAddress || "",
            copy: true
        })
    }

    onMasterNodeDataChanged:
    {
        populateNodeInfoModel()
    }

    Component.onCompleted:
    {
        populateNodeInfoModel()
        // Initialize services tabs
        if (servicesTabModel.count > 0)
        {
            servicesTabsView.currentIndex = 0
        }
    }

    // BASE - HEADER
    Rectangle
    {
        id: baseInfoHeader
        height: 40 * guiApp.scaleFactor
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        color: currTheme.mainBackground

        Text
        {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 16 * guiApp.scaleFactor
            font: mainFont.dapFont.medium13
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            text: qsTr("Master Node")
        }

        Text
        {
            anchors.right: copyBtn_all.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 4 * guiApp.scaleFactor
            font: mainFont.dapFont.regular12
            color: currTheme.gray
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignRight
            text: qsTr("Copy node info")
        }

        Item
        {
            id: copyBtn_all
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.right: hideBtn.left
            anchors.rightMargin: 20 * guiApp.scaleFactor
            anchors.verticalCenter: parent.verticalCenter

            DapCopyButton
            {

                anchors.centerIn: parent
                popupText: qsTr("Value copied")
                onCopyClicked: copyFullNodeData()
            }
        }

        Item
        {
            id: hideBtn
            width: 24 * guiApp.scaleFactor
            height: 24 * guiApp.scaleFactor
            anchors.right: parent.right
            anchors.rightMargin: 16 * guiApp.scaleFactor
            anchors.verticalCenter: parent.verticalCenter

            Image
            {
                anchors.fill: parent
                rotation: root.baseInfoShow ? 180 : 0
                source: pathResources + pathTheme + "/icons/other/icon_arrowDown.svg"
                mipmap: true

                sourceSize: Qt.size(24 * guiApp.scaleFactor,24 * guiApp.scaleFactor)

                Behavior on rotation {NumberAnimation{duration: 200}}
            }

            MouseArea
            {
                anchors.fill: parent
                onClicked:
                {
                    root.baseInfoShow = !root.baseInfoShow
                }
            }
        }
    }

    // BASE - BODY
    ListView
    {
        id: baseInfoBody
        height: root.baseInfoShow ? contentHeight : -textMargins*2
        anchors.top: baseInfoHeader.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: textMargins
        spacing: textMargins
        clip: true
        model: nodeInfoModel
        interactive: false
        visible: root.baseInfoShow

        delegate:
            Item
        {
            id: baseInfoItem
            width: parent.width
            height: Math.max(keyText.contentHeight, valueText.contentHeight)

            Text
            {
                id: keyText
                width: 140 * guiApp.scaleFactor
                anchors.left: parent.left
                anchors.top: parent.top
                font: mainFont.dapFont.regular14
                color: currTheme.gray
                wrapMode: Text.WordWrap
                text: displayKey
            }

            Text
            {
                id: valueText
                anchors.left: keyText.right
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: textMargins
                anchors.rightMargin: 8 * guiApp.scaleFactor  + rightAdditional.width
                font: mainFont.dapFont.regular14
                color: currTheme.white
                wrapMode: Text.Wrap
                text: {
                    var text = nodeMasterModule.getMasterNodeDataByNetwork(nodeMasterModule.currentNetwork, key)
                    if(addKey)
                    {
                        text = text + " " + nodeMasterModule.getMasterNodeDataByNetwork(nodeMasterModule.currentNetwork, addKey)
                    }
                    return text
                }
            }

            Item
            {
                id: rightAdditional
                width: copyIcon.visible ? copyIcon.width : unlockItem.visible ? unlockItem.width : 0
                height: 20 * guiApp.scaleFactor
                anchors.top: parent.top
                anchors.right: parent.right

                Item
                {
                    id: copyIcon
                    width: 20 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    anchors.top: parent.top
                    anchors.right: parent.right
                    visible: copy

                    DapCopyButton
                    {
                        anchors.fill: parent
                        width: 20 * guiApp.scaleFactor
                        height: 20 * guiApp.scaleFactor
                        popupText: qsTr("Value copied")
                        onCopyClicked: {
                            clipboard.setText(valueText.text)
                        }
                    }
                }

                Item
                {
                    property string statusProtected: walletModelList.get(walletModule.currentWalletIndex).statusProtected

                    id: unlockItem
                    width: 20 * guiApp.scaleFactor + unlockText.contentWidth + 2 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
                    anchors.top: parent.top
                    anchors.right: parent.right
                    visible: key === "walletName" && unlockItem.statusProtected !== ""

                    Image
                    {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        width: 20 * guiApp.scaleFactor
                        height: 20 * guiApp.scaleFactor
                        source: unlockItem.statusProtected === "non-Active" ?
                                    (unlockArea.containsMouse ? pathResources + pathTheme + "/icons/other/lock_hover_20.svg"   : pathResources + pathTheme + "/icons/other/lock_20.svg")
                                  : (unlockArea.containsMouse ? pathResources + pathTheme + "/icons/other/unlock_hover_20.svg" : pathResources + pathTheme + "/icons/other/unlock_20.svg")
                        mipmap: true
                    }

                    Text
                    {
                        id: unlockText
                        anchors.right: parent.right
                        anchors.top: parent.top
                        font: mainFont.dapFont.regular14
                        color: unlockArea.containsMouse ? currTheme.orange : currTheme.lime
                        text: unlockItem.statusProtected === "non-Active" ? qsTr("Unlock") : qsTr("Lock")
                    }

                    MouseArea
                    {
                        id: unlockArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked:
                        {
                            if(unlockItem.statusProtected === "non-Active")
                            {
                                walletActivatePopup.show(walletModelList.get(walletModule.currentWalletIndex).walletName, false)
                            }
                            else
                            {
                                walletDeactivatePopup.show(walletModelList.get(walletModule.currentWalletIndex).walletName)
                            }
                        }
                    }

                    Connections
                    {
                        target: walletModule

                        function onListWalletChanged()
                        {
                            unlockItem.statusProtected = walletModelList.get(walletModule.currentWalletIndex).statusProtected
                        }
                    }
                }
            }
        }

        Behavior on height {NumberAnimation{duration: 100}}
    }

    // SECOND - HEADER (tabs)
    Rectangle
    {
        id: secondInfoHeader
        visible: false
        height: 0// 42
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: baseInfoBody.bottom
        anchors.topMargin: 16 * guiApp.scaleFactor
        color: currTheme.mainBackground


        ListView
        {
            id: servicesTabsView
            anchors.fill: parent
            orientation: ListView.Horizontal
            model: servicesTabModel
            interactive: false

            onCurrentIndexChanged:
            {
                switch(currentIndex)
                {
                case 0: // Validator
                    secondInfoBody.model = validatorInfoModel
                    break
                // case 1: // VPN
                //     secondInfoView.model = null
                //     break
                // case 2: // DEX
                //     secondInfoView.model = null
                //     break
                }
            }

            delegate:
                Item
            {
                property int textWidth: serviceNameTab.implicitWidth
                property int spacing: 24 * guiApp.scaleFactor

                width: textWidth + spacing * 2
                height: 42 * guiApp.scaleFactor

                MouseArea
                {
                    anchors.fill: parent
                    onClicked: servicesTabsView.currentIndex = index
                }

                Text
                {
                    id: serviceNameTab
                    height: parent.height
                    anchors.right: parent.right
                    anchors.rightMargin: spacing
                    anchors.verticalCenter: parent.verticalCenter

                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter

                    color: servicesTabsView.currentIndex === index ? currTheme.white : currTheme.gray
                    font: mainFont.dapFont.medium14
                    text: name

                    Behavior on color {ColorAnimation{duration: 200}}
                }
            }

            Rectangle
            {
                anchors.top: parent.bottom
                anchors.topMargin: -3 * guiApp.scaleFactor
                width: servicesTabsView.currentItem.width
                height: 2 * guiApp.scaleFactor

                radius: 8
                x: servicesTabsView.currentItem.x
                color: currTheme.lime

                Behavior on x {NumberAnimation{duration: 200}}
                Behavior on width {NumberAnimation{duration: 200}}
            }
        }
    }

    // SECOND - BODY
    ListView
    {
        id: secondInfoBody
        visible: false
        height: 0//contentHeight
        anchors.top: secondInfoHeader.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: textMargins
        spacing: textMargins
        clip: true
        model: validatorInfoModel
        interactive: false

        delegate:
            Item
        {
            id: secondInfoItem
            width: parent.width
            height: Math.max(keyText2.contentHeight, keyText2.contentHeight)

            Text
            {
                id: keyText2
                width: 140 * guiApp.scaleFactor
                anchors.left: parent.left
                anchors.top: parent.top
                font: mainFont.dapFont.regular14
                color: currTheme.gray
                text: displayKey
                wrapMode: Text.WordWrap
            }

            Text
            {
                id: valueText2
                anchors.left: keyText2.right
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: textMargins
                font: mainFont.dapFont.regular14
                color: currTheme.white
                text: nodeMasterModule.validatorData[key]
                wrapMode: Text.Wrap
            }
        }
    }



    ListModel
    {
        id: servicesTabModel
        ListElement
        {
            name: "Validator"
        }
        // ListElement
        // {
        //     name: "VPN"
        // }
        // ListElement
        // {
        //     name: "DEX"
        // }
    }

    ListModel
    {
        id: validatorInfoModel

        ListElement
        {
            key: "availabilityOrder"
            displayKey: qsTr("Availability of order:")
        }
        ListElement
        {
            key: "nodePresence"
            displayKey: qsTr("Node presence in list:")
        }
        ListElement
        {
            key: "nodeWeight"
            displayKey: qsTr("Node weight:")
        }
        ListElement
        {
            key: "nodeStatus"
            displayKey: qsTr("Node status:")
        }
        ListElement
        {
            key: "blocksSigned"
            displayKey: qsTr("Blocks signed:")
        }
        ListElement
        {
            key: "totalRewards"
            displayKey: qsTr("Total Rewards:")
        }
        ListElement
        {
            key: "networksBlocks"
            displayKey: qsTr("Total Blocks in the Network:")
        }
    }

    function copyFullNodeData()
    {
        var text = "";
        for(var i=0; i<nodeInfoModel.count;i++)
        {
            var key = nodeInfoModel.get(i).key
            var addKey = nodeInfoModel.get(i).addKey
            text += nodeInfoModel.get(i).displayKey + nodeMasterModule.getMasterNodeDataByNetwork(nodeMasterModule.currentNetwork, key)
                  + " " + nodeMasterModule.getMasterNodeDataByNetwork(nodeMasterModule.currentNetwork, addKey) + "\n"
        }
        clipboard.setText(text)
    }
}
