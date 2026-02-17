import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/commonComponents"

/**
 * WalletConnect Drawer - adaptive sliding panel
 * 
 * - Vertical mode: slides from LEFT, full width
 * - Horizontal mode: slides from RIGHT, 350px width (right panel area)
 * 
 * Uses shared DapWalletConnectContent for the actual UI
 */
Drawer {
    id: drawer
    
    // UI mode detection (vertical vs horizontal)
    readonly property bool isVerticalMode: guiApp.guiMode === "vertical"
    
    // Adaptive edge based on UI mode
    edge: isVerticalMode ? Qt.LeftEdge : Qt.RightEdge
    dragMargin: 0
    
    // Right panel dimensions for horizontal mode
    readonly property real rightPanelWidth: 350 * guiApp.scaleFactor
    
    // Adaptive width
    width: isVerticalMode ? undefined : rightPanelWidth  // undefined = use default for vertical mode

    Overlay.modal: Rectangle {
        color: "#A017171A"
    }

    background: Rectangle {
        color: currTheme.secondaryBackground
        radius: 16 * guiApp.scaleFactor
        
        // Fill corners based on edge
        Rectangle {
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.top: parent.top
            anchors.left: isVerticalMode ? parent.left : undefined
            anchors.right: isVerticalMode ? undefined : parent.right
            color: currTheme.secondaryBackground
        }
        Rectangle {
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.right: isVerticalMode ? parent.right : undefined
            anchors.left: isVerticalMode ? undefined : parent.left
            color: currTheme.secondaryBackground
        }
        Rectangle {
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.left: isVerticalMode ? parent.left : undefined
            anchors.right: isVerticalMode ? undefined : parent.right
            color: currTheme.secondaryBackground
        }
    }

    // Shared content with header
    DapWalletConnectContent {
        id: wcContent
        anchors.fill: parent
        topPadding: isMobile ? SAFE_AREA_TOP : 0  // Safe area is platform-specific (isMobile)
        showHeader: true
        loaderColor: "#DBFF71"  // Lime
        
        onCloseRequested: drawer.close()
    }

    onOpened: {
        wcContent.initialize()
    }
    
    onClosed: {
        wcContent.reset()
    }
}

