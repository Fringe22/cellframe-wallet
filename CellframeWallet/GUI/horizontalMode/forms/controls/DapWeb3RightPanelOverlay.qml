import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "qrc:/commonComponents"

/**
 * Web3 Overlay for Horizontal Mode Right Panel
 * 
 * Panels appear INSIDE the right panel area (like Send does):
 * - Web3 Connect panel (slides from right, full height)
 * - Web3 Approval panel (slides from bottom)
 * 
 * NO darkening of the entire screen - panels just overlay the right panel content
 */
Item {
    id: overlay
    
    // Right panel dimensions (must match DapPage layout)
    readonly property real rightPanelWidth: 350 * guiApp.scaleFactor
    readonly property real pageMargin: 24 * guiApp.scaleFactor
    readonly property real pageBottomMargin: 23 * guiApp.scaleFactor
    readonly property real headerHeight: 60 * guiApp.scaleFactor  // DapTopPanel height
    readonly property real networksPanelHeight: 42 * guiApp.scaleFactor
    
    // Calculated right panel position (inside the content area)
    readonly property real rightPanelX: parent ? parent.width - rightPanelWidth - pageMargin : 0
    // Y starts after header + margin
    readonly property real rightPanelY: headerHeight + pageMargin
    // Height excludes header, networksPanel, and margins
    readonly property real rightPanelHeight: parent ? parent.height - networksPanelHeight - headerHeight - pageMargin - pageBottomMargin : 600
    
    // Panel states
    property bool connectPanelOpen: false
    property bool approvalPanelOpen: false
    
    anchors.fill: parent
    
    // ==================== WEB3 CONNECT PANEL ====================
    // Slides from right, occupies full right panel area (inside content)
    Rectangle {
        id: connectPanel
        
        width: rightPanelWidth
        height: rightPanelHeight
        y: rightPanelY
        x: connectPanelOpen ? rightPanelX : (parent ? parent.width : rightPanelX + rightPanelWidth)
        
        color: currTheme.secondaryBackground
        radius: currTheme.frameRadius
        
        visible: x < (parent ? parent.width : 9999)  // Hide when fully off screen
        
        Behavior on x {
            NumberAnimation {
                duration: 350
                easing.type: Easing.Linear
            }
        }
        
        // Use shared WalletConnect content
        DapWalletConnectContent {
            id: wcContent
            anchors.fill: parent
            showHeader: true
            loaderColor: "#DBFF71"
            
            onCloseRequested: closeConnectPanel()
        }
    }
    
    // ==================== WEB3 APPROVAL PANEL ====================
    // Slides from bottom inside right panel area
    Rectangle {
        id: approvalPanel
        
        width: rightPanelWidth
        height: approvalContent.mode === "session" ? 420 * guiApp.scaleFactor : 500 * guiApp.scaleFactor
        x: rightPanelX
        y: approvalPanelOpen ? (rightPanelY + rightPanelHeight - height) : (parent ? parent.height : rightPanelY + rightPanelHeight)
        
        color: currTheme.secondaryBackground
        radius: 16 * guiApp.scaleFactor
        border.width: 1 * guiApp.scaleFactor
        border.color: currTheme.border
        
        visible: y < (parent ? parent.height : 9999)  // Hide when fully off screen
        
        Behavior on y {
            NumberAnimation {
                duration: 250
                easing.type: Easing.OutCubic
            }
        }
        
        // Only round top corners
        Rectangle {
            width: parent.width - 2 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            color: currTheme.secondaryBackground
        }
        
        // Use shared Approval content
        DapWeb3ApprovalContent {
            id: approvalContent
            anchors.fill: parent
            showHandleBar: false
            showCloseButton: true
            bottomPadding: 24 * guiApp.scaleFactor
            
            onApproveClicked: approveAndClose()
            onRejectClicked: rejectApproval()
            onCloseClicked: rejectApproval()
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
    
    function showProposal(proposalInfo) {
        console.log("[Web3Overlay] Showing session proposal:", JSON.stringify(proposalInfo))
        approvalContent.setProposal(proposalInfo)
        approvalPanelOpen = true
    }
    
    function showRequest(requestId, method, params, sessionInfo) {
        console.log("[Web3Overlay] Showing method request:", method)
        approvalContent.setRequest(requestId, method, params, sessionInfo)
        approvalPanelOpen = true
    }
    
    function approveAndClose() {
        if (typeof web3Module !== "undefined") {
            if (approvalContent.mode === "session" && approvalContent.pendingProposal) {
                console.log("[Web3Overlay] Approving session:", approvalContent.pendingProposal.id)
                web3Module.approveProposal(approvalContent.pendingProposal.id)
            } else if (approvalContent.mode === "method" && approvalContent.pendingRequest) {
                console.log("[Web3Overlay] Approving request:", approvalContent.pendingRequest.id)
                web3Module.approveRequest(approvalContent.pendingRequest.id)
            }
        }
        closeApprovalPanel()
    }
    
    function rejectApproval() {
        if (typeof web3Module !== "undefined") {
            if (approvalContent.mode === "session" && approvalContent.pendingProposal) {
                console.log("[Web3Overlay] Rejecting session:", approvalContent.pendingProposal.id)
                web3Module.rejectProposal(approvalContent.pendingProposal.id)
            } else if (approvalContent.mode === "method" && approvalContent.pendingRequest) {
                console.log("[Web3Overlay] Rejecting request:", approvalContent.pendingRequest.id)
                web3Module.rejectRequest(approvalContent.pendingRequest.id)
            }
        }
        closeApprovalPanel()
    }
    
    function closeApprovalPanel() {
        approvalPanelOpen = false
        approvalContent.reset()
    }
    
    // Close everything
    function closeAll() {
        if (connectPanelOpen) closeConnectPanel()
        if (approvalPanelOpen) rejectApproval()
    }
}
