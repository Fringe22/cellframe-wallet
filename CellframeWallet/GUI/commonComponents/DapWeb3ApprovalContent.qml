import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"

/**
 * Web3 Approval Content - shared UI for session proposals and method requests
 * 
 * Used by:
 * - DapWeb3ApprovalPopup (vertical mode)
 * - DapWeb3RightPanelOverlay (horizontal mode)
 */
ColumnLayout {
    id: contentRoot
    
    // Mode: "session" for connect requests, "method" for method execution
    property string mode: "session"
    
    // Session request data
    property var pendingProposal: null
    
    // Method request data  
    property var pendingRequest: null
    
    // UI customization
    property bool showHandleBar: false
    property bool showCloseButton: true
    property real bottomPadding: 24 * guiApp.scaleFactor
    
    // Signals
    signal approveClicked()
    signal rejectClicked()
    signal closeClicked()
    
    spacing: 0
    
    // Handle bar at top (for vertical/mobile style)
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 12 * guiApp.scaleFactor
        width: 40 * guiApp.scaleFactor
        height: 4 * guiApp.scaleFactor
        radius: 2 * guiApp.scaleFactor
        color: currTheme.gray
        opacity: 0.5
        visible: showHandleBar
    }
    
    // Header with close button (and Action Request for method mode)
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: showHandleBar ? 40 * guiApp.scaleFactor : 48 * guiApp.scaleFactor
        visible: showCloseButton
        
        // Method mode: Action Request label in header (left side)
        RowLayout {
            visible: mode === "method"
            anchors.left: parent.left
            anchors.verticalCenter: closeBtn.verticalCenter
            anchors.leftMargin: 16 * guiApp.scaleFactor
            spacing: 8 * guiApp.scaleFactor
            
            DapImageRender {
                Layout.preferredWidth: 18 * guiApp.scaleFactor
                Layout.preferredHeight: 18 * guiApp.scaleFactor
                source: pathResources + pathTheme + "/icons/web3/icon_terminal.svg"
                sourceSize: Qt.size(18 * guiApp.scaleFactor, 18 * guiApp.scaleFactor)
            }
            
            Text {
                text: qsTr("Action Request")
                font: mainFont.dapFont.medium12
                color: currTheme.gray
            }
        }
        
        // Close button (right side)
        Rectangle {
            id: closeBtn
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: 16 * guiApp.scaleFactor
            anchors.topMargin: showHandleBar ? 8 * guiApp.scaleFactor : 16 * guiApp.scaleFactor
            width: 28 * guiApp.scaleFactor
            height: 28 * guiApp.scaleFactor
            radius: 14 * guiApp.scaleFactor
            color: closeArea.containsMouse ? currTheme.rowHover : currTheme.mainBackground
            
            DapImageRender {
                anchors.centerIn: parent
                width: 14 * guiApp.scaleFactor
                height: 14 * guiApp.scaleFactor
                source: closeArea.containsMouse ? 
                    pathResources + pathTheme + "/icons/other/cross_hover.svg" :
                    pathResources + pathTheme + "/icons/other/cross.svg"
                sourceSize: Qt.size(14 * guiApp.scaleFactor, 14 * guiApp.scaleFactor)
            }
            
            MouseArea {
                id: closeArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: contentRoot.closeClicked()
            }
        }
    }
    
    // Session mode: Large icon + title below
    DapImageRender {
        visible: mode === "session"
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 48 * guiApp.scaleFactor
        Layout.preferredHeight: 48 * guiApp.scaleFactor
        source: "qrc:/commonResources/icons/web3/icon_linkHover.svg"
        sourceSize: Qt.size(48 * guiApp.scaleFactor, 48 * guiApp.scaleFactor)
    }
    
    Text {
        visible: mode === "session"
        Layout.topMargin: 16 * guiApp.scaleFactor
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: qsTr("Connection Request")
        font: mainFont.dapFont.bold18
        color: currTheme.white
    }
    
    // === SESSION MODE CONTENT ===
    ColumnLayout {
        visible: mode === "session"
        Layout.fillWidth: true
        spacing: 8 * guiApp.scaleFactor
        
        // dApp name
        Text {
            Layout.topMargin: 16 * guiApp.scaleFactor
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: pendingProposal ? (pendingProposal.peerName || "Unknown dApp") : ""
            font: mainFont.dapFont.bold16
            color: currTheme.lime || "#DBFF71"
        }
        
        // dApp URL
        Text {
            Layout.topMargin: 4 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            text: pendingProposal ? (pendingProposal.peerUrl || "") : ""
            font: mainFont.dapFont.regular12
            color: currTheme.gray
            elide: Text.ElideMiddle
        }
        
        // Separator
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 16 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            height: 1
            color: currTheme.grayDark
        }
        
        // Permission list
        Text {
            Layout.topMargin: 16 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            text: qsTr("This dApp wants to:")
            font: mainFont.dapFont.medium14
            color: currTheme.white
        }
        
        ColumnLayout {
            Layout.leftMargin: 32 * guiApp.scaleFactor
            spacing: 8 * guiApp.scaleFactor
            
            RowLayout {
                spacing: 8 * guiApp.scaleFactor
                Rectangle { width: 6 * guiApp.scaleFactor; height: 6 * guiApp.scaleFactor; radius: 3 * guiApp.scaleFactor; color: currTheme.lime }
                Text { text: qsTr("View your wallet addresses"); font: mainFont.dapFont.regular13; color: currTheme.gray }
            }
            RowLayout {
                spacing: 8 * guiApp.scaleFactor
                Rectangle { width: 6 * guiApp.scaleFactor; height: 6 * guiApp.scaleFactor; radius: 3 * guiApp.scaleFactor; color: currTheme.lime }
                Text { text: qsTr("Request transaction signatures"); font: mainFont.dapFont.regular13; color: currTheme.gray }
            }
            RowLayout {
                spacing: 8 * guiApp.scaleFactor
                Rectangle { width: 6 * guiApp.scaleFactor; height: 6 * guiApp.scaleFactor; radius: 3 * guiApp.scaleFactor; color: currTheme.lime }
                Text { text: qsTr("Access network information"); font: mainFont.dapFont.regular13; color: currTheme.gray }
            }
        }
    }
    
    // === METHOD MODE CONTENT ===
    ColumnLayout {
        visible: mode === "method"
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 0
        
        // Method name (green, as label for data)
        Text {
            Layout.topMargin: 4 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            text: pendingRequest ? (pendingRequest.method || "Unknown Method") : ""
            font: mainFont.dapFont.medium14
            color: currTheme.lime || "#DBFF71"
        }
        
        // Parameters scroll area - fills remaining space
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 8 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            color: currTheme.mainBackground
            radius: 12 * guiApp.scaleFactor
            border.color: currTheme.border
            border.width: 1
            
            ScrollView {
                anchors.fill: parent
                anchors.margins: 12 * guiApp.scaleFactor
                clip: true
                
                TextArea {
                    text: pendingRequest ? JSON.stringify(pendingRequest.params, null, 2) : ""
                    readOnly: true
                    font.family: "monospace"
                    font.pixelSize: 12 * guiApp.scaleFactor
                    color: currTheme.white
                    wrapMode: Text.WrapAnywhere
                    background: Rectangle { color: "transparent" }
                    selectByMouse: true
                }
            }
        }
    }
    
    Item { Layout.fillHeight: mode === "session" }
    
    // Buttons
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        Layout.bottomMargin: bottomPadding
        Layout.topMargin: 20 * guiApp.scaleFactor
        spacing: 12 * guiApp.scaleFactor
        
        DapButton {
            Layout.fillWidth: true
            implicitHeight: 44 * guiApp.scaleFactor
            textButton: qsTr("Reject")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter
            colorBackgroundNormal: currTheme.mainBackground
            colorBackgroundHover: currTheme.rowHover
            onClicked: contentRoot.rejectClicked()
        }
        
        DapButton {
            Layout.fillWidth: true
            implicitHeight: 44 * guiApp.scaleFactor
            textButton: mode === "session" ? qsTr("Approve") : qsTr("Confirm")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter
            onClicked: contentRoot.approveClicked()
        }
    }
    
    // ==================== PUBLIC API ====================
    
    function setProposal(proposalInfo) {
        mode = "session"
        pendingProposal = proposalInfo
        pendingRequest = null
    }
    
    function setRequest(requestId, method, params, session) {
        mode = "method"
        pendingRequest = {
            "id": requestId,
            "method": method,
            "params": params,
            "session": session || null,
            // Extract session data for display
            "peerName": session ? session.peerName : "Unknown dApp",
            "peerUrl": session ? session.peerUrl : "",
            "peerIcon": session ? session.peerIcon : ""
        }
        pendingProposal = null
    }
    
    function reset() {
        pendingProposal = null
        pendingRequest = null
        mode = "session"
    }
}

