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
    property string errorMessage: ""
    
    // Open dApp URL in browser after session established
    property string pendingDappUrl: ""
    
    // NOTE: Approval popup is now handled globally in DapMainApplicationWindow
    // This prevents duplicate popups across the app
    
    Connections {
        target: web3Module
        
        function onWcProposalReceived(proposalInfo) {
            pendingProposal = proposalInfo
            // Store dApp URL for opening after approval
            if (proposalInfo && proposalInfo.peerUrl) {
                pendingDappUrl = proposalInfo.peerUrl
            }
            // NOTE: Popup is shown by MainWindow's web3ApprovalPopup
        }
        
        function onWcSessionEstablished(sessionInfo) {
            // Open dApp in browser after session established
            if (pendingDappUrl !== "") {
                browserModule.openDAppUrl(pendingDappUrl)
                pendingDappUrl = ""
            }
        }
        
        function onWcSessionDisconnected(reason) {
            console.log("WalletConnect session disconnected:", reason)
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
                    text: qsTr("Paste WalletConnect URI or dApp URL:")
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
                            text: "wc:... or https://dapp.example.com"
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
                    textButton: uriInput.text.startsWith("http") ? qsTr("Open Browser") : qsTr("Connect")
                    enabled: uriInput.text.startsWith("wc:") || 
                             uriInput.text.startsWith("http://") || 
                             uriInput.text.startsWith("https://")
                    
                    onClicked: {
                        var input = uriInput.text.trim()
                        if (input.startsWith("http://") || input.startsWith("https://")) {
                            // Open URL with platform-aware logic
                            browserModule.openDAppUrl(input)
                            uriInput.text = ""
                        } else if (input.startsWith("wc:")) {
                            // WalletConnect pairing
                            if (web3Module.wcPair(input)) {
                                uriInput.text = ""
                            }
                        }
                    }
                }
                
                Item { Layout.fillHeight: true }
                
                // Status indicator
                Rectangle {
                    Layout.fillWidth: true
                    height: 40 * guiApp.scaleFactor
                    radius: 8 * guiApp.scaleFactor
                    color: web3Module.activeSessions.length > 0 ? "#22c55e20" : 
                           (web3Module.wcRelayConnected ? "#f59e0b20" : "#ef444420")
                    
                    Row {
                        anchors.centerIn: parent
                        spacing: 8 * guiApp.scaleFactor
                        
                        Rectangle {
                            width: 8 * guiApp.scaleFactor
                            height: 8 * guiApp.scaleFactor
                            radius: 4 * guiApp.scaleFactor
                            anchors.verticalCenter: parent.verticalCenter
                            color: web3Module.activeSessions.length > 0 ? "#22c55e" : 
                                   (web3Module.wcRelayConnected ? "#f59e0b" : "#ef4444")
                        }
                        
                        Text {
                            text: web3Module.activeSessions.length > 0 ? 
                                  qsTr("%1 active session(s)").arg(web3Module.activeSessions.length) :
                                  (web3Module.wcRelayConnected ? qsTr("Ready") : qsTr("Disconnected"))
                            font: mainFont.dapFont.medium12
                            color: web3Module.activeSessions.length > 0 ? "#22c55e" : 
                                   (web3Module.wcRelayConnected ? "#f59e0b" : "#ef4444")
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
                    
                    DapImageRender {
                        Layout.preferredWidth: 48 * guiApp.scaleFactor
                        Layout.preferredHeight: 48 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignHCenter
                        source: pathResources + pathTheme + "/icons/web3/icon_link.svg"
                        sourceSize: Qt.size(48 * guiApp.scaleFactor, 48 * guiApp.scaleFactor)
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
                    
                    // Open dApp button
                    DapButton {
                        Layout.fillWidth: true
                        height: 44 * guiApp.scaleFactor
                        textButton: qsTr("Open dApp in Browser")
                        
                        onClicked: {
                            browserModule.openDApp()
                        }
                    }
                    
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
    
    Component.onCompleted: {
        // Auto-initialize WalletConnect
        web3Module.wcInitialize()
    }
}
