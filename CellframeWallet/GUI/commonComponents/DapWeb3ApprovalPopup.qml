import QtQuick 2.5
import QtQml 2.12
import QtQuick.Layouts 1.12
import QtQuick.Controls 2.5
import "qrc:/widgets"
import "qrc:/commonComponents"

/**
 * Universal Web3 Approval Popup
 * 
 * Slides up from bottom:
 * - Vertical mode: Full width, slides from bottom
 * - Horizontal mode: Positioned in right panel area (350px), slides from bottom
 * 
 * Uses shared DapWeb3ApprovalContent for the UI
 */
Popup {
    id: popup

    property bool isOpen: false
    
    // UI mode detection (vertical vs horizontal)
    readonly property bool isVerticalMode: guiApp.guiMode === "vertical"
    
    // Track if user explicitly approved (to avoid double-reject on close)
    property bool wasApproved: false

    // Right panel width for horizontal mode
    readonly property real rightPanelWidth: 350 * guiApp.scaleFactor
    readonly property real rightPanelMargin: 24 * guiApp.scaleFactor

    // Sizing based on UI mode
    width: isVerticalMode ? (parent ? parent.width : 400) : rightPanelWidth
    height: approvalContent.mode === "session" ? 420 * guiApp.scaleFactor : 500 * guiApp.scaleFactor

    modal: false
    closePolicy: Popup.NoAutoClose
    padding: 0

    // Positioning
    parent: mainWindow ? mainWindow : Overlay.overlay
    // Horizontal: position in right panel area; Vertical: full width from left
    x: isVerticalMode ? 0 : (parent ? parent.width - rightPanelWidth - rightPanelMargin : 0)
    y: parent ? parent.height : 800  // Start off screen

    visible: isOpen

    // Slide animation
    Behavior on y {
        NumberAnimation {
            duration: 250
            easing.type: Easing.OutCubic
        }
    }

    // Background overlay for clicking outside
    Rectangle {
        parent: mainWindow ? mainWindow : popup.parent
        anchors.fill: parent
        color: "#A017171A"
        opacity: isOpen ? 1 : 0
        visible: isOpen
        
        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
        
        MouseArea {
            anchors.fill: parent
            enabled: isOpen
            hoverEnabled: isOpen
            onWheel: function(wheel) { wheel.accepted = true }
            onClicked: rejectAndClose()
        }
    }

    background: Rectangle {
        color: currTheme.secondaryBackground
        radius: isVerticalMode ? 30 * guiApp.scaleFactor : 16 * guiApp.scaleFactor
        border.width: 1 * guiApp.scaleFactor
        border.color: currTheme.border
        
        // Only round top corners
        Rectangle {
            width: parent.width - 2 * guiApp.scaleFactor
            height: isVerticalMode ? 30 * guiApp.scaleFactor : 16 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            color: currTheme.secondaryBackground
        }
    }

    // Use shared content component
    contentItem: DapWeb3ApprovalContent {
        id: approvalContent
        showHandleBar: isVerticalMode
        showCloseButton: true
        bottomPadding: (isMobile ? SAFE_AREA_BOTTOM : 0) + 24 * guiApp.scaleFactor
        
        onApproveClicked: approveAndClose()
        onRejectClicked: rejectAndClose()
        onCloseClicked: rejectAndClose()
    }

    function approveAndClose() {
        wasApproved = true
        if (typeof web3Module !== "undefined") {
            if (approvalContent.mode === "session" && approvalContent.pendingProposal) {
                console.log("[Web3Approval] Approving session:", approvalContent.pendingProposal.id)
                web3Module.approveProposal(approvalContent.pendingProposal.id)
            } else if (approvalContent.mode === "method" && approvalContent.pendingRequest) {
                console.log("[Web3Approval] Approving request:", approvalContent.pendingRequest.id)
                web3Module.approveRequest(approvalContent.pendingRequest.id)
            }
        }
        clearAndClose()
    }

    function rejectAndClose() {
        sendReject()
        clearAndClose()
    }
    
    function sendReject() {
        if (typeof web3Module !== "undefined") {
            if (approvalContent.mode === "session" && approvalContent.pendingProposal) {
                console.log("[Web3Approval] Rejecting session:", approvalContent.pendingProposal.id)
                web3Module.rejectProposal(approvalContent.pendingProposal.id)
            } else if (approvalContent.mode === "method" && approvalContent.pendingRequest) {
                console.log("[Web3Approval] Rejecting request:", approvalContent.pendingRequest.id)
                web3Module.rejectRequest(approvalContent.pendingRequest.id)
            }
        }
    }

    function clearAndClose() {
        // Animate popup off screen
        if (mainWindow) {
            y = mainWindow.height + 100
        }
        isOpen = false
        approvalContent.reset()
        wasApproved = false
        popup.close()
        
        console.log("[Web3Approval] Popup closed, isOpen:", isOpen)
    }
    
    onAboutToHide: {
        if (isOpen && !wasApproved) {
            console.log("[Web3Approval] Popup closing without explicit approval - sending reject")
            sendReject()
        }
    }

    /**
     * Show session/connect proposal
     */
    function showProposal(proposalInfo) {
        console.log("[Web3Approval] Showing session proposal:", JSON.stringify(proposalInfo))
        approvalContent.setProposal(proposalInfo)
        openPopup()
    }

    /**
     * Show method execution request
     */
    function showRequest(requestId, method, params, sessionInfo) {
        console.log("[Web3Approval] Showing method request:", method)
        approvalContent.setRequest(requestId, method, params, sessionInfo)
        openPopup()
    }

    function openPopup() {
        isOpen = true
        console.log("[Web3Approval] Opening popup, isOpen:", isOpen)
        open()
        
        if (mainWindow) {
            // Account for bottom menu (vertical mode) and safe area
            var bottomOffset = 0
            
            if (isVerticalMode) {
                // Vertical mode: account for bottom menu
                if (typeof mainMenu !== "undefined" && mainMenu && mainMenu.visible) {
                    bottomOffset += mainMenu.height
                }
                // Add safe area bottom if defined (platform-specific)
                if (isMobile && typeof SAFE_AREA_BOTTOM !== "undefined") {
                    bottomOffset += SAFE_AREA_BOTTOM
                }
            } else {
                // Horizontal mode: account for margins
                bottomOffset = rightPanelMargin + 23 * guiApp.scaleFactor  // Bottom margin of page
            }
            
            popup.y = mainWindow.height - popup.height - bottomOffset
            console.log("[Web3Approval] Popup positioned at y:", popup.y, "bottomOffset:", bottomOffset, "isVerticalMode:", isVerticalMode)
        }
    }
    
    // Expose mode for height calculation
    property alias mode: approvalContent.mode
}
