import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import QtQuick.Dialogs
import "../../../"
import "../../"
import "../../controls"
import "qrc:/mode/horizontal/horizontalMode/forms/WalletConnect"
import "qrc:/widgets" as Widgets

Item {
    id: walletConnectPopup
    anchors.fill: parent

    // Check if Web3 module is available
    readonly property bool wcAvailable: typeof web3Module !== "undefined"
    readonly property bool wcConnected: wcAvailable && web3Module.wcRelayConnected
    readonly property bool wcSessionActive: wcAvailable && web3Module.wcSessionActive
    
    // All sessions (WC + HTTP)
    readonly property var allSessions: wcAvailable ? web3Module.activeSessions : []
    readonly property bool hasAnySessions: allSessions.length > 0
    
    // Platform detection for mobile-specific features
    readonly property bool isMobilePlatform: Qt.platform.os === "android" || Qt.platform.os === "ios"

    // Pending proposal/request data
    property var pendingProposal: null
    property var pendingRequest: null
    
    // Session to disconnect (for confirmation popup)
    property var sessionToDisconnect: null
    
    // Connection state
    property bool isConnecting: false

    Connections {
        target: wcAvailable ? web3Module : null
        enabled: wcAvailable

        function onWcProposalReceived(proposalInfo) {
            isConnecting = false
            pendingProposal = proposalInfo
            sessionProposalView.visible = true
            connectView.visible = false
        }

        function onWcSessionEstablished(sessionInfo) {
            isConnecting = false
            sessionProposalView.visible = false
            connectView.visible = true
        }

        function onApprovalRequired(requestId, method, params, sessionInfo) {
            pendingRequest = {"id": requestId, "method": method, "params": params}
            requestPopup.open()
        }

        function onErrorOccurred(error) {
            isConnecting = false
            errorText.text = error
            errorText.visible = true
            errorTimer.restart()
        }
        
        function onWcStatusChanged() {
            // Reset connecting state if relay disconnected
            if (!wcConnected) {
                isConnecting = false
            }
        }
    }
    
    Timer {
        id: errorTimer
        interval: 5000
        onTriggered: errorText.visible = false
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

        // Adaptive size for vertical/mobile mode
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
            onClicked: hide()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24 * guiApp.scaleFactor
            spacing: 16 * guiApp.scaleFactor

            // Header
            Text {
                text: qsTr("WalletConnect")
                font: mainFont.dapFont.bold18
                color: currTheme.white
                Layout.alignment: Qt.AlignHCenter
            }

            // Error/status message (shown only when not connected)
            Rectangle {
                Layout.fillWidth: true
                height: 60 * guiApp.scaleFactor
                radius: 8 * guiApp.scaleFactor
                color: "#ef444420"
                visible: !wcConnected
                
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4 * guiApp.scaleFactor
                    
                    Text {
                        text: !wcAvailable ? qsTr("Module not loaded") : qsTr("Can't connect to relay")
                        font: mainFont.dapFont.medium12
                        color: "#ef4444"
                        Layout.alignment: Qt.AlignHCenter
                    }
                    
                    Text {
                        text: qsTr("Check your internet connection")
                        font: mainFont.dapFont.regular10
                        color: currTheme.gray
                        Layout.alignment: Qt.AlignHCenter
                        visible: wcAvailable
                    }
                }
            }

            // Error message (temporary)
            Text {
                id: errorText
                visible: false
                text: ""
                color: "#ef4444"
                font: mainFont.dapFont.medium12
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }

            // Connecting View (spinner)
            ColumnLayout {
                id: connectingView
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 16 * guiApp.scaleFactor
                visible: isConnecting && !sessionProposalView.visible
                
                Item { Layout.fillHeight: true }
                
                DapLoadIndicator {
                    Layout.alignment: Qt.AlignHCenter
                    indicatorSize: 64 * guiApp.scaleFactor
                    countElements: 8
                    elementSize: 10 * guiApp.scaleFactor
                    colorElement: "#3b82f6"
                    running: isConnecting
                }
                
                Text {
                    text: qsTr("Connecting...")
                    font: mainFont.dapFont.bold16
                    color: currTheme.white
                    Layout.alignment: Qt.AlignHCenter
                }
                
                Text {
                    text: qsTr("Don't close the app")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                    Layout.alignment: Qt.AlignHCenter
                }
                
                Item { Layout.fillHeight: true }
            }
            
            // Connect View (default)
            ColumnLayout {
                id: connectView
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12 * guiApp.scaleFactor
                visible: !sessionProposalView.visible && !isConnecting && wcConnected

                Text {
                    text: qsTr("Connect to dApp")
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                }

                Text {
                    text: qsTr("Paste WalletConnect URI or scan QR code:")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                // URI Input row with scan button
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8 * guiApp.scaleFactor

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

                    // Scan QR button (camera on mobile, file picker on desktop)
                    Rectangle {
                        width: 44 * guiApp.scaleFactor
                        height: 44 * guiApp.scaleFactor
                        radius: 8 * guiApp.scaleFactor
                        color: scanArea.containsMouse ? currTheme.rowHover : currTheme.mainBackground
                        border.color: currTheme.gray
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            // Camera icon on mobile, QR icon on desktop
                            text: isMobilePlatform ? "📷" : "\u25A3"
                            font.pixelSize: 18 * guiApp.scaleFactor
                            color: currTheme.white
                        }

                        MouseArea {
                            id: scanArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (isMobilePlatform) {
                                    // Open camera scanner on mobile
                                    qrScannerPopup.open()
                                } else {
                                    // Open file dialog on desktop
                                    qrFileDialog.open()
                                }
                            }
                        }

                        Widgets.DapCustomToolTip {
                            visible: scanArea.containsMouse
                            contentText: isMobilePlatform ? qsTr("Scan QR code with camera") : qsTr("Scan QR from image file")
                        }
                    }
                }

                // Buttons row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8 * guiApp.scaleFactor

                    Widgets.DapButton {
                        Layout.fillWidth: true
                        implicitHeight: 44 * guiApp.scaleFactor
                        textButton: qsTr("Connect")
                        fontButton: mainFont.dapFont.medium14
                        horizontalAligmentText: Text.AlignHCenter
                        enabled: wcAvailable && uriInput.text.startsWith("wc:")

                        onClicked: {
                            if (wcAvailable && web3Module.wcPair(uriInput.text)) {
                                isConnecting = true
                                uriInput.text = ""
                            }
                        }
                    }
                }

                // Separator
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: currTheme.gray
                    opacity: 0.3
                    Layout.topMargin: 8 * guiApp.scaleFactor
                }

                // Active Sessions
                Text {
                    text: qsTr("Active Sessions")
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                    Layout.topMargin: 8 * guiApp.scaleFactor
                }

                // Sessions list
                ScrollView {
                    id: sessionsScrollView
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    ColumnLayout {
                        width: sessionsScrollView.availableWidth
                        spacing: 8 * guiApp.scaleFactor

                        // No sessions placeholder
                        ColumnLayout {
                            visible: !hasAnySessions
                            Layout.fillWidth: true
                            spacing: 8 * guiApp.scaleFactor

                            Rectangle {
                                Layout.preferredWidth: 48 * guiApp.scaleFactor
                                Layout.preferredHeight: 48 * guiApp.scaleFactor
                                Layout.alignment: Qt.AlignHCenter
                                Layout.topMargin: 16 * guiApp.scaleFactor
                                radius: 24 * guiApp.scaleFactor
                                color: currTheme.mainBackground
                                
                                Text {
                                    anchors.centerIn: parent
                                    text: "W3"
                                    font: mainFont.dapFont.bold14
                                    color: currTheme.gray
                                }
                            }

                            Text {
                                text: qsTr("No active sessions")
                                font: mainFont.dapFont.medium12
                                color: currTheme.gray
                                Layout.alignment: Qt.AlignHCenter
                            }
                        }

                        // Active sessions list (all protocols)
                        Repeater {
                            model: allSessions

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 72 * guiApp.scaleFactor
                                radius: 8 * guiApp.scaleFactor
                                color: currTheme.mainBackground
                                border.color: modelData.protocolId === "walletconnect" ? "#22c55e" : "#3b82f6"
                                border.width: 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12 * guiApp.scaleFactor
                                    anchors.rightMargin: 12 * guiApp.scaleFactor
                                    spacing: 12 * guiApp.scaleFactor

                                    // Protocol icon
                                    Rectangle {
                                        Layout.preferredWidth: 36 * guiApp.scaleFactor
                                        Layout.preferredHeight: 36 * guiApp.scaleFactor
                                        Layout.alignment: Qt.AlignVCenter
                                        radius: 8 * guiApp.scaleFactor
                                        color: modelData.protocolId === "walletconnect" ? "#22c55e20" : "#3b82f620"

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.protocolId === "walletconnect" ? "WC" : "HTTP"
                                            font.pixelSize: modelData.protocolId === "walletconnect" ? 12 * guiApp.scaleFactor : 9 * guiApp.scaleFactor
                                            font.bold: true
                                            color: modelData.protocolId === "walletconnect" ? "#22c55e" : "#3b82f6"
                                        }
                                    }

                                    // Session info
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        
                                        Column {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 2 * guiApp.scaleFactor

                                            Text {
                                                width: parent.width
                                                text: modelData.peerName || "Connected Client"
                                                font: mainFont.dapFont.bold12
                                                color: currTheme.white
                                                elide: Text.ElideRight
                                                maximumLineCount: 1
                                            }

                                            Text {
                                                width: parent.width
                                                text: modelData.peerUrl || (modelData.protocolId === "walletconnect" ? "WalletConnect" : "HTTP API")
                                                font: mainFont.dapFont.regular10
                                                color: currTheme.gray
                                                elide: Text.ElideRight
                                                maximumLineCount: 1
                                            }
                                        }
                                    }

                                    // Disconnect button
                                    Rectangle {
                                        Layout.preferredWidth: 32 * guiApp.scaleFactor
                                        Layout.preferredHeight: 32 * guiApp.scaleFactor
                                        Layout.alignment: Qt.AlignVCenter
                                        radius: 4 * guiApp.scaleFactor
                                        color: disconnectMouseArea.containsMouse ? "#ef444440" : "transparent"

                                        Text {
                                            anchors.centerIn: parent
                                            text: "\u2715"  // Unicode X mark
                                            font.pixelSize: 14 * guiApp.scaleFactor
                                            font.bold: true
                                            color: "#ef4444"
                                        }

                                        MouseArea {
                                            id: disconnectMouseArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                // Store session info for disconnect confirmation
                                                walletConnectPopup.sessionToDisconnect = modelData
                                                disconnectConfirmPopup.open()
                                            }
                                        }
                                        
                                        Widgets.DapCustomToolTip {
                                            visible: disconnectMouseArea.containsMouse
                                            contentText: qsTr("Disconnect session")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Session Proposal View
            ColumnLayout {
                id: sessionProposalView
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 16 * guiApp.scaleFactor
                visible: false

                Text {
                    text: qsTr("Connection Request")
                    font: mainFont.dapFont.bold18
                    color: currTheme.white
                    Layout.alignment: Qt.AlignHCenter
                }

                // dApp info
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
                            text: "dApp"
                            font: mainFont.dapFont.bold14
                            color: "#3b82f6"
                        }
                    }

                    Text {
                        text: pendingProposal ? (pendingProposal.peerName || "Unknown dApp") : ""
                        font: mainFont.dapFont.bold14
                        color: currTheme.white
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: pendingProposal ? (pendingProposal.peerUrl || "") : ""
                        font: mainFont.dapFont.regular12
                        color: currTheme.gray
                        Layout.alignment: Qt.AlignHCenter
                        Layout.maximumWidth: 300 * guiApp.scaleFactor
                        elide: Text.ElideMiddle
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
                    spacing: 6 * guiApp.scaleFactor
                    Layout.leftMargin: 16 * guiApp.scaleFactor

                    Text { text: "- " + qsTr("View your wallet addresses"); font: mainFont.dapFont.regular12; color: currTheme.gray }
                    Text { text: "- " + qsTr("Request transaction signatures"); font: mainFont.dapFont.regular12; color: currTheme.gray }
                    Text { text: "- " + qsTr("Access network information"); font: mainFont.dapFont.regular12; color: currTheme.gray }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12 * guiApp.scaleFactor

                    Widgets.DapButton {
                        Layout.fillWidth: true
                        implicitHeight: 44 * guiApp.scaleFactor
                        textButton: qsTr("Reject")
                        fontButton: mainFont.dapFont.medium14
                        horizontalAligmentText: Text.AlignHCenter

                        onClicked: {
                            if (pendingProposal && wcAvailable) {
                                web3Module.rejectProposal(pendingProposal.id)
                            }
                            sessionProposalView.visible = false
                            connectView.visible = true
                        }
                    }

                    Widgets.DapButton {
                        Layout.fillWidth: true
                        implicitHeight: 44 * guiApp.scaleFactor
                        textButton: qsTr("Approve")
                        fontButton: mainFont.dapFont.medium14
                        horizontalAligmentText: Text.AlignHCenter

                        onClicked: {
                            if (pendingProposal && wcAvailable) {
                                web3Module.approveProposal(pendingProposal.id)
                            }
                            sessionProposalView.visible = false
                            connectView.visible = true
                        }
                    }
                }
            }
        }
    }

    // Transaction Request Popup
    Popup {
        id: requestPopup
        modal: true
        anchors.centerIn: parent
        width: 420 * guiApp.scaleFactor
        padding: 24 * guiApp.scaleFactor

        background: Rectangle {
            color: currTheme.secondaryBackground
            radius: currTheme.popupRadius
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
                Layout.preferredHeight: 120 * guiApp.scaleFactor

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

                Widgets.DapButton {
                    Layout.fillWidth: true
                    implicitHeight: 44 * guiApp.scaleFactor
                    textButton: qsTr("Reject")
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    onClicked: {
                        if (pendingRequest && wcAvailable) {
                            web3Module.rejectRequest(pendingRequest.id)
                        }
                        requestPopup.close()
                    }
                }

                Widgets.DapButton {
                    Layout.fillWidth: true
                    implicitHeight: 44 * guiApp.scaleFactor
                    textButton: qsTr("Confirm")
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    onClicked: {
                        if (pendingRequest && wcAvailable) {
                            web3Module.approveRequest(pendingRequest.id)
                        }
                        requestPopup.close()
                    }
                }
            }
        }
    }

    // Disconnect Confirmation Popup
    Popup {
        id: disconnectConfirmPopup
        modal: true
        anchors.centerIn: parent
        width: 320 * guiApp.scaleFactor
        padding: 24 * guiApp.scaleFactor

        background: Rectangle {
            color: currTheme.secondaryBackground
            radius: currTheme.popupRadius
            border.color: currTheme.gray
            border.width: 1
        }

        onClosed: {
            sessionToDisconnect = null
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 16 * guiApp.scaleFactor

            Text {
                text: qsTr("Disconnect Session?")
                font: mainFont.dapFont.bold16
                color: currTheme.white
                Layout.alignment: Qt.AlignHCenter
            }

            Text {
                text: qsTr("Are you sure you want to disconnect from") + "\n" + 
                      (sessionToDisconnect ? (sessionToDisconnect.peerName || "this client") : "this client") + "?"
                font: mainFont.dapFont.regular12
                color: currTheme.gray
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12 * guiApp.scaleFactor

                Widgets.DapButton {
                    Layout.fillWidth: true
                    implicitHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Cancel")
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    onClicked: disconnectConfirmPopup.close()
                }

                Widgets.DapButton {
                    Layout.fillWidth: true
                    implicitHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Disconnect")
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter
                    colorBackgroundNormal: "#ef4444"
                    colorBackgroundHover: "#dc2626"
                    colorButtonTextNormal: currTheme.white

                    onClicked: {
                        if (wcAvailable && sessionToDisconnect) {
                            web3Module.disconnectSession(sessionToDisconnect.sessionId)
                        }
                        disconnectConfirmPopup.close()
                    }
                }
            }
        }
    }

    function hide() {
        backgroundFrame.opacity = 0.0;
        popupFrame.opacity = 0.0;
        visible = false;
        isConnecting = false;
    }

    function show() {
        visible = true;
        backgroundFrame.opacity = 0.4;
        popupFrame.opacity = 1;
        
        // Auto-initialize WalletConnect if not done
        if (wcAvailable) {
            web3Module.wcInitialize()
        }
    }

    function open() {
        show();
    }

    function close() {
        hide();
    }
    
    /**
     * Show proposal popup with given proposal info
     */
    function showProposal(proposalInfo) {
        console.log("[WalletConnect] showProposal called:", JSON.stringify(proposalInfo))
        pendingProposal = proposalInfo
        sessionProposalView.visible = true
        connectView.visible = false
        show()
    }

    // File dialog for selecting QR code image (desktop fallback)
    FileDialog {
        id: qrFileDialog
        title: qsTr("Select QR Code Image")
        nameFilters: [qsTr("Images (*.png *.jpg *.jpeg *.bmp *.gif)"), qsTr("All files (*)")]
        
        onAccepted: {
            console.log("[WalletConnect] Selected QR image:", selectedFile)
            if (wcAvailable) {
                // Call C++ method to decode QR from image
                var uri = web3Module.decodeQRFromImage(selectedFile)
                if (uri && uri.startsWith("wc:")) {
                    uriInput.text = uri
                    console.log("[WalletConnect] QR decoded successfully")
                } else {
                    console.log("[WalletConnect] Failed to decode QR or invalid URI")
                    // Show error notification
                    if (typeof mainWindow !== "undefined" && mainWindow.showInfoNotification) {
                        mainWindow.showInfoNotification(qsTr("Could not read QR code from image"), "no_icon.png")
                    }
                }
            }
        }
    }
    
    // QR Camera Scanner Popup (mobile only)
    DapQrScannerPopup {
        id: qrScannerPopup
        
        // Use main window as parent for full-screen display
        parent: Overlay.overlay
        
        onQrCodeScanned: function(uri) {
            console.log("[WalletConnect] QR scanned from camera:", uri.substring(0, 50) + "...")
            
            if (uri.startsWith("wc:")) {
                // Auto-connect when QR is scanned
                if (wcAvailable && web3Module.wcPair(uri)) {
                    isConnecting = true
                    console.log("[WalletConnect] Pairing initiated from QR scan")
                }
            } else {
                console.log("[WalletConnect] Invalid WalletConnect URI from QR")
                if (typeof mainWindow !== "undefined" && mainWindow.showInfoNotification) {
                    mainWindow.showInfoNotification(qsTr("Invalid WalletConnect QR code"), "no_icon.png")
                }
            }
        }
        
        onCancelled: {
            console.log("[WalletConnect] QR scanner cancelled")
        }
    }
}
