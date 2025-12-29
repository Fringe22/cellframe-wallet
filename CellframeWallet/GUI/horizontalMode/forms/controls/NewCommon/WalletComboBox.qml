import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"

ComboBox
{
    id: control

    // Wallet module integration
    property alias walletModel: control.model
    property string defaultText: qsTr("Main Wallet")
    property string emptyText: qsTr("No wallets")
    property bool hasWallets: control.model && control.model.count > 0

    // Style properties
    property color backgroundColor: currTheme.secondaryBackground
    property color backgroundColorHover: currTheme.thirdBackground
    property color textColor: currTheme.white
    property color iconColor: currTheme.gray

    // Icons for wallet status
    property string enabledIcon: pathResources + pathTheme + "/icons/other/icon_activate.svg"
    property string disabledIcon: pathResources + pathTheme + "/icons/other/icon_deactivate.svg"
    property string enabledIconBlack: pathResources + pathTheme + "/icons/other/unlock_black.svg"
    property string disabledIconBlack: pathResources + pathTheme + "/icons/other/lock_black.svg"

    implicitWidth: 129 * pt
    implicitHeight: 48 * pt
    leftPadding: 16 * pt
    rightPadding: 34 * pt  // 16 (edge) + 12 (indicator) + 6 (spacing)

    font: mainFont.dapFont.medium14

    displayText: hasWallets ? (walletModule.currentWalletName || defaultText) : emptyText

    textRole: "walletName"

    // Background
    background: Rectangle
    {
        color: control.hovered || control.popup.visible 
               ? control.backgroundColorHover 
               : control.backgroundColor
        radius: 12 * pt

        Behavior on color
        {
            ColorAnimation { duration: 150 }
        }
    }

    // Content
    contentItem: Text
        {
            text: control.displayText
            font: control.font
            color: control.textColor
            elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

    // Arrow indicator
    indicator: Canvas
        {
        id: arrowCanvas
        x: control.width - width - 16 * pt
        y: (control.height - height) / 2
            width: 12 * pt
            height: 12 * pt
                rotation: control.popup.visible ? 180 : 0

                Behavior on rotation
                {
                    NumberAnimation { duration: 200 }
                }

                onPaint:
                {
                    var ctx = getContext("2d")
                    ctx.reset()
                    ctx.fillStyle = control.iconColor
                    ctx.beginPath()
            // Arrow triangle centered in 12x12 canvas
            ctx.moveTo(2, 4)
            ctx.lineTo(width / 2, height - 4)
            ctx.lineTo(width - 2, 4)
                    ctx.closePath()
                    ctx.fill()
                }

                Component.onCompleted: requestPaint()

                Connections
                {
                    target: control.popup
                    function onVisibleChanged() { arrowCanvas.requestPaint() }
                }
            }

    // Delegate for popup items
    delegate: ItemDelegate
    {
        id: delegateItem
        width: ListView.view.width
        height: 48 * pt
        hoverEnabled: true

        required property int index
        required property var model

        property bool isSelected: control.currentIndex === delegateItem.index
        property bool useActiveStyle: delegateItem.hovered || delegateItem.isSelected

        contentItem: RowLayout
        {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16 * pt
            anchors.rightMargin: 16 * pt
            spacing: 8 * pt

            Text
            {
                Layout.alignment: Qt.AlignVCenter
                Layout.fillWidth: true
                Layout.rightMargin: 8 * pt
                verticalAlignment: Text.AlignVCenter
                text: delegateItem.model.walletName || ""
                font: control.font
                color: delegateItem.useActiveStyle
                       ? currTheme.mainBackground 
                       : control.textColor
                elide: Text.ElideRight
            }

            // Outdated warning icon
            Image
            {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 20 * pt
                Layout.preferredHeight: 20 * pt
                Layout.rightMargin: statusIcon.visible ? 0 : 8 * pt
                visible: delegateItem.model.isSignatureOutdated || false
                source: delegateItem.useActiveStyle
                        ? pathResources + pathTheme + "/icons/other/warning_black.svg"
                        : pathResources + pathTheme + "/icons/other/warning.svg"
                sourceSize: Qt.size(20 * pt, 20 * pt)
                mipmap: true
            }

            // Status icon (locked/unlocked)
            Image
            {
                id: statusIcon
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 20 * pt
                Layout.preferredHeight: 20 * pt
                Layout.rightMargin: 8 * pt
                visible: (delegateItem.model.statusProtected || "") !== ""
                source: {
                    var isActive = delegateItem.model.statusProtected === "Active"
                    if (delegateItem.useActiveStyle)
                        return isActive ? control.enabledIconBlack : control.disabledIconBlack
                    else
                        return isActive ? control.enabledIcon : control.disabledIcon
                }
                sourceSize: Qt.size(20 * pt, 20 * pt)
                mipmap: true
            }
        }

        background: Rectangle
        {
            color: delegateItem.useActiveStyle
                   ? currTheme.lime 
                   : currTheme.secondaryBackground
        }

        onClicked:
        {
            control.currentIndex = delegateItem.index
            walletModule.setCurrentWallet(delegateItem.model.walletName)
            control.popup.close()
        }
    }

    // Popup
    popup: Popup
    {
        y: control.height + 4 * pt
        x: 0
        width: control.width + 110 * pt
        implicitHeight: Math.min(contentItem.implicitHeight + topPadding + bottomPadding, 304 * pt)
        topPadding: 8 * pt
        bottomPadding: 8 * pt
        leftPadding: 0
        rightPadding: 0

        onOpened:
        {
            if (control.currentIndex >= 0)
            {
                popupListView.positionViewAtIndex(control.currentIndex, ListView.Center)
            }
        }

        contentItem: ListView
        {
            id: popupListView
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.currentIndex

            ScrollBar.vertical: ScrollBar
            {
                policy: ScrollBar.AsNeeded
                width: 6 * pt
                contentItem: Rectangle
                {
                    implicitWidth: 4 * pt
                    radius: 2 * pt
                    color: currTheme.gray
                }
            }
        }

        background: Rectangle
        {
            color: currTheme.secondaryBackground
            radius: 12 * pt

            layer.enabled: true
            layer.effect: DropShadow
            {
                horizontalOffset: 0
                verticalOffset: 4 * pt
                radius: 12 * pt
                samples: 25
                color: "#40000000"
            }
        }
    }

    // Sync with wallet module
    Connections
    {
        target: walletModule

        function onCurrentWalletChanged()
        {
            control.displayText = control.hasWallets ? (walletModule.currentWalletName || control.defaultText) : control.emptyText
        }

        function onWalletsModelChanged()
        {
            control.displayText = control.hasWallets ? (walletModule.currentWalletName || control.defaultText) : control.emptyText
        }

        function onListWalletChanged()
        {
            control.displayText = control.hasWallets ? (walletModule.currentWalletName || control.defaultText) : control.emptyText
        }

        function onWalletOperationSuccess(message) {
            mainWindow.showInfoNotification(message, "check_icon.png");
        }

        function onWalletOperationError(error) {
            mainWindow.showInfoNotification(error, "no_icon.png");
        }
    }

    Component.onCompleted:
    {
        if (walletModule.currentWalletIndex >= 0)
        {
            currentIndex = walletModule.currentWalletIndex
        }
    }
}











