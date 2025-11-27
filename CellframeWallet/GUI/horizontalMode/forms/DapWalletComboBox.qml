import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

import "controls"
import "qrc:/widgets"

Item
{
    id: mainItem

    implicitHeight: 45 * guiApp.scaleFactor

    property int rightMarginIndicator: 16 * guiApp.scaleFactor
    property int maximumPopupHeight: 200 * guiApp.scaleFactor

    property alias model: popupListView.model

    property int currentIndex: -1
    property string currentText: displayText
    property int count: popupListView.model ? popupListView.model.count : 0

    property bool popupVisible: false

    property font font: mainFont.dapFont.medium14

    property string mainTextRole: "name"
    property string secondTextRole: "secondname"
    property string imageRole: "status"

    property string defaultText: qsTr("Undefined")

    property string displayText: defaultText

    property color backgroundColorNormal: currTheme.mainBackground
    property color backgroundColorShow: currTheme.mainBackground
    property alias background: background

    property string enabledIcon:""
    property string disabledIcon:""
    property string enabledIconBlack:""
    property string disabledIconBlack:""

    // signal itemSelected(var index)

    onModelChanged:
    {
        print("DapCustomComboBox", "onModelChanged",
              "popupListView.currentIndex", popupListView.currentIndex,
              "name", model.get(walletModule.currentWalletIndex).walletName)

        if (popupListView.currentIndex < 0)
//            displayText = getModelData(0, mainTextRole)
            displayText = defaultText
        else
            displayText = model.get(walletModule.currentWalletIndex).walletName
    }

    onCountChanged:
    {
//        print("DapCustomComboBox", "onCountChanged",
//              "popupListView.currentIndex", popupListView.currentIndex)
        if (popupListView.currentIndex < 0)
            displayText = model.get(0).walletName
        else
            displayText = model.get(walletModule.currentWalletIndex).walletName
    }

    Rectangle
    {
        id: background
        border.width: 0
        anchors.fill: parent

        color: popupVisible ?
                   backgroundColorNormal :
                   backgroundColorShow

        RowLayout
        {
            anchors.fill: parent
            anchors.leftMargin: rightMarginIndicator
            anchors.rightMargin: rightMarginIndicator

            Text
            {
                id: mainTextItem
                Layout.fillWidth: true

                text: mainItem.displayText
                font: mainItem.font
                color: popupVisible ?
                           currTheme.gray : currTheme.white
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }

            Image
            {
                id: indicator
                source: pathResources + pathTheme + "/icons/other/icon_arrowDown.svg"
                rotation: popupVisible ? 180 : 0
                mipmap: true

                Behavior on rotation
                {
                    NumberAnimation
                    {
                        duration: 200
                    }
                }
            }
        }
    }

    CustomDropShadow
    {
        visible: popupVisible
        anchors.fill: background
        horizontalOffset: currTheme.hOffset
        verticalOffset: currTheme.vOffset
        shadowColor: currTheme.shadowColor
        source: background
    }

    MouseArea
    {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        onPressed:
        {
            popupVisible = !popupVisible

            popup.visible = popupVisible

            if (popupVisible)
            {
                popupListView.positionViewAtIndex(
                            currentIndex, ListView.Contain)
            }
        }
    }

    Popup
    {
        id: popup

        scale: guiApp.scaleFactor

        x: -width*(1/scale-1)*0.5
        y: mainItem.height - height*(1/scale-1)*0.5

        width: mainItem.width

        height: popupListView.contentHeight < maximumPopupHeight ?
                    popupListView.contentHeight : maximumPopupHeight

        padding: 0

        onVisibleChanged:
        {
            if (!mouseArea.containsMouse &&
                visible === false && popupVisible === true)
                popupVisible = false
        }

        Rectangle
        {
            id: popupBackground
            width: mainItem.width
            height: parent.height
            color: currTheme.mainBackground
            border.width: 1
            border.color: currTheme.mainBackground

            ScrollView
            {
                id: scrollView
                anchors.fill: parent
                contentHeight: popupListView.height
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: popupListView.contentHeight < maximumPopupHeight + popupBackground.border.width*2 ? ScrollBar.AlwaysOff : ScrollBar.AlwaysOn
                clip: true

                contentData:
                ListView
                {
                    id: popupListView
                    x: popupBackground.border.width
                    y: popupBackground.border.width
                    width: mainItem.width - popupBackground.border.width*2
                    implicitHeight: contentHeight

                    delegate:
                    Rectangle
                    {
                        id: menuDelegate
                        width: mainItem.width
                        height: 40
                        color: (area.containsMouse || outdatedMouseArea.containsMouse) ?
                                   currTheme.lime :
                                   currTheme.mainBackground


                        MouseArea
                        {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            propagateComposedEvents: true
                            acceptedButtons: Qt.LeftButton
                            onClicked: function(mouse)
                            {
                                popupListView.currentIndex = index
                                popup.visible = false
                                walletModule.setCurrentWallet(walletName)
                                displayText = walletName;
                            }
                        }

                        RowLayout
                        {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16

                            Text
                            {
                                Layout.fillWidth: true
                                text: walletName
                                color: (area.containsMouse || outdatedMouseArea.containsMouse) ?
                                           currTheme.boxes :
                                           currTheme.white
                                font: mainItem.font
                                elide: Text.ElideRight
                                verticalAlignment: Text.AlignVCenter
                            }

                            // Outdated icon
                            Rectangle {
                                id: outdatedIcon
                                Layout.alignment: Qt.AlignRight
                                Layout.rightMargin: 6 * guiApp.scaleFactor
                                width: 24 * guiApp.scaleFactor
                                height: 24 * guiApp.scaleFactor
                                radius: 4
                                color: "transparent"
                                visible: isSignatureOutdated

                                Item {
                                    id: warningIconContainer
                                    width: 24 * guiApp.scaleFactor
                                    height: 24 * guiApp.scaleFactor
                                    
                                    // Normal warning icon
                                    DapImageRender {
                                        id: warningIcon
                                        anchors.fill: parent
                                        source: pathResources + pathTheme + "/icons/other/warning.svg"
                                        sourceSize.width: 24 * guiApp.scaleFactor
                                        sourceSize.height: 24 * guiApp.scaleFactor
                                        visible: !(area.containsMouse || outdatedMouseArea.containsMouse)
                                    }
                                    
                                    // Hovered warning icon with color tint
                                    DapImageRender {
                                        id: warningIconHovered
                                        anchors.fill: parent
                                        source: pathResources + pathTheme + "/icons/other/warning_black.svg"
                                        sourceSize.width: 24 * guiApp.scaleFactor
                                        sourceSize.height: 24 * guiApp.scaleFactor
                                        visible: area.containsMouse || outdatedMouseArea.containsMouse
                                    }
                                }

                                MouseArea {
                                    id: outdatedMouseArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    propagateComposedEvents: true
                                    preventStealing: true
                                    onClicked: {
                                        popup.visible = false;
                                        popupVisible = false;
                                        if (walletOutdatedChecker) 
                                        {
                                            walletOutdatedChecker.reshowPopup()
                                        }
                                    }

                                    DapCustomToolTip {
                                        visible: outdatedMouseArea.containsMouse
                                        contentText: qsTr("Outdated signature!")
                                        backgroundToolTip.color: currTheme.red
                                        onVisibleChanged: updatePos()
                                        bottomRect.visible: false
                                    }
                                }
                            }

                            // Wallet origin icon (Node/Migrated/App)
                            Item {
                                id: originIconContainer
                                Layout.alignment: Qt.AlignRight
                                Layout.rightMargin: 6 * guiApp.scaleFactor
                                width: 18 * guiApp.scaleFactor
                                height: 18 * guiApp.scaleFactor
                                visible: true

                                property string originIconSource: isNodeWallet 
                                    ? pathResources + pathTheme + "/icons/other/node_circle.svg"
                                    : (isMigrate 
                                        ? pathResources + pathTheme + "/icons/other/migrate_circle.svg"
                                        : pathResources + pathTheme + "/icons/other/wallet_circle.svg")

                                property string originTooltipText: isNodeWallet 
                                    ? qsTr("Node internal")
                                    : (isMigrate 
                                        ? qsTr("Migrated")
                                        : qsTr("Cellframe-wallet internal"))

                                DapImageRender {
                                    id: originIcon
                                    anchors.fill: parent
                                    source: originIconContainer.originIconSource
                                    sourceSize.width: 18 * guiApp.scaleFactor
                                    sourceSize.height: 18 * guiApp.scaleFactor
                                    visible: !(area.containsMouse || outdatedMouseArea.containsMouse)
                                }

                                DapImageRender {
                                    id: originIconHovered
                                    anchors.fill: parent
                                    source: originIconContainer.originIconSource
                                    sourceSize.width: 18 * guiApp.scaleFactor
                                    sourceSize.height: 18 * guiApp.scaleFactor
                                    visible: area.containsMouse || outdatedMouseArea.containsMouse
                                }

                                MouseArea {
                                    id: originMouseArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    propagateComposedEvents: true

                                    DapCustomToolTip {
                                        visible: originMouseArea.containsMouse
                                        contentText: originIconContainer.originTooltipText
                                        onVisibleChanged: updatePos()
                                        bottomRect.visible: false
                                    }
                                }
                            }

                            Item {
                                id: statusIconContainer
                                Layout.alignment: Qt.AlignRight
                                Layout.rightMargin: 6 * guiApp.scaleFactor
                                width: 24 * guiApp.scaleFactor
                                height: 24 * guiApp.scaleFactor
                                visible: statusProtected === "" ? false : true
                                
                                // Normal icon
                                DapImageRender {
                                    id: statusIcon
                                    anchors.fill: parent
                                    source: statusProtected === "Active" ?  enabledIcon : disabledIcon
                                    sourceSize.width: 24 * guiApp.scaleFactor
                                    sourceSize.height: 24 * guiApp.scaleFactor
                                    visible: !(area.containsMouse || outdatedMouseArea.containsMouse)
                                }
                                
                                // Hovered icon with color tint
                                DapImageRender {
                                    id: statusIconHovered
                                    anchors.fill: parent
                                    source: statusProtected === "Active" ? enabledIconBlack : disabledIconBlack
                                    sourceSize.width: 24 * guiApp.scaleFactor
                                    sourceSize.height: 24 * guiApp.scaleFactor
                                    visible: area.containsMouse || outdatedMouseArea.containsMouse
                                }
                            }
                        }
                    }
                }
            }
        }

        CustomDropShadow
        {
            visible: popupVisible
            anchors.fill: popupBackground
            horizontalOffset: currTheme.hOffset
            verticalOffset: currTheme.vOffset
            shadowColor: currTheme.shadowColor
            source: popupBackground
        }
    }

    function setCurrentIndex(index)
    {
        // Check and fix different between models
        //if(logicWallet.modelSize !== popupListView.count) logicWallet.modelSize = popupListView.count
        if(popupListView.count !== walletModelList.count) {
            console.log("[BrokenWallet]", "setCurrentIndex.", "Different models. Repeat wallets request.", "spinner ON")
            dashboardTab.state = "WALLETDEFAULT"
//            logicWallet.spiner = true
        } else {
            console.log("[BrokenWallet]", "setCurrentIndex.", "Models is equal.", "spinner OFF")
//            logicWallet.spiner = false
        }

        popupListView.currentIndex = index
        mainItem.currentIndex = index
    }
}
