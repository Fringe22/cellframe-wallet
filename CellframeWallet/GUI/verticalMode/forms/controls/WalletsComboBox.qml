import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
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
    property int count: popupListView.model.count

    property font font: mainFont.dapFont.medium14

    property string mainTextRole: "name"
    property string secondTextRole: "secondname"
    property string imageRole: "status"

    property string defaultText: qsTr("Undefined")

    property string displayText: defaultText

    property color backgroundColor: currTheme.secondaryBackground

    property string enabledIcon:""
    property string enabledIconHover:""
    property string disabledIcon:""
    property string disabledIconHover:""
    property string addPassIcon:""
    property string addPassIconHover:""

    signal itemSelected(var index)

    onModelChanged: updateDisplayText()
    onCountChanged: updateDisplayText()

    function updateDisplayText()
    {
        var currentWallet = walletModule.getCurrentWalletName()
        displayText = currentWallet !== "" ? currentWallet : defaultText;
    }

    Rectangle
    {
        id: background
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 45 * guiApp.scaleFactor

        color: "transparent"

        RowLayout
        {
            anchors.fill: parent
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.rightMargin: rightMarginIndicator
            spacing: 8 * guiApp.scaleFactor

            Item{
                Layout.fillWidth: true
            }

            Text
            {
                Layout.maximumWidth: 250 * guiApp.scaleFactor
                Layout.leftMargin: 28 * guiApp.scaleFactor
                id: mainTextItem

                text: mainItem.displayText
                font: mainItem.font
                color: popup.visible ?
                           currTheme.gray : currTheme.white
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }

            DapImageRender
            {
                id: indicator
                source: pathResources + pathTheme + "/icons/other/icon_arrowDown.svg"
                sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor);
                rotation: popup.visible ? 180 : 0

                Behavior on rotation
                {
                    NumberAnimation
                    {
                        duration: 200
                    }
                }
            }
            Item{
                Layout.fillWidth: true
            }
        }
    }

    MouseArea
    {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true

        onPressed:
        {
            popup.visible = !popup.visible

            if (popup.visible) {
                popupListView.positionViewAtIndex(currentIndex, ListView.Contain)
            }
        }
    }

    Popup
    {
        id: popup

        x: 0
        y: mainItem.height
        width: popupBackground.width
        height: popupBackground.height
        padding: 0
        modal: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

        background: Item {}

        contentData: Rectangle
        {
            id: popupBackground
            width: mainItem.width
            height: popupListView.height + border.width * 2 + buttonItem.height
            color: currTheme.secondaryBackground
            radius: 4
            border.width: 1 * guiApp.scaleFactor
            border.color: currTheme.secondaryBackground

            ListView
            {
                id: popupListView
                x: popupBackground.border.width
                y: popupBackground.border.width
                width: mainItem.width - popupBackground.border.width * 2
                implicitHeight: Math.min(contentHeight, maximumPopupHeight)
                clip: true

                ScrollIndicator.vertical: ScrollIndicator { }

                delegate: Rectangle
                {
                    id: menuDelegate
                    width: mainItem.width - 2 * guiApp.scaleFactor
                    height: 40 * guiApp.scaleFactor
                    color: (area.containsMouse || outdatedMouseArea.containsMouse) ? currTheme.lime : currTheme.secondaryBackground

                    // Cache model data access for better performance
                    readonly property string itemText: walletName || ""
                    readonly property string itemSecondText: getModelData(index, secondTextRole)
                    readonly property bool itemVisible: statusProtected !== ""
                    readonly property bool itemOutdated: signature !== "" && isSignatureOutdated && (statusProtected === "Active" || statusProtected === "")
                    readonly property bool itemSignatureVisible: signature !== "" && (statusProtected === "Active" || statusProtected === "")
                    readonly property string itemSignature: signature || ""

                    MouseArea
                    {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        propagateComposedEvents: true
                        acceptedButtons: Qt.LeftButton
                        onClicked: function(mouse) {
                            popupListView.currentIndex = index
                            popup.visible = false
                            itemSelected(index)
                        }
                    }

                    RowLayout
                    {
                        anchors.fill: parent
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor

                        Text
                        {
                            Layout.fillWidth: true
                            text: menuDelegate.itemText
                            color: (area.containsMouse || outdatedMouseArea.containsMouse) ? currTheme.mainBackground : currTheme.white
                            font: mainItem.font
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        Text
                        {
                            text: menuDelegate.itemSecondText
                            color: currTheme.gray
                            font.family: mainItem.font.family
                            font.pointSize: mainItem.font.pointSize - 3
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        // Outdated icon
                        Item {
                            Layout.alignment: Qt.AlignRight
                            width: 24 * guiApp.scaleFactor
                            height: 24 * guiApp.scaleFactor
                            visible: menuDelegate.itemOutdated

                            DapImageRender {
                                id: outdatedIcon
                                anchors.centerIn: parent
                                source: pathResources + pathTheme + "/icons/other/warning.svg"
                                sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                                visible: !(area.containsMouse || outdatedMouseArea.containsMouse)
                            }

                            DapImageRender {
                                id: outdatedIconBlack
                                anchors.centerIn: parent
                                source: pathResources + pathTheme + "/icons/other/warning_black.svg"
                                sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                                visible: area.containsMouse || outdatedMouseArea.containsMouse
                            }

                            MouseArea {
                                id: outdatedMouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                propagateComposedEvents: true
                                preventStealing: true
                                onClicked: {
                                    if (menuDelegate.itemOutdated) {
                                        popup.visible = false;
                                        if (walletOutdatedChecker) 
                                        {
                                            walletOutdatedChecker.reshowPopup()
                                        }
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
                                anchors.centerIn: parent
                                source: originIconContainer.originIconSource
                                sourceSize: Qt.size(18 * guiApp.scaleFactor, 18 * guiApp.scaleFactor)
                                visible: !(area.containsMouse || outdatedMouseArea.containsMouse)
                            }

                            DapImageRender {
                                id: originIconHovered
                                anchors.centerIn: parent
                                source: originIconContainer.originIconSource
                                sourceSize: Qt.size(18 * guiApp.scaleFactor, 18 * guiApp.scaleFactor)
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
                            width: 32 * guiApp.scaleFactor
                            height: menuDelegate.height

                            Rectangle
                            {
                                property bool containsMouse: activeArea.containsMouse

                                id: walletActiveStatus
                                anchors.centerIn: parent
                                width: 32 * guiApp.scaleFactor
                                height: 32 * guiApp.scaleFactor
                                color: containsMouse ? currTheme.thirdBackground : currTheme.mainBackground
                                radius: 4 * guiApp.scaleFactor

                                Image {
                                    id: statusIcon
                                    anchors.centerIn: parent
                                    source: walletActiveStatus.setSourceStatus()
                                    sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                                }

                                function setSourceStatus()
                                {

                                    if(statusProtected === "Active")
                                        return containsMouse ? enabledIconHover : enabledIcon
                                    else if(statusProtected === "non-Active")
                                        return containsMouse ? disabledIconHover : disabledIcon
                                    else if(statusProtected === "")
                                        return containsMouse ? addPassIconHover : addPassIcon
                                    else
                                        return ""
                                }
                            }

                            MouseArea
                            {
                                id: activeArea
                                anchors.fill: parent
                                hoverEnabled: true

                                onClicked:
                                {
                                    if(statusProtected === "Active")
                                        dapBottomPopup.showDeactivateWallet(menuDelegate.itemText)
                                    else if(statusProtected === "non-Active")
                                        dapBottomPopup.showActivateWallet(menuDelegate.itemText, false)
                                    else if(statusProtected === "")
                                        dapBottomPopup.showCreatePassword(menuDelegate.itemText)

                                    popup.close()
                                }
                            }
                        }

                    }
                }

                onCurrentIndexChanged: /* no call*/
                {
                    displayText = getModelData(currentIndex, mainTextRole)
                    mainItem.currentIndex = currentIndex
                }

            }

            Item
            {
                id: buttonItem
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 64 * guiApp.scaleFactor
                width: parent.width

                Rectangle
                {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: 1 * guiApp.scaleFactor
                    color: "#1E1E1E" //todo: update to primary black
                }

                DapButton {
                    anchors.fill: parent
                    anchors.margins: 14 * guiApp.scaleFactor
                    height: 36 * guiApp.scaleFactor
                    hoverEnabled: true

                    textButton: qsTr("Wallet Controls")
                    enabled: modulesController.nodeIsConnected

                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    onClicked: {
                        dapBottomPopup.show(pathForms + "/controls/DapWalletSettingsBottomScreen.qml");
                        popup.close()
                    }
                }
            }
        }

        DropShadow
        {
            visible: popup.visible
            anchors.fill: popupBackground
            horizontalOffset: 0
            verticalOffset: 4
            radius: 5
            color: "#000000"
            source: popupBackground
            samples: 10
            cached: true
            opacity: 0.24
        }
    }

    function getModelData(index, role) {
        return (count > 0 && model.get && model.get(index) && model.get(index)[role]) 
               ? model.get(index)[role] 
               : ""
    }

    function setCurrentIndex(index) {
        if (index >= 0 && index < count) {
            popupListView.currentIndex = index
            mainItem.currentIndex = index
        }
    }

    function getSignatureIcon(signature) {
        if (!signature) return "";
        switch (signature) {
            case "sig_dil":
                return pathResources + pathTheme + "/icons/other/sign_di.svg"
            case "sig_picnic":
                return pathResources + pathTheme + "/icons/other/sign_pi.svg"
            case "sig_sphincs":
                return pathResources + pathTheme + "/icons/other/sign_sp.svg"
            case "sig_falcon":
                return pathResources + pathTheme + "/icons/other/sign_fa.svg"
            case "sig_bliss":
                return pathResources + pathTheme + "/icons/other/sign_bl.svg"
            case "sig_tesla":
                return pathResources + pathTheme + "/icons/other/sign_te.svg"
            case "sig_multi_chained":
                return pathResources + pathTheme + "/icons/other/sign_m.svg"
            default:
                return "";
        }
    }
}
