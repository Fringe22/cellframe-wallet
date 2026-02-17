import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "qrc:/commonComponents"

/**
 * Web3 Overlay for Horizontal Mode Right Panel
 * 
 * Only handles the Web3 Connect panel (for WalletConnect pairing).
 * All approvals/confirmations go through unified DapUserConfirmationPopup.
 */
Item {
    id: overlay
    
    // Right panel dimensions (must match DapPage layout)
    readonly property real rightPanelWidth: 350 * guiApp.scaleFactor
    readonly property real pageMargin: 24 * guiApp.scaleFactor
    readonly property real pageBottomMargin: 23 * guiApp.scaleFactor
    readonly property real headerHeight: 60 * guiApp.scaleFactor
    readonly property real networksPanelHeight: 42 * guiApp.scaleFactor
    
    // Calculated right panel position
    readonly property real rightPanelX: parent ? parent.width - rightPanelWidth - pageMargin : 0
    readonly property real rightPanelY: headerHeight + pageMargin
    readonly property real rightPanelHeight: parent ? parent.height - networksPanelHeight - headerHeight - pageMargin - pageBottomMargin : 600
    
    // Panel state
    property bool connectPanelOpen: false
    
    anchors.fill: parent
    
    // ==================== WEB3 CONNECT PANEL ====================
    Rectangle {
        id: connectPanel
        
        width: rightPanelWidth
        height: rightPanelHeight
        y: rightPanelY
        x: connectPanelOpen ? rightPanelX : (parent ? parent.width : rightPanelX + rightPanelWidth)
        
        color: currTheme.secondaryBackground
        radius: currTheme.frameRadius
        
        visible: x < (parent ? parent.width : 9999)
        
        Behavior on x {
            NumberAnimation {
                duration: 350
                easing.type: Easing.Linear
            }
        }
        
        DapWalletConnectContent {
            id: wcContent
            anchors.fill: parent
            showHeader: true
            loaderColor: "#DBFF71"
            
            onCloseRequested: closeConnectPanel()
        }
    }
    
    // ==================== PUBLIC API ====================
    
    function openConnectPanel() {
        console.log("[Web3Overlay] Opening connect panel")
        connectPanelOpen = true
        wcContent.initialize()
    }
    
    function closeConnectPanel() {
        console.log("[Web3Overlay] Closing connect panel")
        connectPanelOpen = false
        wcContent.reset()
    }
    
    function closeAll() {
        if (connectPanelOpen) closeConnectPanel()
    }
}
