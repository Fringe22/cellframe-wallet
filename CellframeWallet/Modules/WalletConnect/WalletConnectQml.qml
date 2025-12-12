import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

/**
 * WalletConnect QML Component
 * 
 * Provides UI for:
 * - Connecting via QR code or URI paste
 * - Approving/rejecting session proposals
 * - Approving/rejecting transaction requests
 * - Managing active sessions
 */
Item {
    id: root
    
    // WalletConnect module instance (set from C++)
    property var walletConnect: null
    
    // Signals
    signal sessionApproved()
    signal sessionRejected()
    signal requestApproved(int requestId)
    signal requestRejected(int requestId)
    
    // State
    property bool isConnected: walletConnect ? walletConnect.isConnected : false
    property bool hasActiveSession: walletConnect ? walletConnect.isSessionActive : false
    property string peerName: walletConnect ? walletConnect.peerName : ""
    property string peerUrl: walletConnect ? walletConnect.peerUrl : ""
    
    // Pending data
    property var pendingProposal: null
    property var pendingRequest: null
    
    Connections {
        target: walletConnect
        
        function onSessionProposalReceived(proposalInfo) {
            pendingProposal = proposalInfo
            proposalDialog.open()
        }
        
        function onSessionEstablished(sessionInfo) {
            sessionApproved()
            proposalDialog.close()
        }
        
        function onSessionDisconnected(reason) {
            hasActiveSession = false
            console.log("Session disconnected:", reason)
        }
        
        function onRequestReceived(requestInfo) {
            pendingRequest = requestInfo
            requestDialog.open()
        }
        
        function onRequestCompleted(requestId, success, result) {
            if (success) {
                requestApproved(requestId)
            } else {
                requestRejected(requestId)
            }
            requestDialog.close()
        }
        
        function onErrorOccurred(error) {
            errorLabel.text = error
            errorLabel.visible = true
            errorTimer.restart()
        }
    }
    
    Timer {
        id: errorTimer
        interval: 5000
        onTriggered: errorLabel.visible = false
    }
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 16
        
        // Header
        Label {
            text: "🔗 WalletConnect"
            font.pixelSize: 24
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }
        
        // Status
        Rectangle {
            Layout.fillWidth: true
            height: 40
            radius: 20
            color: isConnected ? (hasActiveSession ? "#22c55e" : "#f59e0b") : "#ef4444"
            opacity: 0.2
            
            Label {
                anchors.centerIn: parent
                text: isConnected ? 
                    (hasActiveSession ? "🟢 Connected to " + peerName : "🔄 Waiting for connection") : 
                    "⭕ Disconnected"
                color: parent.color
                font.pixelSize: 14
            }
        }
        
        // Error message
        Label {
            id: errorLabel
            visible: false
            color: "#ef4444"
            font.pixelSize: 12
            Layout.alignment: Qt.AlignHCenter
        }
        
        // URI Input
        GroupBox {
            title: "Connect to dApp"
            Layout.fillWidth: true
            visible: !hasActiveSession
            
            ColumnLayout {
                anchors.fill: parent
                spacing: 8
                
                Label {
                    text: "Paste WalletConnect URI:"
                    font.pixelSize: 12
                    opacity: 0.7
                }
                
                TextField {
                    id: uriInput
                    Layout.fillWidth: true
                    placeholderText: "wc:..."
                    font.family: "monospace"
                    font.pixelSize: 12
                }
                
                Button {
                    text: "Connect"
                    Layout.fillWidth: true
                    enabled: uriInput.text.startsWith("wc:")
                    
                    onClicked: {
                        if (walletConnect) {
                            walletConnect.pair(uriInput.text)
                            uriInput.text = ""
                        }
                    }
                }
            }
        }
        
        // Active Session Info
        GroupBox {
            title: "Active Session"
            Layout.fillWidth: true
            visible: hasActiveSession
            
            ColumnLayout {
                anchors.fill: parent
                spacing: 8
                
                Label {
                    text: "dApp: " + peerName
                    font.bold: true
                }
                
                Label {
                    text: peerUrl
                    font.pixelSize: 12
                    opacity: 0.7
                }
                
                Label {
                    text: "Networks: " + (walletConnect ? walletConnect.connectedChains.join(", ") : "")
                    font.pixelSize: 12
                }
                
                Button {
                    text: "Disconnect"
                    Layout.fillWidth: true
                    
                    onClicked: {
                        if (walletConnect) {
                            walletConnect.disconnectSession()
                        }
                    }
                }
            }
        }
        
        Item { Layout.fillHeight: true }
    }
    
    // Session Proposal Dialog
    Dialog {
        id: proposalDialog
        title: "Session Request"
        modal: true
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, 400)
        
        ColumnLayout {
            spacing: 16
            width: parent.width
            
            Label {
                text: pendingProposal ? pendingProposal.peerName : ""
                font.pixelSize: 18
                font.bold: true
                Layout.alignment: Qt.AlignHCenter
            }
            
            Label {
                text: pendingProposal ? pendingProposal.peerUrl : ""
                font.pixelSize: 12
                opacity: 0.7
                Layout.alignment: Qt.AlignHCenter
            }
            
            Label {
                text: pendingProposal ? (pendingProposal.peerDescription || "") : ""
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: "#333"
            }
            
            Label {
                text: "This dApp wants to:"
                font.bold: true
            }
            
            Label {
                text: "• View your wallet addresses\n• Request transactions\n• Access network info"
                font.pixelSize: 12
            }
            
            Label {
                text: "Networks: " + (pendingProposal ? pendingProposal.chains.join(", ") : "")
                font.pixelSize: 12
                opacity: 0.7
            }
            
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                
                Button {
                    text: "Reject"
                    Layout.fillWidth: true
                    
                    onClicked: {
                        if (walletConnect && pendingProposal) {
                            walletConnect.rejectSession(pendingProposal.id, "User rejected")
                            sessionRejected()
                            proposalDialog.close()
                        }
                    }
                }
                
                Button {
                    text: "Approve"
                    Layout.fillWidth: true
                    highlighted: true
                    
                    onClicked: {
                        if (walletConnect && pendingProposal) {
                            // TODO: Let user select wallets
                            walletConnect.approveSession(pendingProposal.id, ["MyWallet"])
                        }
                    }
                }
            }
        }
    }
    
    // Request Dialog
    Dialog {
        id: requestDialog
        title: "Transaction Request"
        modal: true
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, 400)
        
        ColumnLayout {
            spacing: 16
            width: parent.width
            
            Label {
                text: pendingRequest ? pendingRequest.method : ""
                font.pixelSize: 16
                font.bold: true
                Layout.alignment: Qt.AlignHCenter
            }
            
            Label {
                text: "Chain: " + (pendingRequest ? pendingRequest.chainId : "")
                font.pixelSize: 12
                opacity: 0.7
            }
            
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: "#333"
            }
            
            Label {
                text: "Parameters:"
                font.bold: true
            }
            
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 150
                
                TextArea {
                    text: pendingRequest ? JSON.stringify(pendingRequest.params, null, 2) : ""
                    readOnly: true
                    font.family: "monospace"
                    font.pixelSize: 11
                    wrapMode: Text.WrapAnywhere
                }
            }
            
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                
                Button {
                    text: "Reject"
                    Layout.fillWidth: true
                    
                    onClicked: {
                        if (walletConnect && pendingRequest) {
                            walletConnect.rejectRequest(pendingRequest.id, "User rejected")
                        }
                    }
                }
                
                Button {
                    text: "Confirm"
                    Layout.fillWidth: true
                    highlighted: true
                    
                    onClicked: {
                        if (walletConnect && pendingRequest) {
                            walletConnect.approveRequest(pendingRequest.id)
                        }
                    }
                }
            }
        }
    }
}

