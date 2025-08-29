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
    property string disabledIcon:""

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
            height: popupListView.height + border.width * 2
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
                    color: area.containsMouse ? currTheme.lime : currTheme.secondaryBackground

                    // Cache model data access for better performance
                    readonly property string itemText: walletName || ""
                    readonly property string itemSecondText: getModelData(index, secondTextRole)
                    readonly property bool itemVisible: statusProtected !== ""
                    readonly property bool itemOutdated: signature !== "" && isSignatureOutdated && (statusProtected === "Active" || statusProtected === "")
                    readonly property bool itemSignatureVisible: signature !== "" && (statusProtected === "Active" || statusProtected === "")
                    readonly property string itemSignature: signature || ""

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
                            color: area.containsMouse ? currTheme.mainBackground : currTheme.white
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

                                ColorOverlay {
                                    anchors.fill: outdatedIcon
                                    source: outdatedIcon
                                    visible: area.containsMouse
                                    color: currTheme.mainBackground
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    if (menuDelegate.itemOutdated) {
                                        popup.visible = false;
                                        outdatedWalletsPopupVertical.show();
                                    }
                                }
                            }
                        }

                        // Items signature
                        Item {
                            Layout.alignment: Qt.AlignRight
                            width: 24 * guiApp.scaleFactor
                            height: 24 * guiApp.scaleFactor
                            visible: menuDelegate.itemSignatureVisible

                            DapImageRender {
                                id: signatureIcon
                                anchors.centerIn: parent
                                source: getSignatureIcon(menuDelegate.itemSignature)
                                sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)

                                ColorOverlay {
                                    anchors.fill: signatureIcon
                                    source: signatureIcon
                                    visible: area.containsMouse
                                    color: currTheme.mainBackground
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    if (menuDelegate.itemSignatureVisible) {
                                        popup.visible = false;
                                        outdatedWalletsPopupVertical.show();
                                    }
                                }
                            }
                        }

                        DapImageRender {
                            id: statusIcon
                            visible: menuDelegate.itemVisible
                            source: statusProtected === "Active" ? enabledIcon : disabledIcon
                            sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)

                            ColorOverlay {
                                anchors.fill: statusIcon
                                source: statusIcon
                                visible: area.containsMouse
                                color: currTheme.mainBackground
                            }
                        }
                    }

                    MouseArea
                    {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        propagateComposedEvents: true
                        acceptedButtons: Qt.LeftButton
                        onClicked: function(mouse) {
                            // Check if click is in outdated icon area - ignore it
                            if (menuDelegate.itemOutdated && outdatedIcon.visible) {
                                var outdatedIconPos = outdatedIcon.mapToItem(area, 0, 0);
                                var isInsideOutdatedIcon = mouse.x >= outdatedIconPos.x && mouse.x <= outdatedIconPos.x + outdatedIcon.width &&
                                    mouse.y >= outdatedIconPos.y && mouse.y <= outdatedIconPos.y + outdatedIcon.height

                                if (isInsideOutdatedIcon) {
                                    mouse.accepted = false;
                                    return;
                                }
                            }

                            // Check if click is in signature icon area - ignore it
                            if (menuDelegate.itemSignatureVisible && signatureIcon.visible) {
                                var signatureIconPos = signatureIcon.mapToItem(area, 0, 0);
                                var isInsideSignatureIcon = mouse.x >= signatureIconPos.x && mouse.x <= signatureIconPos.x + signatureIcon.width &&
                                    mouse.y >= signatureIconPos.y && mouse.y <= signatureIconPos.y + signatureIcon.height

                                if (menuDelegate.itemOutdated && isInsideSignatureIcon) {
                                    mouse.accepted = false;
                                    return;
                                }
                            }

                            popupListView.currentIndex = index
                            popup.visible = false
                            itemSelected(index)
                        }
                    }
                }

                onCurrentIndexChanged: /* no call*/
                {
                    displayText = getModelData(currentIndex, mainTextRole)
                    mainItem.currentIndex = currentIndex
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
                return pathResources + pathTheme + "/icons/other/sign_di.svg";
            case "sig_picnic":
                return pathResources + pathTheme + "/icons/other/sign_pi.svg";
            case "sig_falcon":
                return pathResources + pathTheme + "/icons/other/sign_fa.svg";
            case "sig_sphincs":
                return pathResources + pathTheme + "/icons/other/sign_sp.svg";
            case "sig_multi_chained":
                return pathResources + pathTheme + "/icons/other/sign_m.svg";
            default:
                return "";
        }
    }
}
