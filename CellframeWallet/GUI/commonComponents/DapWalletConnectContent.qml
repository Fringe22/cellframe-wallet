import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import "qrc:/widgets"

/**
 * Shared content component for WalletConnect UI
 * Used by both DapWalletConnectPopup (horizontal mode) and DapWalletConnectDrawer (vertical mode)
 */
Item {
    id: root
    
    // Signal to close parent container (Popup or Drawer)
    signal closeRequested()
    
    // Customization
    property color loaderColor: "#DBFF71"  // Lime by default
    property bool showHeader: true
    property int topPadding: 0
    
    // Web3 module properties (unified API)
    readonly property var protocolStatus: web3Module ? web3Module.protocolsStatus["walletconnect"] : null
    readonly property bool wcConnected: protocolStatus ? protocolStatus.connected : false
    readonly property var allSessions: web3Module ? web3Module.activeSessions : []
    readonly property bool hasAnySessions: allSessions.length > 0
    
    // State
    property bool isConnecting: false
    property int expandedSessionIndex: -1
    property var sessionToDisconnect: null
    
    // Connections for Web3 module events
    Connections {
        target: web3Module ? web3Module : null

        function onProposalReceived(proposalInfo) {
            isConnecting = false
        }

        function onSessionEstablished(sessionInfo) {
            isConnecting = false
        }

        function onErrorOccurred(error) {
            isConnecting = false
            errorText.text = error
            errorText.visible = true
            errorTimer.restart()
        }
        
        function onProtocolsStatusChanged() {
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
    
    // Initialize component
    function initialize() {
        // Protocols are auto-initialized, just reset UI state
        expandedSessionIndex = -1
    }
    
    // Reset state
    function reset() {
        isConnecting = false
        expandedSessionIndex = -1
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: root.topPadding
        spacing: 0

        // Header with close button (like Send panel)
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 42 * guiApp.scaleFactor
            visible: showHeader

            // Close button (left side, like Send)
            HeaderButtonForRightPanels {
                id: closeButton
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor
                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"
                onClicked: root.closeRequested()
            }

            // Title and status
            RowLayout {
                anchors.left: closeButton.right
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Web3 Connect")
                    color: currTheme.white
                    font: mainFont.dapFont.bold14
                }

                // Status indicator
                Rectangle {
                    Layout.preferredWidth: 10 * guiApp.scaleFactor
                    Layout.preferredHeight: 10 * guiApp.scaleFactor
                    radius: 5 * guiApp.scaleFactor
                    color: wcConnected ? (hasAnySessions ? "#22c55e" : "#f59e0b") : "#ef4444"
                    visible: web3Module ? true : false
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.closeRequested()
            }
        }

        Rectangle {
            implicitHeight: 1
            Layout.fillWidth: true
            color: currTheme.grayDark
            visible: showHeader
        }

        // Content area
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth

            ColumnLayout {
                width: parent.width
                spacing: 16 * guiApp.scaleFactor

                // Connection status warning (when not connected to relay)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.margins: 16 * guiApp.scaleFactor
                    Layout.bottomMargin: 0
                    height: 52 * guiApp.scaleFactor
                    radius: 8 * guiApp.scaleFactor
                    color: "#ef444420"
                    visible: !wcConnected && web3Module
                    
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 12 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor
                        
                        DapImageRender {
                            Layout.preferredWidth: 16 * guiApp.scaleFactor
                            Layout.preferredHeight: 16 * guiApp.scaleFactor
                            source: pathResources + pathTheme + "/icons/other/indicator_error.png"
                            sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                        }
                        
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2 * guiApp.scaleFactor
                            
                            Text {
                                text: qsTr("Relay not connected")
                                font: mainFont.dapFont.medium12
                                color: "#ef4444"
                            }
                            
                            Text {
                                text: qsTr("Check internet connection")
                                font: mainFont.dapFont.regular10
                                color: currTheme.gray
                            }
                        }
                    }
                }

                // URL Input section
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.margins: 16 * guiApp.scaleFactor
                    Layout.topMargin: wcConnected ? 16 * guiApp.scaleFactor : 0
                    spacing: 8 * guiApp.scaleFactor

                    Text {
                        text: qsTr("Connect to dApp")
                        font: mainFont.dapFont.bold14
                        color: currTheme.white
                    }

                    Text {
                        text: qsTr("Enter WalletConnect URI or dApp URL")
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
                            border.color: uriInput.activeFocus ? currTheme.lime : currTheme.border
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
                                    text: "wc:... or https://..."
                                    color: currTheme.gray
                                    font: mainFont.dapFont.regular12
                                    visible: !uriInput.text && !uriInput.activeFocus
                                }
                            }
                        }

                        // Scan QR button
                        Rectangle {
                            id: scanButton
                            width: 44 * guiApp.scaleFactor
                            height: 44 * guiApp.scaleFactor
                            radius: 8 * guiApp.scaleFactor
                            color: scanArea.containsMouse ? currTheme.rowHover : currTheme.mainBackground
                            border.color: currTheme.border
                            border.width: 1

                            DapImageRender {
                                anchors.centerIn: parent
                                width: 18 * guiApp.scaleFactor
                                height: 18 * guiApp.scaleFactor
                                source: pathResources + pathTheme + "/icons/web3/icon_qr_code.svg"
                                sourceSize: Qt.size(18 * guiApp.scaleFactor, 18 * guiApp.scaleFactor)
                            }

                            MouseArea {
                                id: scanArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    // Use camera if available (any platform), otherwise file picker
                                    var hasCamera = typeof qrScannerModule !== "undefined" && qrScannerModule.cameraAvailable
                                    if (hasCamera) {
                                        openQrScanner()
                                    } else {
                                        qrFileDialog.open()
                                    }
                                }
                            }

                            DapCustomToolTip {
                                visible: scanArea.containsMouse
                                contentText: {
                                    var hasCamera = typeof qrScannerModule !== "undefined" && qrScannerModule.cameraAvailable
                                    return hasCamera ? qsTr("Scan QR code with camera") : qsTr("Scan QR from file")
                                }
                            }
                        }
                    }

                    // Error message
                    Text {
                        id: errorText
                        visible: false
                        text: ""
                        color: "#ef4444"
                        font: mainFont.dapFont.medium12
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }

                    // Action button
                    DapButton {
                        Layout.fillWidth: true
                        implicitHeight: 44 * guiApp.scaleFactor
                        textButton: {
                            if (isConnecting) return qsTr("Connecting...")
                            var input = uriInput.text.trim()
                            if (input.startsWith("http://") || input.startsWith("https://")) {
                                return qsTr("Open dApp")
                            }
                            return qsTr("Connect")
                        }
                        fontButton: mainFont.dapFont.medium14
                        horizontalAligmentText: Text.AlignHCenter
                        enabled: !isConnecting && (
                            uriInput.text.startsWith("wc:") || 
                            uriInput.text.startsWith("http://") || 
                            uriInput.text.startsWith("https://")
                        )

                        onClicked: {
                            var input = uriInput.text.trim()
                            if (input.startsWith("http://") || input.startsWith("https://")) {
                                if (!browserModule.browserVisible || browserModule.currentUrl !== input) {
                                    browserModule.openUrl(input)
                                }
                                if (typeof mainMenu !== "undefined") {
                                    mainMenu.setCurrentTab(3)
                                }
                                uriInput.text = ""
                                root.closeRequested()
                            } else if (input.startsWith("wc:") && web3Module) {
                                if (web3Module.initiatePairing("walletconnect", input)) {
                                    isConnecting = true
                                    uriInput.text = ""
                                }
                            }
                        }
                    }
                }

                // Separator
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    height: 1
                    color: currTheme.grayDark
                }

                // Active Sessions header
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    
                    Text {
                        text: qsTr("Active Sessions")
                        font: mainFont.dapFont.bold14
                        color: currTheme.white
                    }
                    
                    Item { Layout.fillWidth: true }
                    
                    Rectangle {
                        visible: hasAnySessions
                        Layout.preferredWidth: 24 * guiApp.scaleFactor
                        Layout.preferredHeight: 20 * guiApp.scaleFactor
                        radius: 10 * guiApp.scaleFactor
                        color: currTheme.lime
                        
                        Text {
                            anchors.centerIn: parent
                            text: allSessions.length
                            font: mainFont.dapFont.semiBold10
                            color: currTheme.mainBackground
                        }
                    }
                }

                // Sessions list
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    spacing: 8 * guiApp.scaleFactor

                    // No sessions placeholder
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 80 * guiApp.scaleFactor
                        radius: 8 * guiApp.scaleFactor
                        color: currTheme.mainBackground
                        visible: !hasAnySessions

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 8 * guiApp.scaleFactor

                            DapImageRender {
                                Layout.preferredWidth: 24 * guiApp.scaleFactor
                                Layout.preferredHeight: 24 * guiApp.scaleFactor
                                Layout.alignment: Qt.AlignHCenter
                                source: "qrc:/commonResources/icons/navigation/daps.svg"
                                sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                            }

                            Text {
                                text: qsTr("No active sessions")
                                font: mainFont.dapFont.regular12
                                color: currTheme.gray
                                Layout.alignment: Qt.AlignHCenter
                            }
                        }
                    }

                    // Sessions repeater
                    Repeater {
                        model: allSessions

                        DapWeb3SessionDelegate {
                            Layout.fillWidth: true
                            sessionData: modelData
                            isExpanded: expandedSessionIndex === index
                            
                            onToggleExpand: {
                                if (expandedSessionIndex === index) {
                                    expandedSessionIndex = -1
                                } else {
                                    expandedSessionIndex = index
                                }
                            }
                            
                            onOpenDApp: {
                                if (modelData.peerUrl) {
                                    if (!browserModule.browserVisible || browserModule.currentUrl !== modelData.peerUrl) {
                                        browserModule.openUrl(modelData.peerUrl)
                                    }
                                    if (typeof mainMenu !== "undefined") {
                                        mainMenu.setCurrentTab(3)
                                    }
                                    root.closeRequested()
                                }
                            }
                            
                            onDisconnectSession: {
                                root.sessionToDisconnect = modelData
                                disconnectConfirmPopup.open()
                            }
                        }
                    }
                }

                // Bottom spacer
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 16 * guiApp.scaleFactor
                }
            }
        }
    }

    // Disconnect Confirmation Popup
    Popup {
        id: disconnectConfirmPopup
        modal: true
        anchors.centerIn: parent
        width: Math.min(320 * guiApp.scaleFactor, root.width - 32 * guiApp.scaleFactor)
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
                font: mainFont.dapFont.bold17
                color: currTheme.white
                Layout.alignment: Qt.AlignHCenter
            }

            Text {
                text: qsTr("Disconnect from") + "\n" + 
                      (sessionToDisconnect ? (sessionToDisconnect.peerName || "this dApp") : "this dApp") + "?"
                font: mainFont.dapFont.regular12
                color: currTheme.gray
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12 * guiApp.scaleFactor

                DapButton {
                    Layout.fillWidth: true
                    implicitHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Cancel")
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter
                    onClicked: disconnectConfirmPopup.close()
                }

                DapButton {
                    Layout.fillWidth: true
                    implicitHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Disconnect")
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter
                    colorBackgroundNormal: "#ef4444"
                    colorBackgroundHover: "#dc2626"
                    colorButtonTextNormal: currTheme.white

                    onClicked: {
                        if (web3Module && sessionToDisconnect) {
                            web3Module.disconnectSession(sessionToDisconnect.sessionId)
                        }
                        disconnectConfirmPopup.close()
                    }
                }
            }
        }
    }

    // File dialog for selecting QR code image (desktop)
    FileDialog {
        id: qrFileDialog
        title: qsTr("Select QR Code Image")
        nameFilters: [qsTr("Images (*.png *.jpg *.jpeg *.bmp *.gif)"), qsTr("All files (*)")]
        
        onAccepted: {
            console.log("[WalletConnect] Selected QR image:", selectedFile)
            if (typeof qrScannerModule !== "undefined") {
                var uri = qrScannerModule.decodeFromFile(selectedFile.toString())
                if (uri) {
                    console.log("[WalletConnect] QR decoded:", uri.substring(0, 50) + "...")
                    if (uri.startsWith("wc:")) {
                        uriInput.text = uri
                    } else if (uri.startsWith("http://") || uri.startsWith("https://")) {
                        if (!browserModule.browserVisible || browserModule.currentUrl !== uri) {
                            browserModule.openUrl(uri)
                        }
                        if (typeof mainMenu !== "undefined") {
                            mainMenu.setCurrentTab(3)
                        }
                        root.closeRequested()
                    } else {
                        uriInput.text = uri
                    }
                } else {
                    errorText.text = qsTr("Could not read QR code from image")
                    errorText.visible = true
                    errorTimer.restart()
                }
            } else {
                console.log("[WalletConnect] ERROR: qrScannerModule not available")
                errorText.text = qsTr("QR scanner not available")
                errorText.visible = true
                errorTimer.restart()
            }
        }
    }
    
    // QR Camera Scanner Popup (loaded only when camera is available)
    // Using Loader to avoid parsing QtMultimedia import on platforms without it
    Loader {
        id: qrScannerLoader
        active: false
        source: "DapQrScannerPopup.qml"
        
        onLoaded: {
            item.parent = Overlay.overlay
            item.qrCodeScanned.connect(function(uri) {
                console.log("[WalletConnect] QR scanned:", uri.substring(0, 50) + "...")
                
                if (uri.startsWith("wc:")) {
                    if (web3Module && web3Module.initiatePairing("walletconnect", uri)) {
                        isConnecting = true
                    }
                } else if (uri.startsWith("http://") || uri.startsWith("https://")) {
                    if (!browserModule.browserVisible || browserModule.currentUrl !== uri) {
                        browserModule.openUrl(uri)
                    }
                    if (typeof mainMenu !== "undefined") {
                        mainMenu.setCurrentTab(3)
                    }
                    root.closeRequested()
                }
            })
            item.open()
        }
    }
    
    function openQrScanner() {
        if (qrScannerLoader.active && qrScannerLoader.item) {
            qrScannerLoader.item.open()
        } else {
            qrScannerLoader.active = true
        }
    }

    // Connecting overlay with centered loader
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: root.topPadding
        color: "#CC17171A"
        visible: isConnecting
        z: 100
        
        MouseArea {
            anchors.fill: parent
            // Block clicks through overlay
        }
        
        Column {
            anchors.centerIn: parent
            spacing: 16 * guiApp.scaleFactor
            
            DapLoadIndicator {
                anchors.horizontalCenter: parent.horizontalCenter
                indicatorSize: 64 * guiApp.scaleFactor
                countElements: 8
                elementSize: 10 * guiApp.scaleFactor
                colorElement: root.loaderColor
                running: isConnecting
            }
            
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Connecting...")
                font: mainFont.dapFont.bold16
                color: currTheme.white
            }
            
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Waiting for dApp response")
                font: mainFont.dapFont.regular12
                color: currTheme.gray
            }
        }
    }
}

