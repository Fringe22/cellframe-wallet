import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/commonComponents"

/**
 * WalletConnect Drawer - sliding panel from left for vertical mode
 * Uses shared DapWalletConnectContent for the actual UI
 */
Drawer {
    id: drawer
    edge: Qt.LeftEdge
    dragMargin: 0

    Overlay.modal: Rectangle {
        color: "#A017171A"
    }

    background: Rectangle {
        color: currTheme.secondaryBackground
        radius: 16 * guiApp.scaleFactor
        
        // Fill corners on the right side
        Rectangle {
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.top: parent.top
            anchors.left: parent.left
            color: currTheme.secondaryBackground
        }
        Rectangle {
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            color: currTheme.secondaryBackground
        }
        Rectangle {
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            color: currTheme.secondaryBackground
        }
    }

    // Shared content with header
    DapWalletConnectContent {
        id: wcContent
        anchors.fill: parent
        topPadding: isMobile ? SAFE_AREA_TOP : 0
        showHeader: true  // Show header with icon and status
        loaderColor: "#DBFF71"  // Lime for vertical mode
        
        onCloseRequested: drawer.close()
                                    }

    onOpened: {
        wcContent.initialize()
                }

    onClosed: {
        wcContent.reset()
                }
}
