import QtQuick 2.4
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"
import "../controls"
import "../../"

Page {
    id: walletConnectScreen
    
    anchors.fill: parent
    
    background: Rectangle {
        color: currTheme.mainBackground
    }
    
    // Pending proposal/request data
    property var pendingProposal: null
    property var pendingRequest: null
    property string errorMessage: ""
    
    Connections {
        target: web3Module
        
        function onWcProposalReceived(proposalInfo) {
            pendingProposal = proposalInfo
            sessionProposalPopup.open()
        }
        
        function onWcSessionEstablished(sessionInfo) {
            sessionProposalPopup.close()
        }
        
        function onWcSessionDisconnected(reason) {
            console.log("WalletConnect session disconnected:", reason)
        }
        
        function onApprovalRequired(requestId, method, params, sessionInfo) {
            pendingRequest = {"id": requestId, "method": method, "params": params}
            requestApprovalPopup.open()
        }
        
        function onRequestCompleted(requestId, success, result) {
            requestApprovalPopup.close()
        }
        
        function onErrorOccurred(error) {
            errorMessage = error
            errorTimer.restart()
        }
    }
    
    Timer {
        id: errorTimer
        interval: 5000
        onTriggered: errorMessage = ""
    }
    
    RowLayout {
        anchors.fill: parent
        anchors.margins: 24 * guiApp.scaleFactor
        spacing: 24 * guiApp.scaleFactor
        
        // Left panel - Connection
        DapRectangleLitAndShaded {
            Layout.fillHeight: true
            Layout.preferredWidth: 400 * guiApp.scaleFactor
            
            color: currTheme.secondaryBackground
            radius: currTheme.frameRadius
            shadowColor: currTheme.shadowColor
            lightColor: currTheme.reflectionLight
            
            contentData: ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20 * guiApp.scaleFactor
                spacing: 16 * guiApp.scaleFactor
                
                Text {
                    text: qsTr("Connect to dApp")
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                }
                
                Text {
                    text: qsTr("Paste WalletConnect URI from dApp:")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                
                // Error message
                Text {
                    visible: errorMessage !== ""
                    text: errorMessage
                    color: "#ef4444"
                    font: mainFont.dapFont.medium12
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }
                
                Rectangle {
                    Layout.fillWidth: true
                    height: 44 * guiApp.scaleFactor
                    color: currTheme.mainBackground
                    radius: 8 * guiApp.scaleFactor
                    border.color: uriInput.focus ? "#3b82f6" : currTheme.gray
                    border.width: 1
                    
                    TextInput {
                        id: uriInput
                        anchors.fill: parent
                        anchors.margins: 12 * guiApp.scaleFactor
                        font: mainFont.dapFont.regular12
                        color: currTheme.white
                        clip: true
                        verticalAlignment: Text.AlignVCenter
                        
                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: "wc:..."
                            color: currTheme.gray
                            font: mainFont.dapFont.regular12
                            visible: !uriInput.text && !uriInput.focus
                        }
                    }
                }
                
                DapButton {
                    id: connectBtn
                    Layout.fillWidth: true
                    height: 44 * guiApp.scaleFactor
                    textButton: qsTr("Connect")
                    enabled: uriInput.text.startsWith("wc:")
                    
                    onClicked: {
                        if (web3Module.wcPair(uriInput.text)) {
                            uriInput.text = ""
                        }
                    }
                }
                
                Item { Layout.fillHeight: true }
                
                // Status indicator
                Rectangle {
                    Layout.fillWidth: true
                    height: 40 * guiApp.scaleFactor
                    radius: 8 * guiApp.scaleFactor
                    color: web3Module.wcRelayConnected ? "#22c55e20" : "#ef444420"
                    
                    Row {
                        anchors.centerIn: parent
                        spacing: 8 * guiApp.scaleFactor
                        
                        Rectangle {
                            width: 8 * guiApp.scaleFactor
                            height: 8 * guiApp.scaleFactor
                            radius: 4 * guiApp.scaleFactor
                            anchors.verticalCenter: parent.verticalCenter
                            color: web3Module.wcRelayConnected ? "#22c55e" : "#ef4444"
                        }
                        
                        Text {
                            text: web3Module.wcRelayConnected ? 
                                  qsTr("Connected to Relay") : qsTr("Disconnected")
                            font: mainFont.dapFont.medium12
                            color: web3Module.wcRelayConnected ? "#22c55e" : "#ef4444"
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
                
                // Initialize button
                DapButton {
                    Layout.fillWidth: true
                    height: 44 * guiApp.scaleFactor
                    textButton: qsTr("Reconnect")
                    visible: !web3Module.wcRelayConnected
                    
                    onClicked: {
                        web3Module.wcInitialize()
                    }
                }
            }
        }
        
        // Right panel - Active Session
        DapRectangleLitAndShaded {
            Layout.fillHeight: true
            Layout.fillWidth: true
            
            color: currTheme.secondaryBackground
            radius: currTheme.frameRadius
            shadowColor: currTheme.shadowColor
            lightColor: currTheme.reflectionLight
            
            contentData: ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20 * guiApp.scaleFactor
                spacing: 16 * guiApp.scaleFactor
                
                Text {
                    text: qsTr("Active Session")
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                }
                
                // No session view
                ColumnLayout {
                    visible: !web3Module.wcSessionActive
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 16 * guiApp.scaleFactor
                    
                    Item { Layout.fillHeight: true }
                    
                    Text {
                        text: "🔗"
                        font.pixelSize: 48 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignHCenter
                    }
                    
                    Text {
                        text: qsTr("No active session")
                        font: mainFont.dapFont.medium14
                        color: currTheme.gray
                        Layout.alignment: Qt.AlignHCenter
                    }
                    
                    Text {
                        text: qsTr("Connect to a dApp using WalletConnect URI")
                        font: mainFont.dapFont.regular12
                        color: currTheme.gray
                        Layout.alignment: Qt.AlignHCenter
                    }
                    
                    Item { Layout.fillHeight: true }
                }
                
                // Active session view
                ColumnLayout {
                    visible: web3Module.wcSessionActive
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12 * guiApp.scaleFactor
                    
                    // dApp info
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12 * guiApp.scaleFactor
                        
                        Rectangle {
                            width: 48 * guiApp.scaleFactor
                            height: 48 * guiApp.scaleFactor
                            radius: 8 * guiApp.scaleFactor
                            color: currTheme.mainBackground
                            
                            Text {
                                anchors.centerIn: parent
                                text: "🌐"
                                font.pixelSize: 24 * guiApp.scaleFactor
                            }
                        }
                        
                        ColumnLayout {
                            spacing: 4 * guiApp.scaleFactor
                            
                            Text {
                                text: web3Module.wcPeerName || "Unknown dApp"
                                font: mainFont.dapFont.bold14
                                color: currTheme.white
                            }
                            
                            Text {
                                text: web3Module.wcPeerUrl || ""
                                font: mainFont.dapFont.regular12
                                color: currTheme.gray
                            }
                        }
                        
                        Item { Layout.fillWidth: true }
                    }
                    
                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: currTheme.gray
                        opacity: 0.3
                    }
                    
                    // Connected networks
                    Text {
                        text: qsTr("Connected Networks")
                        font: mainFont.dapFont.medium12
                        color: currTheme.gray
                    }
                    
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8 * guiApp.scaleFactor
                        
                        Repeater {
                            model: web3Module.wcConnectedChains || []
                            
                            Rectangle {
                                width: chainText.width + 16 * guiApp.scaleFactor
                                height: 28 * guiApp.scaleFactor
                                radius: 14 * guiApp.scaleFactor
                                color: "#3b82f620"
                                
                                Text {
                                    id: chainText
                                    anchors.centerIn: parent
                                    text: modelData.replace("cellframe:", "")
                                    font: mainFont.dapFont.medium12
                                    color: "#3b82f6"
                                }
                            }
                        }
                    }
                    
                    Item { Layout.fillHeight: true }
                    
                    // Disconnect button
                    DapButton {
                        Layout.fillWidth: true
                        height: 44 * guiApp.scaleFactor
                        textButton: qsTr("Disconnect")
                        
                        onClicked: {
                            web3Module.wcDisconnect()
                        }
                    }
                }
            }
        }
    }
    
    // Session Proposal Popup
    Popup {
        id: sessionProposalPopup
        modal: true
        anchors.centerIn: parent
        width: 450 * guiApp.scaleFactor
        padding: 24 * guiApp.scaleFactor
        
        background: Rectangle {
            color: currTheme.secondaryBackground
            radius: 16 * guiApp.scaleFactor
        }
        
        ColumnLayout {
            anchors.fill: parent
            spacing: 16 * guiApp.scaleFactor
            
            Text {
                text: qsTr("Connection Request")
                font: mainFont.dapFont.bold18
                color: currTheme.white
                Layout.alignment: Qt.AlignHCenter
            }
            
            // dApp icon and name
            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 8 * guiApp.scaleFactor
                
                Rectangle {
                    width: 64 * guiApp.scaleFactor
                    height: 64 * guiApp.scaleFactor
                    radius: 12 * guiApp.scaleFactor
                    color: currTheme.mainBackground
                    Layout.alignment: Qt.AlignHCenter
                    
                    Text {
                        anchors.centerIn: parent
                        text: "🌐"
                        font.pixelSize: 32 * guiApp.scaleFactor
                    }
                }
                
                Text {
                    text: pendingProposal ? (pendingProposal.peerName || "Unknown") : ""
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                    Layout.alignment: Qt.AlignHCenter
                }
                
                Text {
                    text: pendingProposal ? (pendingProposal.peerUrl || "") : ""
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                    Layout.alignment: Qt.AlignHCenter
                }
            }
            
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: currTheme.gray
                opacity: 0.3
            }
            
            Text {
                text: qsTr("This dApp wants to:")
                font: mainFont.dapFont.medium14
                color: currTheme.white
            }
            
            ColumnLayout {
                spacing: 8 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                
                Text { text: "• " + qsTr("View your wallet addresses"); font: mainFont.dapFont.regular12; color: currTheme.gray }
                Text { text: "• " + qsTr("Request transaction signatures"); font: mainFont.dapFont.regular12; color: currTheme.gray }
                Text { text: "• " + qsTr("Access network information"); font: mainFont.dapFont.regular12; color: currTheme.gray }
            }
            
            RowLayout {
                Layout.fillWidth: true
                spacing: 12 * guiApp.scaleFactor
                
                DapButton {
                    Layout.fillWidth: true
                    height: 44 * guiApp.scaleFactor
                    textButton: qsTr("Reject")
                    
                    onClicked: {
                        if (pendingProposal) {
                            web3Module.rejectProposal(pendingProposal.id)
                        }
                        sessionProposalPopup.close()
                    }
                }
                
                DapButton {
                    Layout.fillWidth: true
                    height: 44 * guiApp.scaleFactor
                    textButton: qsTr("Approve")
                    
                    onClicked: {
                        if (pendingProposal) {
                            web3Module.approveProposal(pendingProposal.id)
                        }
                    }
                }
            }
        }
    }
    
    // Request Approval Popup
    Popup {
        id: requestApprovalPopup
        modal: true
        anchors.centerIn: parent
        width: 450 * guiApp.scaleFactor
        padding: 24 * guiApp.scaleFactor
        
        background: Rectangle {
            color: currTheme.secondaryBackground
            radius: 16 * guiApp.scaleFactor
        }
        
        ColumnLayout {
            anchors.fill: parent
            spacing: 16 * guiApp.scaleFactor
            
            Text {
                text: qsTr("Transaction Request")
                font: mainFont.dapFont.bold18
                color: currTheme.white
                Layout.alignment: Qt.AlignHCenter
            }
            
            Text {
                text: pendingRequest ? (pendingRequest.method || "") : ""
                font: mainFont.dapFont.bold14
                color: "#3b82f6"
                Layout.alignment: Qt.AlignHCenter
            }
            
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: currTheme.gray
                opacity: 0.3
            }
            
            Text {
                text: qsTr("Parameters:")
                font: mainFont.dapFont.medium12
                color: currTheme.gray
            }
            
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 150 * guiApp.scaleFactor
                
                TextArea {
                    text: pendingRequest ? JSON.stringify(pendingRequest.params, null, 2) : ""
                    readOnly: true
                    font: mainFont.dapFont.regular12
                    color: currTheme.white
                    wrapMode: Text.WrapAnywhere
                    background: Rectangle {
                        color: currTheme.mainBackground
                        radius: 8 * guiApp.scaleFactor
                    }
                }
            }
            
            RowLayout {
                Layout.fillWidth: true
                spacing: 12 * guiApp.scaleFactor
                
                DapButton {
                    Layout.fillWidth: true
                    height: 44 * guiApp.scaleFactor
                    textButton: qsTr("Reject")
                    
                    onClicked: {
                        if (pendingRequest) {
                            web3Module.rejectRequest(pendingRequest.id)
                        }
                        requestApprovalPopup.close()
                    }
                }
                
                DapButton {
                    Layout.fillWidth: true
                    height: 44 * guiApp.scaleFactor
                    textButton: qsTr("Confirm")
                    
                    onClicked: {
                        if (pendingRequest) {
                            web3Module.approveRequest(pendingRequest.id)
                        }
                    }
                }
            }
        }
    }
    
    Component.onCompleted: {
        // Auto-initialize WalletConnect
        web3Module.wcInitialize()
    }
}
