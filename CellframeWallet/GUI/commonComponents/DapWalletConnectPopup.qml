import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "qrc:/commonComponents"

/**
 * WalletConnect Popup - centered popup for horizontal mode
 * Uses shared DapWalletConnectContent for the actual UI
 */
Item {
    id: walletConnectPopup
    anchors.fill: parent

    function open() {
        walletConnectPopup.visible = true
    }
    
    function close() {
        walletConnectPopup.visible = false
    }

    Rectangle {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity
        color: currTheme.popup
        opacity: 0.0

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: {}
            onClicked: hide()
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 100
            }
        }
    }

    Rectangle {
        id: popupFrame
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }

        // Adaptive size for vertical mode
        width: Math.min(480 * guiApp.scaleFactor, parent.width - 32 * guiApp.scaleFactor)
        height: Math.min(520 * guiApp.scaleFactor, parent.height - 100 * guiApp.scaleFactor)
        color: currTheme.secondaryBackground
        radius: currTheme.popupRadius

        MouseArea {
            anchors.fill: parent
        }

        // Close button
        HeaderButtonForRightPanels {
            id: closeButton
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 12 * guiApp.scaleFactor
            anchors.rightMargin: 12 * guiApp.scaleFactor
            height: 20 * guiApp.scaleFactor
            width: 20 * guiApp.scaleFactor
            heightImage: 20 * guiApp.scaleFactor
            widthImage: 20 * guiApp.scaleFactor
            normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
            hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"
            z: 10
            onClicked: hide()
        }

            // Header
            Text {
            id: headerText
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 24 * guiApp.scaleFactor
                text: qsTr("Web3 Connect")
                font: mainFont.dapFont.bold18
                color: currTheme.white
            }

        // Shared content
        DapWalletConnectContent {
            id: wcContent
            anchors.fill: parent
            anchors.topMargin: 60 * guiApp.scaleFactor  // Space for header
            anchors.bottomMargin: 16 * guiApp.scaleFactor
            showHeader: false  // Header already shown above
            loaderColor: "#3b82f6"  // Blue for horizontal mode
            
            onCloseRequested: walletConnectPopup.hide()
        }
    }

    function hide() {
        backgroundFrame.opacity = 0.0;
        popupFrame.opacity = 0.0;
        visible = false;
        wcContent.reset();
    }

    function show() {
        visible = true;
        backgroundFrame.opacity = 0.4;
        popupFrame.opacity = 1;
        wcContent.initialize();
    }
}
